import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

/** UserDefaults keys of the source (AppKeys). */
export class AppKeys {
  static readonly closedFacebookConnectInActivity = 'com.kickstarter.KeyValueStoreType.closedFacebookConnectInActivity';
  static readonly closedFindFriendsInActivity = 'com.kickstarter.KeyValueStoreType.closedFindFriendsInActivity';
  static readonly deniedNotificationContexts = 'com.kickstarter.KeyValueStoreType.deniedNotificationContexts';
  static readonly favoriteCategoryIds = 'favorite_category_ids';
  static readonly hasSeenFavoriteCategoryAlert = 'com.kickstarter.KeyValueStoreType.hasSeenFavoriteCategoryAlert';
  static readonly hasSeenOnboarding = 'com.kickstarter.KeyValueStoreType.hasSeenOnboarding';
  static readonly hasSeenSaveProjectAlert = 'com.kickstarter.KeyValueStoreType.hasSeenSaveProjectAlert';
  static readonly lastSeenActivitySampleId = 'com.kickstarter.KeyValueStoreType.lastSeenActivitySampleId';
  static readonly seenAppRating = 'com.kickstarter.KeyValueStoreType.hasSeenAppRating';
  static readonly seenGamesNewsletter = 'com.kickstarter.KeyValueStoreType.hasSeenGamesNewsletter';
  static readonly deviceIdentifier = 'com.kickstarter.deviceIdentifier';
  static readonly attStatus = 'com.kickstarter.appTrackingStatus';
  static readonly pushAsked = 'com.kickstarter.pushPermissionAsked';
  // Session (the source keeps the oauth token in the Keychain/UserDefaults via AppEnvironment).
  static readonly oauthToken = 'com.kickstarter.AppEnvironment.oauthToken';
  static readonly currentUser = 'com.kickstarter.AppEnvironment.currentUser';
}

let store: preferences.Preferences | undefined = undefined;

export function initPrefs(ctx: common.Context): void {
  store = preferences.getPreferencesSync(ctx, { name: 'com.kickstarter.kickstarter' } as preferences.Options);
}

export class Prefs {
  static bool(key: string): boolean {
    return (store?.getSync(key, false) as boolean) ?? false;
  }

  static num(key: string): number {
    return (store?.getSync(key, 0) as number) ?? 0;
  }

  static str(key: string): string | undefined {
    const v = store?.getSync(key, '') as string;
    return v === '' ? undefined : v;
  }

  static set(key: string, value: preferences.ValueType): void {
    if (!store) {
      return;
    }
    store.putSync(key, value);
    store.flush();
  }

  static remove(key: string): void {
    if (!store) {
      return;
    }
    store.deleteSync(key);
    store.flush();
  }

  static numArray(key: string): number[] {
    const s = Prefs.str(key);
    if (!s) {
      return [];
    }
    try {
      return JSON.parse(s) as number[];
    } catch (e) {
      return [];
    }
  }

  static setNumArray(key: string, v: number[]): void {
    Prefs.set(key, JSON.stringify(v));
  }
}
