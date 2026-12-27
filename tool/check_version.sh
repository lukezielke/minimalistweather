#!/usr/bin/env bash
# Checks that a tag such as v1.2.0 matches the version in pubspec.yaml, 1.2.0+10200.
set -euo pipefail

tag=${1:?Usage: tool/check_version.sh v1.2.0}
if [[ ! $tag =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]?)\.(0|[1-9][0-9]?)$ ]]; then
  echo "The tag $tag is not a version such as v1.2.0." >&2
  exit 1
fi

# Android only installs an update if this number is higher than before.
build=$((BASH_REMATCH[1] * 10000 + BASH_REMATCH[2] * 100 + BASH_REMATCH[3]))
expected="${tag#v}+$build"
actual=$(sed -n 's/^version: *\([^ ]*\).*/\1/p' "$(dirname "$0")/../pubspec.yaml")
if [[ $actual != "$expected" ]]; then
  echo "pubspec.yaml has version $actual, but $tag needs $expected." >&2
  exit 1
fi
echo "Version $actual"
