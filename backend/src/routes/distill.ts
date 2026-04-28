import { Hono } from "hono";

import { AnthropicClient } from "../lib/anthropic.js";
import { formatTranscript } from "../lib/transcript.js";
import { makeSlug } from "../lib/slug.js";
import { PERSONA_ANALYZER_SYSTEM } from "../prompts/personaAnalyzer.js";
import {
  PERSONA_BUILDER_SYSTEM,
  PERSONA_BUILDER_WITH_IMPRESSION,
} from "../prompts/personaBuilder.js";
import type { DistillRequest, DistillResponse, Env } from "../types.js";
import type { AppVariables } from "../app.js";
import { trackUsage } from "../lib/usage.js";

const FRIEND_HEADER = /^#\s*persona_friend\s*$/im;
const ME_HEADER = /^#\s*persona_me\s*$/im;

export const distillRoute = new Hono<{ Bindings: Env; Variables: AppVariables }>().post(
  "/",
  async (c) => {
    const body = (await c.req.json()) as DistillRequest;
    if (!body.samples?.length || !body.friendName || !body.myName) {
      return c.json({ error: "missing fields" }, 400);
    }

    const anthropic = new AnthropicClient(c.env);
    const transcript = formatTranscript(body.samples);

    const analysis = await anthropic.call({
      model: c.env.MODEL_DISTILL,
      cachedSystem: PERSONA_ANALYZER_SYSTEM,
      messages: [
        {
          role: "user",
          content: `朋友：${body.friendName}\n我：${body.myName}\n\n對話樣本：\n\n${transcript}`,
        },
      ],
      maxTokens: 4096,
      temperature: 0.3,
    });

    const builderSuffix = body.impression
      ? PERSONA_BUILDER_WITH_IMPRESSION(body.impression)
      : undefined;

    const built = await anthropic.call({
      model: c.env.MODEL_DISTILL,
      cachedSystem: PERSONA_BUILDER_SYSTEM,
      systemSuffix: builderSuffix,
      messages: [
        {
          role: "user",
          content: `朋友：${body.friendName}\n我：${body.myName}\n\n分析報告：\n\n${analysis.text}`,
        },
      ],
      maxTokens: 4096,
      temperature: 0.4,
    });

    const { personaFriend, personaMe } = splitPersonas(built.text);
    if (!personaFriend || !personaMe) {
      return c.json({ error: "model returned malformed personas" }, 502);
    }

    await trackUsage(c.env, c.get("userId"), [analysis, built]);

    const response: DistillResponse = {
      personaFriend,
      personaMe,
      slug: makeSlug(body.friendName),
    };
    return c.json(response);
  }
);

function splitPersonas(raw: string): { personaFriend: string; personaMe: string } {
  const friendMatch = raw.match(FRIEND_HEADER);
  const meMatch = raw.match(ME_HEADER);
  if (!friendMatch || !meMatch || meMatch.index! < friendMatch.index!) {
    return { personaFriend: "", personaMe: "" };
  }
  const friendStart = friendMatch.index! + friendMatch[0].length;
  const meStart = meMatch.index! + meMatch[0].length;
  return {
    personaFriend: raw.slice(friendStart, meMatch.index!).trim(),
    personaMe: raw.slice(meStart).trim(),
  };
}
