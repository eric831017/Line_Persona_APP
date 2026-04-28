import { describe, expect, it } from "vitest";

import { formatTranscript } from "../src/lib/transcript.js";
import { makeSlug } from "../src/lib/slug.js";

describe("formatTranscript", () => {
  it("groups consecutive same-day messages under one header", () => {
    const out = formatTranscript([
      { timestamp: "2024-01-01T10:23:00Z", sender: "小明", content: "早" },
      { timestamp: "2024-01-01T10:25:00Z", sender: "我", content: "早安" },
      { timestamp: "2024-02-15T20:00:00Z", sender: "小明", content: "好久不見" },
    ]);
    expect(out).toContain("## 2024-01-01");
    expect(out).toContain("10:23 小明: 早");
    expect(out).toContain("## 2024-02-15");
    // Each date header should appear exactly once.
    expect(out.match(/## 2024-01-01/g)?.length).toBe(1);
  });

  it("returns empty string for empty input", () => {
    expect(formatTranscript([])).toBe("");
  });
});

describe("makeSlug", () => {
  it("produces a stable, url-safe prefix from the friend name", () => {
    const slug = makeSlug("小明");
    expect(slug.startsWith("小明-")).toBe(true);
    expect(slug.length).toBeLessThanOrEqual(40);
  });

  it("falls back to a generic prefix when the name is empty", () => {
    expect(makeSlug("")).toMatch(/^friend-[a-z0-9]+$/);
  });
});
