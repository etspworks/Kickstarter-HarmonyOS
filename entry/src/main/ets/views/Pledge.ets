import { LengthMetrics } from '@kit.ArkUI';
import { S } from '../common/Res';
import { T, grid } from '../common/Styles';
import { navStack, push, Routes } from '../common/Nav';
import { currency, duration, wholeNumber, monthYearUTC } from '../common/Format';
import { Project } from '../api/Project';
import { Reward, RewardItem, ShippingRule, fetchSortedRewards, fetchShippableLocations,
  ShippableLocation } from '../api/Rewards';

/** PledgeViewData: the pledge flow's shared state. */
@ObservedV2
export class PledgeContext {
  @Trace project?: Project;
  /** The base reward (rewards.first in PledgeViewData). */
  @Trace reward?: Reward;
  @Trace location?: ShippableLocation;
  /** Add-ons offered on the add-ons screen (allAddOnRewards). */
  @Trace addOns: Reward[] = [];
  /** Selected quantities of add-ons by reward id. */
  @Trace quantities: Map<number, number> = new Map<number, number>();
  /** Bonus support, or the pledge amount for "No reward". */
  @Trace bonus: number = 0;

  qty(id: number): number {
    return this.quantities.get(id) ?? 0;
  }

  selectedAddOns(): Reward[] {
    return this.addOns.filter((r: Reward) => this.qty(r.id) > 0);
  }

  /** calculateAllRewardsTotal: base reward + add-ons x quantity (no reward counts 0). */
  rewardsTotal(): number {
    const base = this.reward;
    let t = base && !base.isNoReward ? base.minimum : 0;
    this.selectedAddOns().forEach((r: Reward) => {
      t += r.minimum * this.qty(r.id);
    });
    return t;
  }

  /** calculateShippingTotal for the selected shipping rule. */
  shippingTotal(): number {
    const base = this.reward;
    if (!base || !base.shippingEnabled || !this.location) {
      return 0;
    }
    let t = base.rule(this.location.id)?.cost ?? 0;
    this.selectedAddOns().forEach((r: Reward) => {
      if (r.shippingEnabled) {
        t += (r.rule(this.location?.id)?.cost ?? 0) * this.qty(r.id);
      }
    });
    return t;
  }

  /** The add-ons screen's pledge amount (shipping not included). */
  pledgeAmount(): number {
    return this.rewardsTotal() + this.bonus;
  }

  /** The checkout total: rewards + shipping + bonus. */
  checkoutTotal(): number {
    return this.rewardsTotal() + this.shippingTotal() + this.bonus;
  }
}

export const pledge: PledgeContext = new PledgeContext();

// MARK: - SharedFunctions

export function isLive(p: Project): boolean {
  return p.stateLower === 'live';
}

export function rewardIsAvailable(r: Reward): boolean {
  return r.available || r.isNoReward;
}

function rewardRequiresShippingLocation(r: Reward): boolean {
  return !(r.isNoReward || r.isDigital || r.isLocalPickup);
}

export function rewardCanShip(r: Reward, loc?: ShippableLocation): boolean {
  if (!rewardRequiresShippingLocation(r)) {
    return true;
  }
  if (!loc) {
    return false;
  }
  if (r.shippingPreference === 'unrestricted') {
    return true;
  }
  return (r.shippingRules ?? []).some((s: ShippingRule) => s.locationId === loc.id);
}

export function canNavigateToReward(p: Project, r: Reward, loc?: ShippableLocation): boolean {
  const ok = rewardIsAvailable(r) && rewardCanShip(r, loc);
  if (p.isInPostCampaignPledgingPhase) {
    return p.stateLower === 'successful' && ok;
  }
  return isLive(p) && ok;
}

function isStartDateBeforeToday(r: Reward): boolean {
  return r.startsAt === undefined || r.startsAt <= Date.now() / 1000;
}

/** estimatedShippingText / estimatedShippingConversionText */
export function estimatedShippingText(rewards: Reward[], p: Project, locationId: number,
  quantities?: Map<number, number>): string | undefined {
  let min = 0;
  let max = 0;
  rewards.forEach((r: Reward) => {
    if (!r.shippingEnabled || !r.shippingRules) {
      return;
    }
    const s = r.rule(locationId);
    if (!s || s.estimatedMin === undefined || s.estimatedMax === undefined ||
      !(s.estimatedMin > 0 || s.estimatedMax > 0)) {
      return;
    }
    const q = quantities?.get(r.id) ?? 1;
    min += s.estimatedMin * q;
    max += s.estimatedMax * q;
  });
  if (!(min > 0 && max > 0)) {
    return undefined;
  }
  if (p.needsConversion) {
    const fMin = currency(Math.round(min * p.fxRate), p.currentCurrency, p.omitUSCurrencyCode);
    const fMax = currency(Math.round(max * p.fxRate), p.currentCurrency, p.omitUSCurrencyCode);
    return S('About_reward_amount', { 'reward_amount': fMin === fMax ? fMin : fMin + '-' + fMax });
  }
  const a = currency(Math.round(min), p.currency, p.omitUSCurrencyCode);
  const b = currency(Math.round(max), p.currency, p.omitUSCurrencyCode);
  return a === b ? a : a + '-' + b;
}

/** Launched countries' min/max pledge (Project.Country). */
export function maxPledge(p: Project): number {
  const m: Record<string, number> = {
    'EUR': 8500, 'AUD': 13000, 'CAD': 13000, 'CHF': 9500, 'DKK': 65000, 'GBP': 8000, 'HKD': 75000,
    'JPY': 1200000, 'MXN': 200000, 'NOK': 80000, 'NZD': 14000, 'PLN': 37250, 'SEK': 85000, 'SGD': 13000,
    'USD': 10000
  };
  return m[p.currency] ?? 10000;
}

export function minPledge(p: Project): number {
  const m: Record<string, number> = {
    'DKK': 5, 'HKD': 10, 'JPY': 100, 'MXN': 10, 'NOK': 5, 'PLN': 5, 'SEK': 5, 'SGD': 2
  };
  return m[p.currency] ?? 1;
}

// MARK: - Shared views

/** The pledge flow's navigation bar (configureForPledgeFlow): round back button, centred title. */
@ComponentV2
export struct PledgeNavBar {
  @Param title: string = '';
  @Param backLabel: string = '';

  build() {
    Stack() {
      Text(this.title).attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_Text_primary')))
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).padding({ left: 80, right: 80 })
      Row() {
        Row() {
          SymbolGlyph($r('sys.symbol.chevron_left')).fontSize(28).fontWeight(FontWeight.Medium)
            .fontColor([$r('app.color.kds_legacy_ksr_support_700')])
        }
        .width(44).height(44).borderRadius(22).justifyContent(FlexAlign.Center)
        .backgroundColor($r('app.color.kds_legacy_ksr_white'))
        .shadow({ radius: 10, color: '#14000000' })
        .accessibilityText(this.backLabel)
        .onClick(() => navStack.pop())
        Blank()
      }
      .width('100%').padding({ left: 12, right: 12 })
    }
    .width('100%').height(56)
  }
}

/** Format.attributedCurrency with the checkout's title1 / superscript body attributes. */
@ComponentV2
export struct AttributedCurrency {
  @Param amount: number = 0;
  @Param code: string = 'USD';
  @Param omit: boolean = true;
  @Param color: ResourceColor = $r('app.color.kds_legacy_ksr_support_700');
  @Param big: number = 28;
  @Param small: number = 17;

  parts(): string[] {
    const s = currency(this.amount, this.code, this.omit, 2);
    const m = s.match(/^(\D*)(.*?)([.,]\d{2})?(\D*)$/);
    if (!m) {
      return ['', s, '', ''];
    }
    return [m[1] ?? '', m[2] ?? '', m[3] ?? '', m[4] ?? ''];
  }

  build() {
    Text() {
      Span(this.parts()[0]).fontSize(this.small).baselineOffset(LengthMetrics.vp(this.big * 0.42))
      Span(this.parts()[1]).fontSize(this.big)
      Span(this.parts()[2]).fontSize(this.small).baselineOffset(LengthMetrics.vp(this.big * 0.42))
      Span(this.parts()[3]).fontSize(this.small)
    }
    .fontFamily('Inter').fontColor(this.color)
  }
}

/** A green "Continue"-style button (greenButtonStyle). */
@ComponentV2
export struct GreenButton {
  @Param title: string = '';
  @Param isEnabled: boolean = true;
  @Param loading: boolean = false;
  @Event onTap: () => void = () => {
  };

  build() {
    Button({ type: ButtonType.Normal }) {
      if (this.loading) {
        LoadingProgress().width(28).height(28).color($r('app.color.kds_legacy_ksr_white'))
      } else {
        Text(this.title).attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
      }
    }
    .width('100%').height(56).borderRadius(6)
    .backgroundColor($r('app.color.kds_Background_Action_primary'))
    .opacity(this.isEnabled ? 1 : 0.5)
    .enabled(this.isEnabled && !this.loading)
    .onClick(() => this.onTap())
  }
}

// MARK: - Reward card

class Pill {
  text: string;
  warn: boolean;

  constructor(text: string, warn: boolean) {
    this.text = text;
    this.warn = warn;
  }
}

function pills(p: Project, r: Reward): Pill[] {
  const out: Pill[] = [];
  const now = Date.now() / 1000;
  const unlimitedOrAvailable = r.limit === undefined || (r.remaining ?? 0) > 0;
  if (isLive(p) && r.endsAt !== undefined && r.endsAt > 0 && r.endsAt >= now && unlimitedOrAvailable) {
    const d = duration(Math.min(r.endsAt, p.deadline), true);
    out.push(new Pill(S('Time_left_left', { 'time_left': d.time + ' ' + d.unit }), true));
  }
  if (r.limit !== undefined && r.remaining !== undefined && r.remaining > 0 && isLive(p)) {
    out.push(new Pill(S('remaining_count_left_of_limit_count',
      { 'remaining_count': String(r.remaining), 'limit_count': String(r.limit) }), true));
  } else if (r.backersCount > 0) {
    out.push(new Pill(S('general.backer_count_backers', { 'backer_count': wholeNumber(r.backersCount) },
      r.backersCount), false));
  }
  if (isLive(p) && r.shippingEnabled && r.shippingSummary) {
    out.push(new Pill(r.shippingSummary, false));
  }
  if (r.hasAddOns) {
    out.push(new Pill(S('Add_ons'), false));
  }
  return out;
}

/** pledgeButtonTitle(data:) for a logged-out user (no backing). */
function pledgeButtonTitle(p: Project, r: Reward, loc?: ShippableLocation): string | undefined {
  if (!rewardCanShip(r, loc)) {
    return S('Not_available_in_selected_country');
  }
  const available = rewardIsAvailable(r);
  if (p.isInPostCampaignPledgingPhase) {
    return available ? S('Select') : S('No_longer_available');
  }
  if (!isLive(p)) {
    return undefined;
  }
  return available ? S('Select') : S('No_longer_available');
}

const BUTTON_H = 48;

/** RewardCell: RewardCardContainerView in a vertical scroll view with the pledge button pinned at the bottom. */
@ComponentV2
struct RewardCell {
  @Param project: Project = new Project();
  @Param reward: Reward = new Reward();
  @Param location: ShippableLocation | undefined = undefined;
  @Event onSelect: () => void = () => {
  };
  @Local cardHeight: number = 0;
  @Local cellHeight: number = 0;
  @Local cellWidth: number = 0;
  @Local offsetY: number = 0;
  @Local imageHeight: number = 0;
  scroller: Scroller = new Scroller();

  canNavigate(): boolean {
    return canNavigateToReward(this.project, this.reward, this.location);
  }

  title(): string {
    return this.reward.isNoReward ? S('Pledge_without_a_reward') : this.reward.title;
  }

  description(): string {
    return this.reward.isNoReward ? S('Back_it_because_you_believe_in_it') : this.reward.description;
  }

  itemText(i: RewardItem): string {
    return i.quantity > 1 ? '(' + wholeNumber(i.quantity) + ') ' + i.name : i.name;
  }

  shippingText(): string | undefined {
    if (!this.location || !this.reward.shippingEnabled) {
      return undefined;
    }
    return estimatedShippingText([this.reward], this.project, this.location.id);
  }

  buttonY(): number {
    // Top inset 36 + card content, or pinned 18 above the cell bottom.
    const natural = 36 + this.cardHeight - grid(3) - BUTTON_H - this.offsetY;
    const pinned = this.cellHeight - grid(3) - BUTTON_H;
    return Math.min(natural, pinned);
  }

  @Builder
  section(title: string, body: string) {
    Column({ space: grid(2) }) {
      Text(title).attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_400')))
      Text(body).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
    }
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  badge() {
    if (this.reward.secret || this.reward.featured) {
      Row({ space: 4 }) {
        Image(this.reward.secret ? $r('app.media.img_locked') : $r('app.media.img_icon_star_open_new'))
          .width(14).height(14).objectFit(ImageFit.Contain)
          .fillColor(this.reward.secret ? $r('app.color.kds_Text_Accent_Green_bolder') :
          $r('app.color.kds_Text_Accent_Purple_bolder'))
        Text(this.reward.secret ? S('Secret_reward') : S('Featured'))
          .attributeModifier(T(13, FontWeight.Medium, this.reward.secret ?
          $r('app.color.kds_Text_Accent_Green_bolder') : $r('app.color.kds_Text_Accent_Purple_bolder')))
      }
      .padding({ left: 8, right: 8, top: 4, bottom: 4 }).borderRadius(6)
      .backgroundColor(this.reward.secret ? $r('app.color.kds_Background_Accent_Green_subtle') :
      $r('app.color.kds_Background_Accent_Purple_subtle'))
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Scroll(this.scroller) {
        Column() {
          Stack({ alignContent: Alignment.TopStart }) {
            Column() {
              if (this.reward.imageUrl) {
                Image(this.reward.imageUrl).width('100%').aspectRatio(1.5).objectFit(ImageFit.Cover)
                  .accessibilityText(this.reward.imageAlt ?? '')
                  .onAreaChange((o: Area, n: Area) => {
                    this.imageHeight = n.height as number;
                  })
              }
              Column({ space: grid(3) }) {
                Column({ space: 3 }) {
                  Text(currency(this.reward.minimum, this.project.currency, this.project.omitUSCurrencyCode))
                    .attributeModifier(T(20, FontWeight.Bold, $r('app.color.kds_legacy_ksr_create_700')))
                  if (this.project.needsConversion) {
                    Text(S('About_reward_amount', { 'reward_amount': currency(Math.ceil(this.reward.convertedMinimum),
                      this.project.currentCurrency, this.project.omitUSCurrencyCode) }))
                      .attributeModifier(T(13, FontWeight.Bold, $r('app.color.kds_legacy_ksr_create_700')))
                  }
                }
                .alignItems(HorizontalAlign.Start)
                if (this.reward.isNoReward || this.reward.title.length > 0) {
                  Text(this.title()).attributeModifier(T(21.5, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
                }
                if (this.description().length > 0) {
                  Text(this.description())
                    .attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
                }
                if (this.reward.items.length > 0) {
                  Column({ space: grid(2) }) {
                    Text(S('project.view.pledge.includes'))
                      .attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_400')))
                    ForEach(this.reward.items, (i: RewardItem, idx: number) => {
                      if (idx > 0) {
                        Divider().strokeWidth(1).color($r('app.color.kds_legacy_ksr_support_300'))
                      }
                      Text(this.itemText(i))
                        .attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
                    }, (i: RewardItem, idx: number) => 'it' + idx)
                  }
                  .alignItems(HorizontalAlign.Start)
                }
                if (this.shippingText() !== undefined) {
                  this.section(S('Estimated_Shipping'), this.shippingText() ?? '')
                }
                if (this.reward.estimatedDeliveryOn !== undefined) {
                  this.section(S('Estimated_delivery'), monthYearUTC(this.reward.estimatedDeliveryOn))
                }
                if (this.reward.isLocalPickup) {
                  this.section(S('Reward_location'), this.reward.localPickupName ?? '')
                }
                if (pills(this.project, this.reward).length > 0) {
                  Flex({ wrap: FlexWrap.Wrap }) {
                    ForEach(pills(this.project, this.reward), (pl: Pill) => {
                      Text(pl.text).attributeModifier(T(13, FontWeight.Bold,
                        pl.warn ? $r('app.color.kds_legacy_Tags_Warn_foreground') :
                        $r('app.color.kds_legacy_Tags_Success_foreground')))
                        .backgroundColor(pl.warn ? $r('app.color.kds_legacy_Tags_Warn_background') :
                        $r('app.color.kds_legacy_Tags_Success_background'))
                        .padding({ left: 9, right: 9, top: 6, bottom: 6 }).borderRadius(6)
                        .margin({ right: grid(1), bottom: grid(1) })
                    }, (pl: Pill) => pl.text)
                  }
                }
                if (pledgeButtonTitle(this.project, this.reward, this.location) !== undefined) {
                  Blank().height(BUTTON_H)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .padding(grid(3))
              .width('100%')
            }
            .width('100%')
            .backgroundColor($r('app.color.kds_Background_Surface_primary'))
            .borderRadius(grid(3))
            .clip(true)

            Row() {
              this.badge()
            }
            .position({ x: grid(3), y: this.reward.imageUrl ? this.imageHeight + grid(2) - 26 : grid(2) - 26 })
          }
          .width('100%')
          .onAreaChange((o: Area, n: Area) => {
            this.cardHeight = n.height as number;
          })
          .onClick(() => {
            if (this.canNavigate()) {
              this.onSelect();
            }
          })
        }
        .padding({ top: 36, bottom: 36 })
      }
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
      .width('100%').height('100%')
      .onDidScroll(() => {
        this.offsetY = this.scroller.currentOffset().yOffset;
      })

      if (pledgeButtonTitle(this.project, this.reward, this.location) !== undefined) {
        Button({ type: ButtonType.Normal }) {
          Text(pledgeButtonTitle(this.project, this.reward, this.location))
            .attributeModifier(T(17, FontWeight.Medium, this.canNavigate() ? $r('app.color.kds_Text_Inverse_primary') :
            $r('app.color.kds_legacy_ksr_support_400')))
        }
        .height(BUTTON_H).borderRadius(6)
        .backgroundColor(this.canNavigate() ? $r('app.color.kds_Background_Action_primary') :
        $r('app.color.kds_legacy_ksr_support_300'))
        .enabled(this.canNavigate())
        .position({ x: grid(3), y: this.buttonY() })
        .width(Math.max(0, this.cellWidth - 2 * grid(3)))
        .onClick(() => this.onSelect())
      }
    }
    .width('100%').height('100%')
    .onAreaChange((o: Area, n: Area) => {
      this.cellHeight = n.height as number;
      this.cellWidth = n.width as number;
    })
  }
}

// MARK: - Rewards

@Builder
export function RewardsBuilder(name: string, param: Object) {
  RewardsPage()
}

/** RewardsCollectionViewController */
@ComponentV2
struct RewardsPage {
  @Local rewards: Reward[] = [];
  @Local loading: boolean = true;
  @Local locations: ShippableLocation[] = [];
  @Local locationsLoading: boolean = true;
  @Local locationError: boolean = false;
  @Local showLocations: boolean = false;
  @Local filter: string = '';
  @Local pending?: ShippableLocation = undefined;
  @Local pageWidth: number = 0;
  @Local ctx: PledgeContext = pledge;
  locationScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    pledge.location = undefined;
    this.loadLocations();
  }

  /** PledgeShippingLocationViewData: the project page's project has no rewards attached, so this is true. */
  hasShippableRewards(): boolean {
    return true;
  }

  async loadLocations(): Promise<void> {
    const p = pledge.project;
    if (!p) {
      return;
    }
    if (!this.hasShippableRewards()) {
      this.locationsLoading = false;
      this.loadRewards();
      return;
    }
    try {
      this.locations = await fetchShippableLocations(p.pid);
      this.locationsLoading = false;
      pledge.location = this.locations.find((l: ShippableLocation) => l.country === 'US') ??
        (this.locations.length > 0 ? this.locations[0] : undefined);
      this.loadRewards();
    } catch (e) {
      // shippingRulesError; the rewards wait for a location as in the source.
      this.locationsLoading = false;
      this.locationError = true;
    }
  }

  async loadRewards(): Promise<void> {
    const p = pledge.project;
    if (!p) {
      return;
    }
    this.loading = true;
    try {
      const rs = await fetchSortedRewards(p.pid, pledge.location?.country);
      this.rewards = rs.filter((r: Reward) => isStartDateBeforeToday(r));
    } catch (e) {
      this.rewards = [];
    }
    this.loading = false;
  }

  title(): string {
    const p = this.ctx.project;
    if (!p || isLive(p)) {
      return S('Pledge_flow_navigation_bar_titles.Rewards', undefined, undefined, 'Rewards');
    }
    return p.isInPostCampaignPledgingPhase ? S('Back_this_project') : S('View_rewards');
  }

  select(r: Reward): void {
    const p = pledge.project;
    if (!p || !canNavigateToReward(p, r, pledge.location)) {
      return;
    }
    pledge.reward = r;
    pledge.addOns = [];
    pledge.quantities = new Map<number, number>();
    pledge.bonus = 0;
    push(Routes.bonusSupport);
  }

  filtered(): ShippableLocation[] {
    const t = this.filter.toLowerCase();
    return t.length === 0 ? this.locations :
    this.locations.filter((l: ShippableLocation) => l.name.toLowerCase().indexOf(t) >= 0);
  }

  @Builder
  locationSheet() {
    Column() {
      Stack() {
        Text(S('Location')).attributeModifier(T(17, FontWeight.Bold, $r('app.color.kds_Text_primary')))
        Row() {
          Button({ type: ButtonType.Capsule }) {
            Text(S('Cancel')).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_Text_primary')))
          }
          .height(44).padding({ left: 18, right: 18 })
          .backgroundColor($r('app.color.kds_legacy_ksr_white'))
          .shadow({ radius: 10, color: '#14000000' })
          .onClick(() => {
            this.showLocations = false;
          })
          Blank()
        }
        .width('100%')
      }
      .width('100%').height(56).padding({ left: 12, right: 12 })

      Search({ value: this.filter, placeholder: S('tabbar.search') })
        .placeholderFont({ size: 17, family: 'Inter' })
        .margin({ left: 12, right: 12, top: 8, bottom: 8 })
        .height(44)
        .backgroundColor($r('app.color.kds_legacy_ksr_white'))
        .shadow({ radius: 10, color: '#14000000' })
        .onChange((v: string) => {
          this.filter = v;
        })
      List({ scroller: this.locationScroller, space: grid(4) }) {
        ForEach(this.filtered(), (l: ShippableLocation) => {
          ListItem() {
            Row({ space: 8 }) {
              Text(l.name).attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_Text_primary')))
                .layoutWeight(1)
              Image($r('app.media.img_checkmark')).width(20).height(20).objectFit(ImageFit.Contain)
                .fillColor($r('app.color.kds_legacy_ksr_create_700'))
                .opacity((this.pending ?? pledge.location)?.id === l.id ? 1 : 0)
            }
            .width('100%')
            .onClick(() => {
              this.pending = l;
              setTimeout(() => {
                this.showLocations = false;
                if (pledge.location?.id !== l.id) {
                  pledge.location = l;
                  this.loadRewards();
                }
              }, 300);
            })
          }
        }, (l: ShippableLocation) => String(l.id))
      }
      .padding({ left: grid(4), right: grid(4), top: grid(2), bottom: grid(4) })
      .scrollBar(BarState.Off)
      .layoutWeight(1)
    }
    .height('100%')
    .backgroundColor($r('app.color.kds_legacy_ksr_white'))
  }

  build() {
    NavDestination() {
      Column() {
        PledgeNavBar({ title: this.title(), backLabel: S('Back') })
        Column({ space: grid(1) }) {
          Text(S('Select_your_reward')).attributeModifier(T(22, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
            .margin({ bottom: grid(2) })
          if (this.hasShippableRewards()) {
            Text(S('Your_shipping_location')).attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_Text_primary')))
            if (this.locationError) {
              Text(S('We_were_unable_to_load_the_shipping_destinations'))
                .attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_legacy_ksr_alert')))
            } else if (this.locationsLoading) {
              Row().width(150).height(44).borderRadius(6).backgroundColor($r('app.color.kds_legacy_ksr_support_200'))
            } else {
              Row({ space: 24 }) {
                Text(this.ctx.location?.name ?? '').attributeModifier(T(17, FontWeight.Bold,
                  $r('app.color.kds_legacy_ksr_create_700')))
                Image($r('app.media.img_icon_dropdown_small')).width(12).height(8)
                  .fillColor($r('app.color.kds_legacy_ksr_support_400')).objectFit(ImageFit.Contain)
              }
              .padding({ left: 12, right: 18, top: 9, bottom: 9 })
              .backgroundColor($r('app.color.kds_Background_Surface_primary')).borderRadius(6)
              .onClick(() => {
                this.filter = '';
                this.pending = undefined;
                this.showLocations = true;
                setTimeout(() => {
                  const idx = this.locations.findIndex((l: ShippableLocation) => l.id === pledge.location?.id);
                  if (idx >= 0) {
                    this.locationScroller.scrollToIndex(idx, false, ScrollAlign.CENTER);
                  }
                }, 350);
              })
            }
          }
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding({ left: grid(3), right: grid(3), top: grid(5), bottom: grid(1) + 3 })

        if (this.loading) {
          Stack() {
            LoadingProgress().width(40).height(40).color($r('app.color.kds_legacy_ksr_support_400'))
          }
          .layoutWeight(1).width('100%')
        } else {
          List({ space: grid(3) }) {
            ForEach(this.rewards, (r: Reward) => {
              ListItem() {
                RewardCell({
                  project: this.ctx.project, reward: r, location: this.ctx.location,
                  onSelect: () => this.select(r)
                })
              }
              .width(Math.min(294, this.pageWidth - 2 * grid(6)))
              .height('100%')
            }, (r: Reward) => String(r.id))
          }
          .listDirection(Axis.Horizontal)
          .contentStartOffset(grid(6))
          .contentEndOffset(grid(6))
          .scrollBar(BarState.Off)
          .layoutWeight(1)
          .width('100%')
        }
        Column() {
          Text(S('Rewards_count_rewards', { 'rewards_count': String(this.rewards.length) }, this.rewards.length))
            .attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
        }
        .width('100%').padding({ top: 18, bottom: 18 })
        .border({ width: { top: 1 }, color: $r('app.color.kds_legacy_ksr_support_300') })
        .visibility(this.loading ? Visibility.Hidden : Visibility.Visible)
      }
      .onAreaChange((o: Area, n: Area) => {
        this.pageWidth = n.width as number;
      })
      .bindSheet($$this.showLocations, this.locationSheet(), {
        height: '75%', dragBar: false, showClose: false, backgroundColor: $r('app.color.kds_legacy_ksr_white')
      })
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
  }
}
