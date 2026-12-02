/**
 * AppTrackingTransparency of the source -> HarmonyOS app tracking consent (ohos.permission.APP_TRACKING_CONSENT)
 * and the OAID (Ads Kit) instead of the IDFA.
 */
import { abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { identifier } from '@kit.AdsKit';
import { notificationManager } from '@kit.NotificationKit';
import { abilityContext } from './Res';

const TRACKING: Permissions = 'ohos.permission.APP_TRACKING_CONSENT';

export type TrackingStatus = 'notDetermined' | 'authorized' | 'denied';

class TrackingState {
  advertisingIdentifier: string | undefined = undefined;
}

export const tracking: TrackingState = new TrackingState();

export function trackingStatus(): TrackingStatus {
  try {
    const st = abilityAccessCtrl.createAtManager().getSelfPermissionStatus(TRACKING);
    if (st === abilityAccessCtrl.PermissionStatus.GRANTED) {
      return 'authorized';
    }
    if (st === abilityAccessCtrl.PermissionStatus.NOT_DETERMINED) {
      return 'notDetermined';
    }
    return 'denied';
  } catch (e) {
    return 'denied';
  }
}

/** shouldRequestAuthorizationStatus() */
export function shouldRequestTracking(): boolean {
  return trackingStatus() === 'notDetermined';
}

/** updateAdvertisingIdentifier() */
export async function updateAdvertisingIdentifier(): Promise<void> {
  if (trackingStatus() !== 'authorized') {
    tracking.advertisingIdentifier = undefined;
    return;
  }
  try {
    tracking.advertisingIdentifier = await identifier.getOAID();
  } catch (e) {
    tracking.advertisingIdentifier = undefined;
  }
}

/** requestAndSetAuthorizationStatus(_:) */
export async function requestTracking(): Promise<TrackingStatus> {
  try {
    await abilityAccessCtrl.createAtManager().requestPermissionsFromUser(abilityContext(), [TRACKING]);
  } catch (e) {
  }
  await updateAdvertisingIdentifier();
  return trackingStatus();
}

/** pushRegistrationType.hasAuthorizedNotifications() */
export function notificationsAuthorized(): boolean {
  try {
    return notificationManager.isNotificationEnabledSync();
  } catch (e) {
    return false;
  }
}

/** pushRegistrationType.register(for:) - shows the system dialog. */
export async function requestNotifications(): Promise<void> {
  try {
    await notificationManager.requestEnableNotification(abilityContext());
  } catch (e) {
  }
}
