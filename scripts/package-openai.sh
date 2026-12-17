#!/usr/bin/env bash
# Builds the ZIP for the OpenAI plugin directory: the plugin root at the root of the archive,
# with only the Agent Plugins manifest, the MCP config and what they point at.
set -euo pipefail

cd "$(dirname "$0")/.."

plugin="plugins/outl"
version="$(jq -er .version "$plugin/plugin.json")"
out="${1:-dist/outl-openai-$version.zip}"
case "$out" in /*) ;; *) out="$PWD/$out" ;; esac

stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT

cp "$plugin/plugin.json" "$plugin/mcp.json" "$plugin/LICENSE" "$plugin/README.md" "$stage/"
mkdir "$stage/scripts"
cp "$plugin/scripts/outl-mcp" "$stage/scripts/outl-mcp"
chmod 755 "$stage/scripts/outl-mcp"
# The portal rejects symlinks, so copy real files.
cp -RL "$plugin/skills" "$plugin/assets" "$stage/"

# Other hosts' manifests never get here, but skills/ and assets/ are copied whole:
# drop hidden files, hooks and app configs, which the portal rejects.
find "$stage" -mindepth 1 \( -name '.*' -o -name hooks -o -name '*.app.json' \) -prune -exec rm -rf {} +

mkdir -p "$(dirname "$out")"
rm -f "$out"
(cd "$stage" && zip -qrX "$out" plugin.json mcp.json LICENSE README.md scripts skills assets)

echo "Wrote $out"
