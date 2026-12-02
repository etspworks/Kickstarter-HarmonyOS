import { graphQL } from './Api';
import { J } from '../common/Json';
import { parseDate } from '../common/Format';
import { RichElement, richTextElements } from './RichText';
import { featureProjectStoryRichTextEnabled } from '../common/Flags';

export class Faq {
  question: string = '';
  answer: string = '';
  createdAt: number = 0;
}

export class AIDisclosure {
  fundingForAiAttribution: boolean = false;
  fundingForAiConsent: boolean = false;
  fundingForAiOption: boolean = false;
  generatedByAiConsent?: string;
  generatedByAiDetails?: string;
  involvesAi: boolean = false;
  involvesFunding: boolean = false;
  involvesGeneration: boolean = false;
  involvesOther: boolean = false;
  otherAiDetails?: string;
}

export class EnvironmentalCommitment {
  category: string = '';
  description: string = '';
}

/** KsApi.Project (the fields the project page uses). */
export class Project {
  graphId: string = '';
  pid: number = 0;
  name: string = '';
  slug: string = '';
  url: string = '';
  blurb: string = '';
  imageUrl: string = '';
  isWatched: boolean = false;
  watchesCount: number = 0;
  state: string = '';
  isLaunched: boolean = true;
  /** story.richText (storyRichText, or prelaunchStoryRichText before launch). */
  storyRichText?: RichElement[];
  prelaunchActivated: boolean = false;
  isProjectWeLove: boolean = false;
  canComment: boolean = false;
  categoryName: string = '';
  categoryAnalyticsName: string = '';
  parentCategoryName?: string;
  locationName: string = '';
  creatorId: string = '';
  creatorName: string = '';
  creatorImageUrl: string = '';
  creatorIsBlocked: boolean = false;
  backersCount: number = 0;
  commentsCount: number = 0;
  updatesCount: number = 0;
  currency: string = 'USD';
  fxRate: number = 1;
  userCurrency?: string;
  usdExchangeRate: number = 1;
  goal: number = 0;
  pledged: number = 0;
  deadline: number = 0;
  launchedAt: number = 0;
  stateChangedAt: number = 0;
  videoHls?: string;
  videoHigh?: string;
  risks: string = '';
  story: string = '';
  faqs: Faq[] = [];
  aiDisclosure?: AIDisclosure;
  environmentalCommitments: EnvironmentalCommitment[] = [];
  projectNotice?: string;
  isInPostCampaignPledgingPhase: boolean = false;
  postCampaignPledgingEnabled: boolean = false;
  flagged: boolean = false;
  hasBacking: boolean = false;
  minPledge: number = 1;
  maxPledge: number = 10000;
  countryCode: string = 'US';
  isPledgeOverTimeAllowed: boolean = false;
  potShortPitch?: string;
  potChargeExplanation?: string;
  potChargedAsNPayments?: string;
  potMinimumExplanation?: string;

  get stateLower(): string {
    return this.state.toLowerCase();
  }

  get displayPrelaunch(): boolean {
    return !this.isLaunched;
  }

  get percentFunded(): number {
    return this.goal > 0 ? Math.floor(this.pledged / this.goal * 100) : 0;
  }

  get fundingProgress(): number {
    return this.goal > 0 ? this.pledged / this.goal : 0;
  }

  get currentCurrency(): string {
    return this.userCurrency ?? 'USD';
  }

  get needsConversion(): boolean {
    return this.currency !== this.currentCurrency;
  }

  get omitUSCurrencyCode(): boolean {
    return this.currentCurrency === 'USD';
  }

  get convertedPledged(): number {
    return this.pledged * this.fxRate;
  }

  get convertedGoal(): number {
    return Math.floor(this.goal * this.fxRate);
  }

  get videoUrl(): string | undefined {
    return this.videoHls ?? this.videoHigh;
  }

  static from(p: J): Project {
    const x = new Project();
    x.graphId = p.str('id');
    x.pid = p.num('pid');
    x.name = p.str('name');
    x.slug = p.str('slug');
    x.url = p.str('url');
    x.blurb = p.str('description');
    x.imageUrl = p.obj('image').str('url');
    x.isWatched = p.bool('isWatched');
    x.watchesCount = p.num('watchesCount');
    x.state = p.str('state');
    x.isLaunched = p.bool('isLaunched', true);
    x.storyRichText = richTextElements(p.obj(x.isLaunched ? 'storyRichText' : 'prelaunchStoryRichText'));
    x.prelaunchActivated = p.bool('prelaunchActivated');
    x.isProjectWeLove = p.bool('isProjectWeLove');
    x.canComment = p.bool('canComment');
    const cat = p.obj('category');
    x.categoryName = cat.str('name');
    x.categoryAnalyticsName = cat.str('analyticsName');
    x.parentCategoryName = cat.obj('parentCategory').optStr('name');
    x.locationName = p.obj('location').str('displayableName');
    const cr = p.obj('creator');
    x.creatorId = cr.str('id');
    x.creatorName = cr.str('name');
    x.creatorImageUrl = cr.str('imageUrl');
    x.creatorIsBlocked = cr.bool('isBlocked');
    x.backersCount = p.num('backersCount');
    x.commentsCount = p.num('commentsCount');
    x.updatesCount = p.obj('posts').num('totalCount');
    x.currency = p.str('currency', 'USD');
    x.fxRate = p.num('fxRate', 1);
    x.userCurrency = p.optStr('fxRateCurrency');
    x.usdExchangeRate = p.num('usdExchangeRate', 1);
    x.goal = p.obj('goal').num('amount');
    x.pledged = p.obj('pledged').num('amount');
    x.deadline = parseDate(p.optNum('deadlineAt') ?? p.optStr('deadlineAt'));
    x.launchedAt = parseDate(p.optNum('launchedAt') ?? p.optStr('launchedAt'));
    x.stateChangedAt = parseDate(p.optNum('stateChangedAt') ?? p.optStr('stateChangedAt'));
    const vs = p.obj('video').obj('videoSources');
    x.videoHls = vs.obj('hls').optStr('src');
    x.videoHigh = vs.obj('high').optStr('src');
    x.risks = p.str('risks');
    x.story = p.str('story');
    x.faqs = p.obj('faqs').arr('nodes').map((f: J) => {
      const q = new Faq();
      q.question = f.str('question');
      q.answer = f.str('answer');
      q.createdAt = parseDate(f.optNum('createdAt') ?? f.optStr('createdAt'));
      return q;
    });
    const ai = p.obj('aiDisclosure');
    if (!ai.isNull) {
      const a = new AIDisclosure();
      a.fundingForAiAttribution = ai.bool('fundingForAiAttribution');
      a.fundingForAiConsent = ai.bool('fundingForAiConsent');
      a.fundingForAiOption = ai.bool('fundingForAiOption');
      a.generatedByAiConsent = ai.optStr('generatedByAiConsent');
      a.generatedByAiDetails = ai.optStr('generatedByAiDetails');
      a.involvesAi = ai.bool('involvesAi');
      a.involvesFunding = ai.bool('involvesFunding');
      a.involvesGeneration = ai.bool('involvesGeneration');
      a.involvesOther = ai.bool('involvesOther');
      a.otherAiDetails = ai.optStr('otherAiDetails');
      x.aiDisclosure = a;
    }
    x.environmentalCommitments = p.arr('environmentalCommitments').map((e: J) => {
      const c = new EnvironmentalCommitment();
      c.category = e.str('commitmentCategory');
      c.description = e.str('description');
      return c;
    });
    x.projectNotice = p.optStr('projectNotice');
    x.isInPostCampaignPledgingPhase = p.bool('isInPostCampaignPledgingPhase');
    x.postCampaignPledgingEnabled = p.bool('postCampaignPledgingEnabled');
    x.flagged = !p.obj('flagging').isNull;
    x.hasBacking = !p.obj('backing').isNull;
    x.minPledge = p.num('minPledge', 1);
    x.isPledgeOverTimeAllowed = p.bool('isPledgeOverTimeAllowed');
    x.potShortPitch = p.optStr('pledgeOverTimeCollectionPlanShortPitch');
    x.potChargeExplanation = p.optStr('pledgeOverTimeCollectionPlanChargeExplanation');
    x.potMinimumExplanation = p.optStr('pledgeOverTimeMinimumExplanation');
    x.potChargedAsNPayments = p.optStr('pledgeOverTimeCollectionPlanChargedAsNPayments');
    x.maxPledge = p.num('maxPledge', 10000);
    x.countryCode = p.obj('country').str('code', 'US');
    return x;
  }
}

/** ProjectPageFetcher.fetchProjectPage: FetchProjectByParam. */
export async function fetchProject(param: string): Promise<Project> {
  const v: Record<string, Object> = { 'storyRichText': featureProjectStoryRichTextEnabled() };
  const n = parseInt(param);
  if (!isNaN(n) && String(n) === param) {
    v['projectId'] = n;
  } else {
    v['slug'] = param;
  }
  const data = await graphQL('query', 'FetchProjectByParam', v);
  const p = data.obj('project');
  if (p.isNull) {
    throw new Error('no project');
  }
  return Project.from(p);
}
