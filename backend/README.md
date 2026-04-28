# LinePersona Backend (Cloudflare Workers)

不落地的 Anthropic 代理：iOS 端把取樣後的 LINE 對話傳上來，Worker 用 prompt
caching 餵給 Claude，回傳兩段 persona 與聊天回覆，再把結果丟回手機。**不寫
任何含使用者內容的 log，不持久化請求 / 回應 body。**

## 端點

| Method | Path              | 模型              | 用途                                 |
| ------ | ----------------- | ----------------- | ------------------------------------ |
| POST   | `/distill`        | `MODEL_DISTILL`   | 兩段式：analyzer → builder           |
| POST   | `/chat`           | `MODEL_CHAT`      | 單輪對話（normal / compare 兩模式）  |
| POST   | `/correct`        | `MODEL_CORRECT`   | 用使用者糾正打 patch persona          |
| POST   | `/receipt/verify` | —                 | StoreKit 收據驗證（legacy verifyReceipt） |
| GET    | `/health`         | —                 | 探活                                 |

`/distill`、`/chat`、`/correct` 都需要 `Authorization: Bearer <Apple identity token>`。

## 開發

```bash
cd backend
npm install
cp .dev.vars.example .dev.vars   # 填 ANTHROPIC_API_KEY、APPLE_SHARED_SECRET
npm run dev                      # wrangler dev — 本機 http://localhost:8787
npm test                         # vitest
npm run typecheck
```

iOS 端把 scheme 環境變數 `LP_API_BASE_URL` 設成 `http://localhost:8787` 即可
端對端測試。

## 部署

```bash
# 一次性：建 KV namespace，把 id 貼回 wrangler.toml
wrangler kv namespace create USAGE

# 設 secrets（不會進 wrangler.toml）
wrangler secret put ANTHROPIC_API_KEY
wrangler secret put APPLE_SHARED_SECRET

npm run deploy
```

## 設計重點

- **Prompt caching**：`/chat` 把整段 persona 當成 cache_control: ephemeral 系
  統 block，第一次寫入後 5 分鐘內的後續請求只算 cache read tokens，成本與延
  遲都大幅下降。
- **Token quota**：`USAGE` KV 計每使用者每日 input+output+cache_create 總和，
  超過 `DAILY_TOKEN_LIMIT` 回 429。
- **不落地**：路由全程不寫使用者文字到 log；`console.warn` 只在錯誤路徑且不
  含 body。
- **Apple JWT**：`jose` + Apple JWKS 驗 `iss` / `aud`；每次 cold start 才重抓
  JWKS（`createRemoteJWKSet` 自帶快取）。

## 還沒做

- [ ] 改用 App Store Server API（JWS-signed transactions）取代 legacy
      `verifyReceipt`
- [ ] `/chat` 串流（SSE）— 目前一次回完整 JSON
- [ ] Worker-runtime 整合測試（`@cloudflare/vitest-pool-workers`）
- [ ] Distill 進度回報（目前是同步 30 秒以上）
- [ ] 用 Durable Objects / D1 做嚴格 rate limit（KV 有 race condition）
