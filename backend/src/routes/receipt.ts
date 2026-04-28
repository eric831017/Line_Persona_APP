import { Hono } from "hono";

import type { Env, ReceiptVerifyRequest, ReceiptVerifyResponse } from "../types.js";

/**
 * Minimal StoreKit receipt verifier. Production should swap to the App Store
 * Server API (JWS-signed `signedTransactions`) — this `/verifyReceipt` flow is
 * the legacy path but is the simplest to skeleton. Returns the latest active
 * subscription's expiry, if any.
 *
 * Tries production first, falls back to sandbox (status 21007), per Apple's
 * recommendation for unified prod/sandbox handling.
 */
const PROD_URL = "https://buy.itunes.apple.com/verifyReceipt";
const SANDBOX_URL = "https://sandbox.itunes.apple.com/verifyReceipt";

interface AppleReceiptResponse {
  status: number;
  latest_receipt_info?: {
    product_id: string;
    expires_date_ms: string;
  }[];
}

export const receiptRoute = new Hono<{ Bindings: Env }>().post("/verify", async (c) => {
  const body = (await c.req.json()) as ReceiptVerifyRequest;
  if (!body.receiptData) {
    return c.json({ error: "missing receipt_data" }, 400);
  }

  const payload = {
    "receipt-data": body.receiptData,
    password: c.env.APPLE_SHARED_SECRET,
    "exclude-old-transactions": true,
  };

  let appleResponse = await postReceipt(PROD_URL, payload);
  if (appleResponse.status === 21007) {
    appleResponse = await postReceipt(SANDBOX_URL, payload);
  }

  if (appleResponse.status !== 0) {
    return c.json({ error: `apple status ${appleResponse.status}` }, 402);
  }

  const latest = (appleResponse.latest_receipt_info ?? [])
    .map((info) => ({
      productId: info.product_id,
      expiresAt: Number(info.expires_date_ms),
    }))
    .sort((a, b) => b.expiresAt - a.expiresAt)[0];

  const now = Date.now();
  const response: ReceiptVerifyResponse = latest && latest.expiresAt > now
    ? {
        active: true,
        productId: latest.productId,
        expiresAt: new Date(latest.expiresAt).toISOString(),
      }
    : { active: false, productId: null, expiresAt: null };

  return c.json(response);
});

async function postReceipt(url: string, payload: object): Promise<AppleReceiptResponse> {
  const res = await fetch(url, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify(payload),
  });
  return (await res.json()) as AppleReceiptResponse;
}
