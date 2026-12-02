import { ProjectCard } from '../api/Search';
import { S } from '../common/Res';
import { T } from '../common/Styles';
import { percentage, duration } from '../common/Format';

function metadataString(p: ProjectCard): string {
  if (p.isPrelaunch) {
    return S('Coming_soon');
  }
  switch (p.stateLower) {
    case 'live': {
      if (!p.deadline) {
        return '';
      }
      const d = duration(p.deadline, true);
      return d.time + ' ' + d.unit;
    }
    case 'canceled':
      return S('profile.projects.status.canceled');
    case 'successful':
      return S('profile.projects.status.successful');
    case 'suspended':
      return S('profile.projects.status.suspended');
    case 'failed':
      return S('profile.projects.status.unsuccessful');
    default:
      return '';
  }
}

function barColor(p: ProjectCard): ResourceColor {
  if (p.isPrelaunch || p.isLiveOrSuccessful) {
    return $r('app.color.kds_legacy_ksr_create_700');
  }
  return $r('app.color.kds_legacy_ksr_support_400');
}

function metadataBg(p: ProjectCard): ResourceColor {
  if (p.isPrelaunch || p.isLiveOrSuccessful) {
    return $r('app.color.kds_legacy_ksr_create_700');
  }
  return $r('app.color.kds_legacy_ksr_support_700');
}

function nameColor(p: ProjectCard): ResourceColor {
  return p.isLiveOrSuccessful ? $r('app.color.kds_legacy_ksr_support_700') : $r('app.color.kds_legacy_ksr_support_400');
}

@Builder
function metadataBadge(p: ProjectCard) {
  Row({ space: 8 }) {
    if (!p.isPrelaunch) {
      Image($r('app.media.img_timer_icon')).width(14).height(14).fillColor(Color.White).objectFit(ImageFit.Contain)
    }
    Text(metadataString(p)).attributeModifier(T(12, FontWeight.Bold, Color.White))
  }
  .padding({ left: 4, right: 4, top: 3, bottom: 3 })
  .backgroundColor(metadataBg(p))
  .border({ width: 1, color: Color.White })
}

@Builder
function progressBar(p: ProjectCard) {
  Stack({ alignContent: Alignment.Start }) {
    Row().width('100%').height(3).backgroundColor(Color.Black).opacity(0.15)
    if (!p.isPrelaunch) {
      Row().width(`${Math.min(p.fundingProgress, 1) * 100}%`).height(3).backgroundColor(barColor(p))
    }
  }
  .width('100%')
  .height(3)
}

/** MostPopularSearchProjectCell */
@ComponentV2
export struct MostPopularProjectCard {
  @Param project: ProjectCard = new ProjectCard();

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Image(this.project.imageUrl).width('100%').aspectRatio(16 / 9).objectFit(ImageFit.Cover)
        .backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
      Column({ space: 12 }) {
        Text(this.project.name).attributeModifier(T(18, FontWeight.Regular, nameColor(this.project)))
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        if (!this.project.isPrelaunch) {
          Row({ space: 36 }) {
            Column() {
              progressBar(this.project)
            }.layoutWeight(1)

            Text(percentage(this.project.percentFunded))
              .attributeModifier(T(14, FontWeight.Bold, barColor(this.project)))
          }
          .width('100%')
        }
      }
      .padding(12)
      .width('100%')
      .backgroundColor($r('app.color.kds_Background_Surface_primary'))
      .opacity(0.95)

      Column() {
        metadataBadge(this.project)
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(12)
      .hitTestBehavior(HitTestMode.Transparent)
    }
    .width('100%')
    .aspectRatio(16 / 9)
    .clip(true)
    .border({ width: 1, color: $r('app.color.kds_legacy_ksr_support_300') })
  }
}

/** BackerDashboardProjectCell */
@ComponentV2
export struct ProjectRowCard {
  @Param project: ProjectCard = new ProjectCard();

  build() {
    Row() {
      Stack({ alignContent: Alignment.BottomStart }) {
        Image(this.project.imageUrl).width(149).height(84).objectFit(ImageFit.Cover)
          .backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
        Column() {
          metadataBadge(this.project)
        }.padding(8)

        if (this.project.isWatched) {
          Column() {
            Image($r('app.media.img_icon_heart_circle')).width(17).height(17)
          }
          .width('100%').height('100%').alignItems(HorizontalAlign.End).padding(8)
        }
      }
      .width(149).height(84)

      Column() {
        Text(this.project.name).attributeModifier(T(13, FontWeight.Regular, nameColor(this.project)))
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        Blank()
        if (!this.project.isPrelaunch) {
          Row({ space: 24 }) {
            Column() {
              progressBar(this.project)
            }.layoutWeight(1)

            Text(percentage(this.project.percentFunded)).attributeModifier(T(12, FontWeight.Regular,
              barColor(this.project)))
          }
          .width('100%')
        }
      }
      .layoutWeight(1)
      .height(84)
      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    }
    .width('100%')
    .border({ width: 1, color: $r('app.color.kds_legacy_ksr_support_300') })
  }
}
