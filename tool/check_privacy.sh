#!/usr/bin/env bash
# Privacy gate for Ritem. Exit 0 = OK.
# Usage: bash tool/check_privacy.sh [--skip-build]
#   --skip-build  reuse an existing release build (skips `flutter build apk --release`)
set -euo pipefail

cd "$(dirname "$0")/.."
fail=0
FORBIDDEN='google_fonts|firebase_|sentry|^dio$|analytics|admob|crashlytics|amplitude|mixpanel'

# 1. Forbidden packages. Scan the packages that can SHIP in the app (runtime
#    graph, dev dependencies excluded). A plain pubspec.lock grep would also hit
#    dev-only tooling (e.g. `http` pulled in by build_runner/drift_dev), which is
#    never bundled into the app.
#    `http` is special: never a direct dependency, and in the runtime graph only
#    allowed when every package that requires it is `timezone` (needed by
#    flutter_local_notifications; the app never calls http).
echo "[1/4] Forbidden packages (runtime dependency graph)"
deps_list=$(flutter pub deps --no-dev --style=list 2>/dev/null)
runtime_pkgs=$(printf '%s\n' "$deps_list" \
  | sed -n 's/^ *- \([a-z0-9_]*\) .*/\1/p' | sort -u)
if [ -z "$runtime_pkgs" ]; then
  echo "FAIL: could not read runtime dependency list" >&2
  exit 1
fi
if hits=$(printf '%s\n' "$runtime_pkgs" | grep -E "$FORBIDDEN"); then
  echo "FAIL: forbidden package(s) in runtime dependencies:" >&2
  printf '%s\n' "$hits" >&2
  fail=1
fi
# Direct runtime dependencies = top-level entries of the "dependencies:" section.
direct_pkgs=$(printf '%s\n' "$deps_list" | awk '
  /^dependencies:/ { s = 1; next }
  /^[a-z ]*dependencies:/ { s = 0; next }
  s && /^- / { print $2 }')
if printf '%s\n' "$direct_pkgs" | grep -qx 'http'; then
  echo "FAIL: http must not be a direct dependency" >&2
  fail=1
fi
# Packages in the runtime graph that require http (edge lines "  - http ...").
http_parents=$(printf '%s\n' "$deps_list" | awk '
  /^- / { cur = $2; next }
  /^  - http / { print cur }' | sort -u)
if bad=$(printf '%s\n' "$http_parents" | grep -v -x -e 'timezone' -e ''); then
  echo "FAIL: http is required by a package other than timezone:" >&2
  printf '%s\n' "$bad" >&2
  fail=1
fi

# 2. INTERNET permission in the merged RELEASE manifest.
#    (debug/profile manifests legitimately have INTERNET for hot reload.)
echo "[2/4] Merged release manifest"
if [ "${1:-}" != "--skip-build" ]; then
  flutter build apk --release >/dev/null
fi
manifests=$(find build/app/intermediates/merged_manifest/release -name AndroidManifest.xml 2>/dev/null || true)
if [ -z "$manifests" ]; then
  echo "FAIL: no merged release manifest found (build first)" >&2
  exit 1
fi
if grep -l 'android.permission.INTERNET' $manifests; then
  echo "FAIL: android.permission.INTERNET in merged release manifest" >&2
  echo "See build/app/outputs/logs/manifest-merger-release-report.txt" >&2
  fail=1
fi

# 3. No URLs in lib/ (only lib/core/links.dart may contain them).
echo "[3/4] URLs in lib/"
if [ -d lib ]; then
  if hits=$(grep -rnE 'https?://' lib --include='*.dart' | grep -v '^lib/core/links\.dart:'); then
    echo "FAIL: URL outside lib/core/links.dart:" >&2
    printf '%s\n' "$hits" >&2
    fail=1
  fi
fi

# 4. Tip source URLs (assets/tips/*.json): the only URLs the app ships. Each
#    must be https on a whitelisted health domain (bare or www.). Checks every
#    scheme://... occurrence and every "url" field, so neither an http:// link
#    nor a scheme-less/relative "url" value slips through.
echo "[4/4] URLs in assets/tips/"
TIP_URL_OK='^https://(www\.)?(nhs\.uk|nijz\.si|who\.int|acog\.org)/'
if [ -d assets/tips ]; then
  tip_urls=$(
    grep -rhoE '[A-Za-z][A-Za-z0-9+.-]*://[^"[:space:]]*' assets/tips --include='*.json' || true
    grep -rhoE '"url"[[:space:]]*:[[:space:]]*"[^"]*"' assets/tips --include='*.json' \
      | sed -E 's/^"url"[[:space:]]*:[[:space:]]*"(.*)"$/\1/' || true
  )
  if bad=$(printf '%s\n' "$tip_urls" | grep -vE -e "$TIP_URL_OK" -e '^$'); then
    echo "FAIL: tip URL not https on nhs.uk, nijz.si, who.int or acog.org:" >&2
    printf '%s\n' "$bad" | sort -u >&2
    fail=1
  fi
fi

if [ "$fail" -eq 0 ]; then echo "Privacy check OK"; fi
exit "$fail"
