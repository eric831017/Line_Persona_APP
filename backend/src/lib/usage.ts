import type { CallResult } from "./anthropic.js";
import type { Env } from "../types.js";

export class QuotaExceededError extends Error {
  constructor(public readonly used: number, public readonly limit: number) {
    super(`daily token quota exceeded (${used}/${limit})`);
  }
}

const DAY_MS = 24 * 60 * 60 * 1000;

function todayKey(userId: string): string {
  const day = new Date().toISOString().slice(0, 10);
  return `usage:${userId}:${day}`;
}

/**
 * Throws if the caller has already burned through their daily token budget.
 * Soft check — read-modify-write race on KV is acceptable here because the
 * limit is conservative and tail tokens don't break anything.
 */
export async function assertWithinQuota(env: Env, userId: string): Promise<void> {
  const limit = Number(env.DAILY_TOKEN_LIMIT);
  if (!Number.isFinite(limit) || limit <= 0) return;

  const used = Number((await env.USAGE.get(todayKey(userId))) ?? 0);
  if (used >= limit) {
    throw new QuotaExceededError(used, limit);
  }
}

/** Bumps the usage counter. Best-effort — failures are logged, not thrown. */
export async function trackUsage(
  env: Env,
  userId: string,
  results: CallResult[]
): Promise<void> {
  const total = results.reduce(
    (acc, r) => acc + r.inputTokens + r.outputTokens + r.cacheCreateTokens,
    0
  );
  if (total === 0) return;
  const key = todayKey(userId);
  try {
    const current = Number((await env.USAGE.get(key)) ?? 0);
    await env.USAGE.put(key, String(current + total), {
      expirationTtl: Math.floor(DAY_MS / 1000) * 2,
    });
  } catch (err) {
    console.warn("usage tracking failed", err);
  }
}
