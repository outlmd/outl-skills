#!/usr/bin/env bash
# Checks the skills in this repository.
#
#   ./scripts/validate.sh                 structure, manifests, punctuation, examples, CLI snippets
#   OUTL_SRC=~/src/outl ./scripts/validate.sh   also parses every ```query fence with outl's runtime
#
# Needs: bash, jq, python3. The example and CLI checks need an `outl` binary on PATH (or OUTL_BIN).
# Everything runs in a temporary directory with its own HOME and OUTL_DEVICE_DIR, so it never
# touches your real workspace or ~/.config/outl.
set -uo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
fail=0
bad() { echo "FAIL: $*" >&2; fail=1; }
ok()  { echo "ok:   $*"; }

# 1. Skill structure
for dir in plugins/outl/skills/*/; do
  name="$(basename "$dir")"
  f="$dir/SKILL.md"
  [[ -f "$f" ]] || { bad "$name: no SKILL.md"; continue; }
  fm_name="$(sed -n '2,/^---$/p' "$f" | sed -nE 's/^name: *(.*)$/\1/p' | head -1)"
  desc="$(sed -n '2,/^---$/p' "$f" | sed -nE 's/^description: *(.*)$/\1/p' | head -1)"
  [[ "$fm_name" == "$name" ]] || bad "$name: frontmatter name is '$fm_name'"
  [[ -n "$desc" ]] || bad "$name: empty description"
  (( ${#desc} <= 1024 )) || bad "$name: description is ${#desc} characters, the limit is 1024"
  # every relative link to a references/ or scripts/ file must exist
  while read -r link; do
    [[ -e "$dir/$link" ]] || bad "$name: broken link $link"
  done < <(grep -oE '\]\((references|scripts)/[^)#]+' "$f" | sed -E 's/^\]\(//')
done
ok "skill frontmatter and links"

# 2. Manifests
versions="$(for m in plugins/outl/plugin.json plugins/outl/.claude-plugin/plugin.json plugins/outl/.cursor-plugin/plugin.json \
  plugins/outl/.antigravity-plugin/plugin.json plugins/outl/gemini-extension.json; do jq -r .version "$m" || bad "$m is not valid JSON"; done; \
  jq -r '.plugins[0].version' .claude-plugin/marketplace.json)"
[[ "$(echo "$versions" | sort -u | wc -l)" == 1 ]] || bad "manifest versions differ: $(echo $versions)"
for m in .agents/plugins/marketplace.json .cursor-plugin/marketplace.json; do jq -e . "$m" >/dev/null || bad "$m is not valid JSON"; done
ok "manifests agree on version $(echo "$versions" | head -1)"

# 3. Punctuation rule: no em dash, en dash or spaced double hyphen in anything we ship
if grep -rIn --exclude-dir=.git --exclude=validate.sh -e '—' -e '–' -e ' -- ' . | grep -v -e 'claude mcp add' -e 'grok mcp add'; then
  bad "found an em dash, en dash or ' -- ' (see above)"
else
  ok "no em dash, en dash or ' -- '"
fi

# 4. Examples and CLI snippets against a real outl
bin="${OUTL_BIN:-$(command -v outl || true)}"
if [[ -z "$bin" ]]; then
  echo "skip: no outl binary, example and CLI checks not run" >&2
else
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" OUTL_DEVICE_DIR="$tmp/device"
  mkdir -p "$HOME" "$OUTL_DEVICE_DIR"
  outl() { "$bin" "$@"; }

  # 4a. every example page ingests cleanly and comes back byte for byte identical
  outl init "$tmp/ex" >/dev/null || bad "outl init failed"
  python3 scripts/extract-examples.py plugins/outl/skills/outl-markdown/references/EXAMPLES.md "$tmp/ex" > "$tmp/examples.txt" || bad "no examples extracted"
  mkdir -p "$tmp/orig"; cp -R "$tmp/ex/pages" "$tmp/ex/journals" "$tmp/orig/"
  outl -w "$tmp/ex" serve --once >/dev/null 2>&1 || bad "serve --once failed"
  while read -r rel; do
    cmp -s "$tmp/orig/$rel" "$tmp/ex/$rel" || { bad "example $rel did not round-trip"; diff "$tmp/orig/$rel" "$tmp/ex/$rel" >&2; }
  done < "$tmp/examples.txt"
  warns="$(outl -w "$tmp/ex" doctor 2>&1 | grep -E '^(warn|error)' | grep -v 'no sidecar' || true)"
  [[ -z "$warns" ]] || bad "doctor warnings on the examples: $warns"
  ok "$(wc -l < "$tmp/examples.txt") example pages round-trip with no parser warnings"

  # 4b. CLI snippets used in the skills
  W="$tmp/cli"; outl init "$W" >/dev/null
  o() { outl -w "$W" "$@"; }
  o page create ideas --title "Ideas" >/dev/null || bad "page create"
  o block append-tree --page ideas --tree - >/dev/null <<'JSON' || bad "append-tree heredoc"
{"text": "Meeting 2026-11-25 #meeting",
 "children": [
   {"text": "Decisions", "children": [{"text": "keep the old queue until March"}]},
   {"text": "Actions", "children": [{"text": "TODO drop the old queue after March"}]}
 ]}
JSON
  o batch --json >"$tmp/batch.json" <<'JSON' || bad "batch heredoc"
{"ops": [
  {"op": "page_create", "args": {"slug": "more", "title": "More"}},
  {"op": "block_append_tree", "args": {"page": "more", "tree": {"text": "root", "children": [{"text": "child"}]}}},
  {"op": "page_prop_set", "args": {"page": "more", "key": "status", "value": "draft"}}
]}
JSON
  jq -e '.data.applied == 3 and (.data.failed_at == null)' "$tmp/batch.json" >/dev/null || bad "batch did not apply 3 ops"
  o daily append --text "TODO call the dentist #health" >/dev/null || bad "daily append"
  o daily range --from 2026-11-20 --to 2026-11-27 --json | jq -e '.ok' >/dev/null || bad "daily range"
  o search dentist --in blocks --limit 10 | grep -q dentist || bad "search"
  o page list --filter kind:page >/dev/null || bad "page list filter"
  o page render ideas | grep -q 'TODO drop the old queue' || bad "page render"
  o query --kind journal >/dev/null || bad "query --kind journal"
  o capture "ring the dentist" >/dev/null && o capture --list | grep -q dentist || bad "capture"
  o template list >/dev/null || bad "template list"
  o doctor >/dev/null 2>&1 || bad "doctor exited non-zero on a clean workspace"
  ok "CLI snippets run"

  # 4c. the idempotent writer
  S=plugins/outl/skills/outl-structured-notes/scripts/outl-append-once.py
  printf '{"text":"#meeting Sync | 15:00","children":[{"text":"Next","children":[{"text":"TODO [[@Jane Doe]] send it","props":{"due":"2026-12-01"}}]}]}' > "$tmp/note.json"
  first="$(python3 $S -w "$W" --date 2026-11-27 --marker source-msg=abc --tree "$tmp/note.json" --outl "$bin")" || bad "append-once first run"
  second="$(python3 $S -w "$W" --date 2026-11-27 --marker source-msg=abc --tree "$tmp/note.json" --outl "$bin")" || bad "append-once second run"
  [[ "$(echo "$first" | jq -r .status)" == created && "$(echo "$second" | jq -r .status)" == exists ]] || bad "append-once is not idempotent: $first / $second"
  [[ "$(o daily get 2026-11-27 | grep -c 'Sync | 15:00')" == 1 ]] || bad "append-once duplicated the block"
  ok "outl-append-once.py is idempotent"
fi

# 5. Query fences, with an outl checkout
if [[ -n "${OUTL_SRC:-}" ]]; then
  t="$OUTL_SRC/crates/outl-exec/tests/skill_query_fences.rs"
  cp scripts/query_fences_check.rs "$t"
  if (cd "$OUTL_SRC" && OUTL_SKILLS_DIR="$root" cargo test -p outl-exec --test skill_query_fences 2>&1 | tail -5); then ok "query fences (see cargo output above)"; else bad "query fence test failed"; fi
  rm -f "$t"
else
  echo "skip: OUTL_SRC not set, query fences not parsed" >&2
fi

exit $fail
