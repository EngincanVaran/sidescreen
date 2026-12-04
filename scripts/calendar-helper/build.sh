#!/bin/bash
# Builds the helper apps the server runs into build/:
#   "Sidescreen Calendar.app"  (calendar events)   and   "Sidescreen Reminders.app"  (open reminders)
# Both use main.swift; they're separate apps so each has its own macOS permission.
#   build.sh            builds whichever is missing
#   build.sh calendar   (or reminders, or all) rebuilds that one; macOS may ask for its permission again
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
build() {  # $1 app name, $2 Info.plist, $3 bundle id
  local APP="$ROOT/build/$1.app"
  rm -rf "$APP"
  mkdir -p "$APP/Contents/MacOS"
  cp "$HERE/$2" "$APP/Contents/Info.plist"
  swiftc -O -o "$APP/Contents/MacOS/sidescreen-calendar" "$HERE/main.swift"
  # Ad-hoc signature: macOS ties the permission to it (rebuilding asks again).
  codesign --force --sign - --identifier "$3" "$APP" >/dev/null
  echo "built $APP"
}
want="${1:-missing}"
if [ "$want" = all ] || [ "$want" = calendar ] || { [ "$want" = missing ] && [ ! -d "$ROOT/build/Sidescreen Calendar.app" ]; }; then
  build "Sidescreen Calendar" Info.plist com.sidescreen.calendar
fi
if [ "$want" = all ] || [ "$want" = reminders ] || { [ "$want" = missing ] && [ ! -d "$ROOT/build/Sidescreen Reminders.app" ]; }; then
  build "Sidescreen Reminders" Info-reminders.plist com.sidescreen.reminders
fi
