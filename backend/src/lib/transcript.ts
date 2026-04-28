import type { DistillSample } from "../types.js";

/**
 * Renders the on-device sampled transcript into the textual form the analyzer
 * prompt expects. Groups consecutive same-day messages under a date header so
 * the model can reason about temporal evolution.
 */
export function formatTranscript(samples: DistillSample[]): string {
  let lastDate = "";
  const lines: string[] = [];

  for (const s of samples) {
    const date = s.timestamp.slice(0, 10);
    if (date !== lastDate) {
      if (lines.length > 0) lines.push("");
      lines.push(`## ${date}`);
      lastDate = date;
    }
    const time = s.timestamp.slice(11, 16);
    lines.push(`${time} ${s.sender}: ${s.content}`);
  }

  return lines.join("\n");
}
