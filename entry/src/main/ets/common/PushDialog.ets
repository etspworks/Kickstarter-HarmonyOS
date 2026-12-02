/** PushNotificationDialog + AppDelegate.presentContextualPermissionAlert of the source. */
import { S } from './Res';
import { Prefs, AppKeys } from './Prefs';
import { notificationsAuthorized, requestNotifications } from './Tracking';

export type PushDialogContext = 'login' | 'message' | 'pledge' | 'save';

const MAX_DENIED_CONTEXTS = 3;

function denied(): string[] {
  const s = Prefs.str(AppKeys.deniedNotificationContexts);
  if (!s) {
    return [];
  }
  try {
    return JSON.parse(s) as string[];
  } catch (e) {
    return [];
  }
}

export function canShowPushDialog(c: PushDialogContext): boolean {
  const d = denied();
  return d.indexOf(c) < 0 && d.length < MAX_DENIED_CONTEXTS;
}

function didDenyAccess(c: PushDialogContext): void {
  const d = denied();
  if (d.indexOf(c) < 0) {
    d.push(c);
    Prefs.set(AppKeys.deniedNotificationContexts, JSON.stringify(d));
  }
}

export function resetAllPushContexts(): void {
  Prefs.remove(AppKeys.deniedNotificationContexts);
}

function titleForDismissal(): string {
  return denied().length < 2 ? S('Not_now') : S('Never');
}

function title(c: PushDialogContext): string {
  switch (c) {
    case 'login':
      return S('Stay_up_to_date');
    case 'message':
      return S('Get_notified_about_new_messages');
    case 'pledge':
      return S('Stay_updated_on_this_project');
    default:
      return S('Get_reminded_about_this_project');
  }
}

function message(c: PushDialogContext): string {
  switch (c) {
    case 'login':
      return S('Receive_project_updates_messages_and_more');
    case 'message':
      return S('Know_when_creators_and_backers_message_you');
    case 'pledge':
      return S('Receive_project_updates_and_more');
    default:
      return S('Receive_a_reminder_forty_eight_hours_before_this_project_ends');
  }
}

/** Posts .ksr_showNotificationsDialog when notifications are not authorized yet (0.5 s later, as in the source). */
export function showPushDialogIfNeeded(ui: UIContext, c: PushDialogContext): void {
  if (notificationsAuthorized() || !canShowPushDialog(c)) {
    return;
  }
  setTimeout(() => {
    ui.showAlertDialog({
      title: title(c),
      message: message(c),
      autoCancel: false,
      primaryButton: {
        value: titleForDismissal(),
        action: () => didDenyAccess(c)
      },
      secondaryButton: {
        value: S('project.star.ok'),
        action: () => {
          requestNotifications();
        }
      }
    });
  }, 500);
}
