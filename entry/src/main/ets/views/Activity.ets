import { app } from '../common/AppState';
import { S } from '../common/Res';
import { T, grid, callout } from '../common/Styles';

/** ActivitiesViewController; logged out it shows EmptyStatesViewController (.activity). */
@ComponentV2
export struct ActivityView {
  build() {
    Column() {
      Column() {
        Text(S('tabbar.activity')).attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_Text_primary')))
      }
      .height(56)
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .border({ width: { bottom: 0.5 }, color: $r('app.color.kds_legacy_ksr_support_300') })

      if (!app.loggedIn) {
        EmptyState({
          title: S('Bring_creative_projects_to_life'),
          subtitle: S('Find_projects_youll_love_in_art_design_film'),
          buttonTitle: S('Explore_projects'),
          onAction: () => {
            app.selectedTab = 0;
          }
        }).layoutWeight(1)
      } else {
        Column().layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }
}

/** EmptyStatesViewController */
@ComponentV2
export struct EmptyState {
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param buttonTitle: string = '';
  @Event onAction: () => void = () => {
  };

  build() {
    Column() {
      Blank()
      Column({ space: grid(2) }) {
        Text(this.title).attributeModifier(T(36, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
          .width('100%')
        Text(this.subtitle).attributeModifier(T(callout, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
          .width('100%')
      }
      .padding({ top: grid(1), left: grid(4), right: grid(4), bottom: grid(7) })
      Button({ type: ButtonType.Normal }) {
        Text(this.buttonTitle).attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
      }
      .width('calc(100% - 24vp)')
      .height(48)
      .borderRadius(4)
      .backgroundColor($r('app.color.kds_Background_Action_primary'))
      .margin({ left: grid(2), right: grid(2), bottom: 66 })
      .onClick(() => this.onAction())
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
