import { common } from '@kit.AbilityKit';
import { resourceManager } from '@kit.LocalizationKit';
import { window } from '@kit.ArkUI';
import { LONG_NAMES } from './LongNames';

let resMgr: resourceManager.ResourceManager | undefined = undefined;
let appCtx: common.UIAbilityContext | undefined = undefined;
let mainWin: window.Window | undefined = undefined;

export function setMainWindow(w: window.Window): void {
  mainWin = w;
}

export function mainWindow(): window.Window | undefined {
  return mainWin;
}

export function initRes(ctx: common.UIAbilityContext): void {
  appCtx = ctx;
  resMgr = ctx.resourceManager;
}

export function abilityContext(): common.UIAbilityContext {
  return appCtx as common.UIAbilityContext;
}

/** Resource name of a Localizable.strings key (dots become "_"). */
export function resName(key: string): string {
  const n = key.split('.').join('_');
  return LONG_NAMES[n] ?? n;
}

function lookup(key: string): string | undefined {
  if (!resMgr) {
    return undefined;
  }
  try {
    const v = resMgr.getStringByNameSync(resName(key));
    return v.length > 0 ? v : undefined;
  } catch (e) {
    return undefined;
  }
}

/** Same as the source's `localizedString(key:defaultValue:count:substitutions:)`. */
export function S(key: string, subs?: Record<string, string>, count?: number, defaultValue: string = ''): string {
  let k = key;
  if (count !== undefined) {
    k = key + '.' + pluralSuffix(count);
  }
  let v = lookup(k) ?? defaultValue;
  if (subs) {
    const keys = Object.keys(subs);
    for (let i = 0; i < keys.length; i++) {
      v = v.split('%{' + keys[i] + '}').join(subs[keys[i]]);
    }
  }
  return v;
}

export function pluralSuffix(count: number): string {
  if (count === 0) {
    return 'zero';
  }
  if (count === 1) {
    return 'one';
  }
  if (count === 2) {
    return 'two';
  }
  if (count >= 3 && count <= 5) {
    return 'few';
  }
  return 'many';
}

/** The app language the source uses: one of its shipped languages, else English. */
export function appLanguage(): string {
  try {
    const cfg = resMgr?.getConfigurationSync();
    const loc = (cfg?.locale ?? 'en').toLowerCase();
    const shipped = ['de', 'es', 'fr', 'ja'];
    for (let i = 0; i < shipped.length; i++) {
      if (loc.startsWith(shipped[i])) {
        return shipped[i];
      }
    }
  } catch (e) {
  }
  return 'en';
}

/** Safe area insets of the main window in vp: [top, bottom] (status bar, navigation indicator). */
export function safeInsets(uiCtx: UIContext): number[] {
  try {
    const w = mainWin;
    if (!w) {
      return [0, 0];
    }
    const sys = w.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
    const nav = w.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
    return [uiCtx.px2vp(sys.topRect.height), uiCtx.px2vp(nav.bottomRect.height)];
  } catch (e) {
    return [0, 0];
  }
}
