#!/bin/sh
# Fails if index.html contains an absolute URL outside the expected origin,
# or if the og:image / canonical URLs don't resolve to local files.
# Usage: scripts/check-urls.sh [expected-origin]
set -eu

ORIGIN="${1:-https://versalo-landing-three.vercel.app}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FILE="$ROOT/index.html"
status=0

# 1. Every absolute http(s) URL must start with the expected origin (the SVG namespace in the inline favicon is allowed).
bad=$(grep -noE "https?://[^\"' )<>]+" "$FILE" | grep -v -F ":$ORIGIN/" | grep -v -F "http://www.w3.org/2000/svg" || true)
if [ -n "$bad" ]; then
  echo "FAIL: absolute URLs outside $ORIGIN:"
  echo "$bad"
  status=1
fi

# 2. Required tags must exist and use the expected origin.
for pattern in 'rel="canonical" href=' 'property="og:url" content=' 'property="og:image" content='; do
  if ! grep -F "$pattern\"$ORIGIN/" "$FILE" >/dev/null; then
    echo "FAIL: missing or wrong origin for: $pattern"
    status=1
  fi
done

# 3. The og:image path must exist as a file in the repo.
img=$(grep -oE "property=\"og:image\" content=\"[^\"]+\"" "$FILE" | sed -E 's/.*content="([^"]+)"/\1/')
path="${img#"$ORIGIN"/}"
if [ ! -f "$ROOT/$path" ]; then
  echo "FAIL: og:image points to $path but that file does not exist"
  status=1
fi

[ "$status" -eq 0 ] && echo "OK: all absolute URLs match $ORIGIN"
exit "$status"
