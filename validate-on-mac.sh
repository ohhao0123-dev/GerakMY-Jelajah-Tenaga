#!/bin/zsh
set -euo pipefail

cd "$(dirname "$0")"

xcodebuild \
  -project GerakMY.xcodeproj \
  -scheme GerakMY \
  -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  CODE_SIGNING_ALLOWED=NO \
  test
