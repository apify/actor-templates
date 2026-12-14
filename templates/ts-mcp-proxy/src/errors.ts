/**
 * This module prepares errors for the Actor log.
 */

/**
 * Returns the message and the code of an error, which is all the Actor log needs.
 * Do not log the error object itself: it can hold more details of the failed operation,
 * and the users of your Actor can read the log.
 *
 * @param error - The caught value.
 * @returns The data to log.
 */
export function describeError(error: unknown): { message: string; code?: string | number } {
    if (!(error instanceof Error)) {
        return { message: String(error) };
    }
    const { code } = error as Error & { code?: unknown };
    return {
        message: error.message,
        ...(typeof code === 'string' || typeof code === 'number' ? { code } : {}),
    };
}
