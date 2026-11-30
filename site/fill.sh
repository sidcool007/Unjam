#!/usr/bin/env bash
# Usage: site/fill.sh "<studio name>" "<contact email>" "<site url without trailing slash>" "<policy date>"
set -euo pipefail
cd "$(dirname "$0")"
for f in index.html privacy.html support.html; do
  sed -i "s|{{STUDIO_NAME}}|$1|g; s|{{CONTACT_EMAIL}}|$2|g; s|{{SITE_URL}}|$3|g; s|{{POLICY_DATE}}|$4|g" "$f"
done
grep -l "{{" *.html && { echo "placeholders remain"; exit 1; } || echo "filled"
