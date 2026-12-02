import { connection } from '@kit.NetworkKit';
import { app } from '../common/AppState';
import { S } from '../common/Res';
import { T } from '../common/Styles';
import { push, Routes } from '../common/Nav';
import { fetchVideoFeed, VideoFeedItem } from '../api/VideoFeed';
import { VideoFeedParam } from '../views/VideoFeed';

/** The feed fetched once and re-presented (VideoFeedBannerPresenting.videoFeedVC). */
let presentedFeed: VideoFeedParam | undefined = undefined;
let loadingFeed: boolean = false;

/** VideoFeedBannerView + VideoFeedBannerPresenting.presentVideoFeed. */
@ComponentV2
export struct VideoFeedBanner {
  @Local isLoading: boolean = false;
  @Local reachable: boolean = true;

  aboutToAppear(): void {
    try {
      this.reachable = connection.hasDefaultNetSync();
    } catch (e) {
      this.reachable = true;
    }
  }

  async tryItNow(): Promise<void> {
    if (presentedFeed) {
      push(Routes.videoFeed, presentedFeed);
      return;
    }
    if (loadingFeed) {
      return;
    }
    loadingFeed = true;
    this.isLoading = true;
    try {
      const items: VideoFeedItem[] = await fetchVideoFeed();
      presentedFeed = new VideoFeedParam(items);
      this.isLoading = false;
      loadingFeed = false;
      push(Routes.videoFeed, presentedFeed);
    } catch (e) {
      this.isLoading = false;
      loadingFeed = false;
      app.showBanner('error', S('Something_went_wrong_please_try_again'));
    }
  }

  build() {
    if (this.reachable) {
      Row({ space: 12 }) {
        Column({ space: 8 }) {
          Text(S('try_our_new_discovery_mode')).attributeModifier(T(16, FontWeight.Medium,
            $r('app.color.kds_Text_constantPrimary')))
          Text(S('swipe_through_a_video_feed_tuning_your_recommendations_along_the_way'))
            .attributeModifier(T(12, FontWeight.Regular, $r('app.color.kds_Text_constantPrimary')))
          Button({ type: ButtonType.Normal }) {
            if (this.isLoading) {
              LoadingProgress().width(22).height(22).color($r('app.color.kds_Icon_dark'))
            } else {
              Text(S('try_it_now')).attributeModifier(T(14, FontWeight.Regular,
                $r('app.color.kds_Text_constantPrimary')))
            }
          }
          .backgroundColor(Color.White)
          .borderRadius(16)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .enabled(!this.isLoading)
          .accessibilityText(S('try_it_now'))
          .onClick(() => this.tryItNow())
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Image($r('app.media.img_video_feed_banner_thumbnail')).width(110).height(100).objectFit(ImageFit.Contain)
          .accessibilityLevel('no')
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 12, bottom: 12 })
      .backgroundColor($r('app.color.kds_Background_Accent_Purple_banner'))
      .borderRadius(8)
      .accessibilityText(S('try_our_new_discovery_mode'))
    }
  }
}
