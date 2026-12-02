import { abilityContext } from './Res';

/** UIApplication.shared.open(url): hands a URL to the system (browser or the app that handles it). */
export function openExternal(url: string): void {
  abilityContext().openLink(url, { appLinkingOnly: false }).catch(() => {
    abilityContext().startAbility({ uri: url, action: 'ohos.want.action.viewData' }).catch(() => {
    });
  });
}
