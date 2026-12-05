# ADR 002: Logo as Flutter widgets

## Context
The design spec ships SVG assets (`omran_wordmark.svg`, `omran_app_icon.svg`). They were not provided; the owner chose to recreate them as Flutter widgets.

## Decision
Implement `OmranWordmark` and `OmranAppIcon` in `lib/ui/brand/` using the bundled Noto Kufi Arabic font and CustomPainter for the tree-ring dot. Same geometry as spec: gold outer ring, thin inner ring, filled centre; wordmark min width 64px; clear space = height of the ن.

## Consequences
- No runtime SVG dependency for the logo.
- If official SVGs arrive later, swap the painter for `flutter_svg` behind the same widget API.
- TODO-VISUAL: ring-dot position tuned from glyph metrics; verify against PDF p4 on device.
