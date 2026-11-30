#!/usr/bin/env bash
# Verifies an APK against the project's release invariants. Usage: ci/check_apk.sh path.apk [aapt path]
set -euo pipefail
APK="${1:?apk}"
AAPT="${2:-aapt}"
B="$("$AAPT" dump badging "$APK")"
echo "$B" | grep -E "^package:|targetSdkVersion|sdkVersion|native-code"
echo "$B" | grep -q "targetSdkVersion:'36'" || { echo "FAIL: target SDK is not 36"; exit 1; }
if echo "$B" | grep -q "^uses-permission"; then echo "FAIL: unexpected permissions:"; echo "$B" | grep "^uses-permission"; exit 1; fi
grep -q "name='com.nerdfoxgames.traybound'" <<<"$B" || echo "FAIL-SOFT NOTE: package id is not com.nerdfoxgames.traybound (the id the owner chose)"
# adaptive launcher icon: lets round / squircle / square launchers mask the icon themselves
ADAPTIVE="$(unzip -l "$APK" | grep -E "res/.*anydpi.*\.xml" || true)"
echo "adaptive icon resources: ${ADAPTIVE:-none}"
[ -n "$ADAPTIVE" ] || { echo "FAIL: the APK has no adaptive launcher icon (res/*anydpi*/*.xml)"; exit 1; }
# Google Play: apps targeting Android 15+ must have 16 KB-aligned native libraries (zip alignment AND ELF segment alignment)
ZIPALIGN="$(dirname "$AAPT")/zipalign"
if [ -x "$ZIPALIGN" ]; then
  "$ZIPALIGN" -c -P 16 -v 4 "$APK" > /tmp/zipalign.txt 2>&1 || { tail -5 /tmp/zipalign.txt; echo "FAIL: APK is not 16 KB zip-aligned (zipalign -P 16)"; exit 1; }
  echo "16 KB zip alignment: OK"
else echo "NOTE: zipalign not found next to aapt; zip alignment not checked"; fi
TMPD="$(mktemp -d)"; unzip -q -o "$APK" 'lib/*' -d "$TMPD" 2>/dev/null || true
BADLIB=0
for so in $(find "$TMPD/lib" -name '*.so' 2>/dev/null); do
  MINAL=$(readelf -lW "$so" | awk '/^ *LOAD/ {print $NF}' | sort | head -1)
  if [ "$(printf '%d' "$MINAL")" -lt 16384 ]; then echo "FAIL: $so LOAD alignment $MINAL < 0x4000 (16 KB)"; BADLIB=1; fi
done
[ "$BADLIB" = 0 ] || exit 1
echo "native libraries: $(find "$TMPD/lib" -name '*.so' | wc -l) files, all ELF LOAD segments >= 16 KB aligned"
grep -q "native-code: 'arm64-v8a'" <<<"$B" || { echo "FAIL: no arm64-v8a (64-bit) native code"; exit 1; }
echo "APK size: $(stat -c %s "$APK") bytes"
echo "APK checks passed (target SDK 36, zero permissions, adaptive icon, 16 KB aligned, 64-bit)"
