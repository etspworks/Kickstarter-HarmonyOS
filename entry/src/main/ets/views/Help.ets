import { webBaseUrl } from '../api/Config';
import { userAgent, defaultHeaders } from '../api/Api';
import { S, abilityContext } from '../common/Res';
import { T } from '../common/Styles';
import { push, Routes, navStack } from '../common/Nav';
import { app } from '../common/AppState';
import { NavBar } from '../components/NavBar';
import { webview } from '@kit.ArkWeb';

export type HelpType = 'helpCenter' | 'community' | 'contact' | 'howItWorks' | 'terms' | 'privacy' | 'cookie' |
  'trust' | 'accessibility' | 'environment' | 'aiDisclosure' | 'prohibitedItems';

export function helpTitle(t: HelpType): string {
  switch (t) {
    case 'helpCenter':
      return S('Help_center');
    case 'contact':
      return S('profile.settings.about.contact');
    case 'howItWorks':
      return S('profile.settings.about.how_it_works');
    case 'terms':
      return S('profile.settings.about.terms');
    case 'privacy':
      return S('profile.settings.about.privacy');
    case 'cookie':
      return S('profile.settings.about.cookie');
    case 'accessibility':
      return S('Accessibility_statement');
    default:
      return '';
  }
}

export function helpUrl(t: HelpType): string {
  if (t === 'aiDisclosure') {
    // The source builds <web base>/hc/en-us/articles/..., which kickstarter.com answers with 404; the help centre
    // article lives on help.kickstarter.com.
    return 'https://help.kickstarter.com/hc/en-us/articles/16848396410267';
  }
  const paths: Record<string, string> = {
    'community': 'help/community', 'cookie': 'cookies', 'helpCenter': 'help', 'howItWorks': 'about',
    'privacy': 'privacy', 'terms': 'terms-of-use', 'trust': 'trust', 'accessibility': 'accessibility',
    'environment': 'environment', 'aiDisclosure': 'hc/en-us/articles/16848396410267',
    'prohibitedItems': 'rules/prohibited'
  };
  return webBaseUrl + '/' + (paths[t] ?? '');
}

/** HelpViewModel: tapping a help type. `stack` is the navigation stack the help page is pushed on. */
export function helpTypeTapped(ui: UIContext, t: HelpType, stack: NavPathStack = navStack): void {
  if (t === 'contact') {
    showSupportAlert(ui);
  } else {
    stack.pushPathByName(Routes.helpWeb, t, true);
  }
}

/**
 * Contact: the source opens the mail composer, or this Support alert when the device has no mail account.
 * HarmonyOS cannot tell whether a mail account is set up (mailto opens the Email app's account setup instead),
 * so the alert with the support address is shown directly.
 */
export function showSupportAlert(ui: UIContext): void {
  ui.showAlertDialog({
    title: S('support_email.noemail.title'),
    message: S('support_email.noemail.message'),
    autoCancel: false,
    buttons: [{ value: S('general.alert.buttons.ok'), action: () => {
    } }]
  });
}

/** MFMailComposeViewController.support(); without a mail account the source shows the no-email alert. */
export function openSupportMail(ui: UIContext): void {
  const subject = S('support_email.subject');
  const user = app.loggedIn ? (app.userId ?? 'Logged out') : 'Logged out';
  const bodyText = S('support_email.body') + '\n' + user + ' | 5.38.0 | HarmonyOS | phone\n';
  const uri = 'mailto:' + S('support_email.to') + '?subject=' + encodeURIComponent(subject) + '&body=' +
    encodeURIComponent(bodyText);
  abilityContext().startAbility({ uri: uri, action: 'ohos.want.action.sendToData' }).catch(() => {
    ui.showAlertDialog({
      title: S('support_email.noemail.title'),
      message: S('support_email.noemail.message'),
      autoCancel: false,
      buttons: [{ value: S('general.alert.buttons.ok'), action: () => {
      } }]
    });
  });
}

/** The help menu of the login screens (iOS 26 shows it as a popover menu at the Help button, without Cancel). */
export function helpMenu(ui: UIContext, stack: NavPathStack = navStack): MenuElement[] {
  const types: HelpType[] = ['howItWorks', 'contact', 'terms', 'privacy', 'cookie'];
  return types.map((t: HelpType): MenuElement => ({ value: helpTitle(t), action: () => helpTypeTapped(ui, t, stack) }));
}

/** HelpWebViewController parameters: presented modally (Close) or pushed (back). */
export class HelpWebParam {
  helpType: HelpType;
  presented: boolean;

  constructor(helpType: HelpType, presented: boolean = false) {
    this.helpType = helpType;
    this.presented = presented;
  }
}

@Builder
export function HelpWebBuilder(name: string, param: Object) {
  if (param instanceof HelpWebParam) {
    HelpWebPage({ helpType: (param as HelpWebParam).helpType, presented: (param as HelpWebParam).presented })
  } else {
    HelpWebPage({ helpType: param as HelpType })
  }
}

/** HelpWebViewController: the help page in a web view with the Kickstarter logo as title. */
@ComponentV2
struct HelpWebPage {
  @Param helpType: HelpType = 'helpCenter';
  @Param presented: boolean = false;
  private controller: webview.WebviewController = new webview.WebviewController();
  private stack: NavPathStack = navStack;

  build() {
    NavDestination() {
      Column() {
        NavBar({ logoTitle: true, showBack: !this.presented,
          closeTitle: this.presented ? S('general.navigation.buttons.close') : '',
          onBack: () => {
            this.stack.pop();
          } })
        Web({ src: '', controller: this.controller })
          .onControllerAttached(() => {
            // WebViewController: Service.userAgent and the API's request headers.
            this.controller.setCustomUserAgent(userAgent() + ' Mobile');
            const h = defaultHeaders();
            const headers: webview.WebHeader[] = Object.keys(h).filter((k: string) => k !== 'User-Agent')
              .map((k: string): webview.WebHeader => ({ headerKey: k, headerValue: h[k] } as webview.WebHeader));
            this.controller.loadUrl(helpUrl(this.helpType), headers);
          })
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .layoutWeight(1)
      }
    }
    .hideTitleBar(true)
    .onReady((ctx: NavDestinationContext) => {
      this.stack = ctx.pathStack;
    })
  }
}
