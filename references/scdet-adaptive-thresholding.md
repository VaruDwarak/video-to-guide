# scdet Adaptive Thresholding — Why Fixed Thresholds Fail

## The Problem

ffmpeg's `scdet` filter outputs a **scene-change score** for every frame. These scores are **NOT normalized** — they vary wildly depending on video resolution, codec, and bitrate:

| Video | Resolution | Score range | Threshold 0.1 catches |
|-------|-----------|-------------|----------------------|
| Hermes setup guide (video.mp4) | 1920×1080 | 0.100 — 0.763 | 3 events in 60s |
| Claude Code install (CC screens recording.mp4) | 1920×1080 | 0.100 — 71.822 | 341 events in 7 min |

Same resolution, wildly different score ranges. A score of 60 means a full scene cut in the second video but doesn't exist in the first.

## The Fix: Adaptive Percentile-Based Thresholding

Instead of a fixed score threshold, use a **percentage-based** approach:

```
1. Run scdet at low threshold (0.015) → captures ALL events
2. Sort events by score descending
3. Take the top 20% of events by score
4. Cluster nearby events (0.5s window → keep highest score)
5. Deduplicate (no frames < 2s apart)
```

This works at any resolution because it's relative to the video's own score distribution, not an absolute scale.

## How scdet Works Under the Hood

- scdet computes the mean squared error (MSE) between consecutive frames
- The threshold parameter controls which scores are LOGGED, not which frames pass through
- scdet always passes ALL frames through — it's a metadata filter, not a selection filter
- The log output `lavfi.scd.score: X` and `lavfi.scd.time: T` gives you (score, timestamp) pairs
- Scores can range from 0 (identical frames) to >100 (complete scene change in high-res video)

## Why `select='gt(scene,X)'` Is Not Recommended

The `select` filter's `scene` variable also produces non-normalized scores, but it:
- Cannot be used with adaptive thresholding (no way to post-process the scores)
- Returns 0 frames at typical thresholds for screen recordings
- Is not available in all ffmpeg builds
- The fix (lowering threshold) produces too many frames with no way to deduplicate

Stick with scdet + adaptive thresholding for all screen recording work.
