# 🎬 Video to Step-by-Step Guide

Convert recorded video tutorials/screen recordings into polished HTML guides with embedded screenshots, transcript, and sensitive info blurred.

**Works on:** Hermes | Claude Code | OpenCode  
**Platforms:** macOS ✅ | Linux ✅ | Windows ✅ (WSL)

## What it does

1. Takes a video file (.mp4, .mov)
2. Extracts audio → transcribes with Whisper
3. Reads transcript → extracts screenshots at key moments
4. Blurs sensitive info (API keys, tokens, emails)
5. Generates a standalone HTML guide with CSS

## Quick Start

```bash
git clone https://github.com/VaruDwarak/video-to-guide.git
cd video-to-guide
```

Then follow `SKILL.md` for the full workflow.

## Output Options

| Option | Size | Internet | Best for |
|--------|------|----------|----------|
| GitHub repo images | ~7KB | Yes | Web sharing |
| Any image host | ~7KB | Yes | No GitHub account |
| Base64 embed | ~2-3MB | No | Email, offline, USB |

## Pipeline

```
Video → ffmpeg → audio → whisper → transcript
                                    ↓
                              Identify key moments
                                    ↓
                              Extract 6-12 frames
                                    ↓
                              Blur sensitive info
                                    ↓
                              Write HTML guide
                                    ↓
                              Share!
```
