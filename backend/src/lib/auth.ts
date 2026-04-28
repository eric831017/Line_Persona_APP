import { createRemoteJWKSet, jwtVerify } from "jose";

import type { Env } from "../types.js";

const APPLE_JWKS_URL = new URL("https://appleid.apple.com/auth/keys");

let cachedJwks: ReturnType<typeof createRemoteJWKSet> | null = null;

function getJwks() {
  if (!cachedJwks) {
    cachedJwks = createRemoteJWKSet(APPLE_JWKS_URL);
  }
  return cachedJwks;
}

export interface AppleIdentity {
  sub: string;
  email?: string;
}

/**
 * Verifies a Sign in with Apple identity token. Apple rotates JWKS keys, so
 * we lean on `jose`'s `createRemoteJWKSet` (cached via module-level
 * `cachedJwks`) for the heavy lifting. Issuer / audience asserted explicitly
 * to mitigate token reuse across apps.
 */
export async function verifyAppleToken(token: string, env: Env): Promise<AppleIdentity> {
  const { payload } = await jwtVerify(token, getJwks(), {
    issuer: "https://appleid.apple.com",
    audience: env.APPLE_AUDIENCE,
  });
  if (typeof payload.sub !== "string") {
    throw new Error("apple token missing sub");
  }
  return {
    sub: payload.sub,
    email: typeof payload.email === "string" ? payload.email : undefined,
  };
}
