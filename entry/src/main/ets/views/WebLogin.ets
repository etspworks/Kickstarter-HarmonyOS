import { webview } from '@kit.ArkWeb';
import { navStack } from '../common/Nav';
import { T } from '../common/Styles';
import { S, abilityContext } from '../common/Res';
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';

/** What the web sign-in reports back (ASWebAuthenticationSession completion). */
export class WebAuthParam {
  url: string;
  callbackScheme: string;
  onRedirect: (url: string) => void;

  constructor(url: string, callbackScheme: string, onRedirect: (url: string) => void) {
    this.url = url;
    this.callbackScheme = callbackScheme;
    this.onRedirect = onRedirect;
  }
}

@Builder
export function WebLoginBuilder(name: string, param: Object) {
  WebLoginPage({ p: param as WebAuthParam })
}

/**
 * Sign in with Apple cannot work on HarmonyOS: hide kickstarter.com's Apple button and the "or" divider above it.
 * The page is rendered by script, so keep watching for it.
 */
const HIDE_APPLE_JS = `(function () {
  function hide() {
    var nodes = document.querySelectorAll('button, a, [role="button"]');
    for (var i = 0; i < nodes.length; i++) {
      var b = nodes[i];
      var t = (b.textContent || '') + ' ' + (b.getAttribute('aria-label') || '');
      if (/apple/i.test(t) && b.style.display !== 'none') {
        b.style.display = 'none';
        var prev = b.closest('div') ? b.closest('div').previousElementSibling : null;
        if (prev && (prev.textContent || '').trim().toLowerCase() === 'or') { prev.style.display = 'none'; }
      }
    }
    var all = document.querySelectorAll('div, span, p');
    for (var j = 0; j < all.length; j++) {
      var e = all[j];
      if (e.children.length <= 3 && (e.textContent || '').trim().toLowerCase() === 'or' &&
          e.parentElement && (e.parentElement.textContent || '').trim().toLowerCase() === 'or') {
        e.parentElement.style.display = 'none';
      }
    }
  }
  hide();
  if (!window.__ksHideApple) {
    window.__ksHideApple = new MutationObserver(hide);
    window.__ksHideApple.observe(document.documentElement, { childList: true, subtree: true });
  }
})();`;

function host(url: string): string {
  const m = url.match(/^https?:\/\/(?:www\.|m\.)?([^/?#]+)/);
  return m ? m[1] : '';
}

/** ASWebAuthenticationSession: an in-app browser sheet that ends at the callback scheme. Close = canceled. */
@ComponentV2
struct WebLoginPage {
  @Param p: WebAuthParam = new WebAuthParam('', '', () => {
  });
  @Local current: string = '';
  @Local loading: boolean = true;
  @Local canGoBack: boolean = false;
  private controller: webview.WebviewController = new webview.WebviewController();

  aboutToAppear(): void {
    this.current = this.p.url;
  }

  build() {
    NavDestination() {
      Column() {
        Stack() {
          Text(host(this.current)).attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_Text_primary')))
            .maxLines(1).padding({ left: 64, right: 64 })
          Row() {
            Button({ type: ButtonType.Circle }) {
              SymbolGlyph($r('sys.symbol.xmark')).fontSize(22).fontColor([$r('app.color.kds_Text_primary')])
            }
            .width(44).height(44).backgroundColor($r('app.color.kds_legacy_ksr_white'))
            .shadow({ radius: 10, color: '#1A000000' })
            .accessibilityText(S('general.navigation.buttons.cancel', undefined, undefined, 'Cancel'))
            .onClick(() => navStack.pop())
            Blank()
            // Safari's page format button: its menu.
            Button({ type: ButtonType.Circle }) {
              SymbolGlyph($r('sys.symbol.line_3_horizontal')).fontSize(22).fontColor([$r('app.color.kds_Text_primary')])
            }
            .width(44).height(44).backgroundColor($r('app.color.kds_legacy_ksr_white'))
            .shadow({ radius: 10, color: '#1A000000' })
            .accessibilityText('Page Menu')
            .bindMenu([
              { value: 'Reload', action: () => this.controller.refresh() },
              { value: 'Share', action: () => this.share() }
            ])
          }.width('100%').padding({ left: 12, right: 12 })
        }
        .height(64)
        .width('100%')
        Stack() {
          Web({ src: '', controller: this.controller })
            .javaScriptAccess(true)
            .domStorageAccess(true)
            .onControllerAttached(() => {
              this.controller.loadUrl(this.p.url);
            })
            .onLoadIntercept((e: OnLoadInterceptEvent) => {
              const url = e.data.getRequestUrl();
              if (url.startsWith(this.p.callbackScheme + ':')) {
                navStack.pop();
                this.p.onRedirect(url);
                return true;
              }
              return false;
            })
            .onPageBegin((e: OnPageBeginEvent) => {
              this.loading = true;
              this.current = e.url;
            })
            .onPageEnd(() => {
              this.loading = false;
              this.canGoBack = this.controller.accessBackward();
              this.controller.runJavaScript(HIDE_APPLE_JS).catch(() => {
              });
            })
          if (this.loading) {
            LoadingProgress().width(36).height(36).color($r('app.color.kds_legacy_ksr_support_400'))
          }
        }
        .layoutWeight(1)
        // Safari's bottom toolbar: Back (disabled on the first page), Share, Reload.
        Row() {
          this.toolButton($r('sys.symbol.chevron_left'), 'Back', this.canGoBack, () => this.controller.backward())
          Blank()
          Row({ space: 4 }) {
            this.toolButton($r('sys.symbol.share'), 'Share', true, () => this.share())
            this.toolButton($r('sys.symbol.arrow_clockwise'), 'Reload', true, () => this.controller.refresh())
          }
        }
        .width('100%').height(56).padding({ left: 12, right: 12 })
      }
    }
    .hideTitleBar(true)
  }

  @Builder
  toolButton(icon: Resource, label: string, enabled: boolean, action: () => void) {
    Button({ type: ButtonType.Circle }) {
      SymbolGlyph(icon).fontSize(22)
        .fontColor([enabled ? $r('app.color.kds_Text_primary') : $r('app.color.kds_legacy_ksr_support_400')])
    }
    .width(44).height(44).backgroundColor($r('app.color.kds_legacy_ksr_white'))
    .shadow({ radius: 10, color: '#1A000000' })
    .enabled(enabled)
    .accessibilityText(label)
    .onClick(action)
  }

  share(): void {
    const data = new systemShare.SharedData({ utd: utd.UniformDataType.HYPERLINK, content: this.current });
    new systemShare.ShareController(data).show(abilityContext(), {
      previewMode: systemShare.SharePreviewMode.DEFAULT,
      selectionMode: systemShare.SelectionMode.SINGLE
    }).catch(() => {
    });
  }
}
