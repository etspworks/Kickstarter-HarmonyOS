/**
 * Push notifications on the device: the Beta tools' test notifications (UNUserNotificationCenter local requests in
 * the source) and what a tap on one does (AppDelegateViewModel.navigation(fromPushEnvelope:)).
 */
import { notificationManager } from '@kit.NotificationKit';
import { wantAgent, WantAgent } from '@kit.AbilityKit';
import { abilityContext } from './Res';
import { app } from './AppState';
import { openProjectLink } from './DeepLink';
import { notificationsAuthorized } from './Tracking';

export const PUSH_PARAM = 'ksrPushPayload';
const NOTIFICATION_ID = 7001;

interface PushActivity {
  category?: string;
  project_id?: number;
  update_id?: number;
  comment_id?: string;
}

interface PushIdRef {
  id?: number;
  project_id?: number;
  message_thread_id?: number;
}

interface PushEnvelope {
  activity?: PushActivity;
  project?: PushIdRef;
  message?: PushIdRef;
  survey?: PushIdRef;
  update?: PushIdRef;
}

async function makeWantAgent(payload: string): Promise<WantAgent> {
  const ctx = abilityContext();
  return wantAgent.getWantAgent({
    wants: [{
      bundleName: ctx.abilityInfo.bundleName,
      abilityName: ctx.abilityInfo.name,
      parameters: { 'ksrPushPayload': payload }
    }],
    actionType: wantAgent.OperationType.START_ABILITY,
    requestCode: 0,
    wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
  });
}

/** UNUserNotificationCenter.add(request) with a 0.5 s trigger ("In-app"). */
export async function postTestNotification(body: string, payload: string): Promise<void> {
  if (!notificationsAuthorized()) {
    return;
  }
  const agent = await makeWantAgent(payload);
  setTimeout(() => {
    try {
      // The source's notifications have a body only; HarmonyOS needs a title, so the body goes there.
      notificationManager.publish({
        id: NOTIFICATION_ID,
        notificationSlotType: notificationManager.SlotType.SOCIAL_COMMUNICATION,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: { title: body, text: ' ' }
        },
        wantAgent: agent
      }).catch(() => {
      });
    } catch (e) {
    }
  }, 500);
}

/** The same with a 5 s trigger ("Delayed"), so the app can be put in the background first. */
export async function postDelayedTestNotification(body: string, payload: string): Promise<void> {
  setTimeout(() => {
    postTestNotification(body, payload);
  }, 4500);
}

/** didReceive(remoteNotification:) -> navigation(fromPushEnvelope:) for what a logged-out user can reach. */
export function handlePushPayload(payload: string): void {
  let env: PushEnvelope;
  try {
    env = JSON.parse(payload) as PushEnvelope;
  } catch (e) {
    return;
  }
  const a = env.activity;
  if (a) {
    switch (a.category) {
      case 'backing':
      case 'failure':
      case 'launch':
      case 'success':
      case 'cancellation':
      case 'suspension':
        if (a.project_id !== undefined) {
          openProjectLink(String(a.project_id));
        }
        return;
      case 'update':
      case 'comment-post':
        if (a.project_id !== undefined && a.update_id !== undefined) {
          openProjectLink(String(a.project_id));
        }
        return;
      case 'comment-project':
        if (a.project_id !== undefined) {
          openProjectLink(String(a.project_id));
        }
        return;
      case 'follow':
        // switchToActivity(): the tab changes under whatever is presented.
        app.selectedTab = 1;
        return;
      default:
        return;
    }
  }
  if (env.project?.id !== undefined) {
    openProjectLink(String(env.project.id));
    return;
  }
  // Message threads need a logged-in user (goToMessageThread fetches the thread with the v1 API).
  // Surveys need urls.web.survey, which the test payloads don't carry (the envelope doesn't decode).
  if (env.update?.project_id !== undefined) {
    openProjectLink(String(env.update.project_id));
  }
}
