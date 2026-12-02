import { intl } from '@kit.LocalizationKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { graphQL } from './Api';
import { J } from '../common/Json';
import { S } from '../common/Res';
import { currency, systemLocale } from '../common/Format';

export type BadgeType = 'projectWeLove' | 'daysLeft' | 'justLaunched' | 'trending' | 'unknown';

export class VideoFeedBadge {
  type: BadgeType = 'unknown';
  text: string = '';
}

/** VideoFeedItem of the source. */
@ObservedV2
export class VideoFeedItem {
  id: string = '';
  pid: number = 0;
  slug: string = '';
  projectURL: string = '';
  title: string = '';
  creator: string = '';
  creatorImageURL: string = '';
  statsText: string = '';
  badges: VideoFeedBadge[] = [];
  videoURL: string = '';
  videoPreviewImageURL: string = '';
  projectId: string = '';
  @Trace isSaved: boolean = false;
  @Trace sharesCount: number = 0;
  @Trace watchesCount: number = 0;
  percentFunded: number = 0;

  get formattedWatchesCount(): string {
    return compactCount(this.watchesCount);
  }

  get formattedSharesCount(): string {
    return compactCount(this.sharesCount);
  }

  static from(node: J): VideoFeedItem {
    const p = node.obj('project');
    const v = p.obj('verticalVideo');
    const it = new VideoFeedItem();
    it.id = p.str('id');
    it.pid = p.num('pid');
    it.slug = p.str('slug');
    it.projectURL = p.str('url');
    it.title = p.str('name');
    it.creator = p.obj('creator').str('name');
    it.creatorImageURL = p.obj('creator').str('imageUrl');
    const raw = parseFloat(p.obj('pledged').str('amount', '0'));
    const fx = p.num('fxRate', 1);
    const pledged = currency(Math.round((isNaN(raw) ? 0 : raw) * fx), p.str('fxRateCurrency', 'USD'), true);
    it.statsText = S('video_feed_campaign_subtitle', { 'pledged': pledged, 'backers': String(p.num('backersCount')) });
    it.badges = node.arr('badges').map((b: J) => {
      const x = new VideoFeedBadge();
      x.text = b.str('text');
      const t = b.str('type');
      x.type = t === 'PROJECT_WE_LOVE' ? 'projectWeLove' : t === 'DAYS_LEFT' ? 'daysLeft' :
        t === 'JUST_LAUNCHED' ? 'justLaunched' : t === 'TRENDING' ? 'trending' : 'unknown';
      return x;
    });
    it.videoURL = v.obj('videoSources').obj('hls').str('src');
    it.videoPreviewImageURL = v.str('previewImageUrl');
    it.projectId = p.str('id');
    it.isSaved = p.bool('isWatched');
    it.sharesCount = p.num('sharesCount');
    it.watchesCount = p.num('watchesCount');
    it.percentFunded = p.num('percentFunded');
    return it;
  }
}

/** count.formatted(.number.notation(.compactName)).lowercased() */
export function compactCount(n: number): string {
  try {
    return new intl.NumberFormat(systemLocale(), {
      notation: 'compact', compactDisplay: 'short', maximumFractionDigits: 1
    } as intl.NumberOptions).format(n).toLowerCase();
  } catch (e) {
    return String(n);
  }
}

/** VideoFeedViewModel.fetchVideoFeed(): VideoFeedQuery(first: 30). Throws with the message to show. */
export async function fetchVideoFeed(): Promise<VideoFeedItem[]> {
  const data = await graphQL('query', 'VideoFeed', { 'first': 30 } as Record<string, Object>);
  const nodes = data.obj('videoFeed').arr('nodes').filter((n: J) => !n.isNull);
  if (nodes.length === 0) {
    throw new Error(S('Something_went_wrong_please_try_again'));
  }
  const items = nodes.map((n: J) => VideoFeedItem.from(n));
  return items;
}
