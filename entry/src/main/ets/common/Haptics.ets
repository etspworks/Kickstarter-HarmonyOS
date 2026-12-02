import { vibrator } from '@kit.SensorServiceKit';

/** SharedFunctions.swift generate*Feedback() (UISelectionFeedbackGenerator / UINotificationFeedbackGenerator). */
function play(effectId: string, fallbackMs: number): void {
  try {
    let supported = false;
    try {
      supported = vibrator.isSupportEffectSync(effectId);
    } catch (e) {
      supported = false;
    }
    const effect: vibrator.VibrateEffect = supported ?
      { type: 'preset', effectId: effectId, count: 1 } as vibrator.VibratePreset :
      { type: 'time', duration: fallbackMs } as vibrator.VibrateTime;
    vibrator.startVibration(effect, { id: 0, usage: 'touch' }).catch(() => {
    });
  } catch (e) {
  }
}

export function generateSelectionFeedback(): void {
  play('haptic.clock.timer', 10);
}

export function generateNotificationWarningFeedback(): void {
  play('haptic.notice.warning', 30);
}

export function generateNotificationSuccessFeedback(): void {
  play('haptic.notice.success', 30);
}
