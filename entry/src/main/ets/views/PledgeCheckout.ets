import { S } from '../common/Res';
import { T, grid } from '../common/Styles';
import { push, Routes } from '../common/Nav';
import { currency, mediumDate, longDate, monthYearUTC, wholeNumber } from '../common/Format';
import { Reward, PaymentPlan, PaymentIncrement, buildPaymentPlan } from '../api/Rewards';
import { HelpWebParam, HelpType } from './Help';
import { pledge, PledgeContext, PledgeNavBar, AttributedCurrency, GreenButton, estimatedShippingText } from './Pledge';

class SummaryRow {
  text: string;
  amount: string;
  kind: string;

  constructor(text: string, amount: string, kind: string) {
    this.text = text;
    this.amount = amount;
    this.kind = kind;
  }
}

/** Splits a simple-HTML string (<b>) into [text, bold] runs. */
class Run {
  text: string;
  bold: boolean;

  constructor(text: string, bold: boolean) {
    this.text = text;
    this.bold = bold;
  }
}

function boldRuns(s: string, bolds: string[]): Run[] {
  let runs: Run[] = [new Run(s, false)];
  bolds.filter((b: string) => b.length > 0).forEach((b: string) => {
    const next: Run[] = [];
    runs.forEach((r: Run) => {
      if (r.bold) {
        next.push(r);
        return;
      }
      const parts = r.text.split(b);
      parts.forEach((p: string, i: number) => {
        if (i > 0) {
          next.push(new Run(b, true));
        }
        if (p.length > 0) {
          next.push(new Run(p, false));
        }
      });
    });
    runs = next;
  });
  return runs;
}

function htmlRuns(s: string): Run[] {
  const out: Run[] = [];
  const re = /<b>(.*?)<\/b>/g;
  let last = 0;
  let m = re.exec(s);
  while (m) {
    if (m.index > last) {
      out.push(new Run(s.substring(last, m.index), false));
    }
    out.push(new Run(m[1], true));
    last = m.index + m[0].length;
    m = re.exec(s);
  }
  if (last < s.length) {
    out.push(new Run(s.substring(last), false));
  }
  return out;
}

class LinkRun {
  text: string;
  link: string;

  constructor(text: string, link: string) {
    this.text = text;
    this.link = link;
  }
}

/** simpleHtmlAttributedString for <a href="%{x}">text</a> links. */
function linkRuns(s: string): LinkRun[] {
  const out: LinkRun[] = [];
  const re = /<a href="([^"]*)">(.*?)<\/a>/g;
  let last = 0;
  let m = re.exec(s);
  while (m) {
    if (m.index > last) {
      out.push(new LinkRun(s.substring(last, m.index), ''));
    }
    out.push(new LinkRun(m[2], m[1]));
    last = m.index + m[0].length;
    m = re.exec(s);
  }
  if (last < s.length) {
    out.push(new LinkRun(s.substring(last), ''));
  }
  return out;
}

function helpTypeFor(link: string): HelpType {
  if (link.indexOf('privacy') >= 0) {
    return 'privacy';
  }
  if (link.indexOf('cookie') >= 0) {
    return 'cookie';
  }
  return 'terms';
}

@Builder
export function CheckoutBuilder(name: string, param: Object) {
  CheckoutPage()
}

/** PledgeViewController (.pledge) / PostCampaignCheckoutViewController (.latePledge), logged out. */
@ComponentV2
struct CheckoutPage {
  @Local ctx: PledgeContext = pledge;
  @Local plan?: PaymentPlan = undefined;
  @Local potLoading: boolean = false;
  @Local selectedPOT: boolean = false;

  aboutToAppear(): void {
    this.loadPlan();
  }

  isLate(): boolean {
    return pledge.project?.isInPostCampaignPledgingPhase ?? false;
  }

  potEnabled(): boolean {
    return (pledge.project?.isPledgeOverTimeAllowed ?? false) && !this.isLate();
  }

  async loadPlan(): Promise<void> {
    const p = pledge.project;
    if (!p || !this.potEnabled()) {
      return;
    }
    this.potLoading = true;
    try {
      this.plan = await buildPaymentPlan(p.slug, pledge.checkoutTotal().toFixed(2));
    } catch (e) {
      this.plan = undefined;
    }
    this.potLoading = false;
  }

  showPOT(): boolean {
    return this.potEnabled() && (this.potLoading || this.plan !== undefined);
  }

  money(n: number): string {
    const p = this.ctx.project;
    return p ? currency(n, p.currency, p.omitUSCurrencyCode) : '';
  }

  rewardCost(r: Reward): number {
    return this.isLate() ? (r.latePledgeAmount > 0 ? r.latePledgeAmount : r.minimum) : r.minimum;
  }

  estimatedDelivery(): string | undefined {
    const rs: Reward[] = [];
    if (this.ctx.reward) {
      rs.push(this.ctx.reward);
    }
    this.ctx.selectedAddOns().forEach((r: Reward) => {
      rs.push(r);
    });
    let max = 0;
    rs.forEach((r: Reward) => {
      max = Math.max(max, r.estimatedDeliveryOn ?? 0);
    });
    return max > 0 ? S('backing_info_estimated_delivery_date', { 'delivery_date': monthYearUTC(max) }) : undefined;
  }

  rows(): SummaryRow[] {
    const out: SummaryRow[] = [];
    const base = this.ctx.reward;
    if (base && !base.isNoReward) {
      out.push(new SummaryRow(base.title, this.money(this.rewardCost(base)), 'reward'));
      this.ctx.selectedAddOns().forEach((r: Reward) => {
        const q = this.ctx.qty(r.id);
        out.push(new SummaryRow(q > 1 ? wholeNumber(q) + ' x ' + r.title : r.title,
          this.money(this.rewardCost(r) * q), 'addOn'));
      });
      const ship = this.ctx.shippingTotal();
      if (ship > 0) {
        out.push(new SummaryRow(S('Shipping_to_country', { 'country': this.ctx.location?.name ?? '' }),
          this.money(ship), 'shipping'));
      }
      if (this.ctx.bonus > 0) {
        out.push(new SummaryRow(S('Bonus_support'), this.money(this.ctx.bonus), 'bonus'));
      }
    }
    return out;
  }

  estimatedShipping(): string | undefined {
    const p = this.ctx.project;
    const base = this.ctx.reward;
    if (!p || !base || !base.shippingEnabled || !this.ctx.location) {
      return undefined;
    }
    const rs: Reward[] = [base];
    this.ctx.selectedAddOns().forEach((r: Reward) => {
      rs.push(r);
    });
    return estimatedShippingText(rs, p, this.ctx.location.id, this.ctx.quantities);
  }

  confirmationRuns(): Run[] {
    const p = this.ctx.project;
    if (!p) {
      return [];
    }
    const date = longDate(p.deadline);
    if (this.selectedPOT && this.plan && this.plan.increments.length > 0) {
      const amount = this.plan.increments[0].amount;
      return boldRuns(S('If_the_project_reaches_its_funding_goal_the_first_charge_will_be_collected_on_project_deadline',
        { 'amount': amount, 'project_deadline': date }), [amount, date]);
    }
    const total = currency(this.ctx.checkoutTotal(), p.currency);
    return boldRuns(S('If_the_project_reaches_its_funding_goal_you_will_be_charged_total_on_project_deadline_and_receive_proof_of_pledge',
      { 'total': total, 'project_deadline': date }), [total, date]);
  }

  // MARK: - Sections

  @Builder
  planOption(pot: boolean) {
    Row({ space: grid(2) }) {
      Image(this.selectedPOT === pot ? $r('app.media.img_icon_payment_method_selected') :
      $r('app.media.img_icon_payment_method_unselected')).width(24).height(24).objectFit(ImageFit.Contain)
        .alignSelf(ItemAlign.Start).margin({ top: 1 })
      Column({ space: grid(1) }) {
        Text(pot ? S('Pledge_Over_Time') : S('Pledge_in_full'))
          .attributeModifier(T(15, FontWeight.Bold, pot && this.plan && !this.plan.eligible ?
          $r('app.color.kds_legacy_ksr_support_300') : $r('app.color.kds_legacy_ksr_black')))
        if (pot && this.plan && !this.plan.eligible) {
          Text(this.ctx.project?.potMinimumExplanation ?? '')
            .attributeModifier(T(13, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_400')))
            .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(6)
            .backgroundColor($r('app.color.kds_legacy_ksr_support_200'))
        } else if (pot && (this.ctx.project?.potShortPitch ?? '').length > 0) {
          Text(this.selectedPOT && this.ctx.project?.potChargeExplanation ?
            (this.ctx.project?.potShortPitch ?? '') + '\n\n' + this.ctx.project?.potChargeExplanation :
            (this.ctx.project?.potShortPitch ?? ''))
            .attributeModifier(T(12, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
        }
        if (pot && this.selectedPOT && this.plan && this.plan.eligible) {
          Column({ space: grid(2) }) {
            ForEach(this.plan.increments, (inc: PaymentIncrement, idx: number) => {
              Column({ space: 4 }) {
                Text(S('Charge_number', { 'number': String(idx + 1) }))
                  .attributeModifier(T(14, 600, $r('app.color.kds_legacy_ksr_black')))
                Row() {
                  Text(mediumDate(inc.scheduledCollection))
                    .attributeModifier(T(15, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
                    .width(116)
                  Text(inc.amount).attributeModifier(T(15, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
                }
              }
              .alignItems(HorizontalAlign.Start)
            }, (inc: PaymentIncrement, idx: number) => 'inc' + idx)
          }
          .alignItems(HorizontalAlign.Start)
          .margin({ top: 2 })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding(grid(2))
    .onClick(() => {
      if (pot && this.plan && !this.plan.eligible) {
        return;
      }
      this.selectedPOT = pot;
    })
  }

  @Builder
  collectionPlan() {
    Column({ space: grid(1) }) {
      Text(S('Collection_plan')).attributeModifier(T(17, 600, $r('app.color.kds_legacy_ksr_support_700')))
        .margin({ bottom: grid(1) })
      if (this.potLoading) {
        Column({ space: grid(2) }) {
          ForEach([0, 1], (i: number) => {
            Row({ space: grid(2) }) {
              Image($r('app.media.img_icon_payment_method_unselected')).width(24).height(24)
              Row().width(140).height(18).borderRadius(9).backgroundColor($r('app.color.kds_legacy_ksr_support_200'))
            }
            .width('100%').padding(grid(2))
          }, (i: number) => 'sh' + i)
        }
        .backgroundColor($r('app.color.kds_legacy_ksr_white')).borderRadius(grid(2))
      } else {
        Column() {
          this.planOption(false)
          Divider().color($r('app.color.kds_legacy_ksr_support_300'))
          this.planOption(true)
        }
        .backgroundColor($r('app.color.kds_legacy_ksr_white')).borderRadius(grid(2))
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }

  @Builder
  disclaimer() {
    Row({ space: grid(3) }) {
      Image($r('app.media.img_icon_not_a_store')).width(30).height(30).objectFit(ImageFit.Contain)
        .fillColor($r('app.color.kds_legacy_ksr_create_700'))
      Text() {
        Span(S('Kickstarter_is_not_a_store') + '\n').fontWeight(FontWeight.Bold)
        Span(S('Its_a_way_to_bring_creative_projects_to_life') + '\n')
        Span(S('Learn_more_about_accountability')).fontColor($r('app.color.kds_legacy_ksr_create_700'))
          .onClick(() => push(Routes.helpWeb, new HelpWebParam('trust', true)))
      }
      .fontFamily('Inter').fontSize(13).lineHeight(18).fontColor($r('app.color.kds_legacy_ksr_support_400'))
      .layoutWeight(1)
    }
    .padding({ left: grid(3), right: grid(3), top: grid(2), bottom: grid(2) })
    .backgroundColor($r('app.color.kds_legacy_ksr_support_200')).borderRadius(grid(2))
    .width('100%')
  }

  @Builder
  summary() {
    Column() {
      Column({ space: grid(1) }) {
        Text(S('Your_pledge')).attributeModifier(T(17, this.estimatedDelivery() !== undefined ? 600 : FontWeight.Regular,
          $r('app.color.kds_legacy_ksr_support_700')))
        if (this.estimatedDelivery() !== undefined) {
          Text(this.estimatedDelivery()).attributeModifier(T(12, FontWeight.Regular,
            $r('app.color.kds_legacy_ksr_support_400')))
        }
      }
      .alignItems(HorizontalAlign.Start).width('100%')
      .padding({ top: grid(3), bottom: grid(3) })
      .border({ width: { bottom: 1 }, color: $r('app.color.kds_legacy_ksr_support_300') })

      ForEach(this.rows(), (r: SummaryRow, idx: number) => {
        Column() {
          if (r.kind === 'reward' || (r.kind === 'addOn' && idx > 0 && this.rows()[idx - 1].kind === 'reward')) {
            Text(r.kind === 'reward' ? S('backer_modal_reward_title') : S('Add_ons'))
              .attributeModifier(T(15, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
              .width('100%').padding({ top: grid(4) })
          }
          Row() {
            Text(r.text).attributeModifier(T(15, FontWeight.Bold, r.kind === 'bonus' ?
            $r('app.color.kds_legacy_ksr_support_700') : $r('app.color.kds_legacy_ksr_support_400')))
              .layoutWeight(1)
            Text(r.amount).attributeModifier(T(15, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_400')))
          }
          .width('100%')
          .padding({ top: grid(4), bottom: grid(4) })
        }
        .border({ width: { bottom: 1 }, color: $r('app.color.kds_legacy_ksr_support_300') })
      }, (r: SummaryRow, idx: number) => r.kind + idx + r.text + r.amount)

      // PledgeSummaryViewController
      Column({ space: grid(3) }) {
        Row() {
          Column({ space: 4 }) {
            Text(this.ctx.reward?.isNoReward ? S('Pledge_without_a_reward') : S('Pledge_amount'))
              .attributeModifier(T(16, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
          Column() {
            if (this.ctx.project) {
              AttributedCurrency({
                amount: this.ctx.checkoutTotal(), code: this.ctx.project.currency,
                omit: this.ctx.project.omitUSCurrencyCode
              })
              if (this.ctx.project.needsConversion) {
                Text(S('About_reward_amount', { 'reward_amount': currency(this.ctx.checkoutTotal() *
                this.ctx.project.fxRate, this.ctx.project.currentCurrency, this.ctx.project.omitUSCurrencyCode, 2) }))
                  .attributeModifier(T(13, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
              }
            }
          }
          .alignItems(HorizontalAlign.End)
        }
        .width('100%').alignItems(VerticalAlign.Top)
        if (this.selectedPOT && this.plan && this.plan.eligible) {
          Row() {
            Text(S('Pledge_Over_Time')).attributeModifier(T(13, FontWeight.Bold, $r('app.color.kds_legacy_ksr_create_700')))
              .padding({ left: 12, right: 12, top: 6, bottom: 6 }).borderRadius(6)
              .backgroundColor($r('app.color.kds_legacy_ksr_create_100'))
            Blank()
            Text(this.ctx.project?.potChargedAsNPayments ?? '')
              .attributeModifier(T(15, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
          }
          .width('100%')
        }
        if (!this.isLate()) {
          Text() {
            ForEach(this.confirmationRuns(), (r: Run) => {
              Span(r.text).fontWeight(r.bold ? FontWeight.Bold : FontWeight.Regular)
                .fontColor(r.bold ? $r('app.color.kds_legacy_ksr_support_700') : $r('app.color.kds_legacy_ksr_support_400'))
            }, (r: Run, i: number) => i + r.text)
          }
          .fontFamily('Inter').fontSize(12).lineHeight(16).width('100%')
        }
      }
      .padding({ top: grid(4), bottom: grid(6) })
    }
    .padding({ left: grid(4), right: grid(4) })
    .width('100%')
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }

  @Builder
  estimatedShippingBox() {
    Row() {
      Column({ space: grid(1) }) {
        Text(S('Estimated_Shipping')).fontFamily('Inter').fontSize(16).fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.kds_legacy_ksr_support_700'))
        Text(S('This_is_meant_to_give_you')).fontFamily('Inter').fontSize(11)
          .fontColor($r('app.color.kds_legacy_ksr_support_400'))
      }
      .alignItems(HorizontalAlign.Start).layoutWeight(1)
      Column({ space: grid(1) }) {
        Text(this.estimatedShipping() ?? '').fontFamily('Inter').fontSize(15).fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.kds_legacy_ksr_support_700'))
      }
      .alignItems(HorizontalAlign.End)
    }
    .alignItems(VerticalAlign.Top)
    .width('100%')
    .padding({ left: grid(4), right: grid(4), top: grid(2), bottom: grid(2) })
  }

  build() {
    NavDestination() {
      Column() {
        PledgeNavBar({
          title: S('Pledge_flow_navigation_bar_titles.Payment'),
          backLabel: S('Pledge_flow_navigation_bar_titles.Bonus_support')
        })
        Scroll() {
          Column() {
            Column({ space: grid(4) }) {
              Text(S('Checkout')).attributeModifier(T(22, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
                .margin({ top: grid(6) })
              if (this.showPOT()) {
                this.collectionPlan()
              }
              this.disclaimer()
            }
            .alignItems(HorizontalAlign.Start)
            .padding({ left: grid(4), right: grid(4), bottom: grid(4) })
            .width('100%')

            this.summary()
            if (this.estimatedShipping() !== undefined) {
              this.estimatedShippingBox()
            }
          }
        }
        .align(Alignment.Top)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .layoutWeight(1)

        // PledgeViewCTAContainerView
        Column({ space: grid(2) }) {
          Row() {
            Text(S('Total_amount')).attributeModifier(T(16, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
            Blank()
            if (this.ctx.project) {
              AttributedCurrency({
                amount: this.ctx.checkoutTotal(), code: this.ctx.project.currency,
                omit: this.ctx.project.omitUSCurrencyCode
              })
            }
          }
          .width('100%')
          GreenButton({
            title: S('Continue'), isEnabled: !this.potLoading,
            onTap: () => push(Routes.loginTout, 'backProject')
          })
          if (this.isLate()) {
            Text() {
              ForEach(htmlRuns(S('Your_payment_method_will_be_charged')), (r: Run) => {
                Span(r.text).fontWeight(r.bold ? FontWeight.Bold : FontWeight.Regular)
              }, (r: Run, i: number) => i + r.text)
            }
            .fontFamily('Inter').fontSize(11).fontColor($r('app.color.kds_legacy_ksr_support_400'))
            .textAlign(TextAlign.Center).width('100%')
          }
          Text() {
            ForEach(linkRuns(S('By_pledging_you_agree_to_Kickstarters_Terms_of_Use_Privacy_Policy_and_Cookie_Policy')),
              (r: LinkRun) => {
                if (r.link.length > 0) {
                  Span(r.text).fontColor($r('app.color.kds_legacy_ksr_create_700'))
                    .onClick(() => push(Routes.helpWeb, new HelpWebParam(helpTypeFor(r.link), true)))
                } else {
                  Span(r.text)
                }
              }, (r: LinkRun, i: number) => i + r.text)
          }
          .fontFamily('Inter').fontSize(12).lineHeight(17).fontColor($r('app.color.kds_legacy_ksr_support_400'))
          .textAlign(TextAlign.Center).padding({ left: grid(3), right: grid(3) })
          .width('100%')
        }
        .padding({ left: grid(3), right: grid(3), top: grid(3), bottom: grid(2) })
        .width('100%')
        .backgroundColor($r('app.color.kds_legacy_ksr_white'))
        .borderRadius({ topLeft: 20, topRight: 20 })
        .shadow({ radius: 2, color: '#1F000000', offsetY: -1 })
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
      }
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
  }
}
