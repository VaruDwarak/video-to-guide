#!/bin/bash
# extract-frames.sh — Smart frame extraction from screen recordings
#
# Usage: extract-frames.sh <video.mp4> [output_dir]
#
# Strategy (adaptive, works across any video):
# 1. Detect scene changes with scdet filter — scores are video-dependent
# 2. Take top ~20% of events by score (adaptive — not a fixed threshold)
# 3. Supplement with sparse interval frames (every 30s)
# 4. Deduplicate (< 2s apart → keep higher-scored one)
#
# Works with: ffmpeg >= 3.1 (scdet filter available)
# For older ffmpeg: use fps=1/N interval sampling instead
#
# Returns: number of frames extracted (stdout)

set -e

VIDEO="$1"
OUTDIR="${2:-frames}"

if [ -z "$VIDEO" ] || [ ! -f "$VIDEO" ]; then
  echo "Usage: $0 <video.mp4> [output_dir]"
  exit 1
fi

mkdir -p "$OUTDIR"
rm -f "$OUTDIR"/*.jpg
FFMPEG="ffmpeg"

# ── Step 1: Get video duration ──
DURATION=$(ffprobe -v error -show_entries format=duration \
  -of default=noprint_wrappers=1:nokey=1 "$VIDEO")
DURATION=${DURATION%.*}
echo "▶ Duration: ${DURATION}s" >&2

# ── Step 2: Run scdet at low threshold to catch everything ──
# scdet always passes ALL frames through — the threshold just controls logging
# We use 0.015 which is low enough to catch subtle UI changes
echo "▶ Detecting scene changes with scdet..." >&2

SCENE_LOG=$("$FFMPEG" -hide_banner -loglevel info \
  -i "$VIDEO" \
  -vf "scdet=threshold=0.015" \
  -f null - 2>&1 || true)

# Parse into "TIME SCORE" lines (macOS-compatible)
EVENTS=$(echo "$SCENE_LOG" | grep "lavfi.scd" | \
  sed 's/.*lavfi.scd.score: //' | \
  sed 's/, lavfi.scd.time: / /' | \
  awk '{print $2, $1}')

RAW_COUNT=$(echo "$EVENTS" | grep -v '^$' | wc -l | tr -d ' ')
echo "  → $RAW_COUNT raw events detected" >&2

if [ "$RAW_COUNT" -eq 0 ]; then
  echo "⚠ No scene changes detected. Try a different method." >&2
  echo "0"
  exit 0
fi

# ── Step 3: Adaptive thresholding ──
# Sort by score descending, take top ~20% but at least 5 events
SCORE_COUNT=$(echo "$EVENTS" | wc -l | tr -d ' ')
TAKE=$(( SCORE_COUNT * 20 / 100 ))
[ "$TAKE" -lt 5 ] && TAKE=5
echo "  → Taking top $TAKE events by score (adaptive)" >&2

# ── Step 4: Cluster nearby events ──
# Events within 0.5s of each other → keep the highest-scored one
# Also deduplicate: keep only events > 2s apart in final output
TOP_EVENTS=$(echo "$EVENTS" | sort -k2 -rn | head -$TAKE | sort -n)

# Cluster within 0.5s window
CLUSTERED=""
PREV_SCORE="0"
BEST_TIME=""
BEST_SCORE="0"
while IFS=' ' read -r TIME SCORE; do
  [ -z "$TIME" ] && continue
  if [ -z "$BEST_TIME" ]; then
    BEST_TIME="$TIME"
    BEST_SCORE="$SCORE"
    continue
  fi
  DIFF=$(echo "$BEST_TIME $TIME" | awk '{printf "%.3f", $2 - $1; if ($1 == "") print 999}')
  if [ "$(echo "$DIFF < 0.5" | bc -l 2>/dev/null)" = "1" ]; then
    # Same cluster — keep higher score
    if [ "$(echo "$SCORE > $BEST_SCORE" | bc -l 2>/dev/null)" = "1" ]; then
      BEST_SCORE="$SCORE"
      BEST_TIME="$TIME"
    fi
  else
    CLUSTERED="$CLUSTERED$BEST_TIME"$'\n'
    BEST_TIME="$TIME"
    BEST_SCORE="$SCORE"
  fi
done <<< "$TOP_EVENTS"
CLUSTERED="$CLUSTERED$BEST_TIME"$'\n'

CLUSTER_COUNT=$(echo "$CLUSTERED" | grep -v '^$' | wc -l | tr -d ' ')
echo "  → $CLUSTER_COUNT unique scene changes after clustering" >&2

# ── Step 5: Supplement with interval frames (every 30s) ──
INTERVAL_FRAMES=""
for ((i=10; i<DURATION; i+=30)); do
  # Skip if a scdet frame exists within 8s
  NEARBY=$(echo "$CLUSTERED" | awk -v t="$i" '{
    if ($1 != "") { diff = $1 - t; if (diff < 0) diff = -diff; if (diff < 8) print }
  }' | wc -l)
  [ "$NEARBY" -eq 0 ] && INTERVAL_FRAMES="$INTERVAL_FRAMES$i"$'\n'
done

INTERVAL_COUNT=$(echo "$INTERVAL_FRAMES" | grep -v '^$' | wc -l | tr -d ' ')
echo "  → $INTERVAL_COUNT interval frames (every 30s)" >&2

# ── Step 6: Merge, sort, extract ──
ALL_FRAMES=$( (echo "$CLUSTERED"; echo "$INTERVAL_FRAMES") | grep -v '^$' | sort -n)

SEQ=0
LAST_TIME=""
while read -r TIME; do
  [ -z "$TIME" ] && continue
  # Final dedup: skip if < 2s from previous
  if [ -n "$LAST_TIME" ]; then
    DIFF=$(echo "$LAST_TIME $TIME" | awk '{printf "%.0f", $2 - $1}')
    [ "$DIFF" -lt 2 ] && continue
  fi

  SEQ=$((SEQ + 1))
  "$FFMPEG" -hide_banner -loglevel error \
    -ss "$(printf "%.3f" "$TIME")" \
    -i "$VIDEO" \
    -frames:v 1 \
    -q:v 2 \
    "$OUTDIR/frame_$(printf "%04d" "$SEQ").jpg" -y
  echo "  📸 Frame $SEQ at ${TIME}s" >&2
  LAST_TIME="$TIME"
done <<< "$ALL_FRAMES"

echo "✅ $SEQ frames → $OUTDIR/" >&2
echo "$SEQ"
