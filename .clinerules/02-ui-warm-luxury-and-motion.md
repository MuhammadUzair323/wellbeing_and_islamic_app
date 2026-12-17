# 02 - UI: Warm Luxury & Motion Rules

## Palette & contrast
- Base: warm linen/cream surfaces with a deep ink (near-black, slightly
  warm) text layer; one muted metallic or earthy accent per edition
  (e.g., bronze/gold for Islamic, deep teal for Focus).
- Strong, accessible contrast (target WCAG AA at minimum). Muted,
  low-saturation colors; avoid saturated primaries except for a single
  accent.
- Generous spacing: 16-24dp gutters, 8-12pt internal paddings, ample
  whitespace around focal elements.
- One clear focal point per view. Hierarchy via size, weight, and
  spacing — not via color noise.

## Strictly avoided (the "AI-generic" tells)
- Purple-to-cyan / blue-violet "AI" gradients anywhere.
- Neon glow / drop-shadow spam, glow behind every element.
- Emoji used as navigation labels or icon substitutes.
- Pill-badge overload: at most a few meaningful chips per view; no
  rows of 4+ stat pills unless each carries a distinct meaning.
- Boxy icon-on-every-card layouts: not every card needs a leading
  icon tile; let typography carry the card.
- Bouncy/spring gimmicks, wobble, jiggle, or overshoot animations used
  for decoration.

## Motion
- Smooth, hardware-friendly, purposeful motion: 200-400ms ease-in-out
  for state changes; one entrance animation per screen transition.
- Animate properties that are cheap to composite; wrap animated
  sub-trees in `RepaintBoundary` (timers, particle systems, charts) so
  frames never repaint static siblings.
- Respect `ReduceMotion` (MotionMode) — degrade to instant/no animation
  when the user or OS requests it.
- Motion must communicate state (progress, completion, error), not just
  decorate.