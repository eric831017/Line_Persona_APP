import { Hono } from "hono";

import { AnthropicClient } from "../lib/anthropic.js";
import { CORRECT_SYSTEM } from "../prompts/chat.js";
import type { CorrectRequest, CorrectResponse, Env } from "../types.js";
import type { AppVariables } from "../app.js";
import { trackUsage } from "../lib/usage.js";

export const correctRoute = new Hono<{ Bindings: Env; Variables: AppVariables }>().post(
  "/",
  async (c) => {
    const body = (await c.req.json()) as CorrectRequest;
    if (!body.personaFriend || !body.correctedReply) {
      return c.json({ error: "missing fields" }, 400);
    }

    const anthropic = new AnthropicClient(c.env);
    const result = await anthropic.call({
      model: c.env.MODEL_CORRECT,
      cachedSystem: CORRECT_SYSTEM,
      messages: [
        {
          role: "user",
          content: [
            "## 目前的 persona_friend",
            body.personaFriend,
            "",
            "## AI 給出的回覆",
            body.originalReply,
            "",
            "## 使用者覺得他真的會這樣說",
            body.correctedReply,
            "",
            "## 補充",
            body.note || "（無）",
          ].join("\n"),
        },
      ],
      maxTokens: 4096,
      temperature: 0.3,
    });

    await trackUsage(c.env, c.get("userId"), [result]);

    const response: CorrectResponse = { personaFriend: result.text.trim() };
    return c.json(response);
  }
);
