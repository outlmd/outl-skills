---
name: outl-cli
description: Drive an outl workspace from the terminal with the outl CLI to read, search, capture, create pages, edit blocks, set properties and export, using the JSON envelope and safe write habits. Use when the user asks to search or edit their outl notes from the command line, script outl, or mentions outl page, outl block, outl daily, outl search, outl capture or outl --json.
---

# outl CLI

The `outl` binary does everything a workspace needs from outside the app: scripts, cron, CI, editor hooks and agents. The MCP server is a subcommand of the same binary and calls the same handlers, so anything you learn here carries over to the `outl-mcp` skill.

## Before using the CLI

1. Run `outl --version`. If the command is missing, tell the user to install it (see https://outl.app/docs/getting-started) instead of guessing a package name.
2. **Always pass `-w <DIR>`** (or `--workspace`). Without it the CLI uses the first match of: a path after the subcommand, the global flag, the `last` workspace the desktop app wrote to `~/.config/outl/config.toml`, then the current directory. After the user has opened a workspace in the app, `cd ~/other && outl page list` reads the app's workspace, not `~/other`.
3. Confirm the target once with `outl -w <DIR> workspace info`. Its first line is the resolved root.
4. Use `--json` when you will parse the output. Success is `{"ok":true,"data":...,"error":null}`. Failure is `{"ok":false,"data":null,"error":{"code","message"}}` with a stable `code`.

Exit codes: `0` success, `1` user error (bad input, not found, conflict), `2` internal error or a command line the parser rejected, `3` nothing was done and that is not a failure (`outl sync` with no peers, for example).

## Identifiers

| Thing | Form | Used by |
|---|---|---|
| Page | the **slug** (file name under `pages/`), not the title | every `page` command, `--page` |
| Block | 26 character id such as `01M897WPZV1ZMEX2C9XXRC6H60` | `block get`, `update`, `move`, `delete`, `tree`, `prop` |
| Block handle | `blk-evy6my` from `((blk-evy6my))` | only `backlinks embed` accepts it |

`outl search`, `block tree` and `trash list` print ids you can copy. A handle passed to a block command fails with `INVALID_BLOCK_ID`. Ids from a long-ago session can be stale: re-read the page before editing a block.

`outl page create "My New Page"` uses that text **literally** as the slug (`pages/My New Page.md`). Pass `--slugify` when you start from a human name, or build the slug yourself in kebab-case.

## Common commands

```bash
outl -w ~/notes daily today                         # today's journal (creates it if missing)
outl -w ~/notes daily append --text "TODO call the dentist #health"
outl -w ~/notes daily get 2026-11-27                # ISO, yesterday, tomorrow, "April 22nd, 2026"
outl -w ~/notes daily range --from 2026-11-20 --to 2026-11-27 --json
outl -w ~/notes search "dentist" --in blocks --limit 10
outl -w ~/notes page list --filter kind:page
outl -w ~/notes page get ideas --json               # outline with block ids
outl -w ~/notes page render ideas                   # the .md exactly as it sits on disk
outl -w ~/notes page create ideas --title "Ideas"
outl -w ~/notes block append --page ideas --text "TODO ship the docs #docs"
outl -w ~/notes block append-tree --page ideas --tree - < tree.json
outl -w ~/notes block update <id> --text "TODO ship the docs, again"
outl -w ~/notes block move <id> --parent <parent-id>
outl -w ~/notes block toggle-todo <id>
outl -w ~/notes block prop set <id> due=2026-11-27
outl -w ~/notes page prop set jane-doe type=person
outl -w ~/notes backlinks page project-x
outl -w ~/notes tag list
outl -w ~/notes export md ideas
```

Details of every command group are in [COMMANDS.md](references/COMMANDS.md).

## Safe write habits

1. **Read before you write.** `page get --json` gives the tree and ids. Do not reuse ids from earlier in a long conversation without re-reading.
2. **Prefer one composite write.** `block append-tree` (a root block plus nested children) and `page create --content` build a whole outline in one op-log session. Chained `block append` calls are slower and can leave a half-written page.

   ```bash
   outl -w ~/notes block append-tree --page ideas --tree - <<'JSON'
   {"text": "Meeting 2026-11-25 #meeting",
    "children": [
      {"text": "Decisions", "children": [{"text": "keep the old queue until March"}]},
      {"text": "Actions", "children": [{"text": "TODO drop the old queue after March"}]}
    ]}
   JSON
   ```

   `children` holds objects, not strings. The reply mirrors your tree with an `id` on every node.
3. **`page create` on an existing slug is not a no-op for content.** The page is reused and `--content` is appended again. Check `page list` or `page get` first.
4. **Properties are set with `prop set`, not by writing `key:: value` as a child block.** A child block whose text is `due:: 2026-12-01` stays an ordinary child block. Create the block, then `outl block prop set <id> due=2026-12-01`. A value cannot contain a newline. A blank value removes the key.
5. **`block update` replaces the whole text.** Keep the `TODO ` prefix if the block is a task.
6. **Destructive commands ask for `--confirm`.** `block delete`, `page delete` and `page merge` refuse without it (`CONFIRM_REQUIRED`). Delete moves to the trash, and `outl trash list` plus `outl trash restore <id>` undo a block delete. Page merge and `page rename --merge` have no dry run: ask the user first.
7. **`--confirm` is a decision for the user.** Do not add it yourself on the first try.
8. **Stop on `PAGE_MARKDOWN_AHEAD_OF_LOG`.** The page's `.md` holds lines no op recorded (usually a hand edit). Tell the user to run `outl reconcile --ahead-of-log` inside the workspace. Do not retry the write.
9. **Verify after writing.** Run `outl page render <slug>` or `outl block tree <id> --json` and compare nesting and text with what you intended. `block tree` shows the properties of descendants but not of the root block itself: check those with `outl block prop list <id>`.

## One writer per device

`outl daily append`, `block append` and the other writes open the workspace for a moment. If a desktop or TUI client is already running on the same device and holds the device's write actor, a second process gets a throwaway actor and leaves a fresh `ops-<ulid>.jsonl` behind for every call. It is harmless but untidy, and it adds sync noise.

- For many writes, use one session: `outl batch`, `block append-tree`, or the MCP server.
- On a machine with `outl serve` running, let it own the workspace. `outl mcp serve` then bridges to it.
- To drop a quick line without booting the workspace, use `outl capture "text"`. It writes one small file that the app turns into a block the next time it opens. It is not synced until then.
- Short-lived CLI writes exit before they can sync. If a script must flush to peers, finish with `outl sync` (exit `3` means another process on this device will do it).

## Batch

```bash
outl -w ~/notes batch --json <<'JSON'
{"ops": [
  {"op": "page_create", "args": {"slug": "ideas", "title": "Ideas"}},
  {"op": "block_append_tree", "args": {"page": "ideas", "tree": {"text": "root", "children": [{"text": "child"}]}}},
  {"op": "page_prop_set", "args": {"page": "ideas", "key": "status", "value": "draft"}}
]}
JSON
```

A batch stops at the first error and does **not** roll back. Always read `failed_at`, `failed_op` and `error` in the reply. The CLI exits `1` in that case. Resend only the suffix that never ran. Ops cannot reference the output of earlier ops in the same request.

## Error codes worth recognising

`PAGE_NOT_FOUND` (a title is not a slug), `BLOCK_NOT_FOUND` / `INVALID_BLOCK_ID` (re-read for ids), `CONFIRM_REQUIRED`, `INVALID_ARG`, `SLUG_CONFLICT` (rename onto an existing page), `CYCLE_REJECTED`, `NO_WORKSPACE` (fix `-w`), `PAGE_MARKDOWN_AHEAD_OF_LOG`. The full table is in [COMMANDS.md](references/COMMANDS.md).

## What stays with a person

Do not run `outl peer ...`, `outl plugin install`, `outl telemetry`, `outl import` or `outl doctor --repair` without the user asking for it by name. They change what the device trusts, sends or rewrites. See `outl-workspace-health` and `outl-import`.
