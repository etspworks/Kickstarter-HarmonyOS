import BuildProfile from 'BuildProfile';
import { app, Category, DiscoveryParams, DiscoverySort } from '../common/AppState';
import { S } from '../common/Res';
import { T, grid, subhead, callout, body, headline, title3 } from '../common/Styles';
import { Prefs, AppKeys } from '../common/Prefs';
import { push, Routes } from '../common/Nav';
import { fetchRootCategories } from '../api/Categories';
import { v1 } from '../api/Api';
import { J } from '../common/Json';
import { VideoFeedBanner } from '../components/VideoFeedBanner';
import { DiscoveryPostcard, PostcardProject } from '../components/DiscoveryPostcard';

/** Tints a template (alpha) bitmap with one colour. */
export function tint(r: number, g: number, b: number): ColorFilter {
  return new ColorFilter([0, 0, 0, 0, r / 255, 0, 0, 0, 0, g / 255, 0, 0, 0, 0, b / 255, 0, 0, 0, 1, 0]);
}

const SORTS: DiscoverySort[] = [DiscoverySort.magic, DiscoverySort.popular, DiscoverySort.newest,
  DiscoverySort.endingSoon];

function sortTitle(s: DiscoverySort): string {
  switch (s) {
    case DiscoverySort.endingSoon:
      return S('Ending_soon');
    case DiscoverySort.magic:
      return S('discovery.sort_types.magic');
    case DiscoverySort.newest:
      return S('discovery.sort_types.newest');
    default:
      return S('Popular');
  }
}

const ROOT_ALL_PROJECTS: Record<number, string> = {
  1: 'All_Art_Projects', 3: 'All_Comics_Projects', 26: 'All_Crafts_Projects', 6: 'All_Dance_Projects',
  7: 'All_Design_Projects', 9: 'All_Fashion_Projects', 10: 'All_Food_Projects', 11: 'All_Film_Projects',
  12: 'All_Games_Projects', 13: 'All_Journalism_Projects', 14: 'All_Music_Projects',
  15: 'All_Photography_Projects', 18: 'All_Publishing_Projects', 16: 'All_Tech_Projects', 17: 'All_Theater_Projects'
};

export function allProjectsString(rootId: number): string {
  const k = ROOT_ALL_PROJECTS[rootId];
  return k ? S(k) : '';
}

class TitleStrings {
  filter: string = '';
  subcategory?: string;
}

function stringsForTitle(p: DiscoveryParams): TitleStrings {
  const t = new TitleStrings();
  if (p.staffPicks) {
    t.filter = S('Projects_We_Love');
  } else if (p.starred) {
    t.filter = S('Saved');
  } else if (p.social) {
    t.filter = S('Following');
  } else if (p.category) {
    const c = p.category;
    t.filter = c.isRoot ? allProjectsString(c.intId) : (c.parentName ?? '');
    t.subcategory = c.isRoot ? undefined : c.name;
  } else if (p.recommended) {
    t.filter = S('Recommended_For_You');
  } else {
    t.filter = S('All_Projects');
  }
  return t;
}

function titleA11y(p: DiscoveryParams): string {
  if (p.staffPicks) {
    return S('Filter_by_projects_we_love');
  } else if (p.starred) {
    return S('Filter_by_saved_projects');
  } else if (p.social) {
    return S('Filter_by_projects_backed_by_friends');
  } else if (p.category) {
    const c = p.category;
    return c.isRoot ? S('Filter_by_category_name', { 'category_name': c.name }) :
    S('Filter_by_subcategory_name_in_category_name',
      { 'subcategory_name': c.name, 'category_name': c.parentName ?? '' });
  } else if (p.recommended) {
    return S('Filter_by_projects_recommended_for_you');
  }
  return S('Filter_by_all_projects');
}

@ObservedV2
class ExpandableRow {
  @Trace expanded: boolean = false;
  root: Category;

  constructor(root: Category) {
    this.root = root;
  }

  rows(): Category[] {
    const subs = this.root.subcategories.slice().sort((a: Category, b: Category) => a.name < b.name ? -1 :
      (a.name > b.name ? 1 : 0));
    return [this.root as Category].concat(subs);
  }
}

@ComponentV2
export struct ExploreView {
  @Local filtersOpen: boolean = false;
  @Local sortIndex: number = 0;
  @Local expandable: ExpandableRow[] = [];
  @Local loadingCategories: boolean = false;
  @Local favoriteTick: number = 0;
  @Local pageScrollTick: number = 0;
  private swiper: SwiperController = new SwiperController();
  private filterScroller: Scroller = new Scroller();
  private sortScroller: Scroller = new Scroller();

  get params(): DiscoveryParams {
    return app.exploreParams;
  }

  aboutToAppear(): void {
    this.loadCategories();
  }

  async loadCategories(): Promise<void> {
    if (app.rootCategories.length > 0) {
      this.buildRows();
      return;
    }
    this.loadingCategories = true;
    try {
      const cats = await fetchRootCategories();
      app.rootCategories = cats;
    } catch (e) {
      // FetchCategoriesUseCase: errors are demoted (no rows).
    }
    this.loadingCategories = false;
    this.buildRows();
  }

  /** tableView.scrollToRow(at: the expanded root, at: .top) */
  scrollToRoot(r: ExpandableRow, animated: boolean): void {
    setTimeout(() => {
      try {
        const cu = this.getUIContext().getComponentUtils();
        const row = cu.getRectangleById('cat_' + r.root.id);
        const panel = cu.getRectangleById('filterScroll');
        const dy = this.getUIContext().px2vp(row.windowOffset.y - panel.windowOffset.y);
        this.filterScroller.scrollTo({
          xOffset: 0, yOffset: this.filterScroller.currentOffset().yOffset + dy,
          animation: animated ? { duration: 300, curve: Curve.EaseInOut } : false
        });
      } catch (e) {
      }
    }, 50);
  }

  buildRows(): void {
    const roots = app.rootCategories.slice().sort((a: Category, b: Category) => a.name < b.name ? -1 :
      (a.name > b.name ? 1 : 0));
    const sel = this.params.category;
    this.expandable = roots.map((c: Category) => {
      const r = new ExpandableRow(c);
      r.expanded = sel !== undefined && (sel.id === c.id || sel.parentId === c.id);
      return r;
    });
    const open = this.expandable.find((r: ExpandableRow) => r.expanded);
    if (open) {
      this.scrollToRoot(open, false);
    }
  }

  isFavorite(): boolean {
    const c = this.params.category;
    if (!c) {
      return false;
    }
    this.favoriteTick;
    return Prefs.numArray(AppKeys.favoriteCategoryIds).indexOf(c.intId) >= 0;
  }

  favoriteRows(): Category[] {
    this.favoriteTick;
    const ids = Prefs.numArray(AppKeys.favoriteCategoryIds);
    const out: Category[] = [];
    app.rootCategories.forEach((r: Category) => {
      [r as Category].concat(r.subcategories).forEach((c: Category) => {
        if (ids.indexOf(c.intId) >= 0) {
          out.push(c);
        }
      });
    });
    return out;
  }

  toggleFavorite(): void {
    const c = this.params.category;
    if (!c) {
      return;
    }
    const ids = Prefs.numArray(AppKeys.favoriteCategoryIds);
    const i = ids.indexOf(c.intId);
    if (i >= 0) {
      ids.splice(i, 1);
    } else {
      ids.push(c.intId);
    }
    Prefs.setNumArray(AppKeys.favoriteCategoryIds, ids);
    this.favoriteTick++;
    if (!Prefs.bool(AppKeys.hasSeenFavoriteCategoryAlert)) {
      Prefs.set(AppKeys.hasSeenFavoriteCategoryAlert, true);
      const t = stringsForTitle(this.params);
      this.getUIContext().showAlertDialog({
        title: S('category_name_saved', { 'category_name': t.subcategory ?? t.filter }),
        message: S('To_access_all_your_favorite_categories_tap_the_explore_dropdown'),
        autoCancel: false,
        buttons: [{ value: S('discovery.favorite_categories.alert.buttons.got_it'), action: () => {
        } }]
      });
    }
  }

  select(p: DiscoveryParams): void {
    p.sort = this.params.sort;
    app.exploreParams = p;
    // exploreLabelIsHidden only follows a row chosen in the filters (a link's params keep the label).
    app.exploreLabelHidden = stringsForTitle(p).filter !== S('All_Projects');
    this.filtersOpen = false;
    app.filtersOpen = false;
  }

  toggleFilters(): void {
    this.filtersOpen = !this.filtersOpen;
    app.filtersOpen = this.filtersOpen;
    if (this.filtersOpen) {
      this.buildRows();
      if (app.rootCategories.length === 0) {
        this.loadCategories();
      }
    }
  }

  @Builder
  header() {
    Stack() {
      Row() {
        if (this.params.category !== undefined) {
          Button({ type: ButtonType.Normal }) {
            // icon--bookmark is not a template image: it keeps its own green (tintColor has no effect).
            Image(this.isFavorite() ? $r('app.media.img_icon_bookmark') : $r('app.media.img_icon_bookmark_outline'))
              .width(20).height(20)
              .objectFit(ImageFit.Contain)
          }
          .backgroundColor(Color.Transparent)
          .width(44).height(44)
          .opacity(this.filtersOpen ? 0.4 : 1.0)
          .accessibilityText(this.isFavorite() ?
          S('discovery.favorite_categories.buttons.unfavorite_a11y_label') :
          S('discovery.favorite_categories.buttons.favorite_a11y_label'))
          .onClick(() => this.toggleFavorite())
        }
        Blank()
        if (BuildProfile.DEBUG) {
          Button({ type: ButtonType.Normal }) {
            Image(this.filtersOpen ? $r('app.media.img_icon_debug_gray') : $r('app.media.img_icon_debug_green'))
              .width(24).height(24).objectFit(ImageFit.Contain)
          }
          .backgroundColor(Color.Transparent)
          .width(44).height(44)
          .onClick(() => push(Routes.betaTools))
        }
      }
      .width('100%')
      .padding({ left: 4, right: 0 })

      Row({ space: 8 }) {
        if (!app.exploreLabelHidden) {
          Text(S('Explore')).attributeModifier(T(body, FontWeight.Regular, $r('app.color.kds_Text_primary')))
            .accessibilityLevel('no')
        }
        Row({ space: 5 }) {
          Text(stringsForTitle(this.params).filter)
            .attributeModifier(T(callout,
              ((this.params.category?.isRoot ?? true) && !this.filtersOpen) ? FontWeight.Bold : FontWeight.Regular,
              $r('app.color.kds_legacy_ksr_support_700')))
            .opacity(this.params.category !== undefined && !this.params.category.isRoot ? 0.6 : 1.0)
          if (stringsForTitle(this.params).subcategory !== undefined) {
            Text('/').attributeModifier(T(callout, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
              .opacity(0.6)
            Text(stringsForTitle(this.params).subcategory)
              .attributeModifier(T(callout, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
          }
          Image($r('app.media.img_arrow_down')).width(11).height(7).objectFit(ImageFit.Contain)
            .fillColor($r('app.color.kds_legacy_ksr_support_700'))
            .rotate({ angle: this.filtersOpen ? 180 : 0 })
            .animation({ duration: 200, curve: Curve.EaseOut })
        }
        .padding({ left: 9, right: 9, top: 6, bottom: 6 })
        .backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
        .borderRadius(6)
        .accessibilityGroup(true)
        .accessibilityText(titleA11y(this.params))
        .accessibilityDescription(this.filtersOpen ? S('Closes_filters') : S('Opens_filters'))
        .onClick(() => this.toggleFilters())
      }
    }
    .width('100%')
    .height(56)
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }

  @Builder
  sortPager() {
    Stack({ alignContent: Alignment.BottomStart }) {
      Divider().strokeWidth(1).color($r('app.color.kds_legacy_ksr_support_300')).opacity(0.5)
      Scroll(this.sortScroller) {
        Row() {
          ForEach(SORTS, (s: DiscoverySort, i: number) => {
            Text(sortTitle(s))
              .attributeModifier(T(subhead, FontWeight.Regular,
                this.sortIndex === i ? $r('app.color.kds_legacy_ksr_black') : $r('app.color.kds_legacy_ksr_support_400')))
              .opacity(this.sortIndex === i ? 1 : 0.6)
              .height(44)
              .border({ width: { bottom: 1.5 },
                color: { bottom: this.sortIndex === i ? $r('app.color.kds_legacy_ksr_black') : Color.Transparent } })
            .padding({ left: i === 0 ? grid(2) : grid(4) - 3, right: i === SORTS.length - 1 ? grid(2) : grid(4) - 3 })
            .height(44)
            .accessibilityText(S('discovery.accessibility.buttons.sort_label', { 'sort': sortTitle(s) }))
            .accessibilityDescription(S('discovery.accessibility.buttons.sort_hint'))
            .onClick(() => {
              if (this.filtersOpen) {
                return;
              }
              this.sortIndex = i;
              this.swiper.changeIndex(i, true);
            })
          }, (s: DiscoverySort) => s)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .align(Alignment.Start)
      .width('100%')
    }
    .height(44)
    .width('100%')
  }

  @Builder
  sectionTitle(title: string) {
    Text(title).attributeModifier(T(14, FontWeight.Bold, $r('app.color.kds_legacy_ksr_create_700')))
      .padding({ left: grid(2), top: grid(3), bottom: grid(1), right: grid(2) })
      .width('100%')
  }

  @Builder
  selectableRow(title: string, a11y: string, selected: boolean, onTap: () => void) {
    Column() {
      Text(title).attributeModifier(T(22, selected ? FontWeight.Bold : FontWeight.Regular,
        $r('app.color.kds_legacy_ksr_support_700')))
        .padding({ left: grid(4), top: 14, bottom: 14, right: grid(2) })
        .width('100%')
        .opacity(this.params.category === undefined || selected ? 1 : 0.8)
    }
    .accessibilityText(a11y)
    .onClick(onTap)
  }

  @Builder
  filtersPanel() {
    Scroll(this.filterScroller) {
      Column() {
        this.sectionTitle(S('Collections'))
        this.selectableRow(S('All_Projects'), S('Filter_by_all_projects'),
          this.params.category === undefined && !this.params.staffPicks && !this.params.starred &&
          !this.params.social && !this.params.recommended,
          () => this.select(DiscoveryParams.defaults()))
        this.selectableRow(S('Projects_We_Love'), S('Filter_by_projects_we_love'), this.params.staffPicks, () => {
          const p = DiscoveryParams.defaults();
          p.staffPicks = true;
          this.select(p);
        })
        if (app.loggedIn) {
          this.selectableRow(S('Saved'), S('Filter_by_saved_projects'), this.params.starred, () => {
            const p = DiscoveryParams.defaults();
            p.starred = true;
            this.select(p);
          })
          this.selectableRow(S('Recommended_For_You'), S('Filter_by_projects_recommended_for_you'),
            this.params.recommended, () => {
              const p = DiscoveryParams.defaults();
              p.recommended = true;
              this.select(p);
            })
          this.selectableRow(S('Backed_by_people_you_follow'), S('Filter_by_projects_backed_by_friends'),
            this.params.social, () => {
              const p = DiscoveryParams.defaults();
              p.social = true;
              this.select(p);
            })
        }
        if (this.favoriteRows().length > 0) {
          this.sectionTitle(S('Bookmarks'))
          ForEach(this.favoriteRows(), (c: Category) => {
            this.selectableRow(c.name, c.name, this.params.category?.id === c.id, () => {
              const p = DiscoveryParams.defaults();
              p.category = c;
              this.select(p);
            })
          }, (c: Category) => 'fav' + c.id)
        }
        this.sectionTitle(S('discovery.filters.categories_title'))
        if (this.loadingCategories) {
          LoadingProgress().width(30).height(30).color($r('app.color.kds_legacy_ksr_support_400')).margin(grid(2))
        }
        ForEach(this.expandable, (r: ExpandableRow) => {
          Column() {
            Row({ space: 4 }) {
              Text(r.root.name).attributeModifier(T(22, r.expanded ? FontWeight.Bold : FontWeight.Regular,
                $r('app.color.kds_legacy_ksr_support_700')))
                .opacity(this.params.category === undefined || r.expanded ? 1 : 0.8)
              Text(String(r.root.totalProjectCount))
                .attributeModifier(T(11, FontWeight.Bold, $r('app.color.kds_legacy_ksr_create_700')))
                .opacity(r.expanded || this.params.category === undefined ? 1 : 0.4)
                .accessibilityLevel('no')
            }
            .alignItems(VerticalAlign.Bottom)
            .padding({ left: grid(4), top: 14, bottom: 14, right: grid(2) })
            .width('100%')
            .id('cat_' + r.root.id)
            .accessibilityGroup(true)
            .accessibilityText(S('Filter_name_project_count_live_projects',
              { 'filter_name': r.root.name, 'project_count': String(r.root.totalProjectCount) },
              r.root.totalProjectCount))
            .onClick(() => {
              const willExpand = !r.expanded;
              this.expandable.forEach((x: ExpandableRow) => {
                x.expanded = false;
              });
              r.expanded = willExpand;
              if (willExpand) {
                const idx = this.expandable.indexOf(r);
                this.scrollToRoot(r, true);
                if (idx >= 0) {
                  const moved = this.expandable.splice(idx, 1)[0];
                  this.expandable.splice(idx, 0, moved);
                }
              }
            })
            if (r.expanded) {
              ForEach(r.rows(), (c: Category) => {
                Row() {
                  Row({ space: 6 }) {
                    Text(c.isRoot ? allProjectsString(c.intId) : c.name)
                      .attributeModifier(T(subhead, this.params.category?.id === c.id ? FontWeight.Bold :
                      FontWeight.Regular, $r('app.color.kds_legacy_ksr_create_700')))
                      .maxLines(2)
                      .opacity(this.params.category?.id === c.id ? 1 : 0.8)
                    if (this.params.category?.id === c.id) {
                      Stack() {
                        Image($r('app.media.img_check_circle')).width(18).height(19)
                          .fillColor($r('app.color.kds_legacy_ksr_create_700')).objectFit(ImageFit.Contain)
                        Image($r('app.media.img_checkmark_selected_filter')).width(11).height(8)
                          .objectFit(ImageFit.Contain)
                      }
                    }
                  }
                  .padding({ left: 12, right: 4, top: 14, bottom: 14 })
                  .backgroundColor(this.params.category?.id === c.id ? 'rgba(2,136,88,0.08)' : Color.Transparent)
                }
                .padding({ left: grid(4), right: grid(2) })
                .width('100%')
                .onClick(() => {
                    const p = DiscoveryParams.defaults();
                    p.category = c;
                    this.select(p);
                  })
              }, (c: Category) => 'sub' + c.id + (this.params.category?.id === c.id ? '_s' : ''))
            }
          }
        }, (r: ExpandableRow) => r.root.id)
        Blank().height(100)
      }
      .width('100%')
    }
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .id('filterScroll')
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }

  build() {
    Column() {
      this.header()
      Stack({ alignContent: Alignment.Top }) {
        Column() {
          this.sortPager()
          Swiper(this.swiper) {
            ForEach(SORTS, (s: DiscoverySort) => {
              DiscoveryPage({ sort: s, paramsKey: this.params.key(), scrollTick: app.scrollToTopTick })
            }, (s: DiscoverySort) => s)
          }
          .loop(false)
          .indicator(false)
          .layoutWeight(1)
          .disableSwipe(this.filtersOpen)
          .onChange((i: number) => {
            this.sortIndex = i;
          })
        }
        if (this.filtersOpen) {
          Column() {
            this.filtersPanel()
          }
          .transition(TransitionEffect.OPACITY.animation({ duration: 200 }))
        }
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }
}

/** One sort page of Explore (DiscoveryPageViewController). */
@ComponentV2
struct DiscoveryPage {
  @Param sort: DiscoverySort = DiscoverySort.magic;
  @Param paramsKey: string = '';
  @Param scrollTick: number = 0;
  @Local projects: J[] = [];
  @Local refreshing: boolean = false;
  @Local loading: boolean = false;
  private scroller: Scroller = new Scroller();
  private moreUrl: string = '';

  /** Pagination: the next page from urls.api.more_projects, appended without duplicates. */
  async loadMore(): Promise<void> {
    if (this.loading || this.moreUrl.length === 0) {
      return;
    }
    this.loading = true;
    const m = this.moreUrl.match(/^https?:\/\/[^/]+(\/[^?]*)\??(.*)$/);
    const q: Record<string, string> = {};
    if (m && m[2]) {
      m[2].split('&').forEach((kv: string) => {
        const i = kv.indexOf('=');
        if (i > 0 && kv.substring(0, i) !== 'client_id') {
          q[decodeURIComponent(kv.substring(0, i))] = decodeURIComponent(kv.substring(i + 1));
        }
      });
    }
    try {
      const env = await v1(m ? m[1] : '/v1/discover', undefined, q);
      const ids = new Set<string>(this.projects.map((p: J) => p.str('id')));
      this.projects = this.projects.concat(env.arr('projects').filter((p: J) => !ids.has(p.str('id'))));
      this.moreUrl = env.obj('urls').obj('api').str('more_projects');
    } catch (e) {
    }
    this.loading = false;
  }

  @Monitor('paramsKey')
  onParams(): void {
    this.projects = [];
    this.load();
  }

  @Monitor('scrollTick')
  onScrollTop(): void {
    if (app.selectedTab === 0) {
      this.scroller.scrollEdge(Edge.Top);
    }
  }

  aboutToAppear(): void {
    this.load();
  }

  async load(): Promise<void> {
    this.loading = true;
    const p = app.exploreParams;
    const q: Record<string, string | number | boolean> = {};
    q['sort'] = this.sort;
    q['per_page'] = 15;
    q['page'] = 1;
    if (p.category) {
      q['category_id'] = p.category.intId;
    }
    if (p.staffPicks) {
      q['staff_picks'] = true;
    }
    if (p.starred) {
      q['starred'] = 1;
    }
    if (p.social) {
      q['social'] = 1;
    }
    if (p.recommended) {
      q['recommended'] = true;
    }
    q['include_potd'] = p.includePOTD;
    q['state'] = 'live';
    try {
      const env = await v1('/v1/discover', undefined, q);
      this.projects = env.arr('projects');
      this.moreUrl = env.obj('urls').obj('api').str('more_projects');
    } catch (e) {
      // DiscoveryPageViewModel demotes errors: the list stays as it is.
    }
    this.loading = false;
    this.refreshing = false;
  }

  build() {
    Refresh({ refreshing: $$this.refreshing }) {
      List({ scroller: this.scroller }) {
        if (app.videoFeedEnabled) {
          ListItem() {
            VideoFeedBanner()
              .padding({ left: grid(2), right: grid(2), top: 12, bottom: 12 })
          }
        }
        if (!app.loggedIn && this.sort === DiscoverySort.magic) {
          ListItem() {
            Column({ space: grid(3) }) {
              Image($r('app.media.img_kickstarter_logo')).height(17).width(163).objectFit(ImageFit.Contain)
                .fillColor($r('app.color.kds_Brand_logo'))
                .accessibilityText(S('general.accessibility.kickstarter'))
              Text(S('discovery.onboarding.title.bring_creative_projects_to_life'))
                .attributeModifier(T(title3, FontWeight.Regular, $r('app.color.kds_Text_primary')))
                .textAlign(TextAlign.Center).maxLines(2)
              Button({ type: ButtonType.Normal }) {
                Text(S('discovery.onboarding.buttons.signup_or_login'))
                  .attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
              }
              .width('100%')
              .height(48)
              .borderRadius(4)
              .backgroundColor($r('app.color.kds_Background_Action_primary'))
              .onClick(() => push(Routes.loginTout, 'discoveryOnboarding'))
            }
            .padding({ top: grid(3), left: 12, right: 12 })
            .width('100%')
          }
        }
        ForEach(this.projects, (p: J) => {
          ListItem() {
            DiscoveryPostcard({
              project: PostcardProject.from(p),
              filterCategory: app.exploreParams.category,
              hasParams: true
            })
          }
        }, (p: J) => p.str('id'))
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
      .onReachEnd(() => {
        this.loadMore();
      })
    }
    .onRefreshing(() => this.load())
  }
}
