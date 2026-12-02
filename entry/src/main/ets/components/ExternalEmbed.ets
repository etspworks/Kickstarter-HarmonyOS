import { webview } from '@kit.ArkWeb';
import { userAgent } from '../api/Api';
import { webBaseUrl } from '../api/Config';
import { openExternal } from '../common/OpenUrl';

/** ExternalSourceViewElementCell: an oEmbed iframe source in an inline web view. */
@ComponentV2
export struct ExternalEmbed {
  @Param src: string = '';
  @Param contentHeight: number = 0;
  /** OEmbedBlock: fills its aspect-ratio box. */
  @Param fill: boolean = false;
  private controller: webview.WebviewController = new webview.WebviewController();

  build() {
    Web({ src: '', controller: this.controller })
      .onControllerAttached(() => {
        // configuration.applicationNameForUserAgent / customUserAgent = Service.userAgent
        this.controller.setCustomUserAgent(userAgent() + ' Mobile');
        const headers: webview.WebHeader[] = [{ headerKey: 'Referer', headerValue: webBaseUrl } as webview.WebHeader];
        const url = this.fill ? (this.src.indexOf('playsinline=') >= 0 ? this.src :
          this.src + (this.src.indexOf('?') >= 0 ? '&' : '?') + 'playsinline=1') : this.src + '?playsinline=1';
        this.controller.loadUrl(url, headers);
      })
      .javaScriptAccess(true)
      .domStorageAccess(true)
      .mediaPlayGestureAccess(true)
      .multiWindowAccess(true)
      // WKUIDelegate createWebViewWith: links that open a new window open outside the app.
      .onWindowNew((event: OnWindowNewEvent) => {
        if (event.targetUrl.length > 0) {
          openExternal(event.targetUrl);
        }
        event.handler.setWebController(null);
      })
      .width('100%')
      .height(this.fill ? '100%' : this.contentHeight)
  }
}
