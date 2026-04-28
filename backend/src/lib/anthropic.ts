import Anthropic from "@anthropic-ai/sdk";

import type { Env } from "../types.js";

export interface CallOptions {
  model: string;
  /** Big static prefix (persona, prompt template) — eligible for prompt caching. */
  cachedSystem: string;
  /** Per-request system suffix that should NOT participate in caching. */
  systemSuffix?: string;
  messages: Anthropic.MessageParam[];
  maxTokens?: number;
  temperature?: number;
}

export interface CallResult {
  text: string;
  inputTokens: number;
  outputTokens: number;
  cacheReadTokens: number;
  cacheCreateTokens: number;
}

/**
 * Wraps the Anthropic SDK with the prompt-caching pattern documented in the
 * design doc: the long persona text is sent as a `cache_control: ephemeral`
 * system block so subsequent `/chat` calls within the 5-minute cache window
 * pay a fraction of the input-token cost.
 */
export class AnthropicClient {
  private readonly client: Anthropic;

  constructor(env: Env) {
    this.client = new Anthropic({ apiKey: env.ANTHROPIC_API_KEY });
  }

  async call(opts: CallOptions): Promise<CallResult> {
    const system: Anthropic.TextBlockParam[] = [
      {
        type: "text",
        text: opts.cachedSystem,
        cache_control: { type: "ephemeral" },
      },
    ];
    if (opts.systemSuffix) {
      system.push({ type: "text", text: opts.systemSuffix });
    }

    const response = await this.client.messages.create({
      model: opts.model,
      system,
      messages: opts.messages,
      max_tokens: opts.maxTokens ?? 2048,
      temperature: opts.temperature ?? 0.7,
    });

    const text = response.content
      .filter((block): block is Anthropic.TextBlock => block.type === "text")
      .map((block) => block.text)
      .join("\n");

    const usage = response.usage;
    return {
      text,
      inputTokens: usage.input_tokens,
      outputTokens: usage.output_tokens,
      cacheReadTokens: usage.cache_read_input_tokens ?? 0,
      cacheCreateTokens: usage.cache_creation_input_tokens ?? 0,
    };
  }
}
