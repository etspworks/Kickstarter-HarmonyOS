import { i18n } from '@kit.LocalizationKit';
import { NavBar } from '../components/NavBar';
import { StatsigDebugPage, DesignSystemPage, ColorsPage, PaginationPage, RichTextExamplePage, RichTextProjectPage,
  RichProject } from './BetaPages';
import { navStack, push } from '../common/Nav';
import { S, abilityContext } from '../common/Res';
import { T } from '../common/Styles';
import { Prefs } from '../common/Prefs';
import { Secrets } from '../api/Config';
import { deviceIdentifier } from '../api/Api';
import { postTestNotification, postDelayedTestNotification } from '../common/Push';
import {
  RemoteConfigFeature, StatsigFeature, remoteFeatureEnabled, setRemoteFeatureEnabled, statsigFeatureEnabled,
  setStatsigFeatureEnabled
} from '../common/Flags';

export class BetaRoutes {
  static readonly configFlags = 'BetaConfigFlags';
  static readonly remoteFlags = 'BetaRemoteFlags';
  static readonly push = 'BetaPush';
  static readonly statsig = 'BetaStatsig';
  static readonly designSystem = 'BetaDesignSystem';
  static readonly colors = 'BetaColors';
  static readonly paginated = 'BetaPaginated';
  static readonly richText = 'BetaRichText';
}

const ENV_KEY = 'com.kickstarter.AppEnvironment.environment';
const LANG_KEY = 'com.kickstarter.AppEnvironment.language';

class Lang {
  code: string;
  name: string;

  constructor(code: string, name: string) {
    this.code = code;
    this.name = name;
  }
}

const LANGUAGES: Lang[] = [new Lang('de', 'German'), new Lang('en', 'English'), new Lang('es', 'Spanish'),
  new Lang('fr', 'French'), new Lang('ja', 'Japanese')];
const ENVIRONMENTS: string[] = ['Custom', 'Production', 'Staging', 'Development', 'Local'];

function currentLanguageName(): string {
  const saved = Prefs.str(LANG_KEY);
  let code = saved ?? i18n.System.getAppPreferredLanguage().split('-')[0];
  const l = LANGUAGES.find((x: Lang) => x.code === code);
  return l ? l.name : 'English';
}

@Builder
export function BetaToolsBuilder(name: string, param: Object) {
  if (name === BetaRoutes.remoteFlags) {
    RemoteFlagsPage()
  } else if (name === BetaRoutes.configFlags) {
    ConfigFlagsPage()
  } else if (name === BetaRoutes.push) {
    DebugPushPage()
  } else if (name === BetaRoutes.statsig) {
    StatsigDebugPage()
  } else if (name === BetaRoutes.designSystem) {
    DesignSystemPage()
  } else if (name === BetaRoutes.colors) {
    ColorsPage()
  } else if (name === BetaRoutes.paginated) {
    PaginationPage()
  } else if (name === BetaRoutes.richText) {
    RichTextExamplePage()
  } else if (name === 'BetaRichTextProject') {
    RichTextProjectPage({ project: param as RichProject })
  } else {
    BetaToolsPage()
  }
}

/** BetaToolsViewController (Debug only). */
@ComponentV2
struct BetaToolsPage {
  @Local environment: string = Prefs.str(ENV_KEY) ?? 'Production';
  @Local language: string = currentLanguageName();
  private rows: string[] = ['Config Feature Flags', 'Remote Config and Statsig Feature Flags',
    'Debug Push Notifications', 'Statsig Debugger', 'Design System', 'Semantic Colors', 'Paginated Scroll View',
    'Rich Text Example', 'Change Environment', 'Change Language'];

  rowTapped(i: number): void {
    switch (i) {
      case 0:
        push(BetaRoutes.configFlags);
        break;
      case 1:
        push(BetaRoutes.remoteFlags);
        break;
      case 2:
        push(BetaRoutes.push);
        break;
      case 3:
        push(BetaRoutes.statsig);
        break;
      case 4:
        push(BetaRoutes.designSystem);
        break;
      case 5:
        push(BetaRoutes.colors);
        break;
      case 6:
        push(BetaRoutes.paginated);
        break;
      case 7:
        push(BetaRoutes.richText);
        break;
      case 8:
        this.showEnvironmentSheet();
        break;
      default:
        this.showLanguageSheet();
    }
  }

  showEnvironmentSheet(): void {
    const sheets: SheetInfo[] = ENVIRONMENTS.map((e: string): SheetInfo => ({
      title: e,
      action: () => {
        if (e === 'Custom') {
          this.showCustomEnvironment();
        } else {
          Prefs.set(ENV_KEY, e);
          this.environment = e;
        }
      }
    } as SheetInfo));
    this.getUIContext().showActionSheet({
      title: 'Change Environment',
      message: '',
      sheets: sheets,
      autoCancel: true,
      confirm: { value: 'Cancel', action: () => {
      } }
    });
  }

  showCustomEnvironment(): void {
    let text = '';
    this.getUIContext().showAlertDialog({
      title: 'Custom HQ',
      message: 'Enter the name of the HQ environment, e.g. for "native.dev" enter "native"',
      autoCancel: true,
      buttons: [
        { value: 'Update', action: () => {
          if (text.length > 0) {
            Prefs.set(ENV_KEY, text);
            this.environment = text;
          }
        } },
        { value: 'Cancel', action: () => {
        } }
      ]
    });
  }

  showLanguageSheet(): void {
    const sheets: SheetInfo[] = LANGUAGES.map((l: Lang): SheetInfo => ({
      title: l.name,
      action: () => {
        Prefs.set(LANG_KEY, l.code);
        try {
          i18n.System.setAppPreferredLanguage(l.code);
        } catch (e) {
        }
        this.language = l.name;
        navStack.pop();
      }
    } as SheetInfo));
    this.getUIContext().showActionSheet({
      title: 'Change Language',
      message: '',
      sheets: sheets,
      autoCancel: true,
      confirm: { value: 'Cancel', action: () => {
      } }
    });
  }

  feedback(): void {
    const body = 'Logged out user | 0 | 9999 | 5.38.0 | HarmonyOS | phone\n\n' +
      'Describe the bug here. Attach images if it helps!\n---------------------------\n\n\n\n\n\n';
    const uri = 'mailto:' + Secrets.fieldReportEmail + '?subject=' + encodeURIComponent('Field report: ') +
      '&body=' + encodeURIComponent(body);
    abilityContext().startAbility({ uri: uri, action: 'ohos.want.action.sendToData' }).catch(() => {
      this.getUIContext().showAlertDialog({
        title: 'Cannot send mail',
        message: 'Mail is disabled. Please set up mail and try again.',
        confirm: { value: 'Ok', action: () => {
        } }
      });
    });
  }

  detail(i: number): string {
    if (i === 8) {
      return this.environment;
    }
    if (i === 9) {
      return this.language;
    }
    return '';
  }

  build() {
    NavDestination() {
      NavBar({ title: 'Beta tools', rightTitle: S('Done'), onRight: () => {
        navStack.pop();
      } })
      Scroll() {
        Column() {
          ForEach(this.rows, (r: string, i: number) => {
            Row() {
              Text(r).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
                .layoutWeight(1)
              if (i < 8) {
                SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(20)
                  .fontColor([$r('app.color.kds_legacy_ksr_create_700')])
              } else {
                Text(this.detail(i)).attributeModifier(T(15, FontWeight.Medium,
                  $r('app.color.kds_legacy_ksr_support_400')))
              }
            }
            .width('100%')
            .height(56)
            .border({ width: { bottom: 0.5 }, color: $r('app.color.kds_legacy_ksr_support_300') })
            .onClick(() => this.rowTapped(i))
          }, (r: string) => r)
          Button('Submit feedback for beta', { type: ButtonType.Normal })
            .width('100%').height(48).borderRadius(8)
            .fontFamily('Inter').fontSize(16).fontWeight(FontWeight.Medium)
            .backgroundColor($r('app.color.kds_legacy_ksr_create_700'))
            .fontColor(Color.White)
            .margin({ top: 12 })
            .onClick(() => this.feedback())
          Column({ space: 2 }) {
            Text(S('App_version') + ': ').attributeModifier(T(15, FontWeight.Regular,
              $r('app.color.kds_legacy_ksr_support_700')))
            Text('5.38.0 #9999').attributeModifier(T(15, FontWeight.Medium,
              $r('app.color.kds_legacy_ksr_support_400'))).copyOption(CopyOptions.LocalDevice)
          }.alignItems(HorizontalAlign.Start).width('100%').margin({ top: 12 })
          Column({ space: 2 }) {
            Text('Device identifier: ').attributeModifier(T(15, FontWeight.Regular,
              $r('app.color.kds_legacy_ksr_support_700')))
            Text(deviceIdentifier().toUpperCase()).attributeModifier(T(15, FontWeight.Medium,
              $r('app.color.kds_legacy_ksr_support_400'))).copyOption(CopyOptions.LocalDevice)
          }.alignItems(HorizontalAlign.Start).width('100%').margin({ top: 12, bottom: 24 })
        }
        .padding({ left: 16, right: 16 })
      }
      .layoutWeight(1)
      .align(Alignment.Top)
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }
}

class Flag {
  key: string;
  statsig: boolean;
  on: boolean;

  constructor(key: string, statsig: boolean, on: boolean) {
    this.key = key;
    this.statsig = statsig;
    this.on = on;
  }
}

@Builder
function sectionHeader(title: string) {
  Text(title).attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_400')))
    .width('100%').padding({ left: 16, top: 20, bottom: 8 })
}

@Builder
function flagRow(title: string, on: boolean, onChange: (v: boolean) => void) {
  Row() {
    Text(title).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
      .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
    Toggle({ type: ToggleType.Switch, isOn: on })
      .selectedColor($r('app.color.kds_legacy_ksr_create_700'))
      .accessibilityText(title)
      .onChange((v: boolean) => onChange(v))
  }
  .width('100%')
  .height(56)
  .padding({ left: 16, right: 16 })
  .border({ width: { bottom: 0.5 }, color: $r('app.color.kds_legacy_ksr_support_300') })
}

/** RemoteConfigFeatureFlagToolsViewController. Values are kept in the UserDefaults overrides. */
@ComponentV2
struct RemoteFlagsPage {
  @Local remote: Flag[] = RemoteConfigFeature.all.map((k: string) => new Flag(k, false, remoteFeatureEnabled(k)));
  @Local gates: Flag[] = StatsigFeature.all.map((k: string) => new Flag(k, true, statsigFeatureEnabled(k)));

  build() {
    NavDestination() {
      NavBar({ title: 'Remote Config & Statsig Feature flags', showBack: true, showDivider: false })
      Scroll() {
        Column() {
          sectionHeader('Remote Config Feature Flags')
          ForEach(this.remote, (f: Flag) => {
            flagRow(RemoteConfigFeature.description(f.key), f.on, (v: boolean) => {
              setRemoteFeatureEnabled(f.key, v);
            })
          }, (f: Flag) => f.key)
          sectionHeader('Statsig Feature Gates')
          ForEach(this.gates, (f: Flag) => {
            flagRow(StatsigFeature.description(f.key), f.on, (v: boolean) => {
              setStatsigFeatureEnabled(f.key, v);
            })
          }, (f: Flag) => f.key)
        }
      }
      .layoutWeight(1)
      .align(Alignment.Top)
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }
}

/** FeatureFlagToolsViewController: the features of the v1 config (none without the v1 API). */
@ComponentV2
struct ConfigFlagsPage {
  build() {
    NavDestination() {
      NavBar({ title: 'Config Feature flags', showBack: true, showDivider: false })
      Column().layoutWeight(1)
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }
}

class TestPush {
  title: string;
  body: string;
  payload: string;

  constructor(title: string, body: string, payload: string) {
    this.title = title;
    this.body = body;
    this.payload = payload;
  }
}

function act(category: string, projectId: number, extra: string = ''): string {
  return '"activity":{"category":"' + category + '","id":1,"project_id":' + projectId + extra + '}';
}

const CREATOR = ',"for_creator":true';

/** DebugPushNotificationsViewController's test payloads. */
const BACKER_PUSHES: TestPush[] = [
  new TestPush('Friend backing', 'Blob McBlobby backed Double Fine Adventure.', '{' + act('backing', 1929840910) + '}'),
  new TestPush('Update posted', 'Update #6 posted by Double Fine Adventure.',
    '{' + act('update', 1929840910, ',"update_id":190349') + '}'),
  new TestPush('Project success', 'Double Fine Adventure has been successfully funded!',
    '{' + act('success', 1929840910) + '}'),
  new TestPush('Project unsuccessful', 'Double Fine Adventure was not successfully funded.',
    '{' + act('failure', 1929840910) + '}'),
  new TestPush('Project canceled', 'Double Fine Adventure has been canceled.',
    '{' + act('cancellation', 1929840910) + '}'),
  new TestPush('New follower', 'Blob McBlobby is following you on Kickstarter!',
    '{"activity":{"category":"follow","id":1}}'),
  new TestPush('New message', 'Chinati Foundation sent you a message about Robert Irwin Project.',
    '{"message":{"message_thread_id":17848074,"project_id":820501933}}'),
  new TestPush('Survey', 'Response needed! Get your reward for backing Help Me Transform This Pile of Wood.',
    '{"survey":{"id":15182605,"project_id":820501933}}'),
  new TestPush('48hr reminder', 'Reminder! This Pile of Wood is ending soon.',
    '{"project":{"photo":"https://i.kickstarter.com/assets/012/224/660/847bc4da31e6863e9351bee4e55b8005_original.jpg",' +
      '"id":820501933}}')
];

const CREATOR_PUSHES: TestPush[] = [
  new TestPush('New backing', 'New backer! Blob has pledged $50 to Help Me Transform This Pile Of Wood.',
    '{' + act('backing', 820501933) + CREATOR + '}'),
  new TestPush('New message', 'Blob McBlobby sent you a message about Help Me Transform This Pile Of Wood.',
    '{"message":{"message_thread_id":17848074,"project_id":820501933}' + CREATOR + '}'),
  new TestPush('Project unsuccessful', 'Help Me Transform This Pile Of Wood was not successfully funded.',
    '{' + act('failure', 820501933) + CREATOR + '}'),
  new TestPush('Project success', 'Help Me Transform This Pile Of Wood has been successfully funded!',
    '{' + act('success', 820501933) + CREATOR + '}'),
  new TestPush('Project canceled', 'Help Me Transform This Pile Of Wood has been canceled.',
    '{' + act('cancellation', 820501933) + CREATOR + '}'),
  new TestPush('Project comment', 'New comment! Blob has commented on Help Me Transform This Pile Of Wood.',
    '{' + act('comment-project', 820501933) + CREATOR + '}'),
  new TestPush('Update comment', 'New comment! Blob has commented on update #11.',
    '{' + act('comment-post', 820501933, ',"update_id":1731094') + CREATOR + '}'),
  new TestPush('Update like', 'Blob liked your update: Important message from Tim...',
    '{"post":{"id":175622,"project_id":1929840910}' + CREATOR + '}')
];

@Builder
function pushButton(title: string, onTap: () => void) {
  Button({ type: ButtonType.Normal }) {
    Text(title).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_Text_Inverse_primary')))
  }
  .height(38)
  .padding({ left: 14, right: 14 })
  .borderRadius(4)
  .backgroundColor($r('app.color.kds_Background_Action_primary'))
  .onClick(onTap)
}

@Builder
function pushSection(title: string, rows: TestPush[]) {
  Column({ space: 16 }) {
    Divider().color($r('app.color.kds_legacy_ksr_support_300'))
    Text(title).attributeModifier(T(22, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
    Divider().color($r('app.color.kds_legacy_ksr_support_300'))
    ForEach(rows, (r: TestPush) => {
      Row() {
        Text(r.title).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
          .layoutWeight(1)
        Row({ space: 8 }) {
          pushButton('In-app', () => {
            postTestNotification(r.body, r.payload);
          })
          pushButton('Delayed', () => {
            postDelayedTestNotification(r.body, r.payload);
          })
        }
      }
      .width('100%')
    }, (r: TestPush) => title + r.title)
  }
  .alignItems(HorizontalAlign.Start)
  .width('100%')
}

/** DebugPushNotificationsViewController. */
@ComponentV2
struct DebugPushPage {
  build() {
    NavDestination() {
      NavBar({ title: 'Push notifications', showBack: true })
      Scroll() {
        Column({ space: 24 }) {
          pushSection('For Backers', BACKER_PUSHES)
          pushSection('For Creators', CREATOR_PUSHES)
        }
        .padding({ left: 12, right: 12, top: 12, bottom: 24 })
      }
      .layoutWeight(1)
      .align(Alignment.Top)
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }
}
