import { app, AppState } from '../common/AppState';
import { navStack, Routes } from '../common/Nav';
import { S } from '../common/Res';
import { T } from '../common/Styles';
import { ExploreView } from '../views/Explore';
import { ActivityView } from '../views/Activity';
import { LoginToutTab, LoginToutBuilder } from '../views/LoginTout';
import { HelpWebBuilder } from '../views/Help';
import { WebLoginBuilder } from '../views/WebLogin';
import { BetaToolsBuilder } from '../views/BetaTools';
import { SearchView } from '../views/Search';
import { WebBridgeView } from '../api/WebBridge';
import { ProjectPageBuilder } from '../views/ProjectPage';
import { CommentsBuilder, RepliesBuilder } from '../views/Comments';
import { WebPageBuilder } from '../views/WebPage';
import { RewardsBuilder } from '../views/Pledge';
import { BonusSupportBuilder } from '../views/PledgeAddOns';
import { CheckoutBuilder } from '../views/PledgeCheckout';
import { ProjectWebBuilder } from '../views/ProjectWeb';
import { VideoFeedBuilder } from '../views/VideoFeed';
import { OnboardingView } from '../views/Onboarding';
import { MessageBanner } from '../components/MessageBanner';
import { handleDeepLink } from '../common/DeepLink';
import { facebookRedirect } from '../views/LoginTout';
import { featureVideoFeedEnabled } from '../common/Flags';

class TabInfo {
  title: string;
  icon: Resource;
  selectedIcon: Resource;
  a11y: string;

  constructor(title: string, icon: Resource, selectedIcon: Resource, a11y: string) {
    this.title = title;
    this.icon = icon;
    this.selectedIcon = selectedIcon;
    this.a11y = a11y;
  }
}

@Entry
@ComponentV2
struct Index {
  private tabs: TabsController = new TabsController();
  @Local atRoot: boolean = true;

  @Local appState: AppState = app;

  @Monitor('appState.pendingUri')
  onUri(): void {
    this.openUri();
  }

  @Monitor('appState.selectedTab')
  onTab(): void {
    this.tabs.changeIndex(app.selectedTab);
  }

  openUri(): void {
    const uri = app.pendingUri;
    if (uri.length === 0) {
      return;
    }
    app.pendingUri = '';
    if (uri.startsWith('fb69103156693:')) {
      facebookRedirect(this.getUIContext(), uri);
    } else {
      handleDeepLink(uri);
    }
  }

  aboutToAppear(): void {
    setTimeout(() => this.openUri(), 300);
    navStack.setInterception({
      didShow: () => {
        this.atRoot = navStack.size() === 0;
        if (this.atRoot) {
          app.videoFeedEnabled = featureVideoFeedEnabled();
        }
      }
    });
  }

  @Builder
  routes(name: string, param: Object) {
    if (name === Routes.loginTout) {
      LoginToutBuilder(name, param)
    } else if (name === Routes.helpWeb) {
      HelpWebBuilder(name, param)
    } else if (name === Routes.webLogin) {
      WebLoginBuilder(name, param)
    } else if (name === Routes.betaTools || name.startsWith('Beta')) {
      BetaToolsBuilder(name, param)
    } else if (name === Routes.project) {
      ProjectPageBuilder(name, param)
    } else if (name === Routes.comments) {
      CommentsBuilder(name, param)
    } else if (name === Routes.replies) {
      RepliesBuilder(name, param)
    } else if (name === Routes.updates || name === Routes.creator) {
      ProjectWebBuilder(name, param)
    } else if (name === Routes.rewards) {
      RewardsBuilder(name, param)
    } else if (name === Routes.bonusSupport) {
      BonusSupportBuilder(name, param)
    } else if (name === Routes.checkout) {
      CheckoutBuilder(name, param)
    } else if (name === Routes.videoFeed) {
      VideoFeedBuilder(name, param)
    } else if (name === Routes.web) {
      WebPageBuilder(name, param)
    }
  }

  tabInfo(i: number): TabInfo {
    switch (i) {
      case 0:
        return new TabInfo(S('Explore'), $r('app.media.img_tabbar_icon_home'),
          $r('app.media.img_tabbar_icon_home_selected'), S('Explore'));
      case 1:
        return new TabInfo(S('tabbar.activity'), $r('app.media.img_tabbar_icon_activity'),
          $r('app.media.img_tabbar_icon_activity_selected'), S('tabbar.activity'));
      case 2:
        return new TabInfo(S('tabbar.search'), $r('app.media.img_tabbar_icon_search'),
          $r('app.media.img_tabbar_icon_search_selected'), S('tabbar.search'));
      default:
        return new TabInfo(S('tabbar.profile'), $r('app.media.img_tabbar_icon_profile_logged_out'),
          $r('app.media.img_tabbar_icon_profile_selected'),
          app.loggedIn ? S('tabbar.profile') : S('tabbar.login'));
    }
  }

  @Builder
  tabBar(i: number) {
    Column({ space: 3 }) {
      Image(app.selectedTab === i ? this.tabInfo(i).selectedIcon : this.tabInfo(i).icon)
        .width(26).height(26).objectFit(ImageFit.Contain)
        .fillColor(app.selectedTab === i ? $r('app.color.kds_legacy_ksr_create_700') :
        $r('app.color.kds_Text_primary'))
      Text(this.tabInfo(i).title)
        .attributeModifier(T(11, FontWeight.Medium, app.selectedTab === i ? $r('app.color.kds_legacy_ksr_create_700') :
        $r('app.color.kds_Text_primary')))
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
    .accessibilityGroup(true)
    .accessibilityText(this.tabInfo(i).a11y)
  }

  /** FloatingTabBar: a centred white pill with icons only (Explore, Search, Profile). */
  @Builder
  floatingBar() {
    Row() {
      ForEach([0, 2, 3], (i: number) => {
        Button({ type: ButtonType.Capsule }) {
          Image(i === 0 ? $r('app.media.img_floating_tabbar_icon_home') :
            (i === 2 ? $r('app.media.img_floating_tabbar_icon_search') :
            $r('app.media.img_floating_tabbar_icon_profile')))
            .width(24).height(24).objectFit(ImageFit.Contain)
            .fillColor(app.selectedTab === i ? $r('app.color.kds_Icon_dark') : $r('app.color.kds_Icon_default'))
        }
        .backgroundColor(app.selectedTab === i ? 'rgba(120,110,100,0.12)' : Color.Transparent)
        .width(88).height(52)
        .accessibilityText(this.tabInfo(i).a11y)
        .onClick(() => {
          if (app.selectedTab === i) {
            app.scrollToTopTick++;
          }
          app.selectedTab = i;
          this.tabs.changeIndex(i);
        })
      }, (i: number) => i.toString())
    }
    .width(274)
    .height(62)
    .justifyContent(FlexAlign.SpaceBetween)
    .padding({ left: 4, right: 4 })
    .borderRadius(31)
    .backgroundColor($r('app.color.kds_Elevation_Surface_raised'))
    .opacity(0.94)
    .shadow({ radius: 28, color: 'rgba(0,0,0,0.12)', offsetY: 8 })
    .margin({ bottom: 21 })
  }

  @Builder
  onboarding() {
    OnboardingView({
      onClose: () => {
        app.showOnboarding = false;
      },
      onLogin: () => {
        // goToLoginWithIntent(.onboarding): dismiss onboarding, then present the login tout.
        app.showOnboarding = false;
        navStack.pushPath({ name: Routes.loginTout, param: 'onboarding' });
      }
    })
  }

  build() {
    Stack() {
    WebBridgeView()
    Navigation(navStack) {
      Tabs({ barPosition: BarPosition.End, controller: this.tabs, index: app.selectedTab }) {
        TabContent() {
          ExploreView()
        }.tabBar(this.tabBar(0))

        TabContent() {
          ActivityView()
        }.tabBar(this.tabBar(1))

        TabContent() {
          SearchView({ scrollTick: app.selectedTab === 2 ? app.scrollToTopTick : 0 })
        }.tabBar(this.tabBar(2))

        TabContent() {
          if (app.loggedIn) {
            Column()
          } else {
            LoginToutTab()
          }
        }.tabBar(this.tabBar(3))
      }
      .scrollable(false)
      .animationDuration(0)
      .barHeight(app.filtersOpen || app.floatingTabBar ? 0 : 60)
      .barBackgroundColor($r('app.color.kds_legacy_ksr_white'))
      .divider(app.floatingTabBar ? null : { strokeWidth: 0.5, color: $r('app.color.kds_legacy_ksr_support_300') })
      .expandSafeArea(app.floatingTabBar ? [SafeAreaType.SYSTEM] : [], [SafeAreaEdge.BOTTOM])
      .onTabBarClick((i: number) => {
        if (app.selectedTab === i) {
          app.scrollToTopTick++;
        }
      })
      .onChange((i: number) => {
        app.selectedTab = i;
      })
    }
    .hideTitleBar(true)
    .hideToolBar(true)
    .mode(NavigationMode.Stack)
    .navDestination(this.routes)
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
    if (app.floatingTabBar && !app.filtersOpen && this.atRoot) {
      this.floatingBar()
    }
    MessageBanner()
      .margin({ bottom: this.atRoot ? (app.floatingTabBar ? 83 : 60) : 0 })
    }
    .alignContent(Alignment.Bottom)
    .bindContentCover(app.showOnboarding, this.onboarding(), { modalTransition: ModalTransition.DEFAULT })
  }
}
