#!/usr/bin/env bash
set -euo pipefail

# Generates ShortFeed.xcodeproj from project.yml.
# Requires XcodeGen — install via Homebrew if missing:  brew install xcodegen

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "xcodegen not found. Install with: brew install xcodegen"
  exit 1
fi

cd "$(dirname "$0")"
xcodegen generate
echo
echo "Generated ShortFeed.xcodeproj"
echo "Next: open ShortFeed.xcodeproj and set PEXELS_API_KEY in Config.xcconfig."
