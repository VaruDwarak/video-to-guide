# Transcript-Guided Frame Extraction

## Why

Blind interval sampling (e.g., one frame every 5s) produces 88+ frames for a 7-minute video, most of which are useless — dark screens, loading spinners, half-typed commands, or the same scene repeated. Transcript-guided extraction produces 6-12 perfectly timed frames that match the actual guide steps.

## Core Principle

**Extract at the "result state"** — the moment AFTER the action completes, when the screen has settled into its new state. Not during the action, not before it.

## Classification Heuristic

Every transcript sentence falls into one of these buckets:

| Narrator says | Type | Extract? |
|--------------|------|----------|
| "I'm going to..." / "Next, let's..." | Anticipation | Skip — no visual change yet |
| "Now I'll do X" / "Click here" | Action start | Extract at **+2s** (the result) |
| "Head over to..." / "Go to..." | Navigation | Extract at **+2s** (the loaded page) |
| "Type `command`" | Terminal action | Extract at **+2s** (the output) |
| "Wait for it to finish" | Waiting | Extract AFTER the sentence ends |
| "You should see..." / "There's the..." | Confirmation | Extract **AT this sentence** |
| "Select option 1" / "Authorize" | Interactive choice | Extract at **+2s** (result of choice) |
| "And that's done" / "All set" / "That's it" | Completion | Extract **AT this sentence** |

## Timing Rule

```
Anticipation sentences → SKIP
Action sentences       → +2s after the sentence
Confirmation sentences → extract at the timestamp
Completion sentences   → extract at the timestamp
```

## Repeated Steps

If the transcript shows 5 terminal commands in a row ("Then type X... Then type Y... Then type Z..."), extract only 2 frames — the first and the last. The intermediate frames all look the same (terminal with text) and don't add value.

## Browser vs Terminal Auth Steps

When the setup involves OAuth/browser authorization, two frames are possible:
1. **Terminal frame** — shows "Login successful. Press Enter to continue..."
2. **Browser frame** — shows "You're all set up. Close this window."

**Prefer the terminal frame.** The browser page is auto-closed by the user and is a transient intermediate state. The terminal frame shows the actual user interaction point where they need to press Enter to proceed.

## Pitfall: Delayed Screen State

The narrator says "go to console.claude.ai" while still typing the URL in the terminal. The browser hasn't loaded yet. **Don't extract at this timestamp.** Wait for a transition word ("now", "there", "and", "you") that signals the new page has rendered and the screen has settled.

## Fallback: Every 5s Around Key Moments

If the exact timestamp is unclear, extract every 2s for 15 seconds around the key sentence (±10s window) and pick the frame where the right screen state is visible. This is better than blind extraction across the full video.

## Example

From the Claude Code install video (7 min):

| Transcript | Rule Applied | Timestamp | Frame |
|------------|-------------|-----------|-------|
| "Now the step one is installing VS Code" | Anticipation → skip | — | — |
| "Go to code.visualstudio.com" | Navigation → +2s | 02:25 | VS Code download page |
| "So we have VS Code downloaded" | Confirmation → extract | 03:23 | Finder with DMG installer |
| "Go to the node JS official site" | Navigation → +2s | 03:50 | Node.js website |
| "OK we have version 24.14.1" | Confirmation → extract | 04:30 | Terminal node --version |
| "Here is the important thing... Claude account with subscription" | Action → +2s | 05:50 | Claude Code login menu |
| "You should see a successful message" | Confirmation → extract | 06:32 | Terminal "Login successful" |
