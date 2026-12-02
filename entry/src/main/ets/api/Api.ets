import { WebBridge } from './WebBridge';
import { rcp } from '@kit.RemoteCommunicationKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { http } from '@kit.NetworkKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';
import { apiBaseUrl, graphQLEndpointUrl, Secrets, appBundleId, buildVersion, appName } from './Config';
import { Prefs, AppKeys } from '../common/Prefs';
import { appLanguage } from '../common/Res';
import { J } from '../common/Json';

/** Error envelope of the source (ErrorEnvelope / GraphError). */
export class ApiError extends Error {
  errorMessages: string[] = [];
  httpCode: number = 0;
  ksrCode: string = '';

  constructor(messages: string[], httpCode: number = 0, ksrCode: string = '') {
    super(messages.length > 0 ? messages[0] : 'error');
    this.errorMessages = messages;
    this.httpCode = httpCode;
    this.ksrCode = ksrCode;
  }
}

const docs: Map<string, string> = new Map();
let loaded = false;

/** Loads the source's .graphql documents (queries, mutations and fragments) from rawfile/graphql. */
export function initGraphQL(ctx: common.Context): void {
  if (loaded) {
    return;
  }
  loaded = true;
  try {
    const rm = ctx.resourceManager;
    const files = rm.getRawFileListSync('graphql');
    const dec = util.TextDecoder.create('utf-8');
    for (let i = 0; i < files.length; i++) {
      const bytes = rm.getRawFileContentSync('graphql/' + files[i]);
      const text = dec.decodeToString(bytes).replace(/#[^\n]*/g, '');
      // Split the file into its top-level definitions (brace-balanced).
      const re = /(fragment|query|mutation)\s+(\w+)/g;
      let m = re.exec(text);
      while (m) {
        const start = m.index;
        let depth = 0;
        let i = text.indexOf('{', start);
        let end = text.length;
        for (; i < text.length; i++) {
          const ch = text.charAt(i);
          if (ch === '{') {
            depth++;
          } else if (ch === '}') {
            depth--;
            if (depth === 0) {
              end = i + 1;
              break;
            }
          }
        }
        docs.set(m[1] + ':' + m[2], text.substring(start, end));
        re.lastIndex = end;
        m = re.exec(text);
      }
    }
  } catch (e) {
    hilog.error(0x0000, 'Api', 'graphql load failed %{public}s', JSON.stringify(e));
  }
}

function fragmentsOf(text: string, out: Set<string>): void {
  const re = /\.\.\.\s*([A-Za-z_]\w*)/g;
  let m = re.exec(text);
  while (m) {
    const name = m[1];
    if (name !== 'on' && !out.has(name)) {
      out.add(name);
      const f = docs.get('fragment:' + name);
      if (f) {
        fragmentsOf(f, out);
      }
    }
    m = re.exec(text);
  }
}

function document(kind: string, name: string): string {
  const op = docs.get(kind + ':' + name) ?? '';
  const names = new Set<string>();
  fragmentsOf(op, names);
  let full = op;
  names.forEach((n: string) => {
    const f = docs.get('fragment:' + n);
    if (f) {
      full += '\n' + f;
    }
  });
  return full;
}

export function deviceIdentifier(): string {
  let id = Prefs.str(AppKeys.deviceIdentifier);
  if (!id) {
    id = util.generateRandomUUID(false).toUpperCase();
    Prefs.set(AppKeys.deviceIdentifier, id);
  }
  return id;
}

export class Session {
  static oauthToken(): string | undefined {
    return Prefs.str(AppKeys.oauthToken);
  }
}

function basicAuth(): string {
  const b = new util.Base64Helper();
  const enc = new util.TextEncoder();
  return 'Basic ' + b.encodeToStringSync(enc.encodeInto(Secrets.basicAuthUser + ':' + Secrets.basicAuthPassword));
}

/** ServiceType.userAgent: "<app>/<build> (<model>; <OS> <version> Scale/<scale>)". */
export function userAgent(): string {
  let model = 'phone';
  let os = 'HarmonyOS';
  try {
    model = deviceInfo.productModel;
    os = deviceInfo.osFullName.replace('-', ' ');
  } catch (e) {
  }
  return appName + '/' + buildVersion + ' (' + model + '; ' + os + ' Scale/3.0)';
}

export function defaultHeaders(): Record<string, string> {
  const h: Record<string, string> = {};
  h['Accept-Language'] = appLanguage();
  h['Kickstarter-App-Id'] = appBundleId;
  h['Kickstarter-iOS-App'] = buildVersion;
  h['User-Agent'] = userAgent();
  h['Accept'] = 'application/json';
  h['X-KICKSTARTER-CLIENT'] = Secrets.apiClientId;
  h['Kickstarter-iOS-App-UUID'] = deviceIdentifier();
  const token = Session.oauthToken();
  if (token) {
    h['Authorization'] = 'token ' + token;
    h['X-Auth'] = 'token ' + token;
  } else {
    h['Authorization'] = basicAuth();
  }
  return h;
}

class RawResponse {
  responseCode: number = 0;
  result: string = '';
}

let session: rcp.Session | undefined = undefined;

async function send(url: string, method: http.RequestMethod, body?: string,
  extra?: Record<string, string>): Promise<RawResponse> {
  const headers = defaultHeaders();
  if (extra) {
    const ks = Object.keys(extra);
    for (let i = 0; i < ks.length; i++) {
      headers[ks[i]] = extra[ks[i]];
    }
  }
  if (body !== undefined) {
    headers['Content-Type'] = 'application/json; charset=utf-8';
  }
  if (!session) {
    session = rcp.createSession({ requestConfiguration: { transfer: { timeout: { connectMs: 30000, transferMs: 30000 } } } });
  }
  const req = new rcp.Request(url, method as string as rcp.HttpMethod, headers as rcp.RequestHeaders, body);
  const resp = await session.fetch(req);
  const out = new RawResponse();
  out.responseCode = resp.statusCode;
  out.result = resp.toString() ?? '';
  return out;
}

/** Runs one of the source's GraphQL queries or mutations by its operation name. */
export async function graphQL(kind: 'query' | 'mutation', name: string, variables: Object): Promise<J> {
  const q = document(kind, name);
  const payload: Record<string, Object> = { 'query': q, 'variables': variables };
  const body = JSON.stringify(payload);
  let resp: RawResponse;
  try {
    const headers = defaultHeaders();
    headers['Content-Type'] = 'application/json; charset=utf-8';
    const r = await WebBridge.request(graphQLEndpointUrl, 'POST', headers, body);
    if (r.status === 0) {
      throw new ApiError([], 0, 'network');
    }
    resp = new RawResponse();
    resp.responseCode = r.status;
    resp.result = r.body;
  } catch (e) {
    hilog.warn(0x0000, 'Api', 'graph %{public}s failed %{public}s', name, JSON.stringify(e));
    throw new ApiError([], 0, 'network');
  }
  const json = J.parse(resp.result as string);
  if (json.isNull) {
    hilog.warn(0x0000, 'Api', 'graph %{public}s http %{public}d %{public}s', name, resp.responseCode,
      String(resp.result).substring(0, 300));
    throw new ApiError([], resp.responseCode);
  }
  const errs = json.arr('errors');
  if (errs.length > 0 && !json.has('data')) {
    const msgs: string[] = errs.map((x: J) => x.str('message'));
    hilog.warn(0x0000, 'Api', 'graph %{public}s errors %{public}s', name, JSON.stringify(msgs));
    throw new ApiError(msgs, resp.responseCode);
  }
  if (errs.length > 0) {
    hilog.warn(0x0000, 'Api', 'graph %{public}s partial errors %{public}s', name,
      JSON.stringify(errs.map((x: J) => x.str('message'))));
  }
  if (errs.length > 0 && json.obj('data').isNull) {
    throw new ApiError(errs.map((x: J) => x.str('message')), resp.responseCode);
  }
  return json.obj('data');
}

/** v1 REST request (api.com in the source's Secrets: fails until a real endpoint is given). */
export async function v1(path: string, method: http.RequestMethod = http.RequestMethod.GET,
  params?: Record<string, string | number | boolean>): Promise<J> {
  let url = apiBaseUrl + path;
  const q: string[] = ['client_id=' + encodeURIComponent(Secrets.apiClientId)];
  let body: string | undefined = undefined;
  if (method === http.RequestMethod.GET && params) {
    const ks = Object.keys(params);
    for (let i = 0; i < ks.length; i++) {
      q.push(encodeURIComponent(ks[i]) + '=' + encodeURIComponent(String(params[ks[i]])));
    }
  } else if (params) {
    body = JSON.stringify(params);
  } else if (method !== http.RequestMethod.GET) {
    body = '{}';
  }
  q.sort();
  url += (url.indexOf('?') >= 0 ? '&' : '?') + q.join('&');
  let resp: RawResponse;
  try {
    resp = await send(url, method, body);
  } catch (e) {
    hilog.warn(0x0000, 'Api', 'v1 %{public}s failed %{public}s', path, JSON.stringify(e));
    throw new ApiError([], 0, 'network');
  }
  const json = J.parse(resp.result as string);
  if (resp.responseCode < 200 || resp.responseCode >= 300 || json.isNull) {
    throw new ApiError(json.strArr('error_messages'), resp.responseCode, json.str('ksr_code'));
  }
  return json;
}
