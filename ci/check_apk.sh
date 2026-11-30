#!/usr/bin/env bash
# Verifies an APK against the project's release invariants. Usage: ci/check_apk.sh path.apk [aapt path]
set -euo pipefail
APK="${1:?apk}"
AAPT="${2:-aapt}"
B="$("$AAPT" dump badging "$APK")"
echo "$B" | grep -E "^package:|targetSdkVersion|sdkVersion|native-code"
echo "$B" | grep -q "targetSdkVersion:'36'" || { echo "FAIL: target SDK is not 36"; exit 1; }
if echo "$B" | grep -q "^uses-permission"; then echo "FAIL: unexpected permissions:"; echo "$B" | grep "^uses-permission"; exit 1; fi
grep -q "name='com.sidcool.unjam'" <<<"$B" || echo "FAIL-SOFT NOTE: package id is not com.sidcool.unjam (the id the owner chose)"
# adaptive launcher icon: lets round / squircle / square launchers mask the icon themselves
ADAPTIVE="$(unzip -l "$APK" | grep -E "res/.*anydpi.*\.xml" || true)"
echo "adaptive icon resources: ${ADAPTIVE:-none}"
[ -n "$ADAPTIVE" ] || { echo "FAIL: the APK has no adaptive launcher icon (res/*anydpi*/*.xml)"; exit 1; }
echo "APK checks passed (target SDK 36, zero permissions, adaptive icon)"
