import { statsigClient, StatsigUser } from '../api/Statsig';
import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { initRes, setMainWindow } from '../common/Res';
import { initPrefs } from '../common/Prefs';
import { initGraphQL } from '../api/Api';
import { app } from '../common/AppState';
import { Prefs, AppKeys } from '../common/Prefs';
import { notificationManager } from '@kit.NotificationKit';
import { PUSH_PARAM, handlePushPayload } from '../common/Push';
import { notificationsAuthorized, requestTracking, shouldRequestTracking, tracking,
  updateAdvertisingIdentifier } from '../common/Tracking';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    initRes(this.context);
    initPrefs(this.context);
    initGraphQL(this.context);
    app.init();
    updateAdvertisingIdentifier();
    // AppDelegate: StatsigWrapper(sdkKey:user:) initializes the Statsig client.
    statsigClient().reload(new StatsigUser());
    // triggerOnboardingFlow: push not authorized, tracking not determined and onboarding not seen yet.
    app.showOnboarding = !notificationsAuthorized() && shouldRequestTracking() &&
      !Prefs.bool(AppKeys.hasSeenOnboarding);
    if (want.uri) {
      app.pendingUri = want.uri;
    }
    this.shortcut(want);
    this.push(want);
  }

  /** A tapped notification (userNotificationCenter(_:didReceive:)). */
  push(want: Want): void {
    const payload = want.parameters?.[PUSH_PARAM] as string | undefined;
    if (payload) {
      setTimeout(() => handlePushPayload(payload), 300);
    }
  }

  /** performActionForShortcutItem: Projects We Love opens Explore filtered, Search opens the Search tab. */
  shortcut(want: Want): void {
    const t = want.parameters?.['shortcutType'] as string | undefined;
    if (t === 'projects_we_love') {
      app.pendingUri = 'ksr://www.kickstarter.com/discover?staff_picks=true';
    } else if (t === 'search') {
      app.pendingUri = 'ksr://www.kickstarter.com/search';
    }
  }

  /** requestATTrackingAuthorizationStatus: 1 s after becoming active, once onboarding was seen. */
  onForeground(): void {
    // applicationIconBadgeNumber = 0 on launch / entering the foreground when notifications are authorized.
    if (notificationsAuthorized()) {
      notificationManager.setBadgeNumber(0).catch(() => {
      });
    }
    setTimeout(() => {
      if (Prefs.bool(AppKeys.hasSeenOnboarding) && tracking.advertisingIdentifier === undefined &&
        shouldRequestTracking()) {
        requestTracking();
      }
    }, 1000);
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    if (want.uri) {
      app.pendingUri = want.uri;
    }
    this.shortcut(want);
    this.push(want);
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    try {
      setMainWindow(windowStage.getMainWindowSync());
    } catch (e) {
    }
    windowStage.loadContent('pages/Index', (err: BusinessError) => {
      if (err.code) {
        hilog.error(0x0000, 'App', 'loadContent failed, code: %{public}d', err.code);
        return;
      }
      try {
        windowStage.getMainWindowSync().getUIContext().getFont().registerFont({
          familyName: 'Inter',
          familySrc: $rawfile('fonts/Inter-VariableFont.ttf')
        });
      } catch (e) {
        hilog.error(0x0000, 'App', 'font failed');
      }
    });
  }
}
