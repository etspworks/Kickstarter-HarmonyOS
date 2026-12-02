import { webview } from '@kit.ArkWeb';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { webBaseUrl } from './Config';

/**
 * kickstarter.com sits behind Cloudflare, which answers the phone's plain HTTP clients (http, rcp) with a
 * "Just a moment..." challenge. The web engine passes it, so GraphQL requests are sent with fetch() from a
 * hidden web view on www.kickstarter.com (same origin, the source's headers).
 */
class Pending {
  resolve: (r: BridgeResponse) => void;

  constructor(resolve: (r: BridgeResponse) => void) {
    this.resolve = resolve;
  }
}

export class BridgeResponse {
  status: number = 0;
  body: string = '';
}

class BridgeProxy {
  done(id: number, status: number, body: string): void {
    const p = WebBridge.pending.get(id);
    if (p) {
      WebBridge.pending.delete(id);
      const r = new BridgeResponse();
      r.status = status;
      r.body = body;
      p.resolve(r);
    }
  }
}

export class WebBridge {
  static controller: webview.WebviewController = new webview.WebviewController();
  static pending: Map<number, Pending> = new Map();
  static proxy: BridgeProxy = new BridgeProxy();
  static ready: boolean = false;
  static waiters: (() => void)[] = [];
  static nextId: number = 1;
  static readonly startUrl: string = webBaseUrl + '/robots.txt';

  static pageEnded(url: string): void {
    if (url.startsWith(webBaseUrl)) {
      WebBridge.ready = true;
      const w = WebBridge.waiters;
      WebBridge.waiters = [];
      w.forEach((f: () => void) => f());
    }
  }

  static waitReady(): Promise<void> {
    if (WebBridge.ready) {
      return Promise.resolve();
    }
    return new Promise<void>((resolve: () => void) => {
      WebBridge.waiters.push(resolve);
      setTimeout(resolve, 20000);
    });
  }

  static async request(url: string, method: string, headers: Record<string, string>, body?: string):
    Promise<BridgeResponse> {
    await WebBridge.waitReady();
    const id = WebBridge.nextId++;
    const h: Record<string, string> = {};
    Object.keys(headers).forEach((k: string) => {
      if (k !== 'User-Agent' && k !== 'Accept-Language') {
        h[k] = headers[k];
      }
    });
    const init: Record<string, Object> = { 'method': method, 'headers': h, 'credentials': 'include' };
    if (body !== undefined) {
      init['body'] = body;
    }
    const js = '(function(){fetch(' + JSON.stringify(url) + ',' + JSON.stringify(init) + ')' +
      '.then(function(r){return r.text().then(function(t){ksBridge.done(' + id + ',r.status,t);});})' +
      '.catch(function(e){ksBridge.done(' + id + ',0,String(e));});})();';
    return new Promise<BridgeResponse>((resolve: (r: BridgeResponse) => void) => {
      WebBridge.pending.set(id, new Pending(resolve));
      try {
        WebBridge.controller.runJavaScript(js);
      } catch (e) {
        hilog.warn(0x0000, 'WebBridge', 'runJavaScript failed %{public}s', JSON.stringify(e));
        WebBridge.pending.delete(id);
        const r = new BridgeResponse();
        resolve(r);
      }
      setTimeout(() => {
        const p = WebBridge.pending.get(id);
        if (p) {
          WebBridge.pending.delete(id);
          p.resolve(new BridgeResponse());
        }
      }, 40000);
    });
  }
}

/** The hidden web view; placed once in the root page. */
@ComponentV2
export struct WebBridgeView {
  build() {
    Web({ src: WebBridge.startUrl, controller: WebBridge.controller })
      .javaScriptAccess(true)
      .domStorageAccess(true)
      .javaScriptProxy({
        object: WebBridge.proxy,
        name: 'ksBridge',
        methodList: ['done'],
        controller: WebBridge.controller
      })
      .onPageEnd((e: OnPageEndEvent) => {
        WebBridge.pageEnded(e.url);
      })
      .width(1)
      .height(1)
      .opacity(0)
      .hitTestBehavior(HitTestMode.None)
      .accessibilityLevel('no-hide-descendants')
  }
}
