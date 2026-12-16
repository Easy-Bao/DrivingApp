import { describeError } from '@/shared/utils/errors'

export type ActionFailure = { ok: false; error: string }

export type ActionResult<Success extends object = object> = ({ ok: true } & Success) | ActionFailure

export type ActionAttempt<T> = { ok: true; value: T } | ActionFailure

export function actionFailure(error: string): ActionFailure {
  return { ok: false, error }
}

export async function attemptAction<T>(
  task: () => Promise<T>,
  fallbackError: string,
): Promise<ActionAttempt<T>> {
  try {
    return { ok: true, value: await task() }
  } catch (error) {
    return actionFailure(describeError(error, fallbackError))
  }
}
