import { hilog } from '@kit.PerformanceAnalysisKit';
import { Category, app } from '../common/AppState';
import { S } from '../common/Res';
import { ProjectCard, SearchParams, SearchSort, SearchState, SearchLocation, searchProjects, defaultLocations,
  locationsByTerm } from '../api/Search';
import { fetchRootCategories } from '../api/Categories';

export const SORT_OPTIONS: SearchSort[] = ['MAGIC', 'POPULARITY', 'NEWEST', 'END_DATE', 'MOST_FUNDED', 'MOST_BACKED'];
export const STATE_OPTIONS: SearchState[] = ['ALL', 'LIVE', 'LATE_PLEDGE', 'UPCOMING', 'SUCCESSFUL'];

export function sortName(s: SearchSort): string {
  switch (s) {
    case 'END_DATE':
      return S('discovery.sort_types.end_date');
    case 'MAGIC':
      return S('Recommended');
    case 'NEWEST':
      return S('discovery.sort_types.newest');
    case 'POPULARITY':
      return S('discovery.sort_types.popularity');
    case 'MOST_FUNDED':
      return S('discovery.sort_types.most_funded');
    default:
      return S('discovery.sort_types.most_backed');
  }
}

export function stateTitle(s: SearchState): string {
  switch (s) {
    case 'LIVE':
      return S('Project_status_live');
    case 'SUCCESSFUL':
      return S('Project_status_successful');
    case 'LATE_PLEDGE':
      return S('Project_status_late_pledge');
    case 'UPCOMING':
      return S('Project_status_upcoming');
    default:
      return S('Project_status_all');
  }
}

export type FilterModal = 'allFilters' | 'category' | 'sort' | 'percentRaised' | 'location' | 'amountRaised' | 'goal';
export type PillType = 'sort' | 'allFilters' | 'category' | 'projectState' | 'location' | 'recommended' |
  'percentRaised' | 'amountRaised' | 'projectsWeLove' | 'goal' | 'saved' | 'following';

export class Pill {
  type: PillType;
  kind: 'image' | 'dropdown' | 'toggle' | 'toggleWithImage';
  title: string;
  highlighted: boolean;
  count: number;
  icon?: Resource;

  constructor(type: PillType, kind: 'image' | 'dropdown' | 'toggle' | 'toggleWithImage', title: string,
    highlighted: boolean, count: number = 0, icon?: Resource) {
    this.type = type;
    this.kind = kind;
    this.title = title;
    this.highlighted = highlighted;
    this.count = count;
    this.icon = icon;
  }
}

/** SearchViewModel + SearchFiltersUseCase */
@ObservedV2
export class SearchModel {
  @Trace query: string = '';
  @Trace sort: SearchSort = 'MAGIC';
  @Trace category?: Category;           // root or subcategory
  @Trace state: SearchState = 'ALL';
  @Trace raised?: number;
  @Trace location?: SearchLocation;
  @Trace pledged?: number;
  @Trace goal?: number;
  @Trace recommended: boolean = false;
  @Trace saved: boolean = false;
  @Trace projectsWeLove: boolean = false;
  @Trace following: boolean = false;

  @Trace projects: ProjectCard[] = [];
  @Trace totalCount: number = 0;
  @Trace loading: boolean = false;
  @Trace showEmpty: boolean = false;
  @Trace emptyQuery: string = '';
  @Trace emptyHasFilters: boolean = false;
  @Trace categories: Category[] = [];
  @Trace defaultLocations: SearchLocation[] = [];
  @Trace suggestedLocations: SearchLocation[] = [];
  private cursor?: string;
  private requestId: number = 0;
  private firstRequest: boolean = true;
  private debounceTimer: number = -1;
  private loadingMore: boolean = false;

  init(): void {
    this.request();
    this.loadCategories();
    this.loadDefaultLocations();
  }

  async loadCategories(): Promise<void> {
    if (app.rootCategories.length > 0) {
      this.categories = app.rootCategories;
      return;
    }
    try {
      app.rootCategories = await fetchRootCategories();
      this.categories = app.rootCategories;
    } catch (e) {
    }
  }

  async loadDefaultLocations(): Promise<void> {
    try {
      this.defaultLocations = await defaultLocations();
    } catch (e) {
    }
  }

  async searchedForLocations(term: string): Promise<void> {
    if (term.length === 0) {
      this.suggestedLocations = [];
      return;
    }
    try {
      this.suggestedLocations = await locationsByTerm(term);
    } catch (e) {
    }
  }

  get filterCount(): number {
    return [this.category !== undefined, this.state !== 'ALL', this.raised !== undefined,
      this.location !== undefined, this.pledged !== undefined, this.goal !== undefined, this.following,
      this.projectsWeLove, this.recommended, this.saved].filter((b: boolean) => b).length;
  }

  get hasFilters(): boolean {
    return this.filterCount > 0;
  }

  has(t: FilterModal): boolean {
    switch (t) {
      case 'allFilters':
        return this.hasFilters;
      case 'category':
        return this.category !== undefined;
      case 'sort':
        return this.sort !== 'MAGIC';
      case 'percentRaised':
        return this.raised !== undefined;
      case 'location':
        return this.location !== undefined;
      case 'amountRaised':
        return this.pledged !== undefined;
      default:
        return this.goal !== undefined;
    }
  }

  pills(): Pill[] {
    const loggedIn = app.loggedIn;
    const out: Pill[] = [];
    out.push(new Pill('sort', 'image', '', this.sort !== 'MAGIC', 0, $r('app.media.img_icon_sort')));
    out.push(new Pill('allFilters', 'image', '', this.hasFilters, this.filterCount, $r('app.media.img_icon_filters')));
    out.push(new Pill('category', 'dropdown', this.category?.name ?? S('Category'), this.category !== undefined));
    out.push(new Pill('projectState', 'dropdown', this.state !== 'ALL' ? stateTitle(this.state) : S('Project_status'),
      this.state !== 'ALL'));
    out.push(new Pill('location', 'dropdown', this.location?.displayableName ?? S('Location'),
      this.location !== undefined));
    if (loggedIn) {
      out.push(new Pill('recommended', 'toggle', S('Show_only_recommended_for_you'), this.recommended));
    }
    out.push(new Pill('percentRaised', 'dropdown',
      this.raised !== undefined ? S('Percentage_raised_pill_bucket_' + this.raised) : S('Percentage_raised'),
      this.raised !== undefined));
    out.push(new Pill('amountRaised', 'dropdown',
      this.pledged !== undefined ? S('Amount_raised_pill_bucket_' + this.pledged) : S('Amount_raised'),
      this.pledged !== undefined));
    out.push(new Pill('projectsWeLove', 'toggleWithImage', S('Show_only_projects_we_love'), this.projectsWeLove, 0,
      $r('app.media.img_icon_pwl')));
    out.push(new Pill('goal', 'dropdown', this.goal !== undefined ? S('Goal_pill_bucket_' + this.goal) : S('Goal'),
      this.goal !== undefined));
    if (loggedIn) {
      out.push(new Pill('saved', 'toggle', S('Show_only_saved_pill_title'), this.saved));
      out.push(new Pill('following', 'toggle', S('Show_only_following'), this.following));
    }
    return out;
  }

  params(): SearchParams {
    const p = new SearchParams();
    p.term = this.query;
    p.sort = this.sort;
    p.category = this.category;
    p.state = this.state;
    p.raised = this.raised;
    p.location = this.location;
    p.pledged = this.pledged;
    p.goal = this.goal;
    p.recommended = this.recommended;
    p.saved = this.saved;
    p.projectsWeLove = this.projectsWeLove;
    p.following = this.following;
    return p;
  }

  setQuery(q: string): void {
    this.query = q;
    if (q.length === 0) {
      this.resetFilters('allFilters', false);
      this.resetFilters('sort', false);
    }
    this.request();
  }

  /** Every change of query, sort or filters clears the page and requests the first page (debounced). */
  request(): void {
    this.projects = [];
    this.showEmpty = false;
    this.loading = true;
    this.cursor = undefined;
    const id = ++this.requestId;
    const params = this.params();
    const delay = this.firstRequest ? 0 : 300;
    this.firstRequest = false;
    if (this.debounceTimer >= 0) {
      clearTimeout(this.debounceTimer);
    }
    this.debounceTimer = setTimeout(async () => {
      this.debounceTimer = -1;
      try {
        const page = await searchProjects(params);
        if (id !== this.requestId) {
          return;
        }
        this.totalCount = page.totalCount;
        this.projects = page.projects;
        this.cursor = page.endCursor;
      } catch (e) {
        hilog.warn(0x0000, 'Search', 'search failed %{public}s %{public}s', JSON.stringify(e), String(e));
        if (id !== this.requestId) {
          return;
        }
        this.projects = [];
      }
      this.loading = false;
      this.updateEmpty(params);
    }, delay);
  }

  updateEmpty(params: SearchParams): void {
    this.showEmpty = !this.loading && this.projects.length === 0;
    this.emptyQuery = params.term;
    this.emptyHasFilters = this.hasFilters;
  }

  async loadMore(): Promise<void> {
    if (!this.cursor || this.loadingMore || this.loading) {
      return;
    }
    this.loadingMore = true;
    this.loading = true;
    const id = this.requestId;
    try {
      const page = await searchProjects(this.params(), this.cursor);
      if (id === this.requestId) {
        this.projects = this.projects.concat(page.projects);
        this.cursor = page.endCursor;
        this.totalCount = page.totalCount;
      }
    } catch (e) {
    }
    this.loadingMore = false;
    if (id === this.requestId) {
      this.loading = false;
    }
  }

  resetFilters(t: FilterModal, reload: boolean = true): void {
    switch (t) {
      case 'allFilters':
        this.category = undefined;
        this.state = 'ALL';
        this.raised = undefined;
        this.location = undefined;
        this.pledged = undefined;
        this.goal = undefined;
        this.following = false;
        this.recommended = false;
        this.projectsWeLove = false;
        this.saved = false;
        break;
      case 'category':
        this.category = undefined;
        break;
      case 'sort':
        this.sort = 'MAGIC';
        break;
      case 'percentRaised':
        this.raised = undefined;
        break;
      case 'location':
        this.location = undefined;
        break;
      case 'amountRaised':
        this.pledged = undefined;
        break;
      case 'goal':
        this.goal = undefined;
        break;
    }
    if (reload) {
      this.request();
    }
  }

  toggle(t: PillType): void {
    if (t === 'projectsWeLove') {
      this.projectsWeLove = !this.projectsWeLove;
    } else if (t === 'saved') {
      this.saved = !this.saved;
    } else if (t === 'following') {
      this.following = !this.following;
    } else if (t === 'recommended') {
      this.recommended = !this.recommended;
    }
    this.request();
  }
}

export function modalFor(p: PillType): FilterModal {
  switch (p) {
    case 'category':
      return 'category';
    case 'sort':
      return 'sort';
    case 'percentRaised':
      return 'percentRaised';
    case 'location':
      return 'location';
    case 'amountRaised':
      return 'amountRaised';
    case 'goal':
      return 'goal';
    default:
      return 'allFilters';
  }
}

export function isTogglePill(p: PillType): boolean {
  return p === 'projectsWeLove' || p === 'saved' || p === 'following' || p === 'recommended';
}
