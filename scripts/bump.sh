#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

usage() {
  echo "Usage: $0 [plugin] <major|minor|patch|x.y.z>   (plugin: outl or outl-memory, default outl)" >&2
  exit 1
}

case $# in
  1) plugin="outl"; level="$1" ;;
  2) plugin="$1"; level="$2" ;;
  *) usage ;;
esac

[[ -d "plugins/$plugin" ]] || usage

files=()
for f in plugin.json .claude-plugin/plugin.json .cursor-plugin/plugin.json .codex-plugin/plugin.json \
  .antigravity-plugin/plugin.json gemini-extension.json; do
  [[ -f "plugins/$plugin/$f" ]] && files+=("plugins/$plugin/$f")
done
[[ ${#files[@]} -gt 0 ]] || usage

current_version="$(sed -nE 's/^[[:space:]]*"version": "([0-9]+\.[0-9]+\.[0-9]+)".*/\1/p' "${files[0]}" | head -n 1)"
IFS=. read -r major minor patch <<< "$current_version"

case "$level" in
  major) new_version="$((major + 1)).0.0" ;;
  minor) new_version="$major.$((minor + 1)).0" ;;
  patch) new_version="$major.$minor.$((patch + 1))" ;;
  *)
    if [[ "$level" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      new_version="$level"
    else
      usage
    fi
    ;;
esac

for file in "${files[@]}"; do
  perl -0pi -e "s/\"version\": \"[0-9]+\\.[0-9]+\\.[0-9]+\"/\"version\": \"$new_version\"/" "$file"
done

# The marketplace lists every plugin, so set the version of this plugin's entry only.
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
jq --arg n "$plugin" --arg v "$new_version" '(.plugins[] | select(.name == $n) | .version) = $v' .claude-plugin/marketplace.json > "$tmp"
cat "$tmp" > .claude-plugin/marketplace.json

echo "Updated $plugin version: $current_version -> $new_version"
