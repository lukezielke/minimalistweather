#!/usr/bin/env bash
# Checks that an APK is signed with the release key, not with a debug key.
set -euo pipefail

apk=${1:?Usage: tool/check_signature.sh app.apk}
expected=cf34df73783c6ab6dc05d22deaaea137bfa25dcb2bc7f0e9548d8af5b4b541b7

sdk=${ANDROID_HOME:-$HOME/Android/Sdk}
apksigner=$(printf '%s\n' "$sdk"/build-tools/*/apksigner | sort -V | tail -1)
certificates=$("$apksigner" verify --print-certs "$apk")
actual=$(sed -n 's/.*certificate SHA-256 digest: //p' <<< "$certificates" | sort -u)
if [[ $actual != "$expected" ]]; then
  echo "$apk is not signed with the release key, but with ${actual:-no known key}." >&2
  exit 1
fi
echo "Signed with the release key"
