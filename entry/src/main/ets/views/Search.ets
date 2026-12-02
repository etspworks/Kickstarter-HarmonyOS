import { hilog } from '@kit.PerformanceAnalysisKit';
import { LengthMetrics } from '@kit.ArkUI';
import { app, Category } from '../common/AppState';
import { S } from '../common/Res';
import { T, grid, unit } from '../common/Styles';
import { push, Routes } from '../common/Nav';
import { wholeNumber } from '../common/Format';
import { ProjectCard, SearchSort, SearchState, SearchLocation } from '../api/Search';
import { MostPopularProjectCard, ProjectRowCard } from '../components/ProjectCards';
import { VideoFeedBanner } from '../components/VideoFeedBanner';
import { SearchModel, Pill, PillType, FilterModal, SORT_OPTIONS, STATE_OPTIONS, sortName, stateTitle, modalFor,
  isTogglePill } from './SearchModel';

function range(n: number): number[] {
  const a: number[] = [];
  for (let i = 0; i < n; i++) {
    a.push(i);
  }
  return a;
}

/** RadioButton (SortFilter/Components). A component so it follows state changes. */
@ComponentV2
export struct RadioButton {
  @Param selected: boolean = false;

  build() {
    Stack() {
      // SwiftUI strokeBorder draws inside the frame; an ArkUI stroke is centred on the edge.
      Circle().width(23).height(23).fill(Color.Transparent)
        .stroke(this.selected ? $r('app.color.kds_Border_subtle') : $r('app.color.kds_Border_bold')).strokeWidth(1)
      if (this.selected) {
        Circle().width(16).height(16).fill(Color.Transparent)
          .stroke($r('app.color.kds_Background_selected')).strokeWidth(8)
      }
    }
    .width(24).height(24)
  }
}

/** SearchViewController */
@ComponentV2
export struct SearchView {
  @Local model: SearchModel = new SearchModel();
  @Local showSort: boolean = false;
  @Local showFilters: boolean = false;
  @Local filterStack: FilterModal[] = [];
  @Local focused: boolean = false;
  private scroller: Scroller = new Scroller();
  private searchController: SearchController = new SearchController();

  aboutToAppear(): void {
    this.model.init();
  }

  @Monitor('scrollTick')
  onScrollTop(): void {
    this.scroller.scrollEdge(Edge.Top);
  }

  @Param scrollTick: number = 0;

  tappedPill(p: PillType): void {
    if (isTogglePill(p)) {
      this.model.toggle(p);
      return;
    }
    const m = modalFor(p);
    if (m === 'sort') {
      this.showSort = true;
    } else {
      this.filterStack = m === 'allFilters' ? [] : [m];
      this.showFilters = true;
    }
  }

  @Builder
  pillButton(p: Pill) {
    Row({ space: 8 }) {
      if (p.kind === 'image') {
        Image(p.icon).width(14).height(14).fillColor($r('app.color.kds_Text_primary')).objectFit(ImageFit.Contain)
      }
      if (p.kind === 'toggleWithImage') {
        Image(p.icon).width(14).height(14).objectFit(ImageFit.Contain)
      }
      if (p.kind !== 'image') {
        Text(p.title).attributeModifier(T(14, FontWeight.Medium, $r('app.color.kds_Text_primary')))
      }
      if (p.count > 0) {
        Text(String(p.count)).attributeModifier(T(11, FontWeight.Medium, $r('app.color.kds_Text_primary')))
          .padding(4).backgroundColor($r('app.color.kds_Background_Accent_Gray_subtle')).borderRadius(6)
      }
      if (p.kind === 'dropdown') {
        Image($r('app.media.img_arrow_down')).width(11).height(7).fillColor($r('app.color.kds_Text_primary'))
          .objectFit(ImageFit.Contain)
      }
    }
    .height(14 + unit(4))
    .padding({ left: p.kind === 'image' ? unit(2) : unit(3), right: p.kind === 'image' ? unit(2) : unit(3) })
    .borderRadius(100)
    .border({ width: p.highlighted ? 2 : 1, color: p.highlighted ? $r('app.color.kds_Border_active') :
    $r('app.color.kds_Border_bold') })
    .accessibilityText(p.kind === 'image' ? (p.type === 'sort' ? S('Sort_by') : S('Filter')) : p.title)
    .onClick(() => this.tappedPill(p.type))
  }

  @Builder
  pillsHeader() {
    Scroll() {
      Row({ space: 8 }) {
        ForEach(this.model.pills(), (p: Pill) => {
          this.pillButton(p)
        }, (p: Pill) => p.type + p.title + p.highlighted + p.count)
      }
      .padding({ left: unit(3), right: unit(3), top: unit(3), bottom: unit(3) })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .backgroundColor($r('app.color.kds_Background_Surface_primary'))
  }

  @Builder
  emptyState() {
    Column({ space: grid(3) }) {
      Text(this.model.emptyQuery.length > 0 ? S('No_results_for', { 'query': this.model.emptyQuery }) :
      S('No_results'))
        .attributeModifier(T(20, FontWeight.Medium, $r('app.color.kds_Text_primary')))
        .textAlign(TextAlign.Center).maxLines(3)
      Text(this.model.emptyHasFilters && this.model.emptyQuery.length > 0 ?
      S('Try_rephrasing_your_search_or_adjusting_the_filters') :
        (this.model.emptyHasFilters ? S('Try_adjusting_the_filters') : S('Try_rephrasing_your_search')))
        .attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_Text_secondary')))
        .textAlign(TextAlign.Center)
      if (this.model.emptyHasFilters) {
        Button({ type: ButtonType.Normal }) {
          Text(S('Remove_all_filters')).attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
        }
        .height(48).padding({ left: unit(3), right: unit(3) }).borderRadius(4)
        .backgroundColor($r('app.color.kds_Background_action'))
        .onClick(() => this.model.resetFilters('allFilters'))
      }
    }
    .width('100%')
    .padding({ top: grid(6), bottom: grid(6), left: grid(4), right: grid(4) })
  }

  openProject(p: ProjectCard): void {
    push(Routes.project, p.slug.length > 0 ? p.slug : String(p.pid));
  }

  build() {
    Stack() {
    Column() {
      Row({ space: 8 }) {
        Search({ value: this.model.query, placeholder: S('tabbar.search'), controller: this.searchController })
          .layoutWeight(1)
          .height(grid(8))
          .backgroundColor($r('app.color.kds_Background_Surface_primary'))
          .border({ width: 1, color: $r('app.color.kds_Border_bold') })
          .borderRadius(6)
          .fontColor($r('app.color.kds_Text_primary'))
          .textFont({ size: 17, family: 'Inter' })
          .placeholderFont({ size: 17, family: 'Inter' })
          .placeholderColor($r('app.color.kds_Text_placeholder'))
          .searchIcon({ size: 20, color: $r('app.color.kds_Text_primary') })
          .cancelButton({ style: CancelButtonStyle.INPUT })
          .enterKeyType(EnterKeyType.Search)
          .onChange((v: string) => {
            if (v !== this.model.query) {
              this.model.setQuery(v);
            }
          })
          .onSubmit(() => {
            this.searchController.stopEditing();
          })
          .onEditChange((e: boolean) => {
            this.focused = e;
          })
        if (this.focused) {
          Text(S('general.navigation.buttons.cancel', undefined, undefined, 'Cancel'))
            .attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_Background_Action_primary')))
            .onClick(() => {
              this.model.setQuery('');
              this.searchController.stopEditing();
              this.focused = false;
            })
        }
      }
      .padding({ left: '5%', right: '5%', top: 8, bottom: 8 })
      .width('100%')

      List({ scroller: this.scroller }) {
        ListItemGroup({ header: this.pillsHeader() }) {
          // SearchDataSource.Section.videoFeedBanner: above the results while the video feed flag is on.
          if (app.videoFeedEnabled) {
            ListItem() {
              VideoFeedBanner()
                .padding({ left: grid(2), right: grid(2), top: 12, bottom: 12 })
            }
          }
          if (this.model.projects.length > 0) {
            ListItem() {
              if (this.model.query.length === 0) {
                Text(S('activity.empty_state.logged_in.button'))
                  .attributeModifier(T(22, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
                  .padding(grid(2)).width('100%')
              } else {
                Text(S('Search_results', { 'search_results_count': wholeNumber(this.model.totalCount) },
                  this.model.totalCount))
                  .attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_Text_secondary')))
                  .textAlign(TextAlign.Center).padding(18).width('100%')
              }
            }

            ForEach(this.model.projects, (p: ProjectCard, i: number) => {
              ListItem() {
                if (i === 0) {
                  MostPopularProjectCard({ project: p })
                } else {
                  ProjectRowCard({ project: p })
                }
              }
              .padding({ left: grid(2), right: grid(2), top: i === 0 ? grid(2) : 0, bottom: i === 0 ? grid(2) : 12 })
              .onClick(() => this.openProject(p))
            }, (p: ProjectCard, i: number) => p.graphId + '_' + i)
          }
        }

        if (this.model.showEmpty) {
          ListItem() {
            this.emptyState()
          }
        }
        if (this.model.loading) {
          ListItem() {
            LoadingProgress().width(36).height(36).color($r('app.color.kds_legacy_ksr_support_400'))
          }
          .width('100%')
          .height(grid(15))
        }
        ListItem().height(80)
      }
      .sticky(StickyStyle.Header)
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
      .onScrollIndex((start: number, end: number) => {
        // willDisplayProjectAtRow: next page when close to the bottom.
        if (this.model.projects.length > 0 && end >= 0) {
          this.checkMore();
        }
      })
      .onReachEnd(() => this.model.loadMore())
      .onScrollStart(() => this.searchController.stopEditing())
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.kds_Background_Surface_primary'))
    .bindSheet($$this.showFilters, this.filterSheet(), {
      height: SheetSize.LARGE,
      // The back gesture inside the sheet pops its NavigationStack first (like the iOS edge swipe).
      onWillDismiss: (a: DismissSheetAction) => {
        if (a.reason === DismissReason.PRESS_BACK && this.filterStack.length > 0) {
          this.filterStack = this.filterStack.slice(0, this.filterStack.length - 1);
          return;
        }
        a.dismiss();
      },
      dragBar: false,
      showClose: false,
      backgroundColor: $r('app.color.kds_Background_Surface_primary'),
      onDisappear: () => {
        this.showFilters = false;
      }
    })
    }
    .width('100%')
    .height('100%')
    .bindSheet($$this.showSort, this.sortSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: false,
      showClose: false,
      backgroundColor: $r('app.color.kds_Background_Surface_primary'),
      onDisappear: () => {
        this.showSort = false;
      }
    })
  }

  checkMore(): void {
  }

  // MARK: - Sort sheet (SortView)

  @Builder
  sortSheet() {
    SortSheet({ model: this.model, onClose: () => {
      this.showSort = false;
    } })
  }

  // MARK: - Filter sheet (FilterRootView)

  get filterPage(): FilterModal {
    return this.filterStack.length > 0 ? this.filterStack[this.filterStack.length - 1] : 'allFilters';
  }

  filterTitle(m: FilterModal): string {
    switch (m) {
      case 'category':
        return S('Category');
      case 'percentRaised':
        return S('Percentage_raised');
      case 'location':
        return S('Location');
      case 'amountRaised':
        return S('Amount_raised');
      case 'goal':
        return S('Goal');
      default:
        return S('Filter');
    }
  }

  @Builder
  stateSection() {
    Column({ space: unit(3) }) {
      Text(S('Project_status')).attributeModifier(T(17.5, FontWeight.Medium, $r('app.color.kds_Text_primary')))
      Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(unit(2)), cross: LengthMetrics.vp(unit(2)) } }) {
        ForEach(STATE_OPTIONS, (s: SearchState) => {
          Text(stateTitle(s)).attributeModifier(T(15.5, FontWeight.Medium, $r('app.color.kds_Text_primary')))
            .height(33)
            .padding({ left: unit(3), right: unit(3) })
            .borderRadius(100)
            .border({ width: this.model.state === s ? 2 : 1,
              color: this.model.state === s ? $r('app.color.kds_Border_active') : $r('app.color.kds_Border_bold') })
            .onClick(() => {
              this.model.state = s;
              this.model.request();
            })
        }, (s: SearchState) => s)
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(unit(6))
  }

  @Builder
  showOnlySection() {
    Column({ space: unit(3) }) {
      Text(S('Show_only')).attributeModifier(T(17.5, FontWeight.Medium, $r('app.color.kds_Text_primary')))
      if (app.loggedIn) {
        ToggleRow({ title: S('Show_only_recommended_for_you'), on: this.model.recommended, onSet: (v: boolean) => {
          this.model.recommended = v;
          this.model.request();
        } })
      }
      ToggleRow({ title: S('Show_only_projects_we_love'), on: this.model.projectsWeLove, onSet: (v: boolean) => {
        this.model.projectsWeLove = v;
        this.model.request();
      } })
      if (app.loggedIn) {
        ToggleRow({ title: S('Show_only_saved_projects'), on: this.model.saved, onSet: (v: boolean) => {
          this.model.saved = v;
          this.model.request();
        } })
        ToggleRow({ title: S('Show_only_following'), on: this.model.following, onSet: (v: boolean) => {
          this.model.following = v;
          this.model.request();
        } })
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(unit(6))
  }

  @Builder
  rootFilters() {
    Scroll() {
      Column({ space: 8 }) {
        Divider().color($r('app.color.kds_Border_subtle'))
        SectionButton({ title: S('Category'), subtitle: this.model.category?.name, onTap: () => {
          this.filterStack = this.filterStack.concat(['category']);
        } })
        Divider().color($r('app.color.kds_Border_subtle'))
        this.stateSection()
        Divider().color($r('app.color.kds_Border_subtle'))
        SectionButton({ title: S('Percentage_raised'), subtitle: this.model.raised !== undefined ? S('Percentage_raised_bucket_' + this.model.raised) : undefined, onTap: () => {
          this.filterStack = this.filterStack.concat(['percentRaised']);
        } })
        Divider().color($r('app.color.kds_Border_subtle'))
        SectionButton({ title: S('Location'), subtitle: this.model.location?.displayableName, onTap: () => {
          this.filterStack = this.filterStack.concat(['location']);
        } })
        Divider().color($r('app.color.kds_Border_subtle'))
        SectionButton({ title: S('Amount_raised'), subtitle: this.model.pledged !== undefined ? S('Amount_raised_bucket_' + this.model.pledged) : undefined, onTap: () => {
          this.filterStack = this.filterStack.concat(['amountRaised']);
        } })
        Divider().color($r('app.color.kds_Border_subtle'))
        this.showOnlySection()
        Divider().color($r('app.color.kds_Border_subtle'))
        SectionButton({ title: S('Goal'), subtitle: this.model.goal !== undefined ? S('Goal_bucket_' + this.model.goal) : undefined, onTap: () => {
          this.filterStack = this.filterStack.concat(['goal']);
        } })
        Divider().color($r('app.color.kds_Border_subtle'))
      }
    }
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
    .layoutWeight(1)
  }

  @Builder
  categoryFilter() {
    if (this.model.categories.length === 0) {
      LoadingProgress().width(48).height(48).color($r('app.color.kds_Icon_green')).margin(unit(6))
      Blank().layoutWeight(1)
    } else {
      List() {
        ForEach(this.model.categories, (c: Category) => {
          ListItem() {
            Column() {
              Row() {
                Text(c.name).attributeModifier(T(17.5, FontWeight.Medium, $r('app.color.kds_Text_primary')))
                Blank()
                RadioButton({ selected: this.model.category !== undefined && (this.model.category.id === c.id ||
                  this.model.category.parentId === c.id) })
              }
              .width('100%')
              .padding({ left: unit(6), right: unit(6), top: 24, bottom: 24 })
              .onClick(() => {
                this.model.category = c;
                this.model.request();
              })

              if (this.model.category !== undefined && (this.model.category.id === c.id ||
                this.model.category.parentId === c.id)) {
                Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
                  this.categoryPill(S('Project_status_all'), this.model.category?.id === c.id, c)
                  ForEach(c.subcategories, (sc: Category) => {
                    this.categoryPill(sc.name, this.model.category?.id === sc.id, sc)
                  }, (sc: Category) => sc.id + (this.model.category?.id === sc.id ? '_s' : ''))
                }
                .padding({ top: 4, left: 24, bottom: 16, right: 24 })
              }
              Divider().strokeWidth(1).color($r('app.color.kds_Border_subtle'))
            }
          }
        }, (c: Category) => c.id + '|' + (this.model.category?.id ?? ''))
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
  }

  @Builder
  categoryPill(title: string, highlighted: boolean, c: Category) {
    Text(title).attributeModifier(T(15.5, FontWeight.Medium, $r('app.color.kds_Text_primary')))
      .height(33)
      .padding({ left: unit(3), right: unit(3) })
      .borderRadius(100)
      .border({ width: highlighted ? 2 : 1,
        color: highlighted ? $r('app.color.kds_Border_active') : $r('app.color.kds_Border_bold') })
      .onClick(() => {
        this.model.category = c;
        this.model.request();
      })
  }

  @Builder
  locationFilter() {
    Column() {
      Search({ value: this.model.location?.displayableName ?? '', placeholder: S('Location_searchbox_placeholder') })
        .margin({ left: 16, right: 16, top: 4 })
        .height(52)
        .backgroundColor($r('app.color.kds_Background_Surface_primary'))
        .shadow({ radius: 12, color: 'rgba(0,0,0,0.08)', offsetY: 2 })
        .searchIcon({ size: 22, color: $r('app.color.kds_Text_primary') })
        .textFont({ size: 18, family: 'Inter' })
        .placeholderFont({ size: 18, family: 'Inter' })
        .onChange((v: string) => {
          if (this.model.location && this.model.location.displayableName === v) {
            return;
          }
          const match = this.model.suggestedLocations.find((l: SearchLocation) => l.displayableName === v);
          if (match) {
            this.model.location = match;
            this.model.request();
            return;
          }
          if (this.model.location !== undefined) {
            this.model.location = undefined;
            this.model.request();
          }
          this.model.searchedForLocations(v);
        })
      Scroll() {
        Column({ space: 28 }) {
          if (this.model.suggestedLocations.length > 0) {
            ForEach(this.model.suggestedLocations, (l: SearchLocation) => {
              Text(l.displayableName).attributeModifier(T(17.5, FontWeight.Regular, $r('app.color.kds_Text_primary')))
                .width('100%')
                .padding({ bottom: 18 })
                .border({ width: { bottom: 1 }, color: $r('app.color.kds_Border_subtle') })
                .onClick(() => {
                  this.model.location = l;
                  this.model.suggestedLocations = [];
                  this.model.request();
                })
            }, (l: SearchLocation) => 's' + l.graphId)
          } else {
            Row({ space: unit(2) }) {
              RadioButton({ selected: this.model.location === undefined })
              Text(S('Location_anywhere')).attributeModifier(T(17.5, FontWeight.Regular, $r('app.color.kds_Text_primary')))
            }
            .onClick(() => {
              this.model.location = undefined;
              this.model.request();
            })
            ForEach(this.model.defaultLocations, (l: SearchLocation) => {
              Row({ space: unit(2) }) {
                RadioButton({ selected: this.model.location?.graphId === l.graphId })
                Text(l.displayableName).attributeModifier(T(17.5, FontWeight.Regular, $r('app.color.kds_Text_primary')))
              }
              .onClick(() => {
                this.model.location = l;
                this.model.request();
              })
            }, (l: SearchLocation) => l.graphId)
          }
        }
        .alignItems(HorizontalAlign.Start)
        .padding(unit(6))
        .width('100%')
      }
      .align(Alignment.Top)
      .layoutWeight(1)
    }
    .layoutWeight(1)
  }

  @Builder
  filterSheet() {
    Column() {
      Stack() {
        if (this.filterStack.length > 0 && !(this.filterStack.length === 1 && this.filterStack[0] !== 'allFilters' &&
          false)) {
          Row() {
            Image($r('app.media.img_chevron_right')).width(10).height(16).rotate({ angle: 180 })
              .fillColor($r('app.color.kds_Text_primary')).objectFit(ImageFit.Contain)
          }
          .width(44).height(44).justifyContent(FlexAlign.Center)
          .position({ left: 12 })
          .accessibilityText(S('general.navigation.buttons.back', undefined, undefined, 'Back'))
          .onClick(() => {
            this.filterStack = this.filterStack.slice(0, this.filterStack.length - 1);
          })
        }
        Text(this.filterTitle(this.filterPage)).attributeModifier(T(17, FontWeight.Bold, $r('app.color.kds_Text_primary')))
        Row() {
          Image($r('app.media.img_icon_cross')).width(18).height(18).fillColor($r('app.color.kds_Text_primary'))
        }
        .width(48).height(48).borderRadius(24).justifyContent(FlexAlign.Center)
        .backgroundColor($r('app.color.kds_Background_Surface_primary'))
        .shadow({ radius: 12, color: '#14000000' })
        .position({ right: 12 })
        .onClick(() => {
          this.showFilters = false;
        })
      }
      .width('100%')
      .height(56)

      if (this.filterPage === 'allFilters') {
        this.rootFilters()
      } else if (this.filterPage === 'category') {
        Divider().color($r('app.color.kds_Border_subtle'))
        this.categoryFilter()
      } else if (this.filterPage === 'percentRaised') {
        BucketList({ prefix: 'Percentage_raised_bucket_', count: 3, selected: this.model.raised, onSet: (v: number) => {
          this.model.raised = v;
          this.model.request();
        } })
      } else if (this.filterPage === 'amountRaised') {
        BucketList({ prefix: 'Amount_raised_bucket_', count: 5, selected: this.model.pledged, onSet: (v: number) => {
          this.model.pledged = v;
          this.model.request();
        } })
      } else if (this.filterPage === 'goal') {
        BucketList({ prefix: 'Goal_bucket_', count: 5, selected: this.model.goal, onSet: (v: number) => {
          this.model.goal = v;
          this.model.request();
        } })
      } else if (this.filterPage === 'location') {
        this.locationFilter()
      }

      Divider().color($r('app.color.kds_Border_subtle'))
      Row({ space: grid(2) }) {
        Button({ type: ButtonType.Normal }) {
          Text(this.filterStack.length === 0 ? S('Reset_all_filters') : S('Reset_filters'))
            .attributeModifier(T(16, FontWeight.Medium, this.model.has(this.filterPage) ? $r('app.color.kds_Text_primary') :
            $r('app.color.kds_Text_disabled')))
        }
        .width(130).height(48).borderRadius(4)
        .backgroundColor(Color.Transparent)
        .border({ width: 1, color: this.model.has(this.filterPage) ? $r('app.color.kds_Border_bold') :
        $r('app.color.kds_Border_subtle') })
        .enabled(this.model.has(this.filterPage))
        .onClick(() => this.model.resetFilters(this.filterPage))

        Button({ type: ButtonType.Normal }) {
          Text(S('See_results')).attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
        }
        .layoutWeight(1).height(48).borderRadius(4)
        .backgroundColor($r('app.color.kds_Background_action'))
        .onClick(() => {
          this.showFilters = false;
        })
      }
      .padding(unit(6))
      .width('100%')
    }
    .width('100%')
    .height('100%')
  }
}

/** SortView (its own component so the radio buttons follow the model). */
@ComponentV2
struct SortSheet {
  @Param model: SearchModel = new SearchModel();
  @Event onClose: () => void = () => {
  };

  build() {
    Column() {
      Row() {
        Text(S('Sort_by')).attributeModifier(T(20, FontWeight.Medium, $r('app.color.kds_Text_primary')))
        Blank()
        Image($r('app.media.img_icon_cross')).width(18).height(18).fillColor($r('app.color.kds_Icon_primary'))
          .accessibilityText(S('accessibility.discovery.buttons.close'))
          .onClick(() => {
            this.onClose();
          })
      }
      .width('100%')
      .padding(grid(4))

      ForEach(SORT_OPTIONS, (s: SearchSort) => {
        Row() {
          Text(sortName(s)).attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_Text_primary')))
          Blank()
          RadioButton({ selected: this.model.sort === s })
        }
        .width('100%')
        .padding({ left: grid(4), right: grid(4), top: 13, bottom: 13 })
        .onClick(() => {
          if (this.model.sort !== s) {
            this.model.sort = s;
            this.model.request();
          }
        })
      }, (s: SearchSort) => s)
      Blank().height(30)
    }
    .width('100%')
  }

}

/** A "Show only" toggle row (FilterRootView). A component so Reset updates the switch. */
@ComponentV2
struct ToggleRow {
  @Param title: string = '';
  @Param on: boolean = false;
  @Event onSet: (v: boolean) => void = () => {
  };

  build() {
    Row() {
      Text(this.title).attributeModifier(T(15.5, FontWeight.Regular, $r('app.color.kds_Text_primary')))
      Blank()
      Toggle({ type: ToggleType.Switch, isOn: this.on })
        .selectedColor($r('app.color.kds_Text_primary'))
        .onChange((v: boolean) => this.onSet(v))
    }
    .width('100%')
  }
}

/** FilterSectionButton. A component so its value line follows the filters. */
@ComponentV2
struct SectionButton {
  @Param title: string = '';
  @Param subtitle: string | undefined = undefined;
  @Event onTap: () => void = () => {
  };

  build() {
    Row() {
      Column({ space: unit(3) }) {
        Text(this.title).attributeModifier(T(17.5, FontWeight.Medium, $r('app.color.kds_Text_primary')))
        if (this.subtitle !== undefined) {
          Text(this.subtitle).attributeModifier(T(15.5, FontWeight.Regular, $r('app.color.kds_Text_secondary')))
        }
      }
      .alignItems(HorizontalAlign.Start)
      Blank()
      Image($r('app.media.img_chevron_right')).width(10).height(16).fillColor($r('app.color.kds_Text_primary'))
        .objectFit(ImageFit.Contain)
    }
    .width('100%')
    .padding(unit(6))
    .onClick(() => this.onTap())
  }
}

/** PercentRaisedView / AmountRaisedView / GoalView: radio rows of buckets. */
@ComponentV2
struct BucketList {
  @Param prefix: string = '';
  @Param count: number = 0;
  @Param selected: number | undefined = undefined;
  @Event onSet: (v: number) => void = () => {
  };

  build() {
    Column({ space: 28 }) {
      ForEach(range(this.count), (i: number) => {
        Row({ space: unit(2) }) {
          RadioButton({ selected: this.selected === i })
          Text(S(this.prefix + i)).attributeModifier(T(17.5, FontWeight.Regular, $r('app.color.kds_Text_primary')))
        }
        .onClick(() => this.onSet(i))
      }, (i: number) => this.prefix + i)
    }
    .alignItems(HorizontalAlign.Start)
    .padding(unit(6))
    .width('100%')
    .layoutWeight(1)
  }
}
