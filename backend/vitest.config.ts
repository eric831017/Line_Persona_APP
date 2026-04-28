import { defineConfig } from "vitest/config";

// Plain Node-mode tests for pure helpers. Worker-runtime integration tests
// would use `@cloudflare/vitest-pool-workers` — left as a follow-up.
export default defineConfig({
  test: {
    include: ["test/**/*.test.ts"],
    environment: "node",
  },
});
