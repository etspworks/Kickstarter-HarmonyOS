import { graphQL } from './Api';
import { J } from '../common/Json';
import { parseDate } from '../common/Format';
import { decomposeId } from '../common/AppState';

export class RewardItem {
  name: string = '';
  quantity: number = 1;
}

/** ShippingRule (simpleShippingRulesExpanded / shippingRulesExpanded). */
export class ShippingRule {
  locationId: number = 0;
  locationName: string = '';
  country: string = '';
  cost: number = 0;
  estimatedMin?: number;
  estimatedMax?: number;
}

export class Reward {
  id: number = 0;
  isNoReward: boolean = false;
  title: string = '';
  description: string = '';
  minimum: number = 0;
  convertedMinimum: number = 0;
  latePledgeAmount: number = 0;
  backersCount: number = 0;
  limit?: number;
  limitPerBacker?: number;
  remaining?: number;
  startsAt?: number;
  endsAt?: number;
  estimatedDeliveryOn?: number;
  available: boolean = true;
  featured: boolean = false;
  imageUrl?: string;
  imageAlt?: string;
  items: RewardItem[] = [];
  /** none | restricted | unrestricted | local */
  shippingPreference: string = 'none';
  shippingSummary?: string;
  localPickupName?: string;
  hasAddOns: boolean = false;
  secret: boolean = false;
  shippingRules?: ShippingRule[];

  get shippingEnabled(): boolean {
    return this.shippingPreference === 'restricted' || this.shippingPreference === 'unrestricted';
  }

  get isDigital(): boolean {
    return !this.shippingEnabled && this.shippingPreference === 'none';
  }

  get isLocalPickup(): boolean {
    return !this.shippingEnabled && this.localPickupName !== undefined && this.shippingPreference === 'local';
  }

  rule(locationId?: number): ShippingRule | undefined {
    if (locationId === undefined || !this.shippingRules) {
      return undefined;
    }
    return this.shippingRules.find((r: ShippingRule) => r.locationId === locationId);
  }

  static noReward(minPledge: number, fxRate: number): Reward {
    const r = new Reward();
    r.id = 0;
    r.isNoReward = true;
    r.minimum = minPledge;
    r.convertedMinimum = minPledge * fxRate;
    r.items = [];
    return r;
  }

  static from(n: J): Reward {
    const r = new Reward();
    r.id = decomposeId(n.str('id'));
    r.title = n.str('name');
    r.description = n.str('description');
    r.minimum = n.obj('amount').num('amount');
    r.convertedMinimum = n.obj('convertedAmount').num('amount');
    r.latePledgeAmount = n.obj('latePledgeAmount').num('amount');
    r.backersCount = n.num('backersCount');
    r.limit = n.optNum('limit');
    r.limitPerBacker = n.optNum('limitPerBacker');
    r.remaining = n.optNum('remainingQuantity');
    const s = n.optStr('startsAt') ?? n.optNum('startsAt');
    r.startsAt = s === undefined ? undefined : parseDate(s);
    const e = n.optStr('endsAt') ?? n.optNum('endsAt');
    r.endsAt = e === undefined ? undefined : parseDate(e);
    const d = n.optStr('estimatedDeliveryOn');
    r.estimatedDeliveryOn = d === undefined ? undefined : parseDate(d);
    r.available = n.bool('available', false);
    r.featured = n.bool('featured');
    r.imageUrl = n.obj('image').optStr('url');
    r.imageAlt = n.obj('image').optStr('altText');
    r.items = n.obj('items').arr('edges').map((e: J) => {
      const i = new RewardItem();
      i.name = e.obj('node').str('name');
      i.quantity = e.num('quantity', 1);
      return i;
    });
    r.shippingPreference = n.str('shippingPreference', 'none').toLowerCase();
    r.shippingSummary = n.optStr('shippingSummary');
    r.localPickupName = n.obj('localReceiptLocation').optStr('displayableName');
    r.hasAddOns = n.obj('allowedAddons').obj('pageInfo').optStr('startCursor') !== undefined;
    r.secret = n.obj('audienceData').bool('secret');
    if (n.has('simpleShippingRulesExpanded')) {
      r.shippingRules = n.arr('simpleShippingRulesExpanded').map((e: J) => {
        const sr = new ShippingRule();
        sr.locationId = decomposeId(e.str('locationId'));
        sr.locationName = e.str('locationName');
        sr.country = e.str('country');
        sr.cost = e.num('cost');
        sr.estimatedMin = e.optNum('estimatedMin');
        sr.estimatedMax = e.optNum('estimatedMax');
        return sr;
      });
    } else if (n.has('shippingRulesExpanded')) {
      r.shippingRules = n.obj('shippingRulesExpanded').arr('nodes').map((e: J) => {
        const sr = new ShippingRule();
        sr.locationId = decomposeId(e.obj('location').str('id'));
        sr.locationName = e.obj('location').str('displayableName', e.obj('location').str('name'));
        sr.country = e.obj('location').str('country');
        sr.cost = e.obj('cost').num('amount');
        sr.estimatedMin = e.obj('estimatedMin').optNum('amount');
        sr.estimatedMax = e.obj('estimatedMax').optNum('amount');
        return sr;
      });
    }
    return r;
  }
}

/** FetchSortedProjectRewardsByIdQuery with "No reward" first (NoRewardFirst). */
export async function fetchSortedRewards(pid: number, countryCode?: string): Promise<Reward[]> {
  const vars: Record<string, Object> = { 'projectId': pid };
  if (countryCode) {
    vars['location'] = countryCode;
  }
  const data = await graphQL('query', 'FetchSortedProjectRewardsById', vars);
  const p = data.obj('project');
  const rewards = p.obj('rewards').arr('nodes').map((n: J) => Reward.from(n));
  return [Reward.noReward(p.num('minPledge', 1), p.num('fxRate', 1))].concat(rewards);
}

export class ShippableLocation {
  id: number = 0;
  graphId: string = '';
  name: string = '';
  displayableName: string = '';
  country: string = '';
}

export async function fetchShippableLocations(pid: number): Promise<ShippableLocation[]> {
  const data = await graphQL('query', 'ShippableLocationsForProject', { 'id': pid } as Record<string, Object>);
  const ls = data.obj('project').arr('shippableCountriesExpanded').map((n: J) => {
    const l = new ShippableLocation();
    l.graphId = n.str('id');
    l.id = decomposeId(l.graphId);
    l.name = n.str('name');
    l.displayableName = n.str('displayableName');
    l.country = n.str('country');
    return l;
  });
  // Location.locations(from:): sorted by displayableName.
  return ls.sort((a: ShippableLocation, b: ShippableLocation) =>
    a.displayableName < b.displayableName ? -1 : (a.displayableName > b.displayableName ? 1 : 0));
}

/** FetchAddOnsQuery (fetchRewardAddOnsSelectionViewRewards). */
export async function fetchAddOns(slug: string, locationGraphId?: string): Promise<Reward[]> {
  const vars: Record<string, Object> = { 'projectSlug': slug, 'shippingEnabled': locationGraphId !== undefined };
  if (locationGraphId !== undefined) {
    vars['locationId'] = locationGraphId;
  }
  const data = await graphQL('query', 'FetchAddOns', vars);
  return data.obj('project').obj('addOns').arr('nodes').map((n: J) => Reward.from(n));
}

export class PaymentIncrement {
  amount: string = '';
  scheduledCollection: number = 0;
}

export class PaymentPlan {
  eligible: boolean = false;
  increments: PaymentIncrement[] = [];
}

/** BuildPaymentPlanQuery */
export async function buildPaymentPlan(slug: string, amount: string): Promise<PaymentPlan> {
  const data = await graphQL('query', 'BuildPaymentPlan', { 'slug': slug, 'amount': amount } as Record<string, Object>);
  const pp = data.obj('project').obj('paymentPlan');
  if (pp.isNull) {
    throw new Error('no plan');
  }
  const plan = new PaymentPlan();
  plan.eligible = pp.bool('amountIsPledgeOverTimeEligible');
  plan.increments = pp.arr('paymentIncrements').map((n: J) => {
    const i = new PaymentIncrement();
    i.amount = n.obj('amount').str('amountFormattedInProjectNativeCurrency');
    i.scheduledCollection = parseDate(n.optStr('scheduledCollection') ?? n.optNum('scheduledCollection'));
    return i;
  });
  return plan;
}
