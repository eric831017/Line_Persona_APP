import { Hono, type MiddlewareHandler } from "hono";

import { verifyAppleToken } from "./lib/auth.js";
import { QuotaExceededError, assertWithinQuota } from "./lib/usage.js";
import { distillRoute } from "./routes/distill.js";
import { chatRoute } from "./routes/chat.js";
import { correctRoute } from "./routes/correct.js";
import { receiptRoute } from "./routes/receipt.js";
import type { Env } from "./types.js";

export interface AppVariables {
  userId: string;
}

type AppEnv = { Bindings: Env; Variables: AppVariables };

export function createApp() {
  const app = new Hono<AppEnv>();

  app.get("/health", (c) => c.json({ ok: true }));

  // Receipt verification doesn't need an Apple JWT yet (the client may be
  // verifying right after first launch), so it lives outside the auth chain.
  app.route("/receipt", receiptRoute);

  const requireAuth: MiddlewareHandler<AppEnv> = async (c, next) => {
    const auth = c.req.header("authorization");
    if (!auth?.startsWith("Bearer ")) {
      return c.json({ error: "missing bearer token" }, 401);
    }
    const token = auth.slice("Bearer ".length);
    try {
      const identity = await verifyAppleToken(token, c.env);
      c.set("userId", identity.sub);
    } catch (err) {
      console.warn("apple token verify failed", err);
      return c.json({ error: "invalid apple token" }, 401);
    }
    try {
      await assertWithinQuota(c.env, c.get("userId"));
    } catch (err) {
      if (err instanceof QuotaExceededError) {
        return c.json({ error: err.message }, 429);
      }
      throw err;
    }
    await next();
  };

  app.use("/distill/*", requireAuth);
  app.use("/chat/*", requireAuth);
  app.use("/correct/*", requireAuth);

  app.route("/distill", distillRoute);
  app.route("/chat", chatRoute);
  app.route("/correct", correctRoute);

  app.onError((err, c) => {
    console.error("unhandled error", err);
    return c.json({ error: "internal error" }, 500);
  });

  return app;
}
