import { webview } from '@kit.ArkWeb';
import { NavBar } from '../components/NavBar';
import { S } from '../common/Res';

@Builder
export function WebPageBuilder(name: string, param: Object) {
  WebPage({ url: param as string })
}

/** An in-app browser for links (SFSafariViewController in the source). */
@ComponentV2
struct WebPage {
  @Param url: string = '';
  private controller: webview.WebviewController = new webview.WebviewController();

  build() {
    NavDestination() {
      Column() {
        NavBar({ closeTitle: S('general.navigation.buttons.done', undefined, undefined, 'Done') })
        Web({ src: this.url, controller: this.controller })
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .layoutWeight(1)
      }
    }
    .hideTitleBar(true)
  }
}
