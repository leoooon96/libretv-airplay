#!/usr/bin/env bash
# LibreTV AirPlay edition, 2026-12-20. AGPL-3.0-or-later.
set -euo pipefail

# Build the published version even after the upstream default branch changes.
version=2.24.3
sha=39d83d9376e6f6a5d7d3ba1c1cf3d75f565db012dcaebd65c020efa19d2064d6
archive="${1:-}"
if [ -z "$archive" ]; then
  archive=$(mktemp)
  trap 'rm -f "$archive"' EXIT
  curl --fail --silent --show-error --location --retry 2 --max-time 120 \
    "https://codeload.github.com/LibreSpark/LibreTV/tar.gz/refs/tags/v$version" -o "$archive"
fi
if command -v sha256sum >/dev/null 2>&1; then
  printf '%s  %s\n' "$sha" "$archive" | sha256sum -c -
else
  printf '%s  %s\n' "$sha" "$archive" | shasum -a 256 -c -
fi
mkdir -p app
tar -xzf "$archive" --strip-components=1 -C app
git apply --directory=app AirPlay.patch
grep -q '2.24.3-airplay.1' app/package.json

# Offer the corresponding source. Never package the build environment, secrets or logs.
tar -czf airplay-source.tar.gz AirPlay.patch build.sh LICENSE \
  app/src app/public app/LICENSE app/README.md app/package*.json app/next.config.ts \
  app/tsconfig.json app/tailwind.config.ts app/postcss.config.mjs app/eslint.config.mjs \
  app/next-env.d.ts app/vitest.config.ts app/Dockerfile
mv airplay-source.tar.gz app/public/
cd app
export NEXT_TELEMETRY_DISABLED=1
npm ci --include=dev --ignore-scripts --no-audit --no-fund
npm run build
