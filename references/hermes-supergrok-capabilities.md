# Hermes Agent + SuperGrok / xAI: Capabilities Reference

Compiled from xAI announcement (May 15, 2026) + Hermes docs + X community.

## What SuperGrok Unlocks Inside Hermes

### Core Models
| Model | Purpose |
|-------|---------|
| grok-4.3 | Default chat model — reasoning, tool calling, multi-step workflows |
| grok-4.20-0309-reasoning | Deep reasoning variant for complex analysis |
| grok-4.20-0309-non-reasoning | Non-reasoning variant |
| grok-4.20-multi-agent-0309 | Multi-agent orchestration variant |
| grok-imagine-image | Image generation (~5-10s) |
| grok-imagine-image-quality | Higher fidelity image gen (~10-20s) |
| grok-imagine-video | Video generation (up to 7 reference images) |

### Built-in Tools (shared OAuth token, no separate keys)
| Tool | Description |
|------|-------------|
| x_search | Real-time X search — posts, profiles, trends, threads. Date/handle filters, image/video understanding. Synthesized results with citations |
| Grok TTS | Text-to-speech via xAI /v1/tts endpoint |
| Grok Imagine | Image + video generation |
| Transcription | Audio/video transcription |

### Authentication
- Provider ID: `xai-oauth`
- Auth type: Browser OAuth 2.0 PKCE (loopback callback)
- No env var needed — credentials stored at `~/.hermes/auth.json`, auto-refreshed
- Works with SuperGrok OR X Premium+ subscriptions
- Same token reused by TTS, image gen, video gen, and transcription

### "Zero Extra Cost" Substitution
SuperGrok replaces these paid services:
- Firecrawl → web_search + x_search (free with SuperGrok)
- FAL → Grok Imagine (included)
- OpenAI TTS → Grok TTS (included)
- Separate API keys → one OAuth login

### Setup Commands
```bash
# Pick model
hermes model
# → Select "xAI Grok OAuth (SuperGrok / X Premium+)"
# → Browser opens to accounts.x.ai → Approve

# Enable X Search
hermes tools → 🐦 X (Twitter) Search (space to toggle on)

# Auth manually
hermes auth add xai-oauth

# Check auth status
hermes doctor
```

### Limitations
- Uses subscription rate limits (incl. Imagine/heavy usage quotas)
- Token is tied to xAI account
- Grok sometimes prefers direct answers over tool calls in edge cases
- Video generation is OFF by default — enable via hermes tools

### Sources
- xAI announcement: https://x.ai/news/grok-hermes
- Hermes xAI Grok OAuth docs: https://hermes-agent.nousresearch.com/docs/guides/xai-grok-oauth
- X Search docs: https://hermes-agent.nousresearch.com/docs/user-guide/features/x-search
