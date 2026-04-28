import { Hono } from "hono";

import { AnthropicClient } from "../lib/anthropic.js";
import {
  CHAT_COMPARE_SUFFIX,
  CHAT_NORMAL_SUFFIX,
  CHAT_SYSTEM_BASE,
} from "../prompts/chat.js";
import type { ChatRequest, ChatResponse, Env } from "../types.js";
import type { AppVariables } from "../app.js";
import { trackUsage } from "../lib/usage.js";

export const chatRoute = new Hono<{ Bindings: Env; Variables: AppVariables }>().post(
  "/",
  async (c) => {
    const body = (await c.req.json()) as ChatRequest;
    if (!body.userMessage || !body.personaFriend) {
      return c.json({ error: "missing fields" }, 400);
    }

    // Persona text is the "big static prefix" — drops it into the
    // cache_control block so subsequent turns are cheap.
    const cachedSystem = [
      CHAT_SYSTEM_BASE,
      "## persona_friend",
      body.personaFriend,
      "## persona_me",
      body.personaMe,
    ].join("\n\n");

    const suffix = body.mode === "compare" ? CHAT_COMPARE_SUFFIX : CHAT_NORMAL_SUFFIX;

    const messages = body.history.map((turn) => ({
      role: turn.role === "friend" ? ("assistant" as const) : ("user" as const),
      content: turn.content,
    }));
    messages.push({ role: "user" as const, content: body.userMessage });

    const anthropic = new AnthropicClient(c.env);
    const result = await anthropic.call({
      model: c.env.MODEL_CHAT,
      cachedSystem,
      systemSuffix: suffix,
      messages,
      maxTokens: 1024,
      temperature: 0.8,
    });

    await trackUsage(c.env, c.get("userId"), [result]);

    const parsed = safeJson(result.text);
    const response: ChatResponse = {
      friendReply: parsed?.friend_reply?.trim() ?? result.text.trim(),
      userLikelyReply:
        body.mode === "compare" ? parsed?.user_likely_reply?.trim() ?? null : null,
    };
    return c.json(response);
  }
);

function safeJson(text: string): { friend_reply?: string; user_likely_reply?: string } | null {
  // Models occasionally wrap JSON in code fences. Trim them defensively.
  const stripped = text
    .replace(/^```(?:json)?\s*/i, "")
    .replace(/\s*```$/i, "")
    .trim();
  try {
    return JSON.parse(stripped);
  } catch {
    return null;
  }
}
