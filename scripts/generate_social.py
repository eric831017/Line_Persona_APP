"""Generate social media drafts (Threads / Instagram / Facebook) plus an IG image
from the repo's README.md, using OpenAI's Chat and Image APIs.

Outputs:
    drafts.json   - copy for all three platforms
    ig_image.png  - 1024x1024 image for Instagram
"""

from __future__ import annotations

import base64
import json
import os
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

from openai import OpenAI

REPO_ROOT = Path(__file__).resolve().parent.parent
README_PATH = REPO_ROOT / "README.md"
DRAFTS_PATH = REPO_ROOT / "drafts.json"
IMAGE_PATH = REPO_ROOT / "ig_image.png"

CHAT_MODEL = "gpt-4o"
IMAGE_MODEL = "gpt-image-1"
IMAGE_SIZE = "1024x1024"


def read_readme() -> str:
    if not README_PATH.exists():
        print(f"ERROR: {README_PATH} not found", file=sys.stderr)
        sys.exit(1)
    text = README_PATH.read_text(encoding="utf-8").strip()
    if not text:
        print("ERROR: README.md is empty", file=sys.stderr)
        sys.exit(1)
    return text


def extract_tool_name(readme: str) -> str:
    for line in readme.splitlines():
        stripped = line.strip()
        if stripped.startswith("# "):
            return stripped.lstrip("#").strip()
    return "Untitled Tool"


def build_copy_prompt(readme: str, tool_name: str) -> str:
    return f"""你是一位專精於「AI 超級個體」社群行銷的文案專家。請根據以下工具的 README，
為三個平台各生成一份高轉換率的繁體中文貼文文案。

工具名稱：{tool_name}

---- README 內容開始 ----
{readme}
---- README 內容結束 ----

請嚴格依下列要求輸出，並以**純 JSON**回覆（不要包覆 ```json 標籤、不要任何前後說明文字）：

{{
  "threads": "繁體中文，100 字以內。第一句必須是強力 Hook（提問、痛點或驚人數據）。結尾務必加上 #AI超級個體 這個 hashtag。",
  "instagram": "繁體中文，150 字以內。聚焦工具功能與使用情境，語氣親切。文案本體不要放 hashtag。",
  "instagram_hashtags": ["20 個中英混合 hashtag 的陣列，每個 element 不含 # 符號，例如 'AI工具' 或 'productivity'"],
  "facebook": "繁體中文，300 字以內。完整介紹此工具解決什麼問題、怎麼使用，並在文末附上 GitHub 連結佔位符 {{GITHUB_URL}}。"
}}

注意：
- 所有平台都不得超出字數上限。
- instagram_hashtags 必須剛好 20 個。
- facebook 文案內必須出現 {{GITHUB_URL}} 佔位符字串。
- 回傳必須是合法 JSON。"""


def generate_copy(client: OpenAI, readme: str, tool_name: str) -> dict:
    prompt = build_copy_prompt(readme, tool_name)
    response = client.chat.completions.create(
        model=CHAT_MODEL,
        messages=[
            {
                "role": "system",
                "content": "你是繁體中文社群行銷文案專家，回覆永遠是合法的 JSON 物件。",
            },
            {"role": "user", "content": prompt},
        ],
        temperature=0.8,
        response_format={"type": "json_object"},
    )
    raw = response.choices[0].message.content or ""
    try:
        data = json.loads(raw)
    except json.JSONDecodeError as exc:
        print(f"ERROR: model did not return valid JSON: {exc}\nraw: {raw}", file=sys.stderr)
        sys.exit(1)

    required = {"threads", "instagram", "instagram_hashtags", "facebook"}
    missing = required - data.keys()
    if missing:
        print(f"ERROR: missing keys in model output: {missing}", file=sys.stderr)
        sys.exit(1)

    hashtags = data["instagram_hashtags"]
    if not isinstance(hashtags, list):
        print("ERROR: instagram_hashtags must be a list", file=sys.stderr)
        sys.exit(1)
    data["instagram_hashtags"] = [re.sub(r"^#", "", str(t)).strip() for t in hashtags if str(t).strip()]

    return data


def build_image_prompt(readme: str, tool_name: str) -> str:
    snippet = readme[:1500]
    return (
        f"A clean, modern, tech-aesthetic illustration representing the developer tool "
        f"named '{tool_name}'. Minimalist composition, soft gradient background "
        f"(deep blue to violet), subtle geometric shapes, glowing thin outlines, "
        f"futuristic but friendly. No text, no logos, no human faces. "
        f"Square format, suitable for an Instagram post.\n\n"
        f"Tool context (for visual inspiration only, do not render any text):\n{snippet}"
    )


def generate_image(client: OpenAI, readme: str, tool_name: str) -> bytes:
    prompt = build_image_prompt(readme, tool_name)
    response = client.images.generate(
        model=IMAGE_MODEL,
        prompt=prompt,
        size=IMAGE_SIZE,
        n=1,
    )
    item = response.data[0]
    if getattr(item, "b64_json", None):
        return base64.b64decode(item.b64_json)
    if getattr(item, "url", None):
        import urllib.request
        with urllib.request.urlopen(item.url) as resp:
            return resp.read()
    print("ERROR: image response missing both b64_json and url", file=sys.stderr)
    sys.exit(1)


def main() -> None:
    api_key = os.environ.get("OPENAI_API_KEY")
    if not api_key:
        print("ERROR: OPENAI_API_KEY environment variable is not set", file=sys.stderr)
        sys.exit(1)

    client = OpenAI(api_key=api_key)
    readme = read_readme()
    tool_name = extract_tool_name(readme)

    print(f"Generating drafts for: {tool_name}")

    copy = generate_copy(client, readme, tool_name)

    drafts = {
        "tool_name": tool_name,
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "threads": copy["threads"],
        "instagram": copy["instagram"],
        "instagram_hashtags": copy["instagram_hashtags"],
        "facebook": copy["facebook"],
    }
    DRAFTS_PATH.write_text(json.dumps(drafts, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Wrote {DRAFTS_PATH}")

    image_bytes = generate_image(client, readme, tool_name)
    IMAGE_PATH.write_bytes(image_bytes)
    print(f"Wrote {IMAGE_PATH} ({len(image_bytes)} bytes)")


if __name__ == "__main__":
    main()
