import { NavBar } from '../components/NavBar';
import { push, navStack } from '../common/Nav';
import { T, unit } from '../common/Styles';
import { S } from '../common/Res';
import { KDS_COLORS } from '../common/KdsColors';
import { statsigClient, StatsigUser } from '../api/Statsig';
import { v1, graphQL, ApiError } from '../api/Api';
import { J } from '../common/Json';
import { RichElement, richTextElements } from '../api/RichText';
import { RichTextView } from '../components/RichTextView';

// MARK: - Statsig

/** StatsigDebugView */
@ComponentV2
export struct StatsigDebugPage {
  @Local clientOn: boolean = true;

  build() {
    NavDestination() {
      NavBar({ title: 'Statsig', showBack: true, showDivider: false })
      Column({ space: unit(2) }) {
        Row({ space: 6 }) {
          SymbolGlyph(this.clientOn ? $r('sys.symbol.checkmark_circle_fill') : $r('sys.symbol.exclamationmark_triangle'))
            .fontSize(14).fontColor([$r('app.color.kds_Text_secondary')])
            .accessibilityLevel('no')
          Text(this.clientOn ? 'Statsig is working!' : 'No Statsig client is configured.')
            .attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_Text_secondary')))
        }
        .width('100%').justifyContent(FlexAlign.Center)
        .backgroundColor(this.clientOn ? $r('app.color.kds_Background_Accent_Green_subtle') :
        $r('app.color.kds_Background_Warning_subtle'))
        Divider()
        Text() {
          Span('Warning').fontWeight(FontWeight.Bold)
          Span(': Statsig\'s debugger is useful, but manual overrides can be buggy.')
        }
        .fontFamily('Inter').fontSize(14).fontColor($r('app.color.kds_Text_secondary')).textAlign(TextAlign.Center)
        Button({ type: ButtonType.Normal }) {
          Text('Open debug view').attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
        }
        .width('100%').height(48).borderRadius(4)
        .backgroundColor($r('app.color.kds_Background_Action_primary'))
        .enabled(this.clientOn)
        .onClick(() => {
          // dismisses Beta tools (rootViewController.dismiss), then opens Statsig's own debugger.
          navStack.pop(false);
          navStack.pop(true);
          statsigClient().showDebugger();
        })
        Divider()
        Text('Reload the Statsig user, and all their experiments and flags.')
          .attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_Text_secondary'))).textAlign(TextAlign.Center)
        Button({ type: ButtonType.Normal }) {
          Row({ space: 6 }) {
            SymbolGlyph($r('sys.symbol.arrow_clockwise')).fontSize(16)
              .fontColor([$r('app.color.kds_Text_Inverse_primary')]).accessibilityLevel('no')
            Text('Reload Statsig').attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
          }
        }
        .width('100%').height(48).borderRadius(4)
        .backgroundColor($r('app.color.kds_Background_Action_primary'))
        .enabled(this.clientOn)
        .onClick(() => {
          statsigClient().reload(new StatsigUser());
        })
      }
      .padding(unit(3))
      .layoutWeight(1)
      .justifyContent(FlexAlign.Start)
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.kds_Background_Surface_primary'))
  }
}

// MARK: - Semantic colors

@ComponentV2
struct ColorCard {
  @Param title: string = '';
  @Param color: string = '#000000';

  build() {
    Stack() {
      Text(this.title).fontFamily('Inter').fontSize(14).fontColor(Color.Black)
        .backgroundColor(Color.White).padding(4).textAlign(TextAlign.Center)
    }
    .width('100%').constraintSize({ minHeight: 100 })
    .backgroundColor(this.color).borderRadius(8).clip(true)
  }
}

/** KDS ColorsView */
@ComponentV2
export struct ColorsPage {
  build() {
    NavDestination() {
      NavBar({ title: '', showBack: true, showDivider: false })
      Scroll() {
        Column({ space: 4 }) {
          Text('Semantic Colors').fontFamily('Inter').fontSize(24).fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.kds_Text_primary'))
          Divider()
          Row() {
            Column({ space: 4 }) {
              Text('Light mode').fontFamily('Inter').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#171717')
              ForEach(KDS_COLORS, (c: string[]) => {
                ColorCard({ title: c[0], color: c[1] })
              }, (c: string[]) => 'l' + c[0])
            }
            .alignItems(HorizontalAlign.Start).padding(4).layoutWeight(1).backgroundColor('#FFFFFF')
            Column({ space: 4 }) {
              Text('Dark mode').fontFamily('Inter').fontSize(16).fontWeight(FontWeight.Medium).fontColor('#FAFAFA')
              ForEach(KDS_COLORS, (c: string[]) => {
                ColorCard({ title: c[0], color: c[2] })
              }, (c: string[]) => 'd' + c[0])
            }
            .alignItems(HorizontalAlign.Start).padding(4).layoutWeight(1).backgroundColor('#171717')
          }
          .alignItems(VerticalAlign.Top)
        }
        .alignItems(HorizontalAlign.Start)
        .padding(4)
      }
      .align(Alignment.Top)
      .layoutWeight(1)
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.kds_Background_Surface_primary'))
  }
}

// MARK: - Pagination example

/** PaginationExampleView: a Paginator over the v1 discovery endpoint. */
@ComponentV2
export struct PaginationPage {
  @Local status: string = 'Waiting to load';
  @Local titles: string[] = [];
  @Local more?: string = undefined;
  @Local loading: boolean = false;
  @Local refreshing: boolean = false;

  aboutToAppear(): void {
    this.load(undefined);
  }

  async load(cursor?: string): Promise<void> {
    this.loading = true;
    this.status = 'Loading';
    try {
      let env: J;
      if (cursor) {
        const m = cursor.match(/^https?:\/\/[^/]+(\/.*)$/);
        env = await v1(m ? m[1] : cursor);
      } else {
        env = await v1('/v1/discover', undefined, { 'per_page': 15, 'include_potd': false });
      }
      const ps = env.arr('projects').map((p: J) => p.str('name'));
      this.titles = cursor ? this.titles.concat(ps) : ps;
      this.more = env.obj('urls').obj('api').optStr('more_projects');
      this.status = this.titles.length === 0 ? 'No results' : (this.more ? 'Got ' + this.titles.length +
        ' results; more are available' : 'Loaded all results');
    } catch (e) {
      const err = e as ApiError;
      const msg = err.errorMessages && err.errorMessages.length > 0 ? err.errorMessages[0] : 'Unknown error';
      this.status = 'Error: ' + msg;
    }
    this.loading = false;
    this.refreshing = false;
  }

  build() {
    NavDestination() {
      Column() {
        Stack({ alignContent: Alignment.TopStart }) {
          Text('👉 ' + this.status).fontFamily('Inter').fontSize(17).fontColor($r('app.color.kds_Text_primary'))
            .width('100%').textAlign(TextAlign.Center).padding({ top: 20, bottom: 20 })
            .margin({ top: 56 })
          NavBar({ title: '', showBack: true, showDivider: false, barColor: Color.Transparent })
        }
        .backgroundColor('#AF52DE')
        Refresh({ refreshing: $$this.refreshing }) {
          List() {
            ForEach(this.titles, (t: string) => {
              ListItem() {
                Text(t).fontFamily('Inter').fontSize(17).fontColor($r('app.color.kds_Text_primary'))
                  .width('100%').padding({ left: 16, right: 16, top: 12, bottom: 12 })
              }
            }, (t: string, i: number) => i + t)
            // PaginatingList(canLoadMore: true): a progress row at the end.
            ListItem() {
              LoadingProgress().width(32).height(32).color($r('app.color.kds_Text_secondary'))
                .width('100%').margin({ top: 12, bottom: 12 })
            }
            .onAppear(() => {
              if (this.more && !this.loading) {
                this.load(this.more);
              }
            })
          }
          .divider({ strokeWidth: 0.5, color: $r('app.color.kds_Border_subtle'), startMargin: 16 })
          .height('100%')
        }
        .onRefreshing(() => {
          this.titles = [];
          this.load(undefined);
        })
        .layoutWeight(1)
      }
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.kds_Background_Surface_primary'))
  }
}

// MARK: - Rich text example

export class RichProject {
  id: string = '';
  name: string = '';
  elements: RichElement[] = [];

  static from(n: J): RichProject {
    const p = new RichProject();
    p.id = n.str('id');
    p.name = n.str('name');
    p.elements = richTextElements(n.obj('storyRichText')) ?? [];
    return p;
  }
}

/** RichTextExampleProjectsViewModel.extractSlug */
function extractSlug(input: string): string | undefined {
  if (input.indexOf('/') >= 0 && !input.startsWith('http')) {
    const parts = input.split('/');
    if (parts.length === 2 && parts[0].length > 0 && parts[1].length > 0) {
      return parts.join('/');
    }
  }
  const m = input.match(/^[a-z]+:\/\/[^/]+\/([^?#]*)/i);
  if (m) {
    const path = m[1].split('/').filter((x: string) => x.length > 0);
    if (path.length >= 3 && path[0].toLowerCase() === 'projects' && path[1].length > 0 && path[2].length > 0) {
      return path[1] + '/' + path[2];
    }
  }
  return undefined;
}

/** RichTextExampleProjectsView */
@ComponentV2
export struct RichTextExamplePage {
  @Local projects: RichProject[] = [];
  @Local loading: boolean = true;
  @Local error?: string = undefined;
  @Local slug: string = '';
  @Local slugError: boolean = false;

  aboutToAppear(): void {
    this.loadProjects();
  }

  async loadProjects(): Promise<void> {
    this.loading = true;
    try {
      const data = await graphQL('query', 'RichTextExampleProjectsQuery', { 'storyRichText': true } as
      Record<string, Object>);
      this.projects = data.obj('projects').arr('nodes').map((n: J) => RichProject.from(n));
    } catch (e) {
      this.error = (e as Error).message;
    }
    this.loading = false;
  }

  async loadSlug(): Promise<void> {
    const s = extractSlug(this.slug);
    if (!s) {
      this.slugError = true;
      return;
    }
    try {
      const data = await graphQL('query', 'RichTextExampleProjectBySlugQuery',
        { 'slug': s, 'storyRichText': true } as Record<string, Object>);
      const p = data.obj('project');
      if (p.isNull) {
        this.slugError = true;
        return;
      }
      push('BetaRichTextProject', RichProject.from(p));
    } catch (e) {
      this.slugError = true;
    }
  }

  build() {
    NavDestination() {
      NavBar({ title: 'Rich Text Example', showBack: true, showDivider: false, barColor: '#F2F2F7' })
      List({ space: 20 }) {
        ListItemGroup() {
          ListItem() {
            TextInput({ text: this.slug, placeholder: 'Project slug or URL (optional)' })
              .type(InputType.URL)
              .fontFamily('Inter').fontSize(17).backgroundColor(Color.Transparent)
              .enterKeyType(EnterKeyType.Done)
              .onChange((v: string) => {
                this.slug = v;
                this.slugError = false;
              })
              .onSubmit(() => {
                this.loadSlug();
              })
          }
          if (this.slugError) {
            ListItem() {
              Text('No project found').fontFamily('Inter').fontSize(17).fontColor($r('app.color.kds_Text_Accent_red'))
                .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            }
          }
        }
        .backgroundColor(Color.White).borderRadius(26).clip(true)
        ListItemGroup() {
          if (this.loading) {
            ListItem() {
              LoadingProgress().width(32).height(32).width('100%').margin(12)
            }
          } else if (this.error) {
            ListItem() {
              Text(this.error).fontColor(Color.Red).width('100%').textAlign(TextAlign.Center).padding(12)
            }
          } else {
            ForEach(this.projects, (p: RichProject) => {
              ListItem() {
                Text(p.name).fontFamily('Inter').fontSize(17).fontColor($r('app.color.kds_Background_Action_primary'))
                  .width('100%').padding({ left: 16, right: 16, top: 12, bottom: 12 })
                  .onClick(() => push('BetaRichTextProject', p))
              }
            }, (p: RichProject) => p.id)
          }
        }
        .divider({ strokeWidth: 0.5, color: '#C6C6C8', startMargin: 16, endMargin: 16 })
        .backgroundColor(Color.White).borderRadius(26).clip(true)
      }
      .padding({ left: 16, right: 16, top: 16 })
      .layoutWeight(1)
    }
    .hideTitleBar(true)
    .backgroundColor('#F2F2F7')
  }
}

/** The project's rich text story (richTextView(for:)), titled with the project's name. */
@ComponentV2
export struct RichTextProjectPage {
  @Param project: RichProject = new RichProject();

  build() {
    NavDestination() {
      NavBar({ title: this.project.name, showBack: true, showDivider: false })
      Scroll() {
        RichTextView({ elements: this.project.elements })
      }
      .align(Alignment.Top)
      .layoutWeight(1)
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.kds_Background_Surface_primary'))
  }
}

// MARK: - Design system

class BtnStyle {
  name: string;
  bg: ResourceColor;
  disabledBg: ResourceColor;
  fg: ResourceColor;
  disabledFg: ResourceColor;
  border: ResourceColor;
  disabledBorder: ResourceColor;
  borderWidth: number;

  constructor(name: string, bg: ResourceColor, disabledBg: ResourceColor, fg: ResourceColor, disabledFg: ResourceColor,
    border: ResourceColor = Color.Transparent, disabledBorder: ResourceColor = Color.Transparent, borderWidth: number = 0) {
    this.name = name;
    this.bg = bg;
    this.disabledBg = disabledBg;
    this.fg = fg;
    this.disabledFg = disabledFg;
    this.border = border;
    this.disabledBorder = disabledBorder;
    this.borderWidth = borderWidth;
  }
}

/** KSRButtonStyle.allCases */
const BUTTON_STYLES: BtnStyle[] = [
  new BtnStyle('filled', $r('app.color.kds_Background_action'), $r('app.color.kds_Background_Action_disabled'),
    $r('app.color.kds_Text_Inverse_primary'), $r('app.color.kds_Text_Inverse_disabled')),
  new BtnStyle('green', $r('app.color.kds_Background_Action_primary'), $r('app.color.kds_Background_Action_Primary_disabled'),
    $r('app.color.kds_Text_Inverse_primary'), $r('app.color.kds_Text_Action_disabled')),
  new BtnStyle('filledInverted', $r('app.color.kds_Background_Surface_primary'), $r('app.color.kds_Background_Inverse_disabled'),
    $r('app.color.kds_Text_primary'), $r('app.color.kds_Text_disabled')),
  new BtnStyle('filledDestructive', $r('app.color.kds_Background_Danger_bold'), $r('app.color.kds_Background_Danger_disabled'),
    $r('app.color.kds_Text_Inverse_primary'), $r('app.color.kds_Text_Accent_Red_Inverse_disabled')),
  new BtnStyle('borderless', Color.Transparent, Color.Transparent, $r('app.color.kds_Text_primary'),
    $r('app.color.kds_Text_disabled')),
  new BtnStyle('outlined', Color.Transparent, Color.Transparent, $r('app.color.kds_Text_primary'),
    $r('app.color.kds_Text_disabled'), $r('app.color.kds_Border_bold'), $r('app.color.kds_Border_subtle'), 1),
  new BtnStyle('outlinedDestructive', Color.Transparent, Color.Transparent, $r('app.color.kds_Text_Accent_red'),
    $r('app.color.kds_Text_Accent_Red_disabled'), $r('app.color.kds_Background_Danger_bold'),
    $r('app.color.kds_Border_Danger_subtle'), 1),
  new BtnStyle('borderlessDestructive', Color.Transparent, Color.Transparent, $r('app.color.kds_Text_Accent_red'),
    $r('app.color.kds_Text_Accent_Red_disabled')),
  new BtnStyle('facebook', $r('app.color.kds_legacy_Facebook_primary'), $r('app.color.kds_legacy_Facebook_disabled'),
    $r('app.color.kds_Text_Inverse_primary'), '#A6FFFFFF')
];

class TypeStyle {
  name: string;
  size: number;
  weight: number;
  boldWeight: number;

  constructor(name: string, size: number, weight: number, boldWeight: number) {
    this.name = name;
    this.size = size;
    this.weight = weight;
    this.boldWeight = boldWeight;
  }
}

/** InterFont.allCases with String(describing:).capitalized names. */
const TYPE_STYLES: TypeStyle[] = [
  new TypeStyle('Title1', 28, 400, 600), new TypeStyle('Title2', 22, 400, 600), new TypeStyle('Title3', 20, 400, 600),
  new TypeStyle('Headline', 17, 600, 800), new TypeStyle('Body', 17, 400, 600), new TypeStyle('Callout', 16, 400, 600),
  new TypeStyle('Subhead', 15, 400, 600), new TypeStyle('Footnote', 13, 400, 600),
  new TypeStyle('Caption1', 12, 400, 600), new TypeStyle('Caption2', 11, 400, 600),
  new TypeStyle('Heading2Xl', 24, 500, 700), new TypeStyle('Headingxl', 20, 500, 700),
  new TypeStyle('Headinglg', 16, 500, 700), new TypeStyle('Headingmd', 14, 500, 700),
  new TypeStyle('Headingsm', 12, 500, 700), new TypeStyle('Headingxs', 11, 500, 700),
  new TypeStyle('Bodyxl', 20, 400, 600), new TypeStyle('Bodylg', 16, 400, 600), new TypeStyle('Bodymd', 14, 400, 600),
  new TypeStyle('Bodysm', 12, 400, 600), new TypeStyle('Bodyxs', 11, 400, 600), new TypeStyle('Bodyxxs', 10, 400, 600),
  new TypeStyle('Buttonlabel', 16, 500, 700)
];

@Builder
function dsHeader(t: string) {
  Text(t).fontFamily('Inter').fontSize(28).fontWeight(600).fontColor($r('app.color.kds_legacy_ksr_black'))
    .margin({ top: 8 })
}

@Builder
function dsButton(s: BtnStyle, disabled: boolean) {
  Button({ type: ButtonType.Normal }) {
    Text(disabled ? s.name + ' (disabled)' : s.name).fontFamily('Inter').fontSize(16).fontWeight(FontWeight.Medium)
      .fontColor(disabled ? s.disabledFg : s.fg).textAlign(TextAlign.Center)
  }
  .layoutWeight(1).constraintSize({ minHeight: 48 }).padding(8).borderRadius(4)
  .backgroundColor(disabled ? s.disabledBg : s.bg)
  .border({ width: s.borderWidth, color: disabled ? s.disabledBorder : s.border, radius: 4 })
  .enabled(!disabled)
}

@Builder
function snackbar(text: string, error: boolean) {
  Row({ space: 12 }) {
    SymbolGlyph(error ? $r('sys.symbol.exclamationmark_circle') : $r('sys.symbol.checkmark_circle_fill'))
      .fontSize(20).fontColor([Color.White])
    Text(text).fontFamily('Inter').fontSize(15).fontColor(Color.White).layoutWeight(1)
  }
  .width(351).height(64).padding({ left: 12, right: 12 }).borderRadius(6)
  .backgroundColor(error ? $r('app.color.kds_legacy_ksr_alert') : $r('app.color.kds_legacy_ksr_trust_500'))
}

const LOREM = 'Vestibulum id ligula porta felis euismod semper. Etiam porta sem malesuada.';

/** DesignSystemViewController */
@ComponentV2
export struct DesignSystemPage {
  @Local stepperValue: number = 0;
  @Local switchOn: boolean = false;

  build() {
    NavDestination() {
      NavBar({ title: 'System Design', showBack: true, showDivider: false })
      Scroll() {
        Column({ space: 12 }) {
          dsHeader('Alerts')
          snackbar(LOREM, true)
          snackbar(LOREM, false)
          dsHeader('Buttons')
          ForEach(BUTTON_STYLES, (s: BtnStyle) => {
            Row({ space: 8 }) {
              dsButton(s, false)
              dsButton(s, true)
            }
            .width('100%')
          }, (s: BtnStyle) => s.name)
          dsHeader('Icons')
          Image($r('app.media.img_arrow_down_large')).width(20).height(20).fillColor($r('app.color.kds_legacy_ksr_create_500'))
          Image($r('app.media.img_icon_bookmark')).width(20).height(20).fillColor($r('app.color.kds_legacy_ksr_create_700'))
          Image($r('app.media.img_heart_icon')).width(20).height(20).fillColor($r('app.color.kds_legacy_ksr_support_400'))
          Image($r('app.media.img_kickstarter_logo')).height(20).objectFit(ImageFit.Contain)
            .fillColor($r('app.color.kds_legacy_ksr_create_500'))
          dsHeader('Controls')
          Toggle({ type: ToggleType.Switch, isOn: this.switchOn })
            .selectedColor($r('app.color.kds_legacy_ksr_create_500'))
            .onChange((v: boolean) => {
              this.switchOn = v;
            })
          Toggle({ type: ToggleType.Switch, isOn: false }).enabled(false)
          Row() {
            Text('−').fontSize(20).fontColor($r('app.color.kds_legacy_ksr_support_400')).layoutWeight(1)
              .textAlign(TextAlign.Center).onClick(() => {
                this.stepperValue = Math.max(0, this.stepperValue - 1);
              })
            Divider().vertical(true).height(18)
            Text('+').fontSize(20).fontColor($r('app.color.kds_legacy_ksr_support_700')).layoutWeight(1)
              .textAlign(TextAlign.Center).onClick(() => {
                this.stepperValue += 1;
              })
          }
          .width(94).height(32).borderRadius(8).backgroundColor('#E3E3E8')
          Row({ space: 16 }) {
            Text('United States').attributeModifier(T(17, FontWeight.Bold, $r('app.color.kds_legacy_ksr_create_500')))
            Image($r('app.media.img_icon_dropdown_small')).width(10).height(6).objectFit(ImageFit.Contain)
              .fillColor($r('app.color.kds_legacy_ksr_support_400'))
          }
          .width(175).justifyContent(FlexAlign.Center).height(36)
          dsHeader('Inputs')
          TextInput({ placeholder: S('login.placeholder.email') }).height(48).borderRadius(6)
            .backgroundColor(Color.Transparent).border({ width: 1, color: $r('app.color.kds_legacy_ksr_support_500'), radius: 6 })
            .padding({ left: 15 })
          TextInput({ placeholder: S('login.placeholder.password') }).type(InputType.Password).height(48).borderRadius(6)
            .backgroundColor(Color.Transparent).border({ width: 1, color: $r('app.color.kds_legacy_ksr_support_500'), radius: 6 })
            .padding({ left: 15 }).showPasswordIcon(false)
          dsHeader('Progress Indicators')
          LoadingProgress().width(24).height(24).color($r('app.color.kds_legacy_ksr_support_400'))
          Image($r('app.media.img_icon_refresh_small')).width(25).height(25).objectFit(ImageFit.Contain)
          Row().width('100%').height(60)
          dsHeader('Footers')
          Column({ space: 12 }) {
            Row({ space: 12 }) {
              Button('Continue', { type: ButtonType.Normal }).layoutWeight(1).height(48).borderRadius(4)
                .backgroundColor($r('app.color.kds_Background_Action_primary')).fontColor(Color.White)
              Button('Submit', { type: ButtonType.Normal }).layoutWeight(1).height(48).borderRadius(4)
                .backgroundColor($r('app.color.kds_Background_Action_primary')).fontColor(Color.White)
              Button('Pay', { type: ButtonType.Normal }).layoutWeight(1).height(48).borderRadius(4)
                .backgroundColor(Color.Black).fontColor(Color.White)
            }
            Text() {
              Span('By pledging you agree to Kickstarter\'s ')
              Span('Terms of Use').fontColor($r('app.color.kds_legacy_ksr_create_700'))
              Span(', ')
              Span('Privacy Policy').fontColor($r('app.color.kds_legacy_ksr_create_700'))
              Span(' and ')
              Span('Cookie Policy').fontColor($r('app.color.kds_legacy_ksr_create_700'))
              Span('.')
            }
            .fontFamily('Inter').fontSize(12).fontColor($r('app.color.kds_legacy_ksr_support_400'))
            .textAlign(TextAlign.Center)
          }
          .padding(18).width('100%').borderRadius(16)
          .backgroundColor($r('app.color.kds_legacy_ksr_white'))
          .shadow({ radius: 2, color: '#1F000000', offsetY: -1 })
          dsHeader('Typography')
          ForEach(TYPE_STYLES, (t: TypeStyle) => {
            Text(t.name).fontFamily('Inter').fontSize(t.size).fontWeight(t.weight)
              .fontColor($r('app.color.kds_legacy_ksr_black'))
            Text(t.name + ' Bold').fontFamily('Inter').fontSize(t.size).fontWeight(t.boldWeight)
              .fontColor($r('app.color.kds_legacy_ksr_black'))
          }, (t: TypeStyle) => t.name)
        }
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 20, right: 22, bottom: 24 })
      }
      .align(Alignment.Top)
      .layoutWeight(1)
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }
}
