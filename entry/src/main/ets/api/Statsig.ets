import { http } from '@kit.NetworkKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { J } from '../common/Json';
import BuildProfile from 'BuildProfile';

/**
 * Secrets.Statsig of the source (placeholder client keys in the open-source app).
 * Set this yourself: put your Statsig client SDK keys here (production / development tier).
 */
export class StatsigKeys {
  static readonly production: string = 'client-production';
  static readonly staging: string = 'client-staging';
  static readonly development: string = 'client-development';
  static readonly sandbox: string = 'client-sandbox';
}

/** StatsigClientUser: ksrUserId / segmentAnonymousId. */
export class StatsigUser {
  userId?: string;
  anonymousId?: string;
}

/**
 * StatsigWrapper: a thin client of Statsig's client API (initialize / gates). The iOS app uses the Statsig SDK,
 * which has no HarmonyOS build; this does the same network calls.
 */
export class StatsigClient {
  private sdkKey: string;
  private tier: string;
  private gates: Record<string, boolean> = {};
  private initialized: boolean = false;

  constructor(sdkKey: string, tier: string) {
    this.sdkKey = sdkKey;
    this.tier = tier;
  }

  isInitialized(): boolean {
    return this.initialized;
  }

  async reload(user: StatsigUser): Promise<void> {
    const req = http.createHttp();
    try {
      const u: Record<string, Object> = {};
      if (user.userId) {
        u['userID'] = user.userId;
      }
      if (user.anonymousId) {
        u['customIDs'] = { 'segmentAnonymousId': user.anonymousId } as Record<string, string>;
      }
      u['statsigEnvironment'] = { 'tier': this.tier } as Record<string, string>;
      const body: Record<string, Object> = { 'user': u, 'hash': 'none' };
      const resp = await req.request('https://api.statsig.com/v1/initialize', {
        method: http.RequestMethod.POST,
        header: { 'Content-Type': 'application/json', 'STATSIG-API-KEY': this.sdkKey },
        extraData: JSON.stringify(body),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000, readTimeout: 15000
      });
      if (resp.responseCode !== 200) {
        hilog.warn(0x0000, 'Statsig', 'Statsig reload error: %{public}d', resp.responseCode);
        return;
      }
      const json = J.parse(resp.result as string);
      const g: Record<string, boolean> = {};
      const fg = json.obj('feature_gates');
      fg.keys().forEach((k: string) => {
        const gate = fg.obj(k);
        g[gate.str('name', k)] = gate.bool('value');
      });
      this.gates = g;
      this.initialized = true;
    } catch (e) {
      hilog.warn(0x0000, 'Statsig', 'Statsig reload error: %{public}s', JSON.stringify(e));
    } finally {
      req.destroy();
    }
  }

  /** checkGate(for:): nil until the client is initialized. */
  checkGate(name: string): boolean | undefined {
    return this.initialized ? this.gates[name] === true : undefined;
  }

  /** client.openDebugView(): Statsig's SDK debugger only opens for an initialized client. */
  showDebugger(): void {
    if (!this.initialized) {
      return;
    }
  }
}

let client: StatsigClient | undefined = undefined;

/** AppDelegate: StatsigWrapper(sdkKey: statsigSDKKey(), user:) - the Debug build uses the development tier. */
export function statsigClient(): StatsigClient {
  if (!client) {
    client = BuildProfile.DEBUG ? new StatsigClient(StatsigKeys.development, 'development') :
      new StatsigClient(StatsigKeys.production, 'production');
  }
  return client;
}
