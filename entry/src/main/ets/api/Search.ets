import { graphQL } from './Api';
import { J } from '../common/Json';
import { Category } from '../common/AppState';
import { parseDate } from '../common/Format';

/** ProjectCardProperties / BackerDashboardProjectCellViewModel.ProjectCellModel */
export class ProjectCard {
  graphId: string = '';
  pid: number = 0;
  name: string = '';
  state: string = '';          // GraphQL ProjectState (LIVE, SUCCESSFUL, FAILED, CANCELED, SUSPENDED, SUBMITTED...)
  imageUrl: string = '';
  deadline: number = 0;        // seconds
  launchedAt: number = 0;
  percentFunded: number = 0;
  prelaunchActivated: boolean = false;
  isLaunched: boolean = true;
  isWatched: boolean = false;
  url: string = '';
  slug: string = '';

  get stateLower(): string {
    return this.state.toLowerCase();
  }

  get isLiveOrSuccessful(): boolean {
    return this.stateLower === 'live' || this.stateLower === 'successful';
  }

  get isPrelaunch(): boolean {
    return !this.isLaunched && this.prelaunchActivated;
  }

  get fundingProgress(): number {
    return this.percentFunded / 100;
  }

  static from(n: J): ProjectCard {
    const c = new ProjectCard();
    c.graphId = n.str('projectId', n.str('id'));
    c.pid = n.num('pid');
    c.name = n.str('name');
    c.state = n.str('state', n.str('projectState'));
    c.imageUrl = n.obj('image').str('url');
    c.deadline = parseDate(n.optNum('deadlineAt') ?? n.optStr('deadlineAt'));
    c.launchedAt = parseDate(n.optNum('launchedAt') ?? n.optStr('launchedAt'));
    c.percentFunded = n.num('percentFunded');
    c.prelaunchActivated = n.bool('prelaunchActivated', n.bool('projectPrelaunchActivated'));
    c.isLaunched = n.bool('isLaunched', true);
    c.isWatched = n.bool('isWatched');
    c.url = n.str('url');
    const m = c.url.match(/\/projects\/([^/?]+\/[^/?]+)/);
    c.slug = m ? m[1] : '';
    return c;
  }
}

export type SearchSort = 'MAGIC' | 'POPULARITY' | 'NEWEST' | 'END_DATE' | 'MOST_FUNDED' | 'MOST_BACKED';
export type SearchState = 'ALL' | 'LIVE' | 'LATE_PLEDGE' | 'UPCOMING' | 'SUCCESSFUL';

export class SearchLocation {
  graphId: string = '';
  displayableName: string = '';
  name: string = '';
}

export class SearchParams {
  term: string = '';
  sort: SearchSort = 'MAGIC';
  category?: Category;
  state: SearchState = 'ALL';
  raised?: number;
  location?: SearchLocation;
  pledged?: number;
  goal?: number;
  recommended: boolean = false;
  saved: boolean = false;
  projectsWeLove: boolean = false;
  following: boolean = false;
}

export class SearchPage {
  projects: ProjectCard[] = [];
  totalCount: number = 0;
  endCursor?: string;
}

/** GraphAPI.SearchQuery.from(discoveryParams:withCursor:) */
export async function searchProjects(p: SearchParams, cursor?: string): Promise<SearchPage> {
  const v: Record<string, Object> = {};
  if (p.term.length > 0) {
    v['term'] = p.term;
  }
  v['sort'] = p.sort;
  if (p.category) {
    v['categoryId'] = String(p.category.intId);
  }
  if (p.state !== 'ALL') {
    v['state'] = p.state;
  }
  if (p.raised !== undefined) {
    v['raised'] = 'BUCKET_' + p.raised;
  }
  if (p.location) {
    v['locationId'] = p.location.graphId;
  }
  if (p.pledged !== undefined) {
    v['pledged'] = 'BUCKET_' + p.pledged;
  }
  if (p.goal !== undefined) {
    v['goal'] = 'BUCKET_' + p.goal;
  }
  if (p.recommended) {
    v['showRecommended'] = true;
  }
  if (p.saved) {
    v['showSavedProjects'] = true;
  }
  if (p.projectsWeLove) {
    v['showProjectsWeLove'] = true;
  }
  if (p.following) {
    v['showFollowing'] = true;
  }
  v['first'] = 15;
  if (cursor) {
    v['cursor'] = cursor;
  }
  const data = await graphQL('query', 'Search', v);
  const projects = data.obj('projects');
  const page = new SearchPage();
  page.totalCount = projects.num('totalCount');
  page.projects = projects.arr('nodes').filter((n: J) => !n.isNull).map((n: J) => ProjectCard.from(n));
  const info = projects.obj('pageInfo');
  page.endCursor = info.bool('hasNextPage') ? info.optStr('endCursor') : undefined;
  return page;
}

/** FetchLocationsUseCase */
export async function defaultLocations(): Promise<SearchLocation[]> {
  const data = await graphQL('query', 'DefaultLocations', { 'first': 5 } as Record<string, Object>);
  return locationsFrom(data);
}

export async function locationsByTerm(term: string): Promise<SearchLocation[]> {
  const data = await graphQL('query', 'LocationsByTerm', { 'term': term, 'first': 10 } as Record<string, Object>);
  return locationsFrom(data);
}

function locationsFrom(data: J): SearchLocation[] {
  const nodes = data.at('locations').arr('nodes');
  return nodes.map((n: J) => {
    const l = new SearchLocation();
    l.graphId = n.str('id');
    l.displayableName = n.str('displayableName');
    l.name = n.str('name');
    return l;
  });
}
