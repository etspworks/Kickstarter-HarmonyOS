/** SimilarProjectsTableViewCell + ProjectCardView (project page Overview). */
import { S } from '../common/Res';
import { T } from '../common/Styles';
import { J } from '../common/Json';
import { push, Routes } from '../common/Nav';
import { duration, percentage } from '../common/Format';
import { graphQL } from '../api/Api';

/** ProjectCardProperties */
export class ProjectCard {
  pid: number = 0;
  image: string = '';
  name: string = '';
  state: string = '';
  isLaunched: boolean = true;
  prelaunchActivated: boolean = false;
  inPostCampaign: boolean = false;
  postCampaignEnabled: boolean = false;
  deadlineAt: number = 0;
  percentFunded: number = 0;

  static from(j: J): ProjectCard {
    const c = new ProjectCard();
    c.pid = j.num('pid');
    c.image = j.at('image').str('url');
    c.name = j.str('name');
    c.state = j.str('state').toLowerCase();
    c.isLaunched = j.bool('isLaunched', true);
    c.prelaunchActivated = j.bool('prelaunchActivated');
    c.inPostCampaign = j.bool('isInPostCampaignPledgingPhase');
    c.postCampaignEnabled = j.bool('postCampaignPledgingEnabled');
    c.deadlineAt = j.num('deadlineAt');
    c.percentFunded = j.num('percentFunded');
    return c;
  }

  get prelaunch(): boolean {
    return this.prelaunchActivated && !this.isLaunched;
  }
}

/** SimilarProjectsState: loading, loaded or error (hidden). */
export type SimilarState = 'loading' | 'loaded' | 'error';

/** SimilarProjectsUseCase.fetchProjects(projectID:) */
export async function fetchSimilarProjects(projectId: string): Promise<ProjectCard[]> {
  const data = await graphQL('query', 'FetchSimilarProjects', { 'projectID': projectId } as Record<string, Object>);
  return data.at('projects').arr('nodes').filter((n: J) => !n.isNull).map((n: J) => ProjectCard.from(n));
}

function status(p: ProjectCard): string {
  if (p.prelaunch) {
    return S('Launching_soon');
  }
  const pct = percentage(p.percentFunded);
  if (p.inPostCampaign && p.postCampaignEnabled) {
    return S('Late_pledges_active') + ' • ' + S('percentage_funded', { 'percentage': pct });
  }
  switch (p.state) {
    case 'live':
      if (p.deadlineAt <= 0) {
        return '';
      }
      const d = duration(p.deadlineAt, true, false);
      return S('Time_left_left', { 'time_left': d.time + ' ' + d.unit }) + ' • ' +
        S('percentage_funded', { 'percentage': pct });
    case 'successful':
    case 'failed':
      return S('Ended') + ' • ' + S('percentage_funded', { 'percentage': pct });
    default:
      return '';
  }
}

function statusIcon(p: ProjectCard): Resource | undefined {
  if (p.prelaunch) {
    return $r('app.media.img_icon_launching_soon');
  }
  switch (p.state) {
    case 'successful':
    case 'failed':
      return $r('app.media.img_icon_project_ended_flag');
    case 'live':
      return $r('app.media.img_icon_timer');
    default:
      return undefined;
  }
}

const CARD_W = 327;
const CARD_H = 279;

@ComponentV2
struct ProjectCardView {
  @Param project: ProjectCard = new ProjectCard();

  build() {
    Column() {
      Image(this.project.image)
        .width('100%')
        .aspectRatio(16 / 9)
        .objectFit(ImageFit.Contain)
        .backgroundColor($r('app.color.kds_legacy_ksr_support_300'))
      Text(this.project.name)
        .attributeModifier(T(22, FontWeight.Regular, $r('app.color.kds_legacy_ksr_black')))
        // numberOfLines 2, but the fixed 279 pt card leaves room for one line.
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 12 })
        .padding({ left: 12, right: 12 })
        .width('100%')
      Blank()
      Row({ space: 8 }) {
        if (statusIcon(this.project)) {
          Image(statusIcon(this.project)).width(16).height(16).objectFit(ImageFit.Contain)
        }
        Text(status(this.project))
          .attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
      }
      .margin({ left: 12, top: 8, bottom: 12 })
      .alignSelf(ItemAlign.Start)
      if (!this.project.prelaunch) {
        Stack({ alignContent: Alignment.Start }) {
          Column()
            .width((Math.min(this.project.percentFunded, 100)) + '%')
            .height('100%')
            .backgroundColor(this.project.state === 'live' || this.project.state === 'successful' ?
              $r('app.color.kds_legacy_ksr_create_500') : $r('app.color.kds_legacy_ksr_support_200'))
        }
        .width('100%')
        .height(9)
        .backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
      }
    }
    .width(CARD_W)
    .height(CARD_H)
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
    .borderRadius(12)
    .clip(true)
    .onClick(() => push(Routes.project, String(this.project.pid)))
  }
}

/** SimilarProjectsLoadingCollectionViewCell (shimmer placeholders). */
@ComponentV2
struct LoadingCard {
  @Local shimmer: number = 0.5;

  aboutToAppear(): void {
    setTimeout(() => {
      this.getUIContext().animateTo({ duration: 1000, iterations: -1, playMode: PlayMode.Alternate }, () => {
        this.shimmer = 1;
      });
    }, 50);
  }

  build() {
    Column({ space: 12 }) {
      Column().width('100%').height(CARD_H * 9 / 16).borderRadius(8)
        .backgroundColor($r('app.color.kds_legacy_ksr_support_300'))
      Column().width('75%').height(20).borderRadius(10)
        .backgroundColor($r('app.color.kds_legacy_ksr_support_300'))
      Column().width('50%').height(20).borderRadius(10)
        .backgroundColor($r('app.color.kds_legacy_ksr_support_300'))
    }
    .opacity(this.shimmer)
    .alignItems(HorizontalAlign.Start)
    .width(CARD_W)
    .height(CARD_H)
  }
}

@ComponentV2
export struct SimilarProjectsView {
  @Param state: SimilarState = 'loading';
  @Param projects: ProjectCard[] = [];
  @Local page: number = 0;
  private scroller: Scroller = new Scroller();

  build() {
    Column({ space: 12 }) {
      Row() {
        Text(S('Similar_projects')).attributeModifier(T(20, FontWeight.Bold, $r('app.color.kds_legacy_ksr_black')))
          .layoutWeight(1)
        if (this.state === 'loaded' && this.projects.length > 1) {
          Row({ space: 9 }) {
            ForEach(this.projects, (p: ProjectCard, i: number) => {
              Circle().width(7).height(7)
                .fill(i === this.page ? $r('app.color.kds_legacy_ksr_support_700') :
                $r('app.color.kds_legacy_ksr_support_300'))
            }, (p: ProjectCard, i: number) => p.pid + ':' + i + ':' + (i === this.page))
          }
          .height(30)
          .padding({ left: 12, right: 12 })
          .accessibilityLevel('no')
        }
      }
      .width('100%')
      .padding({ left: 12 })

      List({ space: 8, scroller: this.scroller }) {
        if (this.state === 'loading') {
          ListItem() {
            LoadingCard()
          }
        } else {
          ForEach(this.projects, (p: ProjectCard) => {
            ListItem() {
              ProjectCardView({ project: p })
            }
          }, (p: ProjectCard) => String(p.pid))
        }
      }
      .listDirection(Axis.Horizontal)
      .enableScrollInteraction(this.state === 'loaded')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .contentStartOffset(12)
      .contentEndOffset(12)
      .height(CARD_H)
      .width('100%')
      .onDidScroll(() => {
        const x = this.scroller.currentOffset().xOffset;
        const w = this.scroller.getItemRect(0).width;
        this.page = Math.max(0, Math.round(x / Math.max(1, w)));
      })
    }
    .width('100%')
    .padding({ top: 12, bottom: 48 })
    .alignItems(HorizontalAlign.Start)
  }
}
