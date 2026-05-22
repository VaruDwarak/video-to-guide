# video-to-guide

Turn any screen recording into a polished step-by-step HTML guide in ~10 minutes.

Transcript-guided frame extraction means you get 6-12 useful screenshots — not 88 random ones. The output is a single `.html` file you can open in any browser, email, or host anywhere.

---

## Compatible tools

| Tool | Support |
|------|---------|
| Hermes Agent | ✅ Full support |
| Claude Code | ✅ Full support (uses Read tool for frame review) |
| OpenCode | ✅ Full support |
| Claude Desktop | ❌ No terminal access |

## Platforms

| Platform | Support | Note |
|----------|---------|------|
| macOS | ✅ | Full support |
| Linux | ✅ | Full support |
| Windows | ✅ | Requires WSL — run `wsl --install` in PowerShell first (one-time, 5 min) |

---

## What you need

The skill checks all of these automatically on first run and tells you exactly what to install if anything is missing.

| Tool | Purpose | Install |
|------|---------|---------|
| ffmpeg | Extracts audio + screenshots from video | `brew install ffmpeg` (Mac) / `sudo apt install ffmpeg` (Linux) |
| Whisper | Transcribes audio to text with timestamps | `pip install openai-whisper` |
| Pillow | Blurs sensitive info in screenshots | `pip install Pillow` |
| Python 3 | Runs the scripts | Pre-installed on Mac/Linux |

> **First run note:** Whisper downloads a ~1.5GB model on first use. Takes 2-3 minutes. Do not close the terminal. Subsequent runs are instant.

---

## Install

```bash
# 1. Clone the skill
git clone https://github.com/VaruDwarak/video-to-guide

# 2. Copy to your skills folder
# For Hermes:
cp -r video-to-guide ~/.hermes/skills/media/

# For Claude Code:
cp -r video-to-guide ~/.claude/skills/

# 3. Run it
# In Hermes or Claude Code:
/video-to-guide
```

The skill checks your dependencies on first run and tells you what to install.

---

## How to use

1. Run `/video-to-guide` in Hermes or Claude Code
2. Provide your video file path (`.mp4` or `.mov`)
3. The skill handles everything:
   - Extracts audio
   - Transcribes with Whisper
   - Identifies key action moments from transcript
   - Grabs screenshots at exact timestamps
   - Scans for exposed API keys / tokens / emails and blurs them
   - Writes a complete HTML guide

---

## How screenshots are included in your guide

The skill produces an HTML file. You choose how screenshots are included — pick the option that fits how you want to share the guide.

**Option 1 — Self-contained HTML file (recommended, no accounts needed)**
The skill converts all screenshots into base64 and bakes them directly into the HTML file. No GitHub, no image host, no uploading anything. Just one `.html` file that works on any device with a browser — open it, email it, put it on USB.

File size grows with screenshot count (~300-500KB per screenshot). A typical 6-15 step tutorial = 2-5MB — fine for email and any browser.

> This is what we used when testing — a 7-min recording produced a complete guide in one 0.5MB file. No hosting needed.

**Option 2 — HTML file + screenshots on GitHub**
If you want to share the guide as a webpage, screenshots need to be hosted somewhere publicly accessible. This option uploads them to a free GitHub repo and the HTML links to those URLs. Guide file stays small (~7KB) but requires internet to load images. Requires a GitHub account.

**Option 3 — HTML file + screenshots on any image host**
Same as Option 2 but no GitHub account needed. Upload screenshots to any free image host (imgur.com, Cloudinary, your own server) and the HTML links to those URLs.

---

## Fallback methods for frame extraction

The skill tries the best method first and falls back automatically:

```
1. Transcript-guided (DEFAULT)
   Reads transcript → finds action moments → extracts frames at exact timestamps
   Best results: 6-12 useful frames from a 7-min video

2. Scene detection (scdet) — fallback if transcript unclear
   ffmpeg detects visual changes automatically
   Requires ffmpeg 3.1+ (most machines)

3. Interval sampling — fallback if scdet unavailable
   Extracts one frame every 5 seconds → filters out dark/blank frames
   Works on any ffmpeg version

4. Dense re-extraction — for fixing specific bad frames
   Re-extracts every 2 seconds around a problem timestamp
   Use when a frame shows the wrong screen state
```

---

## Windows (WSL)

One-time setup:
```powershell
# Run in PowerShell as admin
wsl --install
# Restart your computer
```

Then open WSL terminal and follow the Mac/Linux install steps. All commands work identically inside WSL.

**File paths in WSL:** Windows paths like `C:\Users\Name\video.mp4` become `/mnt/c/Users/Name/video.mp4` inside WSL.

---

## What the guide includes

Every guide the skill produces has:
- One screenshot per step
- Troubleshooting table (common errors + fixes)
- Quick reference table (tools, links, commands)
- "What's next" section with 3 suggestions
- Clean CSS — no external dependencies

---

## Built with Hermes

This skill was built by describing a process to Hermes Agent in plain English — not coded manually. Tested on real recordings (7-min and 20-min). Output: a complete HTML guide in ~10 minutes.

---

## License

MIT — use it, fork it, improve it.
