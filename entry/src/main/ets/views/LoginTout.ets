import { S, abilityContext } from '../common/Res';
import { T, grid, title2, subhead, caption2 } from '../common/Styles';
import { push, Routes, navStack } from '../common/Nav';
import { helpMenu, HelpWebBuilder } from './Help';
import { NavBar } from '../components/NavBar';
import { http } from '@kit.NetworkKit';
import { v1, ApiError } from '../api/Api';
import {
  createCodeVerifier, createCodeChallenge, oauthAuthorizationUrl, handleOAuthRedirect, OAUTH_REDIRECT_SCHEME,
  facebookLoginUrl
} from '../api/Auth';
import { WebAuthParam } from './WebLogin';
import { showPushDialogIfNeeded } from '../common/PushDialog';

function alert(ui: UIContext, title: string, message: string, ok: string): void {
  ui.showAlertDialog({
    title: title, message: message, autoCancel: false,
    buttons: [{ value: ok, action: () => {
    } }]
  });
}

/**
 * The system alert ASWebAuthenticationSession shows before a web sign-in ("“App” Wants to Use “site” to Sign In").
 * HarmonyOS has no such system alert, so the app shows it. shortcut: English only (iOS localizes it), translate
 * when the port adds these strings to its string tables.
 */
function confirmWebSignIn(ui: UIContext, site: string, onContinue: () => void): void {
  ui.showAlertDialog({
    title: '\u201CKickstarter\u201D Wants to Use \u201C' + site +
      '\u201D to Sign In',
    message: 'This allows the app and website to share information about you.',
    autoCancel: false,
    buttons: [
      { value: 'Cancel', action: () => {
      } },
      { value: 'Continue', action: onContinue }
    ]
  });
}

/** LoginToutViewController.pushOAuthFlow(): web sign-in; failure shows "Login error". */
export function startOAuthFlow(ui: UIContext): void {
  confirmWebSignIn(ui, 'kickstarter.com', () => pushOAuthFlow(ui));
}

function pushOAuthFlow(ui: UIContext): void {
  const verifier = createCodeVerifier();
  const url = oauthAuthorizationUrl(createCodeChallenge(verifier));
  push(Routes.webLogin, new WebAuthParam(url, OAUTH_REDIRECT_SCHEME, (redirect: string) => {
    handleOAuthRedirect(redirect, verifier).then((r: string) => {
      if (r === 'loggedIn') {
        showPushDialogIfNeeded(ui, 'login');
      } else if (r !== 'canceled') {
        alert(ui, S('login.errors.title'), r, S('login.errors.button.ok'));
      }
    });
  }));
}

/** Continue with Facebook (the source's Facebook SDK login, here its web dialog). */
export function startFacebookLogin(ui: UIContext): void {
  confirmWebSignIn(ui, 'facebook.com', () => openFacebookLogin(ui));
}

function openFacebookLogin(ui: UIContext): void {
  // Facebook refuses embedded web views: like the SDK's Safari login, use the system browser. The answer comes
  // back through the fb<app id>:// link (EntryAbility.onNewWant -> facebookRedirect).
  abilityContext().openLink(facebookLoginUrl(), { appLinkingOnly: false }).catch(() => {
    alert(ui, S('login_tout.errors.facebook.settings_disabled.title'),
      S('login_tout.errors.facebook.settings_disabled.message'), S('general.alert.buttons.ok'));
  });
}

/** The Facebook login came back (fb<app id>://authorize#access_token=... or #error...). */
export function facebookRedirect(ui: UIContext, redirect: string): void {
  const err = redirect.match(/[?&#]error_description=([^&#]+)/);
  if (err) {
    alert(ui, S('login_tout.errors.facebook.settings_disabled.title'),
      decodeURIComponent(err[1].replace(/\+/g, ' ')), S('general.alert.buttons.ok'));
    return;
  }
  const tok = redirect.match(/[#&?]access_token=([^&#]+)/);
  if (!tok) {
    return;
  }
  v1('/v1/facebook/access_token', http.RequestMethod.PUT,
    { 'access_token': decodeURIComponent(tok[1]), 'intent': 'login' }).catch((e: ApiError) => {
    alert(ui, S('login_tout.errors.facebook.generic_error.title'),
      e.errorMessages && e.errorMessages.length > 0 ? e.errorMessages[0] :
      S('login_tout.errors.facebook.generic_error.message'), S('general.alert.buttons.ok'));
  });
}

/**
 * Sign in with Apple -> HUAWEI ID. Kickstarter's backend only accepts Apple authorization codes, so a HUAWEI ID
 * sign-in cannot log anyone in: the button says so instead of starting Account Kit (api/Auth.ets huaweiIdAuthorize).
 * shortcut: English only, translate when these strings join the string tables.
 */
export function startHuaweiIdLogin(ui: UIContext): void {
  alert(ui, 'HUAWEI ID is not supported',
    'Kickstarter does not support signing in with HUAWEI ID yet. Use Sign up or Log in instead.',
    S('general.alert.buttons.ok'));
}

/** LoginIntent of the source. */
export type LoginIntent = 'generic' | 'discoveryOnboarding' | 'loginTab' | 'starProject' | 'backProject' |
  'messageCreator' | 'activity' | 'onboarding' | 'erroredPledge' | 'videoFeed';

function statusString(intent: LoginIntent): string {
  switch (intent) {
    case 'starProject':
    case 'videoFeed':
      return S('Log_in_or_sign_up_to_save_this_project_and_we_ll_remind_you');
    case 'backProject':
      return S('Please_log_in_or_sign_up_to_back_this_project');
    case 'messageCreator':
      return S('Please_log_in_or_sign_up_to_message_this_creator');
    default:
      return S('Pledge_to_projects_and_view_all_your_saved_and_backed_projects_in_one_place');
  }
}

/** LoginToutViewController content. */
@ComponentV2
export struct LoginToutContent {
  @Param intent: LoginIntent = 'loginTab';

  headlineHidden(): boolean {
    return this.intent !== 'generic' && this.intent !== 'discoveryOnboarding';
  }

  build() {
    Scroll() {
      Column({ space: grid(5) }) {
        Column({ space: 8 }) {
          Image($r('app.media.img_kickstarter_logo')).height(18).width('100%').objectFit(ImageFit.Contain)
            .fillColor($r('app.color.kds_Brand_logo'))
            .accessibilityText(S('general.accessibility.kickstarter'))
            .margin({ bottom: grid(4) })
          if (!this.headlineHidden()) {
            Text(S('Bring_creative_projects_to_life'))
              .attributeModifier(T(title2, FontWeight.Regular, $r('app.color.kds_Text_primary')))
              .textAlign(TextAlign.Center).width('100%')
          }
          Text(statusString(this.intent))
            .attributeModifier(T(this.headlineHidden() ? title2 : subhead, FontWeight.Regular,
              $r('app.color.kds_Text_primary')))
            .textAlign(TextAlign.Center).width('100%')
        }
        .padding({ top: grid(10), bottom: grid(5) })

        Column({ space: grid(2) }) {
          Button({ type: ButtonType.Normal }) {
            Row({ space: 6 }) {
              SymbolGlyph($r('sys.symbol.person_crop_circle_fill_1')).fontSize(18)
                .fontColor([$r('app.color.kds_Text_Inverse_primary')])
              Text('Continue with HUAWEI ID')
                .attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
            }
          }
          // AdaptiveAppleIDButton: black in light mode, white in dark mode.
          .width('100%').height(48).borderRadius(4).backgroundColor($r('app.color.kds_Text_primary'))
          .id('appleLogin')
          .onClick(() => startHuaweiIdLogin(this.getUIContext()))

          Button({ type: ButtonType.Normal }) {
            Row({ space: 10 }) {
              Image($r('app.media.img_fb_logo_white')).width(18).height(18).objectFit(ImageFit.Contain)
                .fillColor($r('app.color.kds_Text_Inverse_primary'))
              Text(S('Continue_with_Facebook'))
                .attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
            }
          }
          .width('100%').height(48).borderRadius(4)
          .backgroundColor($r('app.color.kds_legacy_Facebook_primary'))
          .id('facebookLogin')
          .onClick(() => startFacebookLogin(this.getUIContext()))

          Text(S('Get_notified_when_your_friends_back_and_launch_projects'))
            .attributeModifier(T(caption2, FontWeight.Regular, $r('app.color.kds_Text_primary')))
            .textAlign(TextAlign.Center).width('100%')
        }

        Divider().strokeWidth(1).color($r('app.color.kds_legacy_ksr_support_300'))

        Button({ type: ButtonType.Normal }) {
          Text(S('login_tout.generic_intent.traditional_signup_or_login_button'))
            .attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
        }
        .width('100%').height(48).borderRadius(4)
        .backgroundColor($r('app.color.kds_Background_Action_primary'))
        .onClick(() => startOAuthFlow(this.getUIContext()))
      }
      .padding({ left: grid(4), right: grid(4), top: grid(2), bottom: grid(5) })
      .width('100%')
    }
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
    .align(Alignment.Top)
    .width('100%')
    .height('100%')
  }
}

/** The Profile tab when logged out. Help pages open inside the tab (its own stack), so the tab bar stays. */
@ComponentV2
export struct LoginToutTab {
  private stack: NavPathStack = new NavPathStack();

  @Builder
  routes(name: string, param: Object) {
    if (name === Routes.helpWeb) {
      HelpWebBuilder(name, param)
    }
  }

  build() {
    Navigation(this.stack) {
      Stack({ alignContent: Alignment.Top }) {
        Image($r('app.media.img_signup_background')).width('100%').height('100%').objectFit(ImageFit.Cover)
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        Column() {
          Row() {
            Blank()
            Button({ type: ButtonType.Capsule }) {
              Text(S('general.navigation.buttons.help')).attributeModifier(T(17, FontWeight.Regular,
                $r('app.color.kds_legacy_ksr_create_700')))
            }
            .backgroundColor($r('app.color.kds_legacy_ksr_white'))
            .padding({ left: 14, right: 14 }).height(40)
            .shadow({ radius: 8, color: '#1A000000' })
            .bindMenu(helpMenu(this.getUIContext(), this.stack))
          }
          .width('100%').height(56).padding({ left: 16, right: 16 })

          LoginToutContent({ intent: 'loginTab' }).layoutWeight(1)
        }
      }
      .width('100%').height('100%')
    }
    .hideTitleBar(true)
    .hideToolBar(true)
    .mode(NavigationMode.Stack)
    .navDestination(this.routes)
  }
}

@Builder
export function LoginToutBuilder(name: string, param: Object) {
  LoginToutPage({ intent: (param as LoginIntent) ?? 'generic' })
}

/** LoginToutViewController presented modally (Close and Help in its navigation bar). */
@ComponentV2
struct LoginToutPage {
  @Param intent: LoginIntent = 'generic';

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.Top }) {
        Image($r('app.media.img_signup_background')).width('100%').height('100%').objectFit(ImageFit.Cover)
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        Column() {
          NavBar({
            closeTitle: S('general.navigation.buttons.close'),
            rightTitle: S('general.navigation.buttons.help'),
            showDivider: false,
            barColor: Color.Transparent,
            rightMenu: helpMenu(this.getUIContext())
          })
          LoginToutContent({ intent: this.intent }).layoutWeight(1)
        }
      }
      .width('100%').height('100%')
    }
    .hideTitleBar(true)
    .mode(NavDestinationMode.STANDARD)
  }
}
