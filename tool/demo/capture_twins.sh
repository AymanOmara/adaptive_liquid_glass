#!/usr/bin/env bash
# Screenshots each Flutter twin scene on native glass into build/readme/twins/.
# Usage: tool/demo/capture_twins.sh [UDID] [scene ...]
set -uo pipefail
UDID=${1:-2AC3AF21-6F97-4706-AE23-3F507BE9699F}; shift || true
BID=com.aymanomara.adaptiveLiquidGlassExample
OUT=build/readme/twins
SCENES=${*:-"controls toolbar accessory tabbar tabbarphoto tabbardark sheet sheetlarge search alert dialog popover stepper picker datepicker searchtab textfield list progress pagecontrol actionsheet badge navbarpills navbarphoto navbarpillsdark controlgroup split sidebar disclosure emptystate fullscreencover gauge colorrow contextmenusections menusections tips tippopover inspector safeareabar pagestyle plain nestedglassdialog"}
mkdir -p "$OUT"
for s in $SCENES; do
  xcrun simctl launch --terminate-running-process "$UDID" "$BID" -twin "$s" -mode native >/dev/null
  sleep 7
  xcrun simctl io "$UDID" screenshot "$OUT/$s.png" >/dev/null 2>&1 && echo "ok $s" || echo "FAIL $s"
done
