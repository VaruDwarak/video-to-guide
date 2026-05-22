---
name: video-to-guide
description: "Convert recorded video tutorials/screen recordings into editable HTML step-by-step guides with embedded screenshots, transcript, and sensitive info blurred. Works on macOS, Linux, and Windows."
platforms: [macos, linux, windows]
---

# Video to Step-by-Step Guide

Convert a local video file (screen recording, tutorial, demo) into a polished HTML guide with screenshots. Combines ffmpeg, whisper, vision_analyze, and automatic frame extraction.

## When to Use

- User has a recorded tutorial or screen recording (.mp4, .mov) on their machine
- They want it turned into a written step-by-step guide for sharing
- They're a content creator, educator, or community builder
- The video shows a software walkthrough with on-screen actions

**Works on:** Hermes (fully) | Claude Code (uses `Read` tool instead of `vision_analyze`) | OpenCode
**Platforms:** macOS ✅ | Linux ✅ | Windows ✅ (requires WSL — run `wsl --install` in PowerShell first, one-time only)

## Pipeline Overview

```
Video file
  ├── ffmpeg → extract audio → whisper → transcript (.srt) ← START HERE
  ├── Read transcript → identify key moments with timestamps ← CRITICAL STEP
  ├── ffmpeg → extract only at those exact timestamps → 6-12 targeted frames
  ├── vision_analyze / Read tool → verify each frame matches its step
  ├── Blur sensitive info in screenshots (API keys, tokens, emails)
  ├── Write HTML guide with CSS (1 screenshot per step)
  ├── Host screenshots via A) GitHub repo  B) image host  C) base64 embed
  └── Save + share the HTML file
```

**⚠️ Key insight:** Reading the transcript FIRST and extracting frames only at timestamps where action sentences occur is 3x faster and gives better frames than blind interval extraction. A 7-minute video produces ~6-12 useful frames with this approach vs ~88 frames with blind 5s intervals where most are useless.

**Timing benchmark:** A 7-minute screen recording → complete HTML guide in ~10 minutes processing time.

## Full Workflow

### Step 0: Detect OS + Check Dependencies

Run this first — it detects your OS and tells you exactly what to install if anything is missing:

```python
import platform, shutil, subprocess, sys

os_type = platform.system()  # Darwin = macOS, Linux = Linux, Windows = Windows
print(f"OS detected: {os_type}")

# Check ffmpeg
if shutil.which("ffmpeg"):
    print("✓ ffmpeg found")
else:
    print("✗ ffmpeg missing")
    if os_type == "Darwin":
        print("  Install: brew install ffmpeg")
    elif os_type == "Linux":
        print("  Install: sudo apt install ffmpeg")
    elif os_type == "Windows":
        print("  Install: winget install ffmpeg")
        print("  Or run this skill inside WSL")

# Check whisper
if shutil.which("whisper"):
    print("✓ whisper found")
else:
    print("✗ whisper missing")
    print("  Install: pip install openai-whisper")
    print("  Note: first run downloads ~1.5GB model — takes 2-3 min, one-time only")

# Check Python PIL for blur
try:
    from PIL import Image
    print("✓ PIL found")
except ImportError:
    print("✗ PIL missing — Install: pip install Pillow")
```

**Windows users:** If you see errors, make sure you are running inside WSL (`wsl` in your terminal). All commands below work identically inside WSL.

### Step 0b: Auto-detect ffmpeg capabilities

**This step runs ONCE per machine and determines which frame extraction method to use.**

Run the detection script:

```bash
bash ~/.hermes/skills/media/video-to-guide/scripts/detect-ffmpeg.sh
```

This outputs one of:

| Output | Means | Best frame method |
|--------|-------|-------------------|
| `scdet` | ffmpeg >= 3.1 with scene detection | `extract-frames.sh` (adaptive scdet) |
| `basic_select` | ffmpeg exists, no scene filter | `fps=1/N` interval sampling |
| `no_ffmpeg` | ffmpeg not installed | Install ffmpeg or use Python fallback |

**Install ffmpeg if missing:**
- macOS: `brew install ffmpeg`
- Ubuntu/Debian: `sudo apt install ffmpeg`
- Windows: `winget install ffmpeg` or run inside WSL

### Step 1: Check the file

```bash
ls -lh /path/to/video.mp4
```

Note: size and duration. Large files (>200MB) take longer — set ffmpeg timeout accordingly.

**Windows (WSL):** Use `/mnt/c/` prefix for Windows paths. Example: `/mnt/c/Users/YourName/Desktop/video.mp4`

### Step 2: Extract audio

```bash
echo "⏳ Extracting audio from video..."
ffmpeg -i /path/to/video.mp4 -q:a 0 -map a /path/to/audio.mp3 -y
echo "✓ Audio extracted"
```

Timeout: 120s for a 15-min video.

### Step 3: Transcribe with Whisper (with timestamps)

Whisper may NOT be pre-installed. Install if needed:

```bash
pip install openai-whisper
```

**Before running whisper, print a progress message so the user knows it's working:**

```bash
echo "⏳ Transcribing audio with Whisper..."
echo "   First run downloads the Whisper model (~1.5GB) — this takes 2-3 minutes."
echo "   Subsequent runs are instant. Do not close the terminal."
```

Then transcribe with **SRT format** (timestamps are required for Step 4's frame extraction):

```bash
whisper /path/to/audio.mp3 --output_dir /path/to/output --output_format srt --model base
echo "✓ Transcription complete"
```

Timeout: 600s for a 15-min video. The `base` model is fast enough for clear speech.

Read the SRT file — each segment shows `HH:MM:SS,mmm --> HH:MM:SS,mmm` timestamps. These are the timestamps you'll use in Step 4.

**⚠️ Use SRT, not TXT.** The plain-text format has no timestamps, making it impossible to map transcript sentences to video frames.

**Windows (WSL):** The command is identical inside WSL. Make sure the file path uses the WSL format: `/mnt/c/Users/YourName/video.mp3`

### Step 4: Extract frames — transcript-guided (DEFAULT)

**Read the transcript first.** Identify action sentences and extract only at those exact timestamps:

```bash
# From transcript, identify action timestamps like:
# "Now paste the bot token" → 00:05:45
# "Click Allow on the OAuth page" → 00:04:20
# "You should see Connection successful" → 00:05:00

# Extract one frame per action moment
ffmpeg -ss 00:05:45 -i video.mp4 -frames:v 1 step_1.jpg -y
ffmpeg -ss 00:04:20 -i video.mp4 -frames:v 1 step_2.jpg -y
ffmpeg -ss 00:00:50 -i video.mp4 -frames:v 1 step_3.jpg -y
```

**Why this is better than blind interval extraction:**
- A 7-min video with blind 5s intervals = 88 frames, most useless
- Same video with transcript-guided extraction = 6-12 frames, nearly all useful

**Target ~1 frame per guide step.**

#### Transcript-guided extraction framework

| Narrator says | Extract timing |
|---------------|----------------|
| "Head over to..." | +2s after |
| "Click the..." | +2s after |
| "Type `command`" | +2s after |
| "You should see..." | AT this sentence |
| "And that's done" | AT this sentence |

### Step 4b (fallback): Scene-change detection with scdet

```bash
bash ~/.hermes/skills/media/video-to-guide/scripts/extract-frames.sh video.mp4 frames/
```

### Step 4c (fallback): Over-sample every 5s + auto-filter

```bash
ffmpeg -i video.mp4 -vf "fps=1/5" -q:v 2 frames/frame_%04d.jpg -y
```

Then remove dark/blank frames:

```python
from PIL import Image
import os, statistics

frames_dir = "/path/to/frames"
for f in os.listdir(frames_dir):
    if not f.endswith(".jpg"):
        continue
    img = Image.open(os.path.join(frames_dir, f)).convert("L")
    pixels = list(img.getdata())
    mean_brightness = statistics.mean(pixels)
    std_dev = statistics.stdev(pixels)
    if mean_brightness < 30 or std_dev < 20:
        os.remove(os.path.join(frames_dir, f))
        print(f"🗑️ Removed {f} (dark/blank)")
```

### Step 4d: Dense re-extraction for problem areas

If a step's frame is wrong, re-extract every 2 seconds around that timestamp:

```bash
ffmpeg -ss 00:06:45 -i /path/to/video.mp4 -t 15 -vf "fps=1/2" /path/to/dense/frame_%04d.jpg -y
```

### Step 5: Review frames with vision

Review each extracted frame to confirm it matches its intended step. Use the method for your runtime:

**Hermes (fully supported):**
```
vision_analyze("path/to/step1.jpg")
→ "Describe what's on screen. What step of the tutorial does this show?"
```

**Claude Code / OpenCode (uses Read tool — same result):**
```
Read("path/to/step1.jpg")
→ Claude sees the image natively via multimodal Read tool
→ Ask: "Describe what's on screen. What step does this show?"
```

Both paths return the same output. If the frame is wrong, go back to Step 4d and dense re-extract around that timestamp.

**What to check per frame:**
- Does the screen state match what the transcript says at this timestamp?
- Is the right tool/browser/terminal visible?
- Is the action completed (result state) rather than mid-action?
- Is any sensitive info visible (API keys, tokens, emails)?

### Step 6: Blur sensitive info (API keys, tokens, emails, user IDs)

Before publishing, scan every screenshot for exposed credentials.

Ask each frame: *"Are there any API keys, bot tokens, user IDs, emails, passwords visible?"*

If found, blur those specific regions:

```python
from PIL import Image, ImageFilter

img = Image.open("frame.jpg")
region = img.crop((x1, y1, x2, y2))
blurred = region.filter(ImageFilter.GaussianBlur(radius=25))
img.paste(blurred, (x1, y1, x2, y2))
img.save("frame_clean.jpg")
```

### Step 7: Write the guide

**Structure template:**

```html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Guide Title</title>
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; max-width: 720px; margin: auto; padding: 32px 20px; color: #1a1a1a; line-height: 1.7; }
    h1 { font-size: 2em; border-bottom: 2px solid #eee; padding-bottom: 12px; margin-bottom: 24px; }
    h2 { margin-top: 48px; margin-bottom: 12px; }
    img { max-width: 100%; border-radius: 12px; box-shadow: 0 2px 12px rgba(0,0,0,0.1); margin: 16px 0; }
    table { width: 100%; border-collapse: collapse; margin: 20px 0; }
    th, td { border: 1px solid #ddd; padding: 10px 14px; text-align: left; }
    th { background: #f5f5f5; font-weight: 600; }
    code { background: #f0f0f0; padding: 2px 8px; border-radius: 4px; font-size: 0.9em; }
    .footer { margin-top: 64px; padding-top: 24px; border-top: 1px solid #eee; font-size: 0.85em; color: #888; text-align: center; }
  </style>
</head>
<body>
  <h1>Guide Title</h1>

  <h2>Step 1: First step</h2>
  <p>Action instruction</p>
  <img src="..." alt="Step 1 screenshot">

  <!-- Repeat for all steps -->

  <h2>Troubleshooting</h2>
  <table>
    <tr><th>Problem</th><th>Fix</th></tr>
  </table>

  <h2>Quick Reference</h2>
  <table>
    <tr><th>Tool</th><th>Purpose</th><th>Get it</th></tr>
  </table>

  <h2>What's next — try this</h2>
  <ul>
    <li><strong>Thing to try</strong> — description</li>
  </ul>

  <div class="footer">Guide generated from video tutorial</div>
</body>
</html>
```

**Guide writing rules:**
1. One screenshot per numbered step
2. Start with action, not prerequisites
3. End with Troubleshooting + Quick Reference + What's next
4. Pull errors and next steps from the video content
5. Sequential numbering throughout

### Step 8: Host images + save the HTML guide

**Option A: GitHub repo**
```bash
mkdir -p /tmp/guide-assets && cp step*.jpg /tmp/guide-assets/
cd /tmp/guide-assets && git init && git add *.jpg
git commit -m "add screenshots"
gh repo create <repo-name> --public --push --source .
# URLs: https://raw.githubusercontent.com/USER/REPO/main/filename.jpg
```

**Option B: Any image host**
Upload each image and use its public URL in `<img src="...">` tags.

**Option C: Self-contained HTML (no hosting needed)**
Embed images as base64 — works fully offline, ~2-3MB for 6 screenshots:

```python
import base64

def embed(path):
    with open(path, 'rb') as f:
        b64 = base64.b64encode(f.read()).decode()
    return f'data:image/jpeg;base64,{b64}'

# Use in HTML: <img src="{embed('step1.jpg')}" alt="Step 1">
```

| Option | Size | Internet needed | Best for |
|--------|------|-----------------|----------|
| A: GitHub repo | ~7KB | Yes | Web sharing |
| B: Any image host | ~7KB | Yes | No GitHub account |
| C: base64 embed | ~2-3MB | No | Email, offline, USB |

### Step 9: Share the guide

- **Open in browser** — double-click the .html file
- **Email it** — attach the .html file
- **Host it** — upload to any static server or GitHub Pages
- **Offline** — base64 option works with no internet

### Step 10: Verify

1. Open the HTML file in a browser
2. Check all images load
3. Re-read the guide — all steps present and accurate

## Pitfalls

- **Whisper not installed**: Check with `which whisper`. Install with `pip install openai-whisper`.
- **Whisper first-run silence**: The ~1.5GB model downloads silently on first run. Always print the progress message in Step 3 so the user knows it's working and doesn't close the terminal.
- **Windows without WSL**: Bash scripts won't run on native Windows. Tell the user to run `wsl --install` in PowerShell first — one-time setup, takes 5 minutes.
- **Windows file paths in WSL**: `C:\Users\Name\video.mp4` becomes `/mnt/c/Users/Name/video.mp4` inside WSL.
- **Blind interval extraction wastes frames**: 88 frames from a 7-min video, most useless. Transcript-guided gives 6-12 useful frames.
- **Git push credential errors**: Set remote URL with token explicitly if `gh auth` doesn't propagate.
- **Screenshot delay**: After pushing to GitHub, images may 404 for ~30s. Wait or use a new filename.
- **Base64 HTML files are large**: ~2-3MB for 6 screenshots. Fine for email or USB, slow on mobile. Use hosted images for web sharing.
- **Forgetting to blur sensitive info**: Always scan each screenshot before sharing.

## Verification Checklist

- [ ] All screenshots match their corresponding step
- [ ] All sensitive info blurred in all screenshots
- [ ] One screenshot per numbered step
- [ ] Troubleshooting table included
- [ ] Quick Reference table included
- [ ] What's next section with 1-3 suggestions
- [ ] Guide starts with action, not prerequisites
- [ ] Commands are copy-paste ready

## Reference Files

- `scripts/detect-ffmpeg.sh` — Auto-detect ffmpeg capabilities
- `scripts/extract-frames.sh` — Smart frame extraction with adaptive scdet thresholding
