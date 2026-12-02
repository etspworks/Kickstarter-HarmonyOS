import { navStack } from '../common/Nav';
import { S } from '../common/Res';
import { T } from '../common/Styles';

/** A UINavigationBar look-alike: back chevron or Close, centred title, right buttons. */
@ComponentV2
export struct NavBar {
  @Param title: string = '';
  @Param logoTitle: boolean = false;
  @Param showBack: boolean = false;
  @Param closeTitle: string = '';
  @Param rightTitle: string = '';
  @Param showDivider: boolean = true;
  @Param barColor: ResourceColor = $r('app.color.kds_legacy_ksr_white');
  /** When set, the right button opens this popover menu instead of calling onRight. */
  @Param rightMenu: MenuElement[] = [];
  @Event onBack: () => void = () => {
    navStack.pop();
  };
  @Event onRight: () => void = () => {
  };

  build() {
    Stack() {
      if (this.logoTitle) {
        Image($r('app.media.img_kickstarter_logo')).height(15).width(120).objectFit(ImageFit.Contain)
          .fillColor($r('app.color.kds_Brand_logo'))
          .accessibilityText(S('general.accessibility.kickstarter'))
      } else {
        Text(this.title).attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_Text_primary')))
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding({ left: 80, right: 80 })
      }
      Row() {
        if (this.showBack) {
          Button({ type: ButtonType.Normal }) {
            SymbolGlyph($r('sys.symbol.chevron_left')).fontSize(24)
              .fontColor([$r('app.color.kds_legacy_ksr_create_700')])
          }
          .backgroundColor(Color.Transparent).width(44).height(44)
          .accessibilityText(S('general.navigation.buttons.back', undefined, undefined, 'Back'))
          .onClick(() => this.onBack())
        } else if (this.closeTitle.length > 0) {
          Button({ type: ButtonType.Normal }) {
            Text(this.closeTitle).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_create_700')))
          }
          .backgroundColor(Color.Transparent).height(44).padding({ left: 8, right: 8 })
          .onClick(() => this.onBack())
        }
        Blank()
        if (this.rightTitle.length > 0) {
          Button({ type: ButtonType.Normal }) {
            Text(this.rightTitle).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_create_700')))
          }
          .backgroundColor(Color.Transparent).height(44).padding({ left: 8, right: 8 })
          .onClick(() => {
            if (this.rightMenu.length === 0) {
              this.onRight();
            }
          })
          .bindMenu(this.rightMenu.length > 0 ? this.rightMenu : [])
        }
      }
      .width('100%')
      .padding({ left: 8, right: 8 })
    }
    .width('100%')
    .height(56)
    .backgroundColor(this.barColor)
    .border(this.showDivider ? { width: { bottom: 0.5 }, color: $r('app.color.kds_legacy_ksr_support_300') } :
      { width: 0 })
  }
}
