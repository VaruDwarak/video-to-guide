#!/bin/bash
# detect-ffmpeg.sh — Auto-detect ffmpeg capabilities for video frame extraction
#
# Output (stdout): one of: scdet | basic_select | no_ffmpeg
#   - scdet:        scdet filter works (ffmpeg >= 3.1, 2016+) — BEST
#   - basic_select: only basic frame selection (select=not(mod...)) — FALLBACK
#   - no_ffmpeg:    ffmpeg not found
#
# Stderr: version info + debug

FFMPEG=$(command -v ffmpeg 2>/dev/null)

# Step 1: Does ffmpeg exist?
if [ -z "$FFMPEG" ]; then
  echo "no_ffmpeg"
  exit 0
fi

# Log version
"$FFMPEG" -version 2>&1 | head -1 >&2

# Step 2: Test scdet filter (ffmpeg >= 3.1, 2016+)
# testsrc2 has changing content so scdet logs scene change scores
SCDET_OUTPUT=$("$FFMPEG" -hide_banner -loglevel info \
  -f lavfi -i testsrc2=d=1:s=64x64 \
  -vf "scdet=threshold=0.1" -f null - 2>&1 || true)

if echo "$SCDET_OUTPUT" | grep -q "lavfi.scd"; then
  echo "scdet"
  exit 0
fi

# Step 3: Fallback — basic frame selection works on ALL ffmpeg
echo "basic_select"
exit 0
