# Tool Name

> One-line description of what this tool does.

## What problem does it solve?

Describe the pain point this tool addresses.

## Features

- Feature 1
- Feature 2
- Feature 3

## How to use

```bash
# Installation / usage example
```

## Tech stack

- Language / framework
- Key dependencies

---

## About this template

This repository is a **GitHub Template** that automatically generates social
media drafts (Threads / Instagram / Facebook) plus an Instagram image every
time `README.md` is pushed to `main`.

### Setup

1. Create a new repo from this template:
   ```bash
   gh repo create my-new-tool --template <owner>/<this-repo> --public
   ```
2. In the new repo's **Settings → Secrets and variables → Actions**, add a
   secret named `OPENAI_API_KEY`.
3. Edit `README.md` (the first `# Heading` becomes the tool name) and push to
   `main`.
4. Open the **Actions** tab, find the latest run, and download the
   `social-drafts-<run_number>` artifact (kept for 7 days). It contains:
   - `drafts.json` — Threads / IG / FB copy + 20 IG hashtags
   - `ig_image.png` — 1024×1024 image for the Instagram post

### Files

- `.github/workflows/social.yml` — the GitHub Actions workflow
- `scripts/generate_social.py` — calls OpenAI Chat (`gpt-4o`) and Image
  (`gpt-image-1`) APIs to produce the drafts
