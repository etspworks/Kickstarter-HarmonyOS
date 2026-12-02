import { S, appLanguage, safeInsets } from '../common/Res';
import { T } from '../common/Styles';
import { Prefs, AppKeys } from '../common/Prefs';
import { LottieView } from '../lottie/Lottie';
import { requestTracking, shouldRequestTracking, tracking, notificationsAuthorized,
  requestNotifications } from '../common/Tracking';

type OnboardingItemType = 'welcome' | 'saveProjects' | 'allowTracking' | 'enableNotifications' | 'loginSignUp';

class OnboardingItem {
  title: string;
  subtitle: string;
  type: OnboardingItemType;
  lottie: string;

  constructor(title: string, subtitle: string, type: OnboardingItemType, lottie: string) {
    this.title = title;
    this.subtitle = subtitle;
    this.type = type;
    this.lottie = lottie;
  }
}

const SHIPPED: Record<string, string[]> = {
  'onboarding-flow-welcome': ['en', 'de', 'es', 'fr', 'ja'],
  'onboarding-flow-save-projects': ['en', 'de', 'es', 'fr', 'ja'],
  'onboarding-flow-activity-tracking': ['en'],
  'onboarding-flow-enable-notifications': ['en', 'de', 'es', 'fr', 'ja'],
  'onboarding-flow-login-signup': ['en', 'de', 'es', 'fr', 'ja']
};

/** localizedOnboardingLottieFile(for:in:) */
function lottieFile(base: string): string {
  const lang = appLanguage();
  const langs = SHIPPED[base] ?? ['en'];
  return 'lottie/' + base + '-' + (langs.indexOf(lang) >= 0 ? lang : 'en') + '.json';
}

function allItems(): OnboardingItem[] {
  return [
    new OnboardingItem(S('onboarding.welcome_to_kickstarter.title'), S('onboarding.welcome_to_kickstarter.subtitle'),
      'welcome', lottieFile('onboarding-flow-welcome')),
    new OnboardingItem(S('onboarding.save_projects_for_later.title'), S('onboarding.save_projects_for_later.subtitle'),
      'saveProjects', lottieFile('onboarding-flow-save-projects')),
    new OnboardingItem(S('onboarding.personalize_your_experience.title'),
      S('onboarding.personalize_your_experience.subtitle'), 'allowTracking',
      lottieFile('onboarding-flow-activity-tracking')),
    new OnboardingItem(S('onboarding.stay_in_the_know.title'), S('onboarding.stay_in_the_know.subtitle'),
      'enableNotifications', lottieFile('onboarding-flow-enable-notifications')),
    new OnboardingItem(S('onboarding.join_the_community.title'), S('onboarding.join_the_community.subtitle'),
      'loginSignUp', lottieFile('onboarding-flow-login-signup'))
  ];
}

// OnboardingStyles: light colours only (the flow ignores dark mode).
const BG = '#06E584'; // green_04
const BAR_TINT = '#037242'; // green_06
const DURATION = 350;

function a11yLabel(t: OnboardingItemType): string {
  switch (t) {
    case 'enableNotifications':
      return S('Get_notified');
    case 'allowTracking':
      return S('Allow_tracking');
    case 'loginSignUp':
      return S('Sign_up_or_log_in');
    default:
      return S('project.checkout.navigation.next');
  }
}

/** OnboardingView */
@ComponentV2
export struct OnboardingView {
  @Event onClose: () => void = () => {
  };
  @Event onLogin: () => void = () => {
  };
  @Local currentIndex: number = 0;
  @Local insets: number[] = [0, 0];

  aboutToAppear(): void {
    this.insets = safeInsets(this.getUIContext());
  }
  private items: OnboardingItem[] = allItems();

  progress(): number {
    return (this.currentIndex + 1) / this.items.length;
  }

  goToNextItem(): void {
    if (this.currentIndex >= this.items.length - 1) {
      return;
    }
    this.getUIContext().animateTo({ duration: DURATION, curve: Curve.EaseInOut }, () => {
      this.currentIndex += 1;
    });
  }

  hasSeenOnboarding(): void {
    Prefs.set(AppKeys.hasSeenOnboarding, true);
  }

  handleClose(): void {
    this.hasSeenOnboarding();
    this.onClose();
  }

  async handlePrimaryTap(item: OnboardingItem): Promise<void> {
    switch (item.type) {
      case 'welcome':
      case 'saveProjects':
        this.goToNextItem();
        break;
      case 'enableNotifications':
        // Already authorized: nothing happens, as in the source.
        if (!notificationsAuthorized()) {
          await requestNotifications();
          this.goToNextItem();
        }
        break;
      case 'allowTracking':
        if (tracking.advertisingIdentifier === undefined && shouldRequestTracking()) {
          await requestTracking();
          this.goToNextItem();
        }
        break;
      case 'loginSignUp':
        this.hasSeenOnboarding();
        this.onLogin();
        break;
    }
  }

  @Builder
  progressBar() {
    Row({ space: 8 }) {
      Stack({ alignContent: Alignment.Start }) {
        Column().width('100%').height(8).backgroundColor(Color.White)
        Column()
          .width((this.progress() * 100) + '%')
          .height(8)
          .backgroundColor(BAR_TINT)
          .animation({ duration: DURATION, curve: Curve.EaseInOut })
      }
      .layoutWeight(1)
      .height(8)
      .borderRadius(20)
      .clip(true)
      .accessibilityText('Progress')
      .accessibilityGroup(true)

      Image($r('app.media.img_close_icon_no_background'))
        .width(32).height(32).objectFit(ImageFit.Contain).fillColor(Color.Black)
        .padding(8)
        .accessibilityText('FPO: Close onboarding modal.')
        .accessibilityDescription('FPO: Closes the onboarding view.')
        .onClick(() => this.handleClose())
    }
    .padding({ top: 20, left: 20, right: 20 })
    .width('100%')
  }

  @Builder
  cta(item: OnboardingItem) {
    Column({ space: 12 }) {
      Button({ type: ButtonType.Normal }) {
        Text(item.type === 'loginSignUp' ? S('Sign_up_or_log_in') : S('project.checkout.navigation.next'))
          .attributeModifier(T(18, FontWeight.Bold, Color.White))
      }
      .width('100%')
      .height(52)
      .borderRadius(12)
      .backgroundColor(Color.Black)
      .accessibilityText(a11yLabel(item.type))
      .accessibilityDescription(a11yLabel(item.type))
      .onClick(() => {
        this.handlePrimaryTap(item);
      })

      if (item.type === 'loginSignUp') {
        Button({ type: ButtonType.Normal }) {
          Text(S('Explore_the_app')).attributeModifier(T(18, FontWeight.Bold, Color.Black))
        }
        .width('100%')
        .height(46)
        .backgroundColor(Color.Transparent)
        .onClick(() => this.handleClose())
      } else {
        Column().width('100%').height(46)
      }
    }
    .padding({ left: 40, right: 40 })
    .width('100%')
  }

  @Builder
  itemView(item: OnboardingItem) {
    Column() {
      Scroll() {
        Column() {
          Column({ space: 12 }) {
            Text(item.title)
              .attributeModifier(T(25, FontWeight.Bold, Color.Black))
              .textAlign(TextAlign.Center)
              .width('100%')
              .accessibilityText(a11yLabel(item.type))
            Text(item.subtitle)
              .attributeModifier(T(18, FontWeight.Regular, Color.Black))
              .textAlign(TextAlign.Center)
              .width('100%')
              .accessibilityText(a11yLabel(item.type))
          }
          .padding({ left: 20, right: 20 })

          LottieView({ rawPath: item.lottie })
            .width('100%')
            .height(387)
            .margin({ top: 16 })
            .accessibilityLevel('no')
        }
        .width('100%')
      }
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
      .padding({ top: 4 })
      .layoutWeight(1)

      this.cta(item)
    }
    .width('100%')
    .height('100%')
  }

  build() {
    Stack() {
      Image($r('app.media.img_onboarding_squiggle_background'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Contain)
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        .accessibilityLevel('no')
      Column() {
        this.progressBar()
        Stack() {
          ForEach(this.items, (item: OnboardingItem, index: number) => {
            if (index === this.currentIndex) {
              Column() {
                this.itemView(item)
              }
              .transition(TransitionEffect.asymmetric(
                  TransitionEffect.move(TransitionEdge.END).combine(TransitionEffect.OPACITY),
                  TransitionEffect.move(TransitionEdge.START).combine(TransitionEffect.OPACITY)
                ).animation({ duration: DURATION, curve: Curve.EaseInOut }))
            }
          }, (item: OnboardingItem, index: number) => item.type)
        }
        .layoutWeight(1)
      }
      .padding({ top: 16 + this.insets[0], bottom: this.insets[1] })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(BG)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
