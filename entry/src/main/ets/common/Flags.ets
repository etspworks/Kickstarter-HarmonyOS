import { statsigClient } from '../api/Statsig';
import { Prefs } from './Prefs';

/** RemoteConfigFeature of the source (keys and descriptions). */
export class RemoteConfigFeature {
  static readonly bypassPledgeManagerDecisionPolicy = 'bypass_pledge_manager_decision_policy';
  static readonly useKeychainForOAuthToken = 'use_keychain_for_oauth_token';
  static readonly floatingTabBar = 'floating_tab_bar';
  static readonly pledgedProjectsOverviewV2Enabled = 'pledged_projects_overview_v2';
  static readonly pledgedProjectsOverviewV4Enabled = 'pledged_projects_overview_v4';

  static readonly all: string[] = [
    RemoteConfigFeature.bypassPledgeManagerDecisionPolicy,
    RemoteConfigFeature.useKeychainForOAuthToken,
    RemoteConfigFeature.floatingTabBar,
    RemoteConfigFeature.pledgedProjectsOverviewV2Enabled,
    RemoteConfigFeature.pledgedProjectsOverviewV4Enabled
  ];

  static description(f: string): string {
    switch (f) {
      case RemoteConfigFeature.bypassPledgeManagerDecisionPolicy:
        return 'Bypass Pledge Manager Decision Policy';
      case RemoteConfigFeature.useKeychainForOAuthToken:
        return 'Use Keychain for OAuth token';
      case RemoteConfigFeature.floatingTabBar:
        return 'Floating Tab Bar';
      case RemoteConfigFeature.pledgedProjectsOverviewV2Enabled:
        return 'Pledged Projects Overview V2';
      default:
        return 'Pledged Projects Overview V3, V4';
    }
  }
}

/** Experimentation.StatsigFeature of the source. */
export class StatsigFeature {
  static readonly projectStoryRichText = 'project_story_rich_text';
  static readonly videoFeed = 'video_feed';
  static readonly all: string[] = [StatsigFeature.projectStoryRichText, StatsigFeature.videoFeed];

  static description(f: string): string {
    return f === StatsigFeature.videoFeed ? 'Video Feed' : 'Project Story Rich Text';
  }
}

// UserDefaults keys (AppKeys.remoteConfigFeatureFlags / statsigFeatureFlags), a [String: Bool] dictionary each.
const REMOTE_KEY = 'com.kickstarter.KeyValueStoreType.remoteConfigFeatureFlags';
const STATSIG_KEY = 'com.kickstarter.KeyValueStoreType.statsigFeatureFlags';

function readDict(key: string): Record<string, boolean> {
  const s = Prefs.str(key);
  if (!s) {
    return {};
  }
  try {
    return JSON.parse(s) as Record<string, boolean>;
  } catch (e) {
    return {};
  }
}

function writeDict(key: string, k: string, v: boolean): void {
  const d = readDict(key);
  d[k] = v;
  Prefs.set(key, JSON.stringify(d));
}

/**
 * featureEnabled(feature:) of the source: a user-defaults override first, then the Remote Config / Statsig
 * client. Neither client exists without the app's Firebase / Statsig keys (withheld), so the fallback is false,
 * as in the original Debug build.
 */
export function remoteFeatureEnabled(f: string): boolean {
  return readDict(REMOTE_KEY)[f] === true;
}

export function setRemoteFeatureEnabled(f: string, v: boolean): void {
  writeDict(REMOTE_KEY, f, v);
}

export function statsigFeatureEnabled(f: string): boolean {
  // StatsigFeature.isEnabled: the user-defaults override, else the Statsig client's gate.
  const v = readDict(STATSIG_KEY)[f];
  if (v !== undefined) {
    return v === true;
  }
  return statsigClient().checkGate(f) === true;
}

export function setStatsigFeatureEnabled(f: string, v: boolean): void {
  writeDict(STATSIG_KEY, f, v);
}

export function featureFloatingTabBarEnabled(): boolean {
  return remoteFeatureEnabled(RemoteConfigFeature.floatingTabBar);
}

export function featureVideoFeedEnabled(): boolean {
  return statsigFeatureEnabled(StatsigFeature.videoFeed);
}

export function featureProjectStoryRichTextEnabled(): boolean {
  return statsigFeatureEnabled(StatsigFeature.projectStoryRichText);
}
