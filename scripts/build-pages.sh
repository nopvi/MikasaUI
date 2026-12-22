#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT="${1:-$ROOT/dist}"

mkdir -p "$OUTPUT/assets/screenshots" "$OUTPUT/assets/wallpapers"
cp -a "$ROOT/site/." "$OUTPUT/"
cp "$ROOT/assets/screenshots/hero.png" \
   "$ROOT/assets/screenshots/settings.png" \
   "$ROOT/assets/screenshots/sidebar.png" \
   "$ROOT/assets/screenshots/quick-settings.png" \
   "$ROOT/assets/screenshots/launcher.png" \
   "$ROOT/assets/screenshots/lock-screen.png" \
   "$ROOT/assets/screenshots/media-lyrics.png" \
   "$OUTPUT/assets/screenshots/"
cp "$ROOT/config/quickshell/ref/assets/wallpapers/kuura-aurora-4k.jpg" \
   "$ROOT/config/quickshell/ref/assets/wallpapers/kuura-clear-sky-4k.jpg" \
   "$ROOT/config/quickshell/ref/assets/wallpapers/kuura-moonlit-4k.jpg" \
   "$ROOT/config/quickshell/ref/assets/wallpapers/kuura-snowfall-4k.jpg" \
   "$OUTPUT/assets/wallpapers/"
touch "$OUTPUT/.nojekyll"
printf 'GitHub Pages files assembled in %s\n' "$OUTPUT"
