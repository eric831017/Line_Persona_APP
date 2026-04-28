/**
 * Wire types shared with the iOS client. Keep camelCase here — the iOS side
 * uses `JSONDecoder.keyDecodingStrategy = .convertFromSnakeCase`, so our
 * Hono app responds with snake_case via a small middleware (see `index.ts`).
 */

export interface DistillSample {
  timestamp: string;
  sender: string;
  content: string;
}

export interface DistillRequest {
  friendName: string;
  myName: string;
  impression?: string | null;
  samples: DistillSample[];
}

export interface DistillResponse {
  personaFriend: string;
  personaMe: string;
  slug: string;
}

export type ChatRole = "me" | "friend" | "system";
export type ChatMode = "normal" | "compare";

export interface ChatTurn {
  role: ChatRole;
  content: string;
}

export interface ChatRequest {
  personaFriend: string;
  personaMe: string;
  history: ChatTurn[];
  userMessage: string;
  mode: ChatMode;
}

export interface ChatResponse {
  friendReply: string;
  /** Populated only when mode === "compare". */
  userLikelyReply: string | null;
}

export interface CorrectRequest {
  personaFriend: string;
  originalReply: string;
  correctedReply: string;
  note: string;
}

export interface CorrectResponse {
  personaFriend: string;
}

export interface ReceiptVerifyRequest {
  receiptData: string;
}

export interface ReceiptVerifyResponse {
  active: boolean;
  productId: string | null;
  expiresAt: string | null;
}

export interface Env {
  ANTHROPIC_API_KEY: string;
  APPLE_SHARED_SECRET: string;
  APPLE_AUDIENCE: string;
  APPLE_BUNDLE_ID: string;
  MODEL_DISTILL: string;
  MODEL_CHAT: string;
  MODEL_CORRECT: string;
  DAILY_TOKEN_LIMIT: string;
  USAGE: KVNamespace;
}
