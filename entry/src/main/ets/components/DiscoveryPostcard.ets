import { J } from '../common/Json';
import { S } from '../common/Res';
import { T, grid } from '../common/Styles';
import { app, Category } from '../common/AppState';
import { push, Routes } from '../common/Nav';
import { duration, percentage, mediumDate } from '../common/Format';

/** A v1 Project (only what the postcard uses). */
export class PostcardProject {
  name: string = '';
  blurb: string = '';
  slug: string = '';
  photo: string = '';
  state: string = 'live';
  staffPick: boolean = false;
  categoryName: string = '';
  categoryId: number = 0;
  parentName?: string;
  location: string = '';
  backers: number = 0;
  percentFunded: number = 0;
  fundingProgress: number = 0;
  deadline: number = 0;
  stateChangedAt: number = 0;
  featuredAt?: number;
  isBacking: boolean = false;
  isStarred: boolean = false;
  friends: string[] = [];

  static from(p: J): PostcardProject {
    const x = new PostcardProject();
    x.name = p.str('name');
    x.blurb = p.str('blurb');
    x.slug = p.str('slug');
    x.photo = p.obj('photo').str('full');
    x.state = p.str('state', 'live');
    x.staffPick = p.bool('staff_pick');
    x.categoryName = p.obj('category').str('name');
    x.categoryId = p.obj('category').num('id');
    x.parentName = p.obj('category').optStr('parent_name');
    x.location = p.obj('location').str('displayable_name', p.obj('location').str('name'));
    x.backers = p.num('backers_count');
    const goal = p.num('goal');
    const pledged = p.num('pledged');
    x.fundingProgress = goal > 0 ? pledged / goal : 0;
    x.percentFunded = Math.floor(x.fundingProgress * 100);
    x.deadline = p.num('deadline');
    x.stateChangedAt = p.num('state_changed_at');
    x.featuredAt = p.optNum('featured_at');
    x.isBacking = p.bool('is_backing');
    x.isStarred = p.bool('is_starred');
    x.friends = p.arr('friends').map((f: J) => f.str('name'));
    return x;
  }

  /** Project.isFeaturedToday */
  get featuredToday(): boolean {
    if (this.featuredAt === undefined) {
      return false;
    }
    const d = new Date();
    d.setHours(0, 0, 0, 0);
    return Math.abs(d.getTime() / 1000 - this.featuredAt) < 86400;
  }
}

function fundingStatusText(state: string): string {
  switch (state) {
    case 'canceled':
      return S('Project_cancelled');
    case 'failed':
      return S('dashboard.creator_project.funding_unsuccessful');
    case 'successful':
      return S('Funding_successful');
    case 'suspended':
      return S('dashboard.creator_project.funding_suspended');
    default:
      return '';
  }
}

function socialText(friends: string[]): string {
  if (friends.length === 1) {
    return S('project.social.friend_is_backer', { 'friend_name': friends[0] });
  } else if (friends.length === 2) {
    return S('project.social.friend_and_friend_are_backers',
      { 'friend_name': friends[0], 'second_friend_name': friends[1] });
  } else if (friends.length > 2) {
    return S('discovery.baseball_card.social.friends_are_backers', {
      'friend_name': friends[0], 'second_friend_name': friends[1], 'remaining_count': String(friends.length - 2)
    }, friends.length - 2);
  }
  return '';
}

@Builder
function categoryPill(icon: Resource, name: string) {
  Row({ space: 4 }) {
    Image(icon).width(12).height(12).fillColor($r('app.color.kds_legacy_ksr_support_300')).objectFit(ImageFit.Contain)
    Text(name).attributeModifier(T(13, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400'))).maxLines(1)
  }
  .height(28)
}

/** DiscoveryPostcardCell + DiscoveryPostcardViewModel. */
@ComponentV2
export struct DiscoveryPostcard {
  @Param project: PostcardProject = new PostcardProject();
  /** The filter category of the page (DiscoveryParams.category). */
  @Param filterCategory?: Category = undefined;
  /** params != nil hides the location (DiscoveryProjectCellRowValue.params). */
  @Param hasParams: boolean = false;

  categoryHidden(): boolean {
    const c = this.filterCategory;
    if (!c) {
      return false;
    }
    return !c.isRoot && this.project.categoryId === c.intId;
  }

  build() {
    Column() {
      // Metadata: "You're a backer!" or "Featured in <category>".
      if (this.project.isBacking || (this.project.featuredToday && this.project.parentName !== undefined)) {
        Row({ space: grid(1) }) {
          Image(this.project.isBacking ? $r('app.media.img_metadata_backing') : $r('app.media.img_metadata_featured'))
            .width(14).height(14).objectFit(ImageFit.Contain)
            .fillColor(this.project.isBacking ? $r('app.color.kds_legacy_ksr_create_700') :
            $r('app.color.kds_legacy_ksr_support_700'))
          Text(this.project.isBacking ? S('discovery.baseball_card.metadata.backer') :
          S('discovery.baseball_card.metadata.featured_project', { 'category_name': this.project.parentName ?? '' }))
            .attributeModifier(T(12, FontWeight.Medium, this.project.isBacking ?
            $r('app.color.kds_legacy_ksr_create_700') : $r('app.color.kds_legacy_ksr_support_700')))
        }
        .padding(grid(1))
        .width('100%')
        .backgroundColor($r('app.color.kds_legacy_ksr_white'))
        .border({ width: 1, color: $r('app.color.kds_legacy_ksr_support_300') })
        .margin({ bottom: grid(1) })
      }
      Column() {
        Stack({ alignContent: Alignment.TopEnd }) {
          Image(this.project.photo).width('100%').aspectRatio(16 / 9).objectFit(ImageFit.Cover)
            .backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
            .accessibilityLevel('no')
          Column()
            .width('100%').height(60)
            .linearGradient({ direction: GradientDirection.Bottom,
              colors: [['rgba(0,0,0,0.5)', 0], ['rgba(0,0,0,0)', 1]] })
            .hitTestBehavior(HitTestMode.None)
          Button({ type: ButtonType.Normal }) {
            Image(this.project.isStarred ? $r('app.media.img_icon_heart_circle') :
              $r('app.media.img_icon_heart_outline_circle'))
              .width(32).height(32).objectFit(ImageFit.Contain).fillColor(Color.White)
          }
          .backgroundColor(Color.Transparent).width(44).height(44)
          .accessibilityText(S('Save'))
          .onClick(() => {
            // WatchProjectViewModel: logged out -> login tout (starProject).
            if (!app.loggedIn) {
              push(Routes.loginTout, 'starProject');
            }
          })
        }
        Column({ space: grid(3) }) {
          if (!(this.categoryHidden() && !this.project.staffPick)) {
            Row({ space: grid(2) }) {
              if (!this.categoryHidden()) {
                categoryPill($r('app.media.img_icon_compass'), this.project.categoryName)
              }
              if (this.project.staffPick) {
                categoryPill($r('app.media.img_icon_small_k'), S('Projects_We_Love'))
              }
            }
          }
          Text() {
            Span(/[\p{P}]$/u.test(this.project.name) ? this.project.name + ' ' : this.project.name + ': ')
              .fontColor($r('app.color.kds_legacy_ksr_support_700'))
            Span(this.project.blurb).fontColor($r('app.color.kds_legacy_ksr_support_400'))
          }
          .fontFamily('Inter').fontSize(18)
          .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          if (this.project.friends.length > 0) {
            Text(socialText(this.project.friends)).attributeModifier(T(13, FontWeight.Medium,
              $r('app.color.kds_legacy_ksr_support_400'))).maxLines(2)
          }
          if (this.project.state !== 'canceled' && this.project.state !== 'suspended') {
            Stack({ alignContent: Alignment.Start }) {
              Row().width('100%').height(3).backgroundColor($r('app.color.kds_legacy_ksr_support_300'))
              if (this.project.state !== 'failed') {
                Row().width((Math.min(Math.max(this.project.fundingProgress, 0), 1) * 100) + '%').height(3)
                  .backgroundColor($r('app.color.kds_legacy_ksr_create_700'))
              }
            }
          }
          if (this.project.state === 'live') {
            Row({ space: grid(4) }) {
              Column() {
                Text(percentage(this.project.percentFunded)).attributeModifier(T(13, FontWeight.Medium,
                  $r('app.color.kds_legacy_ksr_create_700')))
                Text(S('discovery.baseball_card.stats.funded')).attributeModifier(T(13, FontWeight.Regular,
                  $r('app.color.kds_legacy_ksr_create_700')))
              }.alignItems(HorizontalAlign.Start)
              Column() {
                Text(S('Backers_count_separator_backers', { 'backers_count': String(this.project.backers) },
                  this.project.backers).split('\n')[0])
                  .attributeModifier(T(13, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_400')))
                Text(S('discovery.baseball_card.stats.backers')).attributeModifier(T(13, FontWeight.Regular,
                  $r('app.color.kds_legacy_ksr_support_400')))
              }.alignItems(HorizontalAlign.Start)
              Column() {
                Text(duration(this.project.deadline, false, true).time).attributeModifier(T(13, FontWeight.Medium,
                  $r('app.color.kds_legacy_ksr_support_400')))
                Text(duration(this.project.deadline, false, true).unit).attributeModifier(T(13, FontWeight.Regular,
                  $r('app.color.kds_legacy_ksr_support_400')))
              }.alignItems(HorizontalAlign.Start)
            }
          } else {
            Column({ space: grid(1) }) {
              Row({ space: 4 }) {
                Text(fundingStatusText(this.project.state)).attributeModifier(T(14, FontWeight.Medium,
                  this.project.state === 'successful' ? $r('app.color.kds_legacy_ksr_create_700') :
                  $r('app.color.kds_legacy_ksr_support_700')))
              }
              Text(mediumDate(this.project.stateChangedAt)).attributeModifier(T(13, FontWeight.Regular,
                $r('app.color.kds_legacy_ksr_support_400'))).maxLines(1)
            }
            .alignItems(HorizontalAlign.Start)
          }
          if (!this.hasParams && this.project.location.length > 0) {
            Row({ space: grid(1) }) {
              Image($r('app.media.img_location_icon')).width(12).height(12).objectFit(ImageFit.Contain)
                .fillColor($r('app.color.kds_legacy_ksr_support_400'))
              Text(this.project.location).attributeModifier(T(13, FontWeight.Regular,
                $r('app.color.kds_legacy_ksr_support_400'))).maxLines(1)
            }
          }
        }
        .alignItems(HorizontalAlign.Start)
        .padding({ left: grid(3), right: grid(3), top: grid(4), bottom: grid(4) })
        .width('100%')
      }
      .backgroundColor($r('app.color.kds_legacy_ksr_white'))
      .border({ width: 1, color: $r('app.color.kds_legacy_ksr_support_300') })
    }
    .padding({ left: grid(2), right: grid(2), top: grid(3), bottom: grid(3) })
    .width('100%')
    .accessibilityGroup(true)
    .accessibilityText(this.project.name)
    .accessibilityDescription(this.project.blurb + '. ' + fundingStatusText(this.project.state))
    .onClick(() => push(Routes.project, this.project.slug))
  }
}
