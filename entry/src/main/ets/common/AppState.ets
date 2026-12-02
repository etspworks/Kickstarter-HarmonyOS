import { util } from '@kit.ArkTS';
import { Prefs, AppKeys } from './Prefs';
import { featureFloatingTabBarEnabled, featureVideoFeedEnabled } from './Flags';

/** KsApi.Category (GraphQL). */
export class Category {
  id: string = '';          // GraphQL id ("Q2F0ZWdvcnktMQ==")
  name: string = '';
  analyticsName: string = '';
  parentId?: string;
  parentName?: string;
  totalProjectCount: number = 0;
  subcategories: Category[] = [];

  get isRoot(): boolean {
    return this.parentId === undefined;
  }

  get intId(): number {
    return decomposeId(this.id);
  }

  get rootId(): number {
    return this.parentId !== undefined ? decomposeId(this.parentId) : this.intId;
  }
}

/** Decodes a GraphQL id ("Category-12" in base64) into its integer id. */
export function decomposeId(id: string): number {
  try {
    const helper = new util.Base64Helper();
    const bytes = helper.decodeSync(id);
    const s = util.TextDecoder.create('utf-8').decodeToString(bytes);
    const parts = s.split('-');
    const n = parseInt(parts[parts.length - 1]);
    return isNaN(n) ? -1 : n;
  } catch (e) {
    const n = parseInt(id);
    return isNaN(n) ? -1 : n;
  }
}

export enum DiscoverySort {
  magic = 'magic',
  popular = 'popularity',
  newest = 'newest',
  endingSoon = 'end_date'
}

/** DiscoveryParams (only what the app's Explore uses). */
@ObservedV2
export class DiscoveryParams {
  @Trace category?: Category;
  @Trace staffPicks: boolean = false;
  @Trace starred: boolean = false;
  @Trace social: boolean = false;
  @Trace recommended: boolean = false;
  @Trace includePOTD: boolean = false;
  @Trace sort: DiscoverySort = DiscoverySort.magic;

  static defaults(): DiscoveryParams {
    return new DiscoveryParams();
  }

  key(): string {
    return [this.category?.id ?? '', this.staffPicks, this.starred, this.social, this.recommended].join('|');
  }
}

export type MessageBannerType = 'success' | 'error' | 'info';

/** A message banner to show (MessageBannerViewController.showBanner(with:message:)). */
export class BannerData {
  type: MessageBannerType;
  message: string;
  stamp: number;

  constructor(type: MessageBannerType, message: string) {
    this.type = type;
    this.message = message;
    this.stamp = Date.now();
  }
}

/** Global app state (AppEnvironment.current in the source). */
@ObservedV2
export class AppState {
  @Trace loggedIn: boolean = false;
  @Trace selectedTab: number = 0;
  @Trace showOnboarding: boolean = false;
  @Trace exploreParams: DiscoveryParams = DiscoveryParams.defaults();
  @Trace scrollToTopTick: number = 0;
  @Trace rootCategories: Category[] = [];
  @Trace filtersOpen: boolean = false;
  @Trace exploreLabelHidden: boolean = false;
  @Trace userId?: string;
  /** RootViewModel.floatingTabBarEnabled (read when the root loads). */
  @Trace floatingTabBar: boolean = false;
  /** Statsig video_feed gate, re-read when Explore appears. */
  @Trace videoFeedEnabled: boolean = false;
  @Trace banner?: BannerData = undefined;
  /** A link the app was opened with (application(_:open:options:)). */
  @Trace pendingUri: string = '';

  showBanner(type: MessageBannerType, message: string): void {
    this.banner = new BannerData(type, message);
  }

  init(): void {
    this.loggedIn = Prefs.str(AppKeys.oauthToken) !== undefined;
    this.floatingTabBar = featureFloatingTabBarEnabled();
    this.videoFeedEnabled = featureVideoFeedEnabled();
  }
}

export const app: AppState = new AppState();
