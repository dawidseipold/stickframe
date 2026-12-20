#!/usr/bin/env bash
# Packs the plugin for installing in a game (#31): build/stickframe-<version>.zip with
# addons/stickframe/ exactly as committed (no local files, no tests, no dev project).
# Unzip it into the game's project folder and enable Stickframe in Project Settings > Plugins.
#   tools/package/make_addon.sh            # from HEAD
#   tools/package/make_addon.sh v0.2.0     # from a tag or commit
set -euo pipefail
cd "$(dirname "$0")/../.."
ref="${1:-HEAD}"
version="$(git show "$ref:addons/stickframe/plugin.cfg" | sed -n 's/^version="\(.*\)"/\1/p')"
mkdir -p build
out="build/stickframe-${version}.zip"
git archive --format=zip -o "$out" "$ref" addons/stickframe
echo "$out ($(git rev-parse --short "$ref"))"
