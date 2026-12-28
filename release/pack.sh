#!/bin/sh
# Packs dist/nearby-secrets-v<version>.zip and dist/SHA256SUMS.txt.
# Uses `zip`, or the tar.exe that comes with Windows.
set -e
here=$(cd "$(dirname "$0")/.." && { pwd -W 2>/dev/null || pwd; })
ver=$(sed -n 's/^local VERSION = "\([^"]*\)".*/\1/p' "$here/scripts/nearby_secrets.luau")
[ -n "$ver" ] || { echo "no VERSION in nearby_secrets.luau" >&2; exit 1; }
name="nearby-secrets-v$ver.zip"
stage="$here/dist/pkg"
rm -f "$here/dist/$name"
[ -f "$here/dist/nearby-secrets.asi" ] || { echo "run build.sh first" >&2; exit 1; }
rm -rf "$stage"
mkdir -p "$stage/scripts/lib/nearby_secrets" "$stage/plugins"
cp "$here/dist/nearby-secrets.asi" "$stage/plugins/"
cp "$here/scripts/nearby_secrets.luau" "$stage/scripts/"
cp "$here"/scripts/lib/nearby_secrets/* "$stage/scripts/lib/nearby_secrets/"
cp "$here/release/INSTALL.txt" "$stage/"
cp "$here/LICENSE" "$stage/LICENSE.txt"
cp "$here/CREDITS.md" "$stage/CREDITS.txt"
cp "$here/licenses/Roboto-LICENSE.txt" "$stage/"
if command -v zip >/dev/null 2>&1; then
  (cd "$stage" && zip -q -r "../$name" scripts plugins INSTALL.txt LICENSE.txt CREDITS.txt Roboto-LICENSE.txt)
elif [ -x /c/Windows/System32/tar.exe ]; then
  (cd "$stage" && /c/Windows/System32/tar.exe -a -c -f "../$name" scripts plugins INSTALL.txt LICENSE.txt CREDITS.txt Roboto-LICENSE.txt)
else
  echo "needs zip, or tar.exe of Windows" >&2; exit 1
fi
cd "$here/dist"
sha256sum "$name" > SHA256SUMS.txt
cat SHA256SUMS.txt
