import { S } from '../common/Res';
import { T, grid } from '../common/Styles';
import { push, Routes } from '../common/Nav';
import { currency, currencySymbol, duration, wholeNumber } from '../common/Format';
import { generateSelectionFeedback, generateNotificationWarningFeedback } from '../common/Haptics';
import { Project } from '../api/Project';
import { Reward, RewardItem, fetchAddOns } from '../api/Rewards';
import { pledge, PledgeContext, PledgeNavBar, AttributedCurrency, GreenButton, estimatedShippingText, maxPledge,
  minPledge } from './Pledge';

const STEPPER_MAX = 1000000000;

/** The checkout stepper: a grey capsule with "-" and "+". */
@ComponentV2
export struct KsStepper {
  @Param decEnabled: boolean = true;
  @Param incEnabled: boolean = true;
  @Event onDec: () => void = () => {
  };
  @Event onInc: () => void = () => {
  };

  build() {
    Row() {
      Row() {
        SymbolGlyph($r('sys.symbol.minus')).fontSize(20)
          .fontColor([this.decEnabled ? $r('app.color.kds_legacy_ksr_support_700') :
          $r('app.color.kds_legacy_ksr_support_300')])
      }
      .layoutWeight(1).height('100%').justifyContent(FlexAlign.Center)
      .accessibilityText(S('Decrement', undefined, undefined, 'Decrement'))
      .onClick(() => {
        if (this.decEnabled) {
          this.onDec();
        }
      })
      Divider().vertical(true).height(20).color($r('app.color.kds_legacy_ksr_support_300'))
      Row() {
        SymbolGlyph($r('sys.symbol.plus')).fontSize(20)
          .fontColor([this.incEnabled ? $r('app.color.kds_legacy_ksr_support_700') :
          $r('app.color.kds_legacy_ksr_support_300')])
      }
      .layoutWeight(1).height('100%').justifyContent(FlexAlign.Center)
      .accessibilityText(S('Increment', undefined, undefined, 'Increment'))
      .onClick(() => {
        if (this.incEnabled) {
          this.onInc();
        }
      })
    }
    .width(94).height(32).borderRadius(16)
    .backgroundColor('#E3E3E8')
  }
}

function formatValue(v: number): string {
  return v % 1 === 0 ? String(v) : v.toFixed(2);
}

/** PledgeAmountViewController (bonus support / "Your pledge amount"). */
@ComponentV2
export struct PledgeAmountView {
  @Param project: Project = new Project();
  @Param reward: Reward = new Reward();
  @Local value: number = 0;
  @Local text: string = '0';
  @Local editing: boolean = false;
  @Event onChange: (amount: number, valid: boolean) => void = () => {
  };

  aboutToAppear(): void {
    this.value = this.reward.isNoReward ? Math.max(0, this.minValue()) : 0;
    this.text = formatValue(this.value);
    this.notify();
  }

  minValue(): number {
    return this.reward.isNoReward ? minPledge(this.project) : 0;
  }

  maxValue(): number {
    return maxPledge(this.project);
  }

  stepperMin(): number {
    return Math.min(this.minValue(), this.value);
  }

  valid(): boolean {
    return this.minValue() <= this.value && this.value <= this.maxValue();
  }

  notify(): void {
    this.onChange(Math.round(this.value * 100) / 100, this.valid());
  }

  step(delta: number): void {
    const v = Math.max(this.stepperMin(), Math.min(STEPPER_MAX, this.value + delta));
    this.value = v;
    this.text = formatValue(v);
    if (this.stepperMin() < v && v < STEPPER_MAX && v !== this.minValue()) {
      generateSelectionFeedback();
    } else {
      generateNotificationWarningFeedback();
    }
    this.notify();
  }

  build() {
    Column({ space: grid(1) }) {
      Column({ space: grid(1) }) {
        Text(this.reward.isNoReward ? S('Your_pledge_amount') : S('Bonus_support'))
          .attributeModifier(T(17, 600, $r('app.color.kds_legacy_ksr_support_700')))
        if (!this.reward.isNoReward) {
          Text(S('A_little_extra_to_help'))
            .attributeModifier(T(13, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
        }
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')

      Row() {
        KsStepper({
          decEnabled: this.value > this.stepperMin(), incEnabled: this.value < STEPPER_MAX,
          onDec: () => this.step(-1), onInc: () => this.step(1)
        })
        Blank()
        if (!this.reward.isNoReward) {
          Text('+').attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
            .margin({ right: grid(1) })
        }
        Row() {
          Text(currencySymbol(this.project.currency).trim())
            .attributeModifier(T(17, FontWeight.Regular, this.valid() ? $r('app.color.kds_legacy_ksr_create_700') :
            $r('app.color.kds_legacy_ksr_alert')))
            .margin({ top: 4 }).alignSelf(ItemAlign.Start)
          TextInput({ text: this.text })
            .type(InputType.NUMBER_DECIMAL)
            .fontFamily('Inter').fontSize(28)
            .fontColor(this.valid() ? $r('app.color.kds_legacy_ksr_create_700') : $r('app.color.kds_legacy_ksr_alert'))
            .backgroundColor(Color.Transparent)
            .padding(0)
            .caretColor($r('app.color.kds_legacy_ksr_create_700'))
            .constraintSize({ minWidth: 20 })
            .width(Math.max(20, this.text.length * 17 + 6))
            .textAlign(TextAlign.Start)
            .enterKeyType(EnterKeyType.Done)
            .onChange((v: string) => {
              this.text = v;
              const n = parseFloat(v);
              this.value = isNaN(n) ? 0 : n;
              this.notify();
            })
            .onSubmit(() => {
              this.endEditing();
            })
            .onBlur(() => {
              this.endEditing();
            })
        }
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .backgroundColor($r('app.color.kds_Background_Surface_primary')).borderRadius(6)
      }
      .width('100%')
      .margin({ top: grid(2) })

      if (this.value > this.maxValue()) {
        Text(S('Enter_an_amount_less_than_max_pledge',
          { 'max_pledge': currency(this.maxValue(), this.project.currency, false) }))
          .attributeModifier(T(13, FontWeight.Regular, $r('app.color.kds_legacy_ksr_alert')))
          .width('100%').textAlign(TextAlign.End)
      }
    }
    .width('100%')
  }

  endEditing(): void {
    const n = parseFloat(this.text);
    if (!isNaN(n)) {
      this.value = Math.round(n * 100) / 100;
      this.text = formatValue(this.value);
      this.notify();
    }
  }
}

// MARK: - Add-on card

function addOnPills(p: Project, r: Reward): string[] {
  const out: string[] = [];
  const now = Date.now() / 1000;
  const unlimitedOrAvailable = r.limit === undefined || (r.remaining ?? 0) > 0;
  if (r.endsAt !== undefined && r.endsAt > 0 && r.endsAt >= now && unlimitedOrAvailable) {
    const d = duration(Math.min(r.endsAt, p.deadline), true);
    out.push(S('Time_left_left', { 'time_left': d.time + ' ' + d.unit }));
  }
  if (r.limit !== undefined && r.remaining !== undefined && r.remaining > 0) {
    out.push(S('remaining_count_left_of_limit_count',
      { 'remaining_count': String(r.remaining), 'limit_count': String(r.limit) }));
  }
  const lpb = limitPerBackerRemaining(r);
  if (lpb !== undefined && lpb > 0) {
    out.push(S('limit_limit_per_backer', { 'limit_per_backer': String(lpb) }));
  }
  return out;
}

function limitPerBackerRemaining(r: Reward): number | undefined {
  if (r.limitPerBacker === undefined) {
    return undefined;
  }
  if (r.remaining === undefined) {
    return r.limitPerBacker;
  }
  return Math.min(r.remaining, r.limitPerBacker);
}

/** RewardAddOnCardView */
@ComponentV2
struct AddOnCard {
  @Param project: Project = new Project();
  @Param reward: Reward = new Reward();
  @Param quantity: number = 0;
  @Param locationId: number | undefined = undefined;
  @Event onQuantity: (q: number) => void = () => {
  };

  maxQty(): number {
    return limitPerBackerRemaining(this.reward) ?? 0;
  }

  setQty(q: number): void {
    const max = this.maxQty();
    if (q > 0 && q < max) {
      generateSelectionFeedback();
    } else {
      generateNotificationWarningFeedback();
    }
    this.onQuantity(q);
  }

  shippingCost(): number {
    return this.reward.shippingEnabled ? (this.reward.rule(this.locationId)?.cost ?? 0) : 0;
  }

  build() {
    Column() {
      if (this.reward.imageUrl) {
        Image(this.reward.imageUrl).width('100%').aspectRatio(1.5).objectFit(ImageFit.Cover)
          .accessibilityText(this.reward.imageAlt ?? '')
      }
      Column({ space: grid(3) }) {
        Column({ space: 3 }) {
          Text(this.reward.title).attributeModifier(T(20, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
          if (this.shippingCost() > 0) {
            Text() {
              Span(currency(this.reward.minimum, this.project.currency, this.project.omitUSCurrencyCode))
                .fontSize(15).fontWeight(FontWeight.Medium)
              Span(S('reward_amount_plus_shipping_cost_each', {
                'reward_amount': '', 'shipping_cost': currency(this.shippingCost(), this.project.currency,
                  this.project.omitUSCurrencyCode)
              }))
            }
            .fontFamily('Inter').fontSize(13).fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.kds_legacy_ksr_create_700'))
          } else {
            Text(currency(this.reward.minimum, this.project.currency, this.project.omitUSCurrencyCode))
              .attributeModifier(T(20, FontWeight.Bold, $r('app.color.kds_legacy_ksr_create_700')))
          }
          if (this.project.needsConversion) {
            Text(S('About_reward_amount', { 'reward_amount': currency(Math.ceil((this.reward.minimum +
            this.shippingCost()) * this.project.fxRate), this.project.currentCurrency, this.project.omitUSCurrencyCode) }))
              .attributeModifier(T(13, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_400')))
          }
        }
        .alignItems(HorizontalAlign.Start)
        if (this.reward.description.length > 0) {
          Text(this.reward.description)
            .attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
        }
        if (this.reward.shippingEnabled && this.locationId !== undefined &&
          estimatedShippingText([this.reward], this.project, this.locationId) !== undefined) {
          Column({ space: grid(2) }) {
            Divider().strokeWidth(1).color($r('app.color.kds_legacy_ksr_support_300'))
            Text(S('Estimated_Shipping'))
              .attributeModifier(T(16, 600, $r('app.color.kds_legacy_ksr_support_400')))
            Text(estimatedShippingText([this.reward], this.project, this.locationId) ?? '')
              .attributeModifier(T(16, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
          }
          .alignItems(HorizontalAlign.Start)
        }
        if (this.reward.items.length > 0) {
          Column({ space: grid(2) }) {
            Divider().strokeWidth(1).color($r('app.color.kds_legacy_ksr_support_300'))
            Text(S('project.view.pledge.includes'))
              .attributeModifier(T(16, 600, $r('app.color.kds_legacy_ksr_support_400')))
            Column({ space: grid(1) }) {
              ForEach(this.reward.items, (i: RewardItem) => {
                Row() {
                  Text('•  ').attributeModifier(T(16, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
                  Text(i.quantity > 1 ? wholeNumber(i.quantity) + ' x ' + i.name : i.name)
                    .attributeModifier(T(16, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
                    .layoutWeight(1)
                }
                .alignItems(VerticalAlign.Top)
              }, (i: RewardItem, idx: number) => 'i' + idx)
            }
            .alignItems(HorizontalAlign.Start)
          }
          .alignItems(HorizontalAlign.Start)
        }
        if (this.reward.isLocalPickup) {
          Column({ space: grid(1) }) {
            Text(S('Reward_location')).attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_400')))
            Text(this.reward.localPickupName ?? '')
              .attributeModifier(T(17, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
          }
          .alignItems(HorizontalAlign.Start)
        }
        if (addOnPills(this.project, this.reward).length > 0) {
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(addOnPills(this.project, this.reward), (t: string) => {
              Text(t).attributeModifier(T(13, FontWeight.Bold, $r('app.color.kds_legacy_Tags_Warn_foreground')))
                .backgroundColor($r('app.color.kds_legacy_Tags_Warn_background'))
                .padding({ left: 9, right: 9, top: 6, bottom: 6 }).borderRadius(6)
                .margin({ right: grid(1), bottom: grid(1) })
            }, (t: string) => t)
          }
        }
        if (this.quantity === 0) {
          Button({ type: ButtonType.Normal }) {
            Text(S('Add')).attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_Text_Inverse_primary')))
          }
          .width('100%').height(44).borderRadius(6)
          .backgroundColor($r('app.color.kds_Background_action'))
          .onClick(() => this.setQty(1))
        } else {
          Row() {
            KsStepper({
              decEnabled: this.quantity > 0, incEnabled: this.quantity < this.maxQty(),
              onDec: () => this.setQty(this.quantity - 1), onInc: () => this.setQty(this.quantity + 1)
            })
            Blank()
            Text(String(this.quantity))
              .attributeModifier(T(17, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_700')))
              .padding({ left: grid(2), right: grid(2), top: grid(1), bottom: grid(1) })
              .border({ width: 1, color: $r('app.color.kds_legacy_ksr_support_300'), radius: 6 })
          }
          .width('100%').height(48)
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
  }
}

// MARK: - Page

@Builder
export function BonusSupportBuilder(name: string, param: Object) {
  AddOnSelectionPage()
}

/** RewardAddOnSelectionViewController (the "Bonus Support" / "Add-ons" step). */
@ComponentV2
struct AddOnSelectionPage {
  @Local ctx: PledgeContext = pledge;
  @Local loading: boolean = false;
  @Local refreshing: boolean = false;
  @Local error: boolean = false;
  @Local loaded: boolean = false;
  @Local valid: boolean = true;

  aboutToAppear(): void {
    this.load();
  }

  hasAddOns(): boolean {
    return (pledge.reward?.hasAddOns ?? false) && !(pledge.reward?.isNoReward ?? true);
  }

  async load(): Promise<void> {
    const base = pledge.reward;
    const p = pledge.project;
    if (!base || !p || !this.hasAddOns()) {
      this.loaded = true;
      return;
    }
    this.loading = true;
    try {
      const loc = base.shippingEnabled ? pledge.location : undefined;
      const all = await fetchAddOns(p.slug, loc?.graphId);
      pledge.addOns = this.filtered(all);
      this.error = false;
    } catch (e) {
      this.error = true;
      pledge.addOns = [];
    }
    this.loading = false;
    this.refreshing = false;
    this.loaded = true;
  }

  /** addOnIsAvailable + filteredAddOns(filteredBy shippingRule) */
  filtered(addOns: Reward[]): Reward[] {
    const base = pledge.reward as Reward;
    const locId = base.shippingEnabled ? pledge.location?.id : undefined;
    return addOns.filter((a: Reward) => a.available).filter((a: Reward) => {
      if (base.isDigital) {
        return a.isDigital;
      } else if (base.isLocalPickup) {
        if (a.isLocalPickup) {
          return a.localPickupName === base.localPickupName;
        }
        return a.isDigital;
      }
      return a.isDigital || (locId !== undefined && (a.shippingRules ?? []).some((s) => s.locationId === locId));
    });
  }

  totalQuantity(): number {
    let n = 0;
    pledge.selectedAddOns().forEach((r: Reward) => {
      n += pledge.qty(r.id);
    });
    return n;
  }

  buttonTitle(): string {
    const q = this.totalQuantity();
    return q > 0 ? S('Continue_with_quantity_count_add_ons', { 'quantity_count': String(q) }, q) : S('Continue');
  }

  @Builder
  emptyState(title: string, body: string, icon: Resource, errorStyle: boolean) {
    Column({ space: grid(2) }) {
      Image(icon).width(errorStyle ? grid(10) : grid(3)).height(errorStyle ? grid(10) : grid(3))
        .objectFit(ImageFit.Contain).fillColor($r('app.color.kds_legacy_ksr_support_400'))
      if (title.length > 0) {
        Text(title).attributeModifier(T(20, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
          .textAlign(TextAlign.Center).margin({ bottom: grid(1) })
      }
      Text(body).attributeModifier(T(16, FontWeight.Regular, errorStyle ? $r('app.color.kds_legacy_ksr_support_700') :
      $r('app.color.kds_legacy_ksr_support_400'))).textAlign(TextAlign.Center)
    }
    .width('100%').padding({ left: grid(4), right: grid(4), top: grid(10), bottom: grid(10) })
  }

  build() {
    NavDestination() {
      Column() {
        PledgeNavBar({
          title: this.hasAddOns() ? S('Pledge_flow_navigation_bar_titles_Addons') :
          S('Pledge_flow_navigation_bar_titles.Bonus_support'),
          backLabel: S('Pledge_flow_navigation_bar_titles.Rewards', undefined, undefined, 'Rewards')
        })
        Refresh({ refreshing: $$this.refreshing }) {
          List() {
            ListItem() {
              Column({ space: grid(3) }) {
                Text(this.hasAddOns() ? S('Customize_your_reward_with_optional_addons') : S('Customize_your_reward'))
                  .attributeModifier(T(22, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
                  .width('100%')
                if (this.ctx.project && this.ctx.reward) {
                  PledgeAmountView({
                    project: this.ctx.project, reward: this.ctx.reward,
                    onChange: (amount: number, valid: boolean) => {
                      pledge.bonus = amount;
                      this.valid = valid;
                    }
                  })
                }
              }
              .padding({ left: grid(4), right: grid(4), top: grid(3), bottom: grid(3) })
            }
            if (this.error) {
              ListItem() {
                this.emptyState('', S('Something_went_wrong_pull_to_refresh'), $r('app.media.img_icon_exclamation'), true)
              }
            } else if (this.hasAddOns() && this.loaded && this.ctx.addOns.length === 0) {
              ListItem() {
                this.emptyState(S('Add_ons_unavailable'), S('Change_your_shipping_location_or_skip_add_ons_to_continue'),
                  $r('app.media.img_icon_globe'), false)
              }
            } else {
              ForEach(this.ctx.addOns, (r: Reward) => {
                ListItem() {
                  AddOnCard({
                    project: this.ctx.project, reward: r, quantity: this.ctx.qty(r.id),
                    locationId: this.ctx.reward?.shippingEnabled ? this.ctx.location?.id : undefined,
                    onQuantity: (q: number) => {
                      const m = new Map<number, number>(pledge.quantities);
                      m.set(r.id, q);
                      pledge.quantities = m;
                    }
                  })
                }
                .padding({ left: grid(4), right: grid(4), bottom: grid(3) })
              }, (r: Reward) => String(r.id) + '-' + String(this.ctx.qty(r.id)))
            }
          }
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
          .height('100%')
        }
        .onRefreshing(() => {
          this.load();
        })
        .layoutWeight(1)

        Column({ space: grid(2) }) {
          Row() {
            Text(S('Pledge_amount')).attributeModifier(T(16, FontWeight.Bold, $r('app.color.kds_legacy_ksr_support_700')))
            Blank()
            if (this.ctx.project) {
              AttributedCurrency({
                amount: this.ctx.pledgeAmount(), code: this.ctx.project.currency, omit: this.ctx.project.omitUSCurrencyCode
              })
            }
          }
          .width('100%')
          GreenButton({
            title: this.buttonTitle(), isEnabled: this.valid, loading: this.loading && !this.refreshing,
            onTap: () => push(Routes.checkout)
          })
        }
        .padding({ left: grid(3), right: grid(3), top: grid(3), bottom: grid(3) })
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
