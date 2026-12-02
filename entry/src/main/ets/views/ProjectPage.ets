import { LengthMetrics } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';
import { app } from '../common/AppState';
import { S, abilityContext } from '../common/Res';
import { T, grid } from '../common/Styles';
import { push, Routes, navStack } from '../common/Nav';
import { currency, duration, mediumDate, shortDate, wholeNumber } from '../common/Format';
import { parseHtml, HtmlElement, TextSpan } from '../common/Html';
import { openExternal } from '../common/OpenUrl';
import { ExternalEmbed } from '../components/ExternalEmbed';
import { RichTextView } from '../components/RichTextView';
import { featureProjectStoryRichTextEnabled } from '../common/Flags';
import { Project, Faq, fetchProject, EnvironmentalCommitment } from '../api/Project';
import { webBaseUrl } from '../api/Config';
import { ProjectWebParam } from './ProjectWeb';
import { HelpType, HelpWebParam } from './Help';
import { pledge } from './Pledge';
import { SimilarProjectsView, ProjectCard, SimilarState, fetchSimilarProjects } from '../components/SimilarProjects';

type Section = 'overview' | 'campaign' | 'faq' | 'risks' | 'aiDisclosure' | 'environmentalCommitments';

function sectionTitle(s: Section): string {
  switch (s) {
    case 'campaign':
      return S('Campaign');
    case 'environmentalCommitments':
      return S('Environmental_commitments');
    case 'faq':
      return S('Faq');
    case 'aiDisclosure':
      return S('Use_of_ai');
    case 'risks':
      return S('Risks');
    default:
      return S('Overview');
  }
}

function commitmentTitle(c: string): string {
  switch (c.toUpperCase()) {
    case 'LONG_LASTING_DESIGN':
      return S('Long_lasting_design');
    case 'SUSTAINABLE_MATERIALS':
      return S('Sustainable_materials');
    case 'ENVIRONMENTALLY_FRIENDLY_FACTORIES':
      return S('Environmentally_friendly_factories');
    case 'SUSTAINABLE_DISTRIBUTION':
      return S('Sustainable_distribution');
    case 'REUSABILITY_AND_RECYCLABILITY':
      return S('Reusability_and_recyclability');
    default:
      return S('Something_else');
  }
}

/** Opens a project (ProjectPageViewController presented in a navigation controller). */
export function openProject(param: string): void {
  push(Routes.project, param);
}

@Builder
export function ProjectPageBuilder(name: string, param: Object) {
  ProjectPage({ param: param as string })
}

@ComponentV2
struct ProjectPage {
  @Param param: string = '';
  @Local project?: Project = undefined;
  @Local loading: boolean = true;
  @Local error: boolean = false;
  @Local section: Section = 'overview';
  @Local faqExpanded: boolean[] = [];
  @Local storyElements: HtmlElement[] = [];
  @Local playVideo: boolean = false;
  @Local showNotice: boolean = false;
  @Local pinchIndex: number = -1;
  @Local pinchScale: number = 1;
  mediaControllers: Map<number, VideoController> = new Map<number, VideoController>();

  mediaController(i: number): VideoController {
    let c = this.mediaControllers.get(i);
    if (!c) {
      c = new VideoController();
      this.mediaControllers.set(i, c);
    }
    return c;
  }
  private scroller: Scroller = new Scroller();
  private video: VideoController = new VideoController();

  @Local similar: ProjectCard[] = [];
  @Local similarState: SimilarState = 'loading';

  aboutToAppear(): void {
    this.load();
  }

  async loadSimilar(pid: string): Promise<void> {
    this.similarState = 'loading';
    try {
      this.similar = await fetchSimilarProjects(pid);
      this.similarState = 'loaded';
    } catch (e) {
      this.similarState = 'error';
    }
  }

  async load(): Promise<void> {
    this.loading = true;
    this.error = false;
    try {
      const p = await fetchProject(this.param);
      this.project = p;
      this.loadSimilar(String(p.pid));
      this.faqExpanded = p.faqs.map(() => false);
      this.storyElements = parseHtml(p.story);
    } catch (e) {
      this.error = true;
    }
    this.loading = false;
  }

  tabs(): Section[] {
    const p = this.project;
    if (!p) {
      return ['overview'];
    }
    if (p.displayPrelaunch) {
      return ['overview'];
    }
    const t: Section[] = ['overview', 'campaign', 'faq', 'risks'];
    if (p.aiDisclosure && p.aiDisclosure.involvesAi) {
      t.push('aiDisclosure');
    }
    if (p.environmentalCommitments.length > 0) {
      t.push('environmentalCommitments');
    }
    return t;
  }

  share(): void {
    const p = this.project;
    if (!p) {
      return;
    }
    const data = new systemShare.SharedData({ utd: utd.UniformDataType.HYPERLINK, content: p.url, title: p.name });
    const controller = new systemShare.ShareController(data);
    controller.show(abilityContext(), {
      previewMode: systemShare.SharePreviewMode.DEFAULT,
      selectionMode: systemShare.SelectionMode.SINGLE
    }).catch(() => {
    });
  }

  save(): void {
    if (!app.loggedIn) {
      push(Routes.loginTout, 'starProject');
    }
  }

  ctaTitle(): string {
    const p = this.project;
    if (!p) {
      return '';
    }
    if (p.displayPrelaunch) {
      return p.isWatched ? S('Saved') : S('Notify_me_on_launch');
    }
    if (p.isInPostCampaignPledgingPhase) {
      return S('Back_this_project');
    }
    return p.stateLower === 'live' ? S('Back_this_project') : S('View_rewards');
  }

  // MARK: - Overview

  @Builder
  statColumn(title: string, subtitle: string, green: boolean) {
    Column() {
      Text(title).attributeModifier(T(15, FontWeight.Medium,
        green ? $r('app.color.kds_legacy_ksr_create_700') : $r('app.color.kds_legacy_ksr_support_400')))
      Text(subtitle).attributeModifier(T(15, FontWeight.Regular,
        green ? $r('app.color.kds_legacy_ksr_create_700') : $r('app.color.kds_legacy_ksr_support_400')))
    }
    .alignItems(HorizontalAlign.Start)
  }

  fundingStatus(p: Project): string {
    const date = mediumDate(p.stateChangedAt);
    switch (p.stateLower) {
      case 'canceled':
        return S('discovery.baseball_card.status_banner.canceled_date', { 'date': date });
      case 'failed':
        return S('creator.project_preview.subtitle.funding_unsuccessful_on_deadline', { 'deadline': date });
      case 'successful':
        return S('project.status.project_was_successfully_funded_on_deadline', { 'deadline': date });
      case 'suspended':
        return S('discovery.baseball_card.status_banner.suspended_date', { 'date': date });
      default:
        return '';
    }
  }

  @Builder
  mainCell(p: Project) {
    Column() {
      Stack() {
        if (this.playVideo && p.videoUrl) {
          Video({ src: p.videoUrl, controller: this.video })
            .autoPlay(true)
            .controls(true)
            .objectFit(ImageFit.Contain)
            .width('100%')
            .aspectRatio(16 / 9)
            .backgroundColor(Color.Black)
            .onFinish(() => {
              this.playVideo = false;
            })
            .onError(() => {
              hilog.warn(0x0000, 'Project', 'video error');
            })
        } else {
          Image(p.imageUrl).width('100%').aspectRatio(16 / 9).objectFit(ImageFit.Cover)
            .backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
          if (p.videoUrl) {
            Row() {
              Image($r('app.media.img_play_arrow_icon')).width(60).height(48).objectFit(ImageFit.Contain)
            }
            .accessibilityText(S('accessibility.projects.buttons.play_video'))
            .onClick(() => {
              this.playVideo = true;
            })
          }
        }
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 12 })

      Column({ space: grid(2) }) {
        Column({ space: 6 }) {
          Text(p.name).attributeModifier(T(22, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
            .width('100%')
          Row({ space: 6 }) {
            Image(p.creatorImageUrl).width(18).height(18).borderRadius(9).objectFit(ImageFit.Cover)
              .backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
            Text(S('project.creator.by_creator', { 'creator_name': p.creatorName }))
              .attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_700')))
              .layoutWeight(1)
          }
          .width('100%')
          .onClick(() => push(Routes.creator, new ProjectWebParam('creator', p.url)))
        }
        .padding({ top: grid(3) })

        if (p.projectNotice !== undefined) {
          this.alertBanner()
        }

        Text(p.blurb).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
          .width('100%')
          .margin({ top: grid(1) })

        Row() {
          Row({ space: 6 }) {
            Image($r('app.media.img_category_icon')).width(18).height(18).fillColor($r('app.color.kds_legacy_ksr_support_400'))
              .objectFit(ImageFit.Contain)
            Text(p.categoryName).attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
          }
          .layoutWeight(1)

          if (p.locationName.length > 0) {
            Row({ space: 6 }) {
              Image($r('app.media.img_location_icon')).width(18).height(18).fillColor($r('app.color.kds_legacy_ksr_support_400'))
                .objectFit(ImageFit.Contain)
              Text(p.locationName).attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
                .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .layoutWeight(1)
          }
        }
        .width('100%')
        .margin({ top: grid(2) })

        if (!p.displayPrelaunch) {
          Stack({ alignContent: Alignment.Start }) {
            Row().width('100%').height(4).backgroundColor($r('app.color.kds_legacy_ksr_support_300'))
            Row().width(`${Math.min(Math.max(p.fundingProgress, 0), 1) * 100}%`).height(4)
              .backgroundColor(['canceled', 'failed', 'suspended'].indexOf(p.stateLower) >= 0 ?
              $r('app.color.kds_legacy_ksr_support_400') : $r('app.color.kds_legacy_ksr_create_700'))
          }
          .width('100%')
          .margin({ top: grid(1) })

          Row() {
            Column() {
              Text(currency(p.needsConversion ? p.convertedPledged : p.pledged,
                p.needsConversion ? p.currentCurrency : p.currency, p.omitUSCurrencyCode))
                .attributeModifier(T(15, FontWeight.Medium, $r('app.color.kds_legacy_ksr_create_700')))
              Text(S('activity.project_state_change.pledged_of_goal', {
                'goal': currency(p.needsConversion ? p.convertedGoal : p.goal,
                  p.needsConversion ? p.currentCurrency : p.currency, p.omitUSCurrencyCode)
              })).attributeModifier(T(15, FontWeight.Regular, $r('app.color.kds_legacy_ksr_create_700')))
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            this.statColumn(S('Backers_count_separator_backers', { 'backers_count': wholeNumber(p.backersCount) },
              p.backersCount).split('\n')[0],
              S('Backers_count_separator_backers', { 'backers_count': wholeNumber(p.backersCount) },
                p.backersCount).split('\n').pop() ?? '', false)
            Blank().width(36)
            if (p.stateLower === 'live') {
              this.statColumn(duration(p.deadline, false, true).time, duration(p.deadline, false, true).unit, false)
            }
          }
          .alignItems(VerticalAlign.Top)
          .width('100%')
          .margin({ top: grid(2) })

          if (p.stateLower !== 'live' && this.fundingStatus(p).length > 0) {
            Text(this.fundingStatus(p)).attributeModifier(T(14, FontWeight.Medium,
              p.stateLower === 'successful' ? $r('app.color.kds_legacy_ksr_create_700') :
              $r('app.color.kds_legacy_ksr_support_400'))).width('100%')
          }

          if (p.needsConversion) {
            Text(S('discovery.baseball_card.stats.convert_from_pledged_of_goal', {
              'pledged': currency(p.pledged, p.currency, p.omitUSCurrencyCode),
              'goal': currency(p.goal, p.currency, p.omitUSCurrencyCode)
            })).attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
              .fontStyle(FontStyle.Italic)
              .width('100%')
              .margin({ top: grid(1) })
          }
        }
      }
      .padding({ left: grid(4), right: grid(4), bottom: grid(3) })
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
  }

  @Builder
  subpageRow(title: string, count: number, onTap: () => void) {
    Row() {
      Text(title).attributeModifier(T(16, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
      Blank()
      Text(wholeNumber(count)).attributeModifier(T(13, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_700')))
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
    }
    .width('100%')
    .padding({ left: grid(2), right: grid(2), top: grid(2), bottom: grid(2) })
    .border({ width: { top: 1 }, color: $r('app.color.kds_legacy_ksr_support_300') })
    .onClick(onTap)
  }

  // MARK: - Tabs content

  @Builder
  header(text: string) {
    Text(text).attributeModifier(T(28, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
      .width('100%')
      .padding({ left: grid(4), right: grid(4), top: grid(4), bottom: grid(2) })
  }

  @Builder
  richText(e: HtmlElement) {
    Text() {
      ForEach(e.spans, (s: TextSpan) => {
        Span(s.text)
          .fontFamily('Inter')
          .fontSize(s.header > 0 ? 30 - s.header * 2 : 16)
          .fontWeight(s.bold || s.header > 0 ? FontWeight.Bold : FontWeight.Regular)
          // A header's font replaces the emphasis/bold font (TextViewElementCellViewModel).
          .fontStyle(s.italic && s.header === 0 ? FontStyle.Italic : FontStyle.Normal)
          .fontColor(s.link ? $r('app.color.kds_legacy_ksr_create_700') : $r('app.color.kds_legacy_ksr_support_700'))
          .decoration({ type: s.link ? TextDecorationType.Underline : TextDecorationType.None })
          .onClick(() => {
            if (s.link) {
              push(Routes.web, s.link);
            }
          })
      }, (s: TextSpan, i: number) => i + s.text)
    }
    // minimumLineHeight 22 (25 for headers); lineHeight() is not applied to spans.
    .lineSpacing(LengthMetrics.vp(e.spans.some((s: TextSpan) => s.header > 0) ? 0 : 3))
    .width('100%')
    // layoutMargins: topBottom gridHalf(3), leftRight grid(3) (Styles.grid is 6 pt), plus the text view's inset.
    .padding({ left: 18, right: 18, top: 12, bottom: 12 })
  }

  @Builder
  campaign() {
    this.header(S('Campaign'))
    ForEach(this.storyElements, (e: HtmlElement, i: number) => {
      if (e.kind === 'text') {
        this.richText(e)
      } else if (e.kind === 'image') {
        Column({ space: 6 }) {
          Image(e.src).width('100%').objectFit(ImageFit.Contain).autoResize(true)
            .scale({ x: this.pinchIndex === i ? this.pinchScale : 1, y: this.pinchIndex === i ? this.pinchScale : 1 })
            .zIndex(this.pinchIndex === i ? 10 : 0)
            .priorityGesture(PinchGesture({ fingers: 2 })
              .onActionStart(() => {
                this.pinchIndex = i;
                this.pinchScale = 1;
              })
              .onActionUpdate((ev: GestureEvent) => {
                // ImageViewElementCell.pinch: zooms in only (scale >= 1).
                this.pinchScale = Math.max(1, ev.scale);
              })
              .onActionEnd(() => {
                this.getUIContext().animateTo({ duration: 300 }, () => {
                  this.pinchScale = 1;
                });
                setTimeout(() => {
                  this.pinchIndex = -1;
                }, 300);
              }))
            .onClick(() => {
              if (e.href) {
                // didSelectCampaignImageLink -> goToURL -> UIApplication.shared.open
                openExternal(e.href);
              }
            })
          if (e.caption && e.caption.length > 0) {
            Text(e.caption).attributeModifier(T(13, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
              .fontStyle(FontStyle.Italic)
          }
        }
        .zIndex(this.pinchIndex === i ? 10 : 0)
        .padding({ left: 18, right: 18, top: 9, bottom: 9 })
      } else if (e.kind === 'video' || e.kind === 'audio') {
        Video({ src: e.src, previewUri: e.thumbnail, controller: this.mediaController(i) })
          .controls(true)
          .width('100%')
          .aspectRatio(e.kind === 'audio' ? 6 : 16 / 9)
          .padding({ left: grid(2), right: grid(2) })
          // didEndDisplaying: pausePlayback() keeps the seek time.
          .onVisibleAreaChange([0.0], (visible: boolean) => {
            if (!visible) {
              this.mediaController(i).pause();
            }
          })
      } else if (e.kind === 'external') {
        Column() {
          ExternalEmbed({ src: e.src, contentHeight: e.height ?? 0 })
        }
        .padding({ left: 18, right: 18, top: 9, bottom: 9 })
      }
    }, (e: HtmlElement, i: number) => 'st' + i)
  }

  @Builder
  faqs(p: Project) {
    this.header(S('Frequently_asked_questions'))
    if (app.loggedIn) {
      Text(S('Ask_a_question')).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_create_700')))
        .padding(grid(4))
    }
    if (p.faqs.length === 0) {
      Text(app.loggedIn ? S('Ask_the_project_creator_directly') : S('Log_in_to_ask_the_project_creator_directly'))
        .attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
        .width('100%').padding({ left: grid(4), right: grid(4), top: grid(2) })
      Text(S('Looks_like_there_arent_any_frequently_asked_questions'))
        .attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
        .width('100%').padding({ left: grid(4), right: grid(4), top: grid(2) })
    }
    ForEach(p.faqs, (f: Faq, i: number) => {
      Column({ space: grid(2) }) {
        Row({ space: grid(2) }) {
          Text(f.question).attributeModifier(T(17, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
            .layoutWeight(1)
          Stack() {
            SymbolGlyph(this.faqExpanded[i] ? $r('sys.symbol.chevron_up') : $r('sys.symbol.chevron_down'))
              .fontSize(16).fontColor([$r('app.color.kds_legacy_ksr_support_700')])
          }
          .width(grid(5)).height(grid(5))
          .backgroundColor($r('app.color.kds_legacy_ksr_support_100')).borderRadius(grid(1))
        }
        .alignItems(VerticalAlign.Top)
        .width('100%')

        if (this.faqExpanded[i]) {
          Text(f.answer).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
            .width('100%')
          Text('Updated ' + shortDate(f.createdAt))
            .attributeModifier(T(11, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_500')))
            .padding(grid(1))
            .backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
            .borderRadius(grid(1))
        }
      }
      .alignItems(HorizontalAlign.Start)
      .padding({ left: grid(4), right: grid(4), top: grid(2), bottom: grid(2) })
      .border({ width: { bottom: 1 }, color: $r('app.color.kds_legacy_ksr_support_300') })
      .onClick(() => {
        const a = this.faqExpanded.slice();
        a[i] = !a[i];
        this.faqExpanded = a;
      })
    }, (f: Faq, i: number) => 'faq' + i)
  }

  @Builder
  linkDisclaimer(text: string, t: HelpType) {
    Text(text).attributeModifier(T(15, FontWeight.Regular, $r('app.color.kds_legacy_ksr_create_700')))
      .decoration({ type: TextDecorationType.Underline })
      .width('100%')
      .padding(grid(4))
      .onClick(() => push(Routes.helpWeb, new HelpWebParam(t, true)))
  }

  @Builder
  risks(p: Project) {
    this.header(S('Risks_and_challenges'))
    Text(p.risks).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
      .width('100%').padding({ left: grid(4), right: grid(4) })
    this.linkDisclaimer(S('Learn_about_accountability_on_Kickstarter'), 'trust')
  }

  @Builder
  categoryDescription(title: string, body: string) {
    Column({ space: grid(1) }) {
      Text(title).attributeModifier(T(20, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
      Text(body).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding({ left: grid(4), right: grid(4), top: grid(2), bottom: grid(2) })
  }

  @Builder
  checkItem(text: string) {
    Row({ space: grid(1) }) {
      Image($r('app.media.img_checkmark_icon')).width(14).height(14).fillColor($r('app.color.kds_legacy_ksr_create_700'))
        .objectFit(ImageFit.Contain)
      Text(text).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
        .layoutWeight(1)
    }
    .alignItems(VerticalAlign.Top)
    .width('100%')
  }

  @Builder
  aiDisclosure(p: Project) {
    this.header(S('Use_of_ai'))
    if (p.aiDisclosure) {
      if (p.aiDisclosure.involvesFunding && (p.aiDisclosure.fundingForAiAttribution ||
        p.aiDisclosure.fundingForAiConsent || p.aiDisclosure.fundingForAiOption)) {
        Column({ space: grid(1) }) {
          Text(S('My_project_seeks_funding_for_AI_technology'))
            .attributeModifier(T(20, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
          if (p.aiDisclosure.fundingForAiAttribution) {
            this.checkItem(S('The_owners_of_those_works'))
          }
          if (p.aiDisclosure.fundingForAiConsent) {
            this.checkItem(S('For_the_database_or_source_I_will_use'))
          }
          if (p.aiDisclosure.fundingForAiOption) {
            this.checkItem(S('There_is_or_will_be_an_opt'))
          }
        }
        .alignItems(HorizontalAlign.Start)
        .padding({ left: grid(4), right: grid(4), top: grid(2), bottom: grid(2) })
      }
      if (p.aiDisclosure.involvesGeneration) {
        Column({ space: grid(1) }) {
          Text(S('I_plan_to_use_AI_generated_content'))
            .attributeModifier(T(20, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
          if (p.aiDisclosure.generatedByAiDetails) {
            Text(S('What_parts_of_your_project_will_use_AI_generated_content'))
              .attributeModifier(T(17, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
            Text(p.aiDisclosure.generatedByAiDetails)
              .attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
          }
          if (p.aiDisclosure.generatedByAiConsent) {
            Text(S('Do_you_have_the_consent_of_the_owners_of_the_works_used_for_AI'))
              .attributeModifier(T(17, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
            Text(p.aiDisclosure.generatedByAiConsent)
              .attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
          }
        }
        .alignItems(HorizontalAlign.Start)
        .padding({ left: grid(4), right: grid(4), top: grid(2), bottom: grid(2) })
      }
      if (p.aiDisclosure.involvesOther && p.aiDisclosure.otherAiDetails) {
        this.categoryDescription(S('I_am_incorporating_AI_in_my_project'), p.aiDisclosure.otherAiDetails)
      }
    }
    this.linkDisclaimer(S('Learn_about_AI_policy_on_Kickstarter'), 'aiDisclosure')
  }

  @Builder
  environmental(p: Project) {
    this.header(S('Environmental_commitments'))
    ForEach(p.environmentalCommitments, (c: EnvironmentalCommitment) => {
      this.categoryDescription(commitmentTitle(c.category), c.description)
    }, (c: EnvironmentalCommitment, i: number) => 'env' + i)
    Text() {
      Span(S('Visit_our_Environmental_Resources_Center', undefined, undefined, 'Visit our Environmental Resources Center'))
        .fontColor($r('app.color.kds_legacy_ksr_create_700'))
        .decoration({ type: TextDecorationType.Underline })
        .onClick(() => push(Routes.helpWeb, new HelpWebParam('environment', true)))
      Span(' ' + S('To_learn_how_Kickstarter_encourages_sustainable_practices'))
        .fontColor($r('app.color.kds_legacy_ksr_support_700'))
    }
    .fontFamily('Inter').fontSize(15)
    .width('100%').padding(grid(4))
  }

  // MARK: - Body

  @Builder
  navBar() {
    Row() {
      Row() {
        Image($r('app.media.img_icon_cross')).width(18).height(18).fillColor($r('app.color.kds_legacy_ksr_support_700'))
      }
      .width(44).height(44).borderRadius(22).justifyContent(FlexAlign.Center)
      .backgroundColor($r('app.color.kds_legacy_ksr_white'))
      .shadow({ radius: 10, color: '#14000000' })
      // The source sets no label: VoiceOver reads the image name ("icon--cross").
      .accessibilityText('icon cross')
      .onClick(() => navStack.pop())

      Blank()
      if (this.project) {
        Image($r('app.media.img_icon_share')).width(22).height(22).fillColor($r('app.color.kds_legacy_ksr_support_700'))
          .objectFit(ImageFit.Contain)
          .margin({ right: 28 })
          .accessibilityText(S('dashboard.accessibility_label_share_project'))
          .onClick(() => this.share())
        Image(this.project.isWatched ? $r('app.media.img_icon_heart') : $r('app.media.img_icon_heart_outline'))
          .width(24).height(24).fillColor($r('app.color.kds_legacy_ksr_support_700'))
          .objectFit(ImageFit.Contain)
          .accessibilityText(S('Toggle_saving_this_project'))
          .accessibilityDescription(this.project.isWatched ? S('Saved') : S('Unsaved'))
          .onClick(() => this.save())
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 12, right: 20 })
  }

  @Builder
  tabBar() {
    Scroll() {
      Row() {
        ForEach(this.tabs(), (s: Section) => {
          Text(sectionTitle(s).toUpperCase())
            .attributeModifier(T(13, this.section === s ? FontWeight.Bold : FontWeight.Medium,
              this.section === s ? $r('app.color.kds_legacy_Project_Navigation_selected') :
              $r('app.color.kds_legacy_ksr_support_400')))
            .height(44)
            .padding({ left: 12, right: 12 })
            .border({ width: { bottom: 2 }, color: { bottom: this.section === s ?
              $r('app.color.kds_legacy_Project_Navigation_selected') : Color.Transparent } })
            .accessibilityText(sectionTitle(s))
            .onClick(() => {
              this.section = s;
              this.scroller.scrollEdge(Edge.Top);
            })
        }, (s: Section) => s)
      }
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .align(Alignment.Start)
    .shadow({ radius: 4, color: '#14000000', offsetY: 2 })
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }

  /** AlertBanner: "Kickstarter has restricted this creator". */
  @Builder
  alertBanner() {
    Row() {
      Image($r('app.media.img_icon_alert')).width(grid(3)).height(grid(3)).objectFit(ImageFit.Contain)
        .fillColor($r('app.color.kds_Text_Accent_Red_bolder'))
        .margin({ right: grid(1) })
      Column({ space: grid(2) }) {
        Text(S('project_project_notices_header'))
          .attributeModifier(T(15, FontWeight.Medium, $r('app.color.kds_Text_primary')))
        Text(S('project_project_notices_notice_intro'))
          .attributeModifier(T(15, FontWeight.Regular, $r('app.color.kds_Text_primary')))
        Button({ type: ButtonType.Normal }) {
          Text(S('project_project_notices_notice_cta'))
            .attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_legacy_ksr_black')))
        }
        .backgroundColor(Color.Transparent)
        .border({ width: 1, color: $r('app.color.kds_legacy_ksr_support_300'), radius: 8 })
        .padding({ left: 12, right: 12, top: 7, bottom: 7 })
        .onClick(() => {
          this.showNotice = true;
        })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .alignItems(VerticalAlign.Top)
    .width('100%')
    .padding(grid(3))
    .backgroundColor($r('app.color.kds_Background_Accent_Red_subtle'))
    .borderRadius(8)
    .border({ width: { left: 8 }, color: $r('app.color.kds_Text_Accent_Red_bolder'), radius: 8 })
    .clip(true)
  }

  /** RestrictedCreatorViewController (form sheet, medium detent). */
  @Builder
  noticeSheet() {
    Scroll() {
      Column({ space: grid(3) }) {
        Text(S('project_project_notices_header'))
          .attributeModifier(T(20, FontWeight.Bold, $r('app.color.kds_Text_primary')))
        Text(this.project?.projectNotice ?? '')
          .attributeModifier(T(16, FontWeight.Regular, $r('app.color.kds_Text_primary')))
        Text(S('project_project_notices_notice_sheet_cta'))
          .attributeModifier(T(16, FontWeight.Regular, $r('app.color.kds_Text_primary')))
          .decoration({ type: TextDecorationType.Underline })
          .onClick(() => push(Routes.helpWeb, new HelpWebParam('trust', true)))
        Button({ type: ButtonType.Normal }) {
          Text(S('general.alert.buttons.ok')).attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
        }
        .width('100%').height(48).borderRadius(8)
        .backgroundColor($r('app.color.kds_Background_action'))
        .onClick(() => {
          this.showNotice = false;
        })
      }
      .alignItems(HorizontalAlign.Start)
      .padding({ left: grid(4), right: grid(4), top: grid(6), bottom: grid(4) })
    }
    .align(Alignment.Top)
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }

  build() {
    NavDestination() {
      Column() {
        this.navBar()
        this.tabBar()
        Stack() {
          if (this.project) {
            Scroll(this.scroller) {
              Column() {
                if (this.section === 'overview') {
                  this.mainCell(this.project)
                  if (!this.project.displayPrelaunch) {
                    this.subpageRow(S('project.menu.buttons.comments'), this.project.commentsCount,
                      () => push(Routes.comments, this.project?.slug ?? ''))
                    this.subpageRow(S('project.menu.buttons.updates'), this.project.updatesCount,
                      () => push(Routes.updates, new ProjectWebParam('updates', this.project?.url ?? '')))
                    Divider().color($r('app.color.kds_legacy_ksr_support_300'))
                  }
                  // Not shown on error (SimilarProjectsState.error / .hidden).
                  if (this.similarState !== 'error') {
                    SimilarProjectsView({ state: this.similarState, projects: this.similar })
                  }
                } else if (this.section === 'campaign' && featureProjectStoryRichTextEnabled() &&
                  this.project.storyRichText !== undefined) {
                  RichTextView({ elements: this.project.storyRichText })
                } else if (this.section === 'campaign') {
                  this.campaign()
                } else if (this.section === 'faq') {
                  this.faqs(this.project)
                } else if (this.section === 'risks') {
                  this.risks(this.project)
                } else if (this.section === 'aiDisclosure') {
                  this.aiDisclosure(this.project)
                } else {
                  this.environmental(this.project)
                }
                Blank().height(120)
              }
              .width('100%')
            }
            .scrollBar(BarState.Off)
            .align(Alignment.Top)
            .width('100%')
            .height('100%')
          } else if (this.loading) {
            LoadingProgress().width(40).height(40).color($r('app.color.kds_legacy_ksr_support_400'))
          }
        }
        .layoutWeight(1)

        // PledgeCTAContainerView
        Column() {
          if (this.error) {
            Row({ space: grid(2) }) {
              Text(S('Something_went_wrong_please_try_again'))
                .attributeModifier(T(14, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_700'))).layoutWeight(1)
              Button({ type: ButtonType.Normal }) {
                Text(S('Retry')).attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
              }
              .height(48).padding({ left: 16, right: 16 }).borderRadius(4)
              .backgroundColor($r('app.color.kds_Background_action'))
              .onClick(() => this.load())
            }
            .width('100%')
          } else if (this.loading) {
            Row() {
              LoadingProgress().width(30).height(30).color($r('app.color.kds_legacy_ksr_support_400'))
            }.height(48)
          } else {
            Button({ type: ButtonType.Normal }) {
              Text(this.ctaTitle()).attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
            }
            .width('100%').height(48).borderRadius(4)
            .backgroundColor(this.project?.displayPrelaunch && this.project?.isWatched ?
            $r('app.color.kds_Background_action') : $r('app.color.kds_Background_Action_primary'))
            .onClick(() => {
              if (this.project?.displayPrelaunch) {
                this.save();
              } else {
                pledge.project = this.project;
                push(Routes.rewards, this.project?.slug ?? '');
              }
            })
          }
        }
        .padding({ left: 16, right: 16, top: 20, bottom: 20 })
        .width('100%')
        .backgroundColor($r('app.color.kds_legacy_ksr_white'))
        .borderRadius({ topLeft: 16, topRight: 16 })
        .shadow({ radius: 12, color: '#1F000000', offsetY: -2 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.kds_legacy_ksr_white'))
      .bindSheet($$this.showNotice, this.noticeSheet(), {
        height: SheetSize.MEDIUM, dragBar: true, showClose: false,
        backgroundColor: $r('app.color.kds_legacy_ksr_white')
      })
    }
    .hideTitleBar(true)
  }
}
