import { pasteboard } from '@kit.BasicServicesKit';
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';
import { bundleManager, ConfigurationConstant } from '@kit.AbilityKit';
import { navStack, push, Routes } from '../common/Nav';
import { app } from '../common/AppState';
import { S, abilityContext, mainWindow } from '../common/Res';
import { T } from '../common/Styles';
import { webBaseUrl } from '../api/Config';
import { VideoFeedItem, VideoFeedBadge } from '../api/VideoFeed';
import { ProjectWebParam } from './ProjectWeb';

/** Items of the presented feed (VideoFeedViewController keeps its view model). */
export class VideoFeedParam {
  items: VideoFeedItem[] = [];

  constructor(items: VideoFeedItem[]) {
    this.items = items;
  }
}

@Builder
export function VideoFeedBuilder(name: string, param: Object) {
  VideoFeedPage({ items: (param as VideoFeedParam).items })
}

/** VideoFeedViewModel.persistedIsMuted (kept for the app session). */
let persistedIsMuted: boolean = false;

@ObservedV2
class FeedState {
  @Trace isMuted: boolean = persistedIsMuted;
  @Trace current: number = 0;
  @Trace sharePresented: boolean = false;
  @Trace visible: boolean = true;
}

type ShareDestination = 'copyLink' | 'x' | 'instagramStories' | 'facebookStories' | 'whatsApp' | 'facebookFeed' |
  'messages' | 'email' | 'more';

const ALL_DESTINATIONS: ShareDestination[] = ['copyLink', 'x', 'instagramStories', 'facebookStories', 'whatsApp',
  'facebookFeed', 'messages', 'email', 'more'];

function destinationLabel(d: ShareDestination): string {
  switch (d) {
    case 'copyLink':
      return 'Copy link';
    case 'x':
      return 'X';
    case 'instagramStories':
    case 'facebookStories':
      return 'Stories';
    case 'whatsApp':
      return 'Whatsapp';
    case 'facebookFeed':
      return 'Feed';
    case 'messages':
      return S('Messages');
    case 'email':
      return S('Email');
    default:
      return S('project.checkout.share.buttons.more');
  }
}

function destinationIcon(d: ShareDestination): Resource {
  switch (d) {
    case 'copyLink':
      return $r('app.media.img_share_icon_copy_link');
    case 'x':
      return $r('app.media.img_share_icon_x');
    case 'instagramStories':
      return $r('app.media.img_share_icon_instagram');
    case 'facebookStories':
    case 'facebookFeed':
      return $r('app.media.img_share_icon_facebook');
    case 'whatsApp':
      return $r('app.media.img_share_icon_whatsapp');
    case 'messages':
      return $r('app.media.img_share_icon_messages');
    case 'email':
      return $r('app.media.img_share_icon_email');
    default:
      return $r('app.media.img_video_feed_ellipsis_icon');
  }
}

function refTag(d: ShareDestination): string {
  switch (d) {
    case 'copyLink':
      return 'ios_project_share_copy_link';
    case 'instagramStories':
      return 'ios_project_share_instagram_stories';
    case 'x':
      return 'ios_project_share_x';
    case 'facebookFeed':
      return 'ios_project_share_facebook_feed';
    case 'facebookStories':
      return 'ios_project_share_facebook_stories';
    case 'whatsApp':
      return 'ios_project_share_whatsapp';
    case 'messages':
      return 'ios_project_share_messages';
    case 'email':
      return 'ios_project_share_email';
    default:
      return 'ios_project_share_more';
  }
}

/** URL schemes an app must answer to for its destination to be listed (canOpenURL in the source). */
function requiredSchemes(d: ShareDestination): string[] {
  switch (d) {
    case 'instagramStories':
      return ['instagram://'];
    case 'x':
      return ['x-twitter://', 'twitter://'];
    case 'facebookFeed':
    case 'facebookStories':
      return ['fb://'];
    case 'whatsApp':
      return ['whatsapp://'];
    default:
      return [];
  }
}

function isAvailable(d: ShareDestination): boolean {
  const schemes = requiredSchemes(d);
  if (schemes.length === 0) {
    return true;
  }
  return schemes.some((s: string) => {
    try {
      return bundleManager.canOpenLink(s);
    } catch (e) {
      return false;
    }
  });
}

function projectUrl(item: VideoFeedItem, d: ShareDestination): string {
  return webBaseUrl + '/projects/' + item.slug + '?ref=' + refTag(d);
}

function openUri(uri: string): void {
  abilityContext().openLink(uri, { appLinkingOnly: false }).catch(() => {
    abilityContext().startAbility({ uri: uri, action: 'ohos.want.action.viewData' }).catch(() => {
    });
  });
}

function isDarkMode(): boolean {
  try {
    return abilityContext().config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
  } catch (e) {
    return false;
  }
}

function setFullScreen(on: boolean): void {
  const w = mainWindow();
  if (!w) {
    return;
  }
  try {
    w.setWindowLayoutFullScreen(on).then(() => {
      w.setWindowSystemBarProperties({
        statusBarColor: '#00000000',
        statusBarContentColor: on || isDarkMode() ? '#FFFFFFFF' : '#FF000000'
      }).catch(() => {
      });
    }).catch(() => {
    });
  } catch (e) {
  }
}

/** VideoFeedViewController: full-screen vertical pager of videos. */
@ComponentV2
struct VideoFeedPage {
  @Param items: VideoFeedItem[] = [];
  @Local state: FeedState = new FeedState();
  @Local shareItem?: VideoFeedItem = undefined;
  @Local linkCopied: boolean = false;
  @Local showShare: boolean = false;
  private destinations: ShareDestination[] = ALL_DESTINATIONS.filter((d: ShareDestination) => isAvailable(d));

  toggleMute(): void {
    this.state.isMuted = !this.state.isMuted;
    persistedIsMuted = this.state.isMuted;
  }

  share(item: VideoFeedItem): void {
    this.shareItem = item;
    this.linkCopied = false;
    this.state.sharePresented = true;
    this.showShare = true;
  }

  destinationTapped(d: ShareDestination): void {
    const item = this.shareItem;
    if (!item) {
      return;
    }
    const url = projectUrl(item, d);
    const enc = encodeURIComponent(url);
    switch (d) {
      case 'copyLink':
        pasteboard.getSystemPasteboard().setDataSync(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, url));
        this.getUIContext().animateTo({ duration: 250 }, () => {
          this.linkCopied = true;
        });
        setTimeout(() => {
          this.showShare = false;
        }, 2500);
        break;
      case 'messages':
        this.showShare = false;
        openUri('sms:?body=' + enc);
        break;
      case 'whatsApp':
        openUri('whatsapp://send?text=' + enc);
        break;
      case 'email':
        openUri('mailto:?body=' + enc);
        break;
      case 'x':
        openUri('https://x.com/intent/tweet?text=' + enc);
        break;
      case 'facebookFeed':
        openUri('https://www.facebook.com/sharer/sharer.php?u=' + enc);
        break;
      case 'facebookStories':
        this.showShare = false;
        openUri('facebook-stories://share');
        break;
      case 'instagramStories':
        openUri('instagram-stories://share');
        break;
      default:
        const data = new systemShare.SharedData({ utd: utd.UniformDataType.HYPERLINK, content: url });
        new systemShare.ShareController(data).show(abilityContext(), {
          previewMode: systemShare.SharePreviewMode.DEFAULT,
          selectionMode: systemShare.SelectionMode.SINGLE
        }).catch(() => {
        });
    }
  }

  @Builder
  shareSheet() {
    Stack({ alignContent: Alignment.Top }) {
      Image($r('app.media.img_share_background_swirl')).width('100%').height('100%').objectFit(ImageFit.Cover)
      if (this.shareItem) {
        Column() {
          Text(S('dashboard.accessibility_label_share_project'))
            .attributeModifier(T(17, FontWeight.Medium, Color.Black))
            .padding({ top: 20, bottom: 16 })
          Column({ space: 32 }) {
            Image(this.shareItem.videoPreviewImageURL).width('100%').aspectRatio(16 / 9).objectFit(ImageFit.Cover)
              .clip(true)
            Column({ space: 8 }) {
              Text(this.shareItem.title).attributeModifier(T(15, FontWeight.Bold, $r('app.color.kds_Text_constantPrimary')))
                .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(this.shareItem.creator).attributeModifier(T(12, FontWeight.Regular,
                $r('app.color.kds_Text_constantPrimary')))
            }.alignItems(HorizontalAlign.Start).width('100%')
            Image($r('app.media.img_share_kickstarter_wordmark')).objectFit(ImageFit.Contain)
              .width('100%')
          }
          .padding(12)
          .backgroundColor(Color.White)
          .borderRadius(12)
          .margin({ left: 38, right: 38 })
          if (this.linkCopied) {
            Column({ space: 12 }) {
              Stack() {
                Circle().width(56).height(56).fill('#FAFAFA')
                SymbolGlyph($r('sys.symbol.checkmark')).fontSize(28).fontColor([Color.Black])
                  .symbolEffect(new BounceSymbolEffect(EffectScope.WHOLE, EffectDirection.UP), true)
              }
              Text(S('Link_copied_spread_the_word')).attributeModifier(T(15, FontWeight.Regular, Color.Black))
                .textAlign(TextAlign.Center)
            }
            .width('100%')
            .padding({ left: 38, right: 38, top: 47, bottom: 32 })
            .transition(TransitionEffect.OPACITY)
          } else {
            Grid() {
              ForEach(this.destinations, (d: ShareDestination) => {
                GridItem() {
                  Column({ space: 6 }) {
                    Stack() {
                      Circle().width(56).height(56).fill(Color.White)
                      if (d === 'copyLink' || d === 'x' || d === 'messages' || d === 'email' || d === 'more') {
                        Image(destinationIcon(d)).width(28).height(28).objectFit(ImageFit.Contain)
                          .fillColor($r('app.color.kds_Icon_dark'))
                      } else {
                        Image(destinationIcon(d)).width(d === 'instagramStories' ? 44 : 28)
                          .height(d === 'instagramStories' ? 44 : 28).objectFit(ImageFit.Contain)
                      }
                    }
                    Text(destinationLabel(d)).attributeModifier(T(11, FontWeight.Regular,
                      $r('app.color.kds_Text_constantPrimary')))
                      .maxLines(2).textAlign(TextAlign.Center).height(28)
                  }
                  .accessibilityGroup(true)
                  .accessibilityText(destinationLabel(d))
                  .onClick(() => this.destinationTapped(d))
                }
              }, (d: ShareDestination) => d)
            }
            .columnsTemplate('1fr 1fr 1fr 1fr')
            .columnsGap(24)
            .rowsGap(24)
            .padding({ left: 38, right: 38, top: 47, bottom: 32 })
          }
        }
        .width('100%')
      }
    }
    .backgroundColor($r('app.color.kds_Surface_highlight'))
    .width('100%')
    .height('100%')
  }

  build() {
    NavDestination() {
      Stack() {
        Swiper() {
          ForEach(this.items, (item: VideoFeedItem, i: number) => {
            VideoFeedCell({
              item: item,
              index: i,
              state: this.state,
              onClose: () => navStack.pop(),
              onShare: () => this.share(item),
              onMute: () => this.toggleMute()
            })
          }, (item: VideoFeedItem) => item.id)
        }
        .vertical(true)
        .loop(false)
        .indicator(false)
        .cachedCount(1)
        .effectMode(EdgeEffect.None)
        .width('100%')
        .height('100%')
        .onChange((i: number) => {
          this.state.current = i;
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Color.Black)
      .bindSheet($$this.showShare, this.shareSheet(), {
        height: SheetSize.LARGE,
        dragBar: true,
        showClose: false,
        backgroundColor: $r('app.color.kds_Surface_highlight'),
        onDisappear: () => {
          this.state.sharePresented = false;
        }
      })
    }
    .hideTitleBar(true)
    .backgroundColor(Color.Black)
    .systemBarStyle({ statusBarContentColor: '#FFFFFFFF' })
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
    .onShown(() => {
      this.state.visible = true;
      setFullScreen(true);
    })
    .onHidden(() => {
      this.state.visible = false;
      setFullScreen(false);
    })
  }
}

/** VideoFeedCell + VideoFeedOverlayView. */
@ComponentV2
struct VideoFeedCell {
  @Param item: VideoFeedItem = new VideoFeedItem();
  @Param index: number = 0;
  @Param state: FeedState = new FeedState();
  @Event onClose: () => void = () => {
  };
  @Event onShare: () => void = () => {
  };
  @Event onMute: () => void = () => {
  };
  @Local isPlaying: boolean = true;
  @Local isVideoReady: boolean = false;
  @Local hasFailed: boolean = false;
  @Local hasSaveFailed: boolean = false;
  @Local progress: number = 0;
  @Local scrubbing: boolean = false;
  @Local scrubProgress: number = 0;
  @Local animatedFunded: number = 0;
  private duration: number = 0;
  private barWidth: number = 0;
  private controller: VideoController = new VideoController();
  private failTimer: number = -1;

  isActive(): boolean {
    return this.state.current === this.index && this.state.visible && !this.state.sharePresented;
  }

  @Monitor('state.current', 'state.visible', 'state.sharePresented')
  onActive(): void {
    if (this.isActive()) {
      if (this.state.current === this.index) {
        this.isPlaying = true;
      }
      this.controller.start();
    } else {
      if (this.state.current !== this.index) {
        // didEndDisplaying: resetVideo()
        this.controller.setCurrentTime(0);
        this.isPlaying = true;
      } else {
        this.isPlaying = false;
      }
      this.controller.pause();
    }
  }

  aboutToAppear(): void {
    this.animatedFunded = 0;
    setTimeout(() => {
      this.getUIContext().animateTo({ duration: 1250, curve: Curve.EaseOut }, () => {
        this.animatedFunded = Math.min(this.item.percentFunded, 100) / 100;
      });
    }, 50);
    if (this.item.videoURL.length === 0) {
      this.hasFailed = true;
    }
  }

  aboutToDisappear(): void {
    clearTimeout(this.failTimer);
  }

  cellTapped(): void {
    if (!this.isVideoReady) {
      return;
    }
    if (this.isPlaying) {
      this.isPlaying = false;
      this.controller.pause();
    } else {
      this.isPlaying = true;
      this.controller.start();
    }
  }

  previewOpacity(): number {
    if (this.isVideoReady) {
      return 0;
    }
    return this.hasFailed || this.hasSaveFailed ? 0.35 : 1;
  }

  toggleSaved(): void {
    if (!app.loggedIn) {
      push(Routes.loginTout, 'videoFeed');
      return;
    }
  }

  @Builder
  pill(b: VideoFeedBadge) {
    Row({ space: 6 }) {
      if (b.type === 'projectWeLove') {
        Image($r('app.media.img_video_feed_heart_icon')).width(16).height(16)
      } else if (b.type === 'daysLeft') {
        Image($r('app.media.img_video_feed_clock_icon')).width(16).height(16)
      } else if (b.type === 'trending') {
        Image($r('app.media.img_video_feed_fire_icon')).width(16).height(16)
      }
      Text(b.text).attributeModifier(T(11, FontWeight.Bold, Color.White))
    }
    .padding({ left: 10, right: 10, top: 6, bottom: 6 })
    .backgroundColor('rgba(255,255,255,0.16)')
    .backgroundBlurStyle(BlurStyle.Thin)
    .border({ width: 1, color: 'rgba(255,255,255,0.25)', radius: 8 })
    .clip(true)
  }

  @Builder
  railButton(icon: Resource, label: string, a11y: string, action: () => void) {
    Column({ space: 2 }) {
      Button({ type: ButtonType.Normal }) {
        Image(icon).width(24).height(24).objectFit(ImageFit.Contain).fillColor(Color.White)
      }
      .backgroundColor(Color.Transparent).width(44).height(44)
      .accessibilityText(a11y)
      .onClick(action)
      if (label.length > 0) {
        Text(label).attributeModifier(T(12, FontWeight.Regular, Color.White))
      }
    }
  }

  @Builder
  fundedCircle() {
    Stack() {
      Circle().width(40).height(40).fillOpacity(0).stroke('rgba(255,255,255,0.3)').strokeWidth(6)
      Progress({ value: this.animatedFunded * 100, total: 100, type: ProgressType.Ring })
        .width(46).height(46)
        .color(Color.White)
        .backgroundColor(Color.Transparent)
        .style({ strokeWidth: 6, shadow: false, enableScanEffect: false })
      if (this.item.percentFunded >= 100) {
        Image($r('app.media.img_video_feed_checkmark_icon')).width(18).height(18).fillColor(Color.White)
          .objectFit(ImageFit.Contain)
      } else {
        Text(String(this.item.percentFunded)).attributeModifier(T(12, FontWeight.Bold, Color.White))
          .maxLines(1).minFontSize(8).maxFontSize(12)
      }
    }
    .width(46).height(46)
    .accessibilityGroup(true)
    .accessibilityText(S('Funded_percentage'))
  }

  @Builder
  progressBar() {
    Stack({ alignContent: Alignment.Start }) {
      Row().width('100%').height(this.scrubbing ? 6 : 4).borderRadius(3).backgroundColor('rgba(255,255,255,0.3)')
      Row().width(((this.scrubbing ? this.scrubProgress : this.progress) * 100) + '%')
        .height(this.scrubbing ? 6 : 4).borderRadius(3).backgroundColor(Color.White)
    }
    .width('100%')
    .height(20)
    .onAreaChange((o: Area, n: Area) => {
      this.barWidth = Number(n.width);
    })
    .onClick((e: ClickEvent) => {
      if (this.duration > 0 && this.barWidth > 0) {
        const p = Math.min(Math.max(e.x / this.barWidth, 0), 1);
        this.controller.setCurrentTime(p * this.duration, SeekMode.Accurate);
        this.progress = p;
      }
    })
    .gesture(PanGesture({ direction: PanDirection.Horizontal, distance: 1 })
      .onActionStart((e: GestureEvent) => {
        this.scrubbing = true;
        this.controller.pause();
      })
      .onActionUpdate((e: GestureEvent) => {
        const w = Number(e.target.area.width);
        const x = e.fingerList.length > 0 ? e.fingerList[0].localX : 0;
        this.scrubProgress = Math.min(Math.max(x / w, 0), 1);
      })
      .onActionEnd(() => {
        if (this.duration > 0) {
          this.controller.setCurrentTime(this.scrubProgress * this.duration, SeekMode.Accurate);
          this.progress = this.scrubProgress;
        }
        if (this.isPlaying) {
          this.controller.start();
        }
        this.scrubbing = false;
      }))
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Video({ src: this.item.videoURL, controller: this.controller })
        .width('100%').height('100%')
        .objectFit(ImageFit.Cover)
        .controls(false)
        .autoPlay(false)
        .loop(true)
        .muted(this.state.isMuted)
        .hitTestBehavior(HitTestMode.None)
        .onPrepared((e) => {
          this.duration = e.duration;
          if (this.isActive()) {
            this.controller.start();
          }
        })
        .onUpdate((e) => {
          if (e.time > 0 && !this.isVideoReady) {
            this.isVideoReady = true;
          }
          if (this.duration > 0 && !this.scrubbing) {
            this.progress = Math.min(e.time / this.duration, 1);
          }
        })
        .onError(() => {
          this.hasFailed = true;
        })
      Image(this.item.videoPreviewImageURL).width('100%').height('100%').objectFit(ImageFit.Cover)
        .opacity(this.previewOpacity())
        .animation({ duration: 300, curve: Curve.EaseInOut })
        .hitTestBehavior(HitTestMode.None)
        .accessibilityLevel('no')
      // Top gradient.
      Column()
        .width('100%').height(300)
        .linearGradient({ direction: GradientDirection.Bottom, colors: [['rgba(0,0,0,0.2)', 0], ['rgba(0,0,0,0)', 1]] })
        .position({ x: 0, y: 0 })
        .hitTestBehavior(HitTestMode.None)
      // Bottom content with its gradient.
      Column({ space: 20 }) {
        Column({ space: 12 }) {
          Button({ type: ButtonType.Circle }) {
            Image(this.item.creatorImageURL).width(44).height(44).borderRadius(22).objectFit(ImageFit.Cover)
              .alt($r('app.media.img_avatar_placeholder'))
          }
          .width(44).height(44).backgroundColor(Color.White)
          .accessibilityText(S('Creator'))
          .onClick(() => push(Routes.creator, new ProjectWebParam('creator', this.item.projectURL, true)))
          this.railButton(this.item.isSaved ? $r('app.media.img_video_feed_saved_filled_icon') :
            $r('app.media.img_video_feed_saved_icon'), this.item.formattedWatchesCount, S('Save'),
            () => this.toggleSaved())
          this.railButton($r('app.media.img_video_feed_share_icon'), this.item.formattedSharesCount, S('Share'),
            () => this.onShare())
        }
        .width(44)
        .alignSelf(ItemAlign.End)

        Column({ space: 8 }) {
          if (this.item.badges.length > 0) {
            Row({ space: 8 }) {
              ForEach(this.item.badges, (b: VideoFeedBadge) => {
                this.pill(b)
              }, (b: VideoFeedBadge) => b.text)
            }
            .accessibilityGroup(true)
            .accessibilityText(this.item.badges.map((b: VideoFeedBadge) => b.text).join(', '))
          }
          Row({ space: 8 }) {
            Column({ space: 8 }) {
              Text(this.item.title).attributeModifier(T(16, FontWeight.Medium, Color.White)).maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(this.item.statsText).attributeModifier(T(12, FontWeight.Regular, Color.White))
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            this.fundedCircle()
          }
          .alignItems(VerticalAlign.Top)
          .width('100%')
          Button({ type: ButtonType.Capsule, stateEffect: true }) {
            Text(S('Back_this_project')).attributeModifier(T(16, FontWeight.Regular, Color.White))
          }
          .width('100%')
          .height(40)
          .backgroundColor(Color.Transparent)
          .border({ width: 1, color: 'rgba(255,255,255,0.9)', radius: 20 })
          .margin({ top: 16 })
          .onClick(() => {
            this.isPlaying = false;
            this.controller.pause();
            push(Routes.project, this.item.slug);
          })
          Column() {
            this.progressBar()
          }.margin({ top: 16 }).width('100%')
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
      }
      .padding({ left: 14, right: 14, bottom: 12 + 37 })
      .width('100%')
      .linearGradient({
        direction: GradientDirection.Bottom,
        colors: [['rgba(0,0,0,0)', 0.16], ['rgba(0,0,0,0.55)', 0.7]]
      })
      // Close.
      Button({ type: ButtonType.Normal }) {
        Image($r('app.media.img_video_feed_close_icon')).width(24).height(24).fillColor(Color.White)
          .objectFit(ImageFit.Contain)
      }
      .backgroundColor(Color.Transparent)
      .width(44).height(44)
      .position({ x: 14, y: 60 })
      .accessibilityText(S('accessibility.discovery.buttons.close'))
      .onClick(() => this.onClose())
      // Play and mute.
      Column({ space: 12 }) {
        Button({ type: ButtonType.Circle }) {
          Image($r('app.media.img_video_feed_play_icon')).width(33).height(33).fillColor(Color.White)
            .objectFit(ImageFit.Contain).offset({ x: 2 })
        }
        .width(62).height(62)
        .backgroundColor('rgba(255,255,255,0.12)')
        .backgroundBlurStyle(BlurStyle.Thin)
        .border({ width: 1, color: 'rgba(255,255,255,0.5)', radius: 31 })
        .accessibilityText(S('Play'))
        .onClick(() => {
          this.isPlaying = true;
          this.controller.start();
        })
        Button({ type: ButtonType.Circle }) {
          Image(this.state.isMuted ? $r('app.media.img_video_feed_volume_off') :
            $r('app.media.img_video_feed_volume_on')).width(16).height(16).fillColor(Color.White)
            .objectFit(ImageFit.Contain)
        }
        .width(32).height(32)
        .backgroundColor('rgba(255,255,255,0.12)')
        .backgroundBlurStyle(BlurStyle.Thin)
        .border({ width: 1, color: 'rgba(255,255,255,0.5)', radius: 16 })
        .onClick(() => this.onMute())
      }
      .position({ x: '50%', y: '50%' })
      .markAnchor({ x: 31, y: 31 + 75 - 22 })
      .opacity(this.isVideoReady && !this.isPlaying && !this.hasFailed ? 1 : 0)
      .enabled(this.isVideoReady && !this.isPlaying && !this.hasFailed)
      .animation({ duration: 150, curve: Curve.EaseInOut })
      // Toasts.
      Column({ space: 8 }) {
        if (this.hasSaveFailed) {
          this.toast(S('Something_went_wrong_please_try_again'))
        }
        if (this.hasFailed) {
          this.toast(S('Couldnt_load_video'))
        }
      }
      .position({ x: 16, y: 60 + 44 + 8 })
      .width('calc(100% - 32vp)')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black)
    .onClick(() => this.cellTapped())
  }

  @Builder
  toast(message: string) {
    Text(message).attributeModifier(T(15, FontWeight.Regular, Color.White))
      .width('100%').height(56).textAlign(TextAlign.Center)
      .padding({ left: 16, right: 16 })
      .backgroundColor('rgba(32,32,32,0.95)')
      .border({ width: 1, color: 'rgba(255,255,255,0.35)', radius: 12 })
      .transition(TransitionEffect.move(TransitionEdge.TOP).combine(TransitionEffect.OPACITY))
  }
}
