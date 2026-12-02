import { app, AppState, BannerData } from '../common/AppState';
import { T } from '../common/Styles';

/** MessageBannerViewController: slides up from the bottom, hides after 4 s, on tap or after a drag. */
@ComponentV2
export struct MessageBanner {
  @Local shown: boolean = false;
  @Local dragY: number = 0;
  @Local data?: BannerData = undefined;
  private timer: number = -1;

  @Local appState: AppState = app;

  @Monitor('appState.banner')
  onBanner(): void {
    const b = app.banner;
    if (!b) {
      return;
    }
    this.data = b;
    this.dragY = 0;
    this.getUIContext().animateTo({ duration: 300, curve: Curve.EaseInOut }, () => {
      this.shown = true;
    });
    clearTimeout(this.timer);
    this.timer = setTimeout(() => this.hide(), 4000);
  }

  hide(): void {
    clearTimeout(this.timer);
    this.getUIContext().animateTo({
      duration: 250, curve: Curve.EaseInOut, onFinish: () => {
        app.banner = undefined;
      }
    }, () => {
      this.shown = false;
      this.dragY = 0;
    });
  }

  build() {
    if (this.data) {
      Row({ space: 12 }) {
        if (this.data.type !== 'info') {
          Image(this.data.type === 'error' ? $r('app.media.img_icon_alert') : $r('app.media.img_icon_confirmation'))
            .width(20).height(20).fillColor(Color.White).objectFit(ImageFit.Contain)
        }
        Text(this.data.message).attributeModifier(T(15, FontWeight.Regular, Color.White))
          .layoutWeight(1)
          .constraintSize({ minHeight: 40 })
          .textAlign(this.data.type === 'info' ? TextAlign.Center : TextAlign.Start)
      }
      .padding({ left: 12, right: 12, top: 18, bottom: 18 })
      .backgroundColor(this.data.type === 'error' ? $r('app.color.kds_legacy_ksr_alert') :
        $r('app.color.kds_legacy_ksr_trust_500'))
      .borderRadius(4)
      .margin({ left: 12, right: 12, bottom: 12 })
      .translate({ y: this.shown ? this.dragY : 400 })
      .accessibilityGroup(true)
      .accessibilityText(this.data.message)
      .onClick(() => this.hide())
      .gesture(PanGesture({ direction: PanDirection.Vertical })
        .onActionUpdate((e: GestureEvent) => {
          const y = e.offsetY;
          const limit = 12;
          this.dragY = y < -limit ? -limit * (1 + Math.log10(Math.abs(y) / limit)) : y;
        })
        .onActionEnd(() => this.hide()))
    }
  }
}
