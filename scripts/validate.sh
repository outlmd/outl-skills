#!/usr/bin/env bash
# Checks the skills in this repository.
#
#   ./scripts/validate.sh                 structure, manifests, punctuation, examples, CLI snippets
#   OUTL_SRC=~/src/outl ./scripts/validate.sh   also parses every ```query fence with outl's runtime
#
# Needs: bash, jq, python3, zip and unzip (shellcheck is used when present). The example, CLI and memory-hook checks
# against a real server need an `outl` binary on PATH (or OUTL_BIN).
# Everything runs in a temporary directory with its own HOME and OUTL_DEVICE_DIR, so it never
# touches your real workspace or ~/.config/outl.
set -uo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
fail=0
bad() { echo "FAIL: $*" >&2; fail=1; }
ok()  { echo "ok:   $*"; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

# 1. Skill structure
for dir in plugins/*/skills/*/; do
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

# 2. Manifests: every plugin has one version across its manifests and its marketplace entry
for pdir in plugins/*/; do
  p="$(basename "$pdir")"
  list=(plugin.json .claude-plugin/plugin.json .cursor-plugin/plugin.json)
  [[ "$p" == outl ]] && list+=(.antigravity-plugin/plugin.json gemini-extension.json)
  versions="$(for m in "${list[@]}"; do jq -r .version "$pdir$m" || bad "$pdir$m is not valid JSON"; done; \
    jq -r --arg n "$p" '.plugins[] | select(.name == $n) | .version' .claude-plugin/marketplace.json)"
  (( $(echo "$versions" | sort -u | wc -l) == 1 )) || bad "$p: manifest versions differ: $(echo $versions)"
  for m in .claude-plugin/marketplace.json .cursor-plugin/marketplace.json; do
    jq -e --arg n "$p" '.plugins[] | select(.name == $n and .source == "./plugins/" + $n)' "$m" >/dev/null || bad "$p is not listed in $m"
  done
  jq -e --arg n "$p" '.plugins[] | select(.name == $n and .source.path == "./plugins/" + $n)' .agents/plugins/marketplace.json >/dev/null \
    || bad "$p is not listed in .agents/plugins/marketplace.json"
  ok "$p: manifests and marketplaces agree on version $(echo "$versions" | head -1)"
done
for m in .agents/plugins/marketplace.json .cursor-plugin/marketplace.json; do jq -e . "$m" >/dev/null || bad "$m is not valid JSON"; done

# 2b. outl-memory: config files, paths, shell and python syntax
M=plugins/outl-memory
for f in claude-mcp.json cursor-mcp.json mcp.json hooks/hooks.json hooks/cursor-hooks.json; do jq -e . "$M/$f" >/dev/null || bad "$M/$f is not valid JSON"; done
jq -e '.version == 1 and (.hooks | has("sessionStart", "preCompact", "stop"))' "$M/hooks/cursor-hooks.json" >/dev/null \
  || bad "$M/hooks/cursor-hooks.json needs version 1 and sessionStart, preCompact, stop"
jq -e '.hooks | has("SessionStart", "PreCompact", "Stop")' "$M/hooks/hooks.json" >/dev/null \
  || bad "$M/hooks/hooks.json needs SessionStart, PreCompact, Stop"
# every path a config points at must exist, and scripts must be executable
refs="$(grep -ohE '_PLUGIN_ROOT\}"?/[A-Za-z0-9_./-]+' "$M/claude-mcp.json" "$M/cursor-mcp.json" "$M/hooks/hooks.json" "$M/hooks/cursor-hooks.json" | sed -E 's/^[^/]*\///')"
for r in $refs; do [[ -x "$M/$r" ]] || bad "$M: $r is missing or not executable"; done
jq -e '.mcpServers.outl.command == "./scripts/outl-memory-mcp"' "$M/mcp.json" >/dev/null || bad "$M/mcp.json must launch ./scripts/outl-memory-mcp"
[[ ! -e "$M/.mcp.json" ]] || bad "$M/.mcp.json would be read by Codex and Claude Code with the wrong root variable"
r="$(jq -r '.mcpServers // empty' "$M/.claude-plugin/plugin.json")"
[[ -n "$r" && -e "$M/$r" ]] || bad "$M/.claude-plugin/plugin.json: mcpServers points at missing '$r'"
for key in skills rules mcpServers hooks; do
  r="$(jq -r --arg k "$key" '.[$k] // empty | strings' "$M/.cursor-plugin/plugin.json")"
  [[ -z "$r" || -e "$M/$r" ]] || bad "$M/.cursor-plugin/plugin.json: $key points at missing $r"
done
for r in $(jq -r '.logo // empty' "$M/.cursor-plugin/plugin.json") $(jq -r '.icon // empty' "$M/.claude-plugin/plugin.json"); do
  [[ -e "$M/$r" ]] || bad "$M: missing $r"
done
grep -q '^alwaysApply: true$' "$M/rules/outl-memory.mdc" || bad "$M/rules/outl-memory.mdc needs alwaysApply: true"
# SC2088 is off: the wrappers' case patterns match a literal "~/" on purpose, to expand it themselves.
for f in "$M"/scripts/*; do
  if head -1 "$f" | grep -q python; then
    python3 -I -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$f" || bad "$f does not parse"
  else
    sh -n "$f" || bad "$f fails sh -n"
    command -v shellcheck >/dev/null && { shellcheck -s sh -e SC2088 "$f" || bad "$f fails shellcheck"; }
  fi
done
ok "outl-memory: configs, paths, scripts"

# 2c. outl-memory hooks fail open and the MCP wrapper keeps stdout clean, with no outl installed
for host in cursor claude; do
  out="$(printf '{"workspace_roots":["/tmp"],"cwd":"/tmp"}' | OUTL_BIN=/nonexistent "$M/scripts/session-start" "$host")"; rc=$?
  [[ $rc == 0 && "$out" == "{}" ]] || bad "session-start $host without outl: rc=$rc out=$out"
done
out="$(OUTL_BIN=/nonexistent "$M/scripts/outl-memory-mcp" </dev/null 2>"$tmp/mcp.err")"; rc=$?
[[ $rc != 0 && -z "$out" && -s "$tmp/mcp.err" ]] || bad "outl-memory-mcp without outl: rc=$rc stdout=$out"
jq -e '.user_message | length > 0' <("$M/scripts/pre-compact" cursor) >/dev/null || bad "pre-compact cursor output"
[[ -n "$("$M/scripts/pre-compact" claude)" ]] || bad "pre-compact claude output"
[[ "$(printf '{"loop_count":0}' | "$M/scripts/stop" cursor)" == "{}" ]] || bad "stop must be off by default"
on() { printf '%s' "$2" | OUTL_MEMORY_SAVE_REMINDER=1 "$M/scripts/stop" "$1"; }
on cursor '{"loop_count":0}' | jq -e '.followup_message | length > 0' >/dev/null || bad "stop cursor loop 0 should remind"
[[ "$(on cursor '{"loop_count":1}')" == "{}" ]] || bad "stop cursor loop 1 must stay quiet"
on claude '{"stop_hook_active":false}' | jq -e '.decision == "block"' >/dev/null || bad "stop claude should remind"
[[ "$(on claude '{"stop_hook_active":true}')" == "{}" ]] || bad "stop claude with stop_hook_active must stay quiet"
ok "outl-memory: hooks fail open, wrapper exits non-zero without outl"

# 2d. outl for the OpenAI plugin directory: listing limits, MCP config, and the ZIP layout
P=plugins/outl
I="$P/plugin.json"
ui='.extensions["com.openai"].interface'
need() { jq -e "$1" "$I" >/dev/null || bad "$I: $2"; }
need '.extensions["com.openai"].requires_local_executor == true' "requires_local_executor must be true"
need "$ui.displayName | type == \"string\" and length > 0 and length <= 30" "displayName must be 1 to 30 characters"
need "$ui.shortDescription | type == \"string\" and length > 0 and length <= 30" "shortDescription must be 1 to 30 characters"
need "$ui.longDescription | type == \"string\" and length > 0 and length <= 4000" "longDescription must be 1 to 4000 characters"
need "$ui.capabilities | type == \"array\" and length <= 20 and all(type == \"string\" and length > 0 and length <= 120)" "capabilities must be an array of at most 20 short strings"
need "$ui.defaultPrompt | type == \"array\" and length <= 3 and all(type == \"string\" and length > 0 and length <= 128) and (unique | length) == length" "defaultPrompt must be at most 3 unique prompts of 1 to 128 characters"
for k in logo composerIcon logoDark composerIconDark; do
  r="$(jq -r --arg k "$k" "${ui}[\$k] // empty" "$I")"
  [[ -z "$r" && ( $k == logoDark || $k == composerIconDark ) ]] && continue
  [[ "$r" == ./* ]] || bad "$I: $k must be a path starting with ./, got '$r'"
  [[ -f "$P/$r" ]] || bad "$I: $k points at missing $r"
done
for k in websiteURL supportURL privacyPolicyURL termsOfServiceURL; do
  r="$(jq -r --arg k "$k" "${ui}[\$k] // empty" "$I")"
  if [[ -z "$r" ]]; then echo "todo: $I has no $k, the directory submission asks for it" >&2; continue; fi
  [[ "$r" == https://* ]] || bad "$I: $k must be an https URL, got '$r'"
done
jq -e '[.. | objects | keys[]] | any(. == "hooks" or . == "apps") | not' "$I" >/dev/null || bad "$I declares hooks or apps, which the OpenAI directory rejects"
jq -e '.mcpServers | length == 1' "$P/mcp.json" >/dev/null || bad "$P/mcp.json must declare exactly one MCP server"
jq -e '.mcpServers.outl | .type == "stdio" and .command == "./scripts/outl-mcp"' "$P/mcp.json" >/dev/null \
  || bad "$P/mcp.json: the outl server must be stdio and launch ./scripts/outl-mcp (clients do not expand \${PLUGIN_ROOT} in command)"
[[ -x "$P/scripts/outl-mcp" ]] || bad "$P/scripts/outl-mcp is missing or not executable"
[[ ! -e "$P/.mcp.json" ]] || bad "$P/.mcp.json would be read by Codex and Claude Code with the wrong root variable"
# Cursor and Grok Build read a root mcp.json unless the manifest names another file, and they do not expand ${PLUGIN_ROOT}.
r="$(jq -r '.mcpServers // empty' "$P/.cursor-plugin/plugin.json")"
[[ "$r" == ./cursor-mcp.json ]] || bad "$P/.cursor-plugin/plugin.json must set mcpServers to ./cursor-mcp.json, or Cursor loads mcp.json"
jq -e '.mcpServers.outl.command == "${CURSOR_PLUGIN_ROOT}/scripts/outl-mcp"' "$P/cursor-mcp.json" >/dev/null || bad "$P/cursor-mcp.json must launch \${CURSOR_PLUGIN_ROOT}/scripts/outl-mcp"
for r in $(jq -r '.logo // empty' "$P/.cursor-plugin/plugin.json" "$P/.antigravity-plugin/plugin.json") $(jq -r '.icon // empty' "$P/.claude-plugin/plugin.json"); do
  [[ -f "$P/${r#./}" ]] || bad "$P: a manifest points at missing $r"
done
sh -n "$P/scripts/outl-mcp" || bad "$P/scripts/outl-mcp fails sh -n"
command -v shellcheck >/dev/null && { shellcheck -s sh -e SC2088 "$P/scripts/outl-mcp" || bad "$P/scripts/outl-mcp fails shellcheck"; }
out="$(OUTL_BIN=/nonexistent "$P/scripts/outl-mcp" </dev/null 2>"$tmp/outl-mcp.err")"; rc=$?
[[ $rc != 0 && -z "$out" && -s "$tmp/outl-mcp.err" ]] || bad "outl-mcp without outl: rc=$rc stdout=$out"

# smoke test: build the ZIP and check what the portal will see at its root
zipf="$tmp/openai/outl-openai.zip"
if ./scripts/package-openai.sh "$zipf" >/dev/null; then
  entries="$(unzip -Z1 "$zipf")" listing="$(unzip -l "$zipf")"
  grep -qE ' plugin\.json$' <<<"$listing" || bad "ZIP: no plugin.json at the root"
  grep -qE ' mcp\.json$' <<<"$listing" || bad "ZIP: no mcp.json at the root"
  for f in scripts/outl-mcp LICENSE README.md; do grep -qxF "$f" <<<"$entries" || bad "ZIP: missing $f"; done
  grep -qE '^skills/[^/]+/SKILL\.md$' <<<"$entries" || bad "ZIP: no skills/*/SKILL.md"
  stray="$(grep -vE '^(plugin\.json|mcp\.json|LICENSE|README\.md|scripts/|skills/|assets/)' <<<"$entries")"
  [[ -z "$stray" ]] || bad "ZIP: unexpected entries at the root: $(tr '\n' ' ' <<<"$stray")"
  other="$(grep -E '(^|/)\.|(^|/)gemini-extension\.json$|(^|/)hooks/|\.app\.json$|(^|/)cursor-mcp\.json$' <<<"$entries")"
  [[ -z "$other" ]] || bad "ZIP: hidden files, hooks, apps or another agent's manifest: $(tr '\n' ' ' <<<"$other")"
  [[ "$(unzip -Z "$zipf" scripts/outl-mcp)" == -rwx* ]] || bad "ZIP: scripts/outl-mcp lost its execute bit"
  mkdir -p "$tmp/openai/x" && unzip -q "$zipf" -d "$tmp/openai/x"
  for k in logo composerIcon; do
    r="$(jq -r "$ui.$k" "$tmp/openai/x/plugin.json")"
    [[ -f "$tmp/openai/x/$r" ]] || bad "ZIP: $k $r is not in the archive"
  done
  [[ -x "$tmp/openai/x/scripts/outl-mcp" ]] || bad "ZIP: scripts/outl-mcp is not executable once unpacked"
  ok "outl: OpenAI listing limits, one stdio MCP server, ZIP root has plugin.json and mcp.json and nothing else's"
else
  bad "scripts/package-openai.sh failed"
fi

# 3. Punctuation rule: no em dash, en dash or spaced double hyphen in anything we ship
if grep -rIn --exclude-dir=.git --exclude=validate.sh -e '—' -e '–' -e ' -- ' . | grep -v -e 'claude mcp add' -e 'grok mcp add' -e 'codex mcp add'; then
  bad "found an em dash, en dash or ' -- ' (see above)"
else
  ok "no em dash, en dash or ' -- '"
fi

# 4. Examples and CLI snippets against a real outl
bin="${OUTL_BIN:-$(command -v outl || true)}"
if [[ -z "$bin" ]] || ! command -v "$bin" >/dev/null 2>&1; then
  echo "skip: no usable outl binary, example and CLI checks not run" >&2
else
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

  # 4d. outl-memory against a real outl: hook output and MCP wrapper
  mem="$tmp/mem"; proj="$tmp/my-proj"; outl init "$mem" >/dev/null || bad "outl init for memory"
  git init -q "$proj"
  m() { outl -w "$mem" "$@"; }
  m page create agent-memory-global --title "agent-memory/global" >/dev/null || bad "memory: page create global"
  m page create agent-memory-my-proj --title "agent-memory/my-proj" >/dev/null || bad "memory: page create project"
  add() {
    m block append-tree --page "$1" --tree - --json <<<"{\"text\": \"$2\"}" | jq -r '.data.tree.id'
  }
  add agent-memory-global '#memory #memory/preference Answer in short sentences [[2026-12-17]]' >/dev/null
  old="$(add agent-memory-my-proj '#memory #memory/decision Use squash merges [[2026-12-17]]')"
  add agent-memory-my-proj '#memory #memory/decision Use rebase merges [[2026-12-18]]' >/dev/null
  m block prop set "$old" memory-status=superseded --json >/dev/null || bad "memory: prop set superseded"
  for host in cursor claude; do
    if [[ $host == cursor ]]; then in="{\"workspace_roots\":[\"$proj\"]}"; else in="{\"cwd\":\"$proj\"}"; fi
    out="$(printf '%s' "$in" | OUTL_BIN="$bin" "$M/scripts/session-start" "$host" "$mem")"
    echo "$out" | jq -e . >/dev/null || bad "session-start $host is not JSON: $out"
    case "$out" in *"rebase merges"*"short sentences"* | *"short sentences"*"rebase merges"*) ;; *) bad "session-start $host misses live memories: $out" ;; esac
    case "$out" in *"squash merges"*) bad "session-start $host shows the superseded memory" ;; esac
  done
  out="$(printf '{"cwd":"%s"}' "$tmp" | OUTL_BIN="$bin" "$M/scripts/session-start" claude "$tmp/no-such-workspace")"
  [[ "$out" == "{}" ]] || bad "session-start with a bad workspace should print {}: $out"
  req='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{}}}'
  req2='{"jsonrpc":"2.0","id":2,"method":"tools/list"}'
  n="$(printf '%s\n%s\n' "$req" "$req2" | OUTL_BIN="$bin" OUTL_MEMORY_WORKSPACE="$mem" "$M/scripts/outl-memory-mcp" 2>/dev/null | jq -s '[.[] | select(.id == 2)][0].result.tools | length')"
  [[ "${n:-0}" -ge 48 ]] || bad "outl-memory-mcp tools/list returned ${n:-0} tools, expected 48 or more"
  ok "outl-memory: hook output skips superseded memories, MCP wrapper lists $n tools"

  # 4e. the outl plugin's MCP wrapper opens OUTL_WORKSPACE and serves the tools
  n="$(printf '%s\n%s\n' "$req" "$req2" | OUTL_BIN="$bin" OUTL_WORKSPACE="$W" plugins/outl/scripts/outl-mcp 2>/dev/null | jq -s '[.[] | select(.id == 2)][0].result.tools | length')"
  [[ "${n:-0}" -ge 48 ]] || bad "outl-mcp tools/list returned ${n:-0} tools, expected 48 or more"
  ok "outl: MCP wrapper lists $n tools"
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
