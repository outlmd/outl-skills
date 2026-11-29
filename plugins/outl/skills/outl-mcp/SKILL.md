---
name: outl-mcp
description: Use the outl MCP server tools (outl_daily_*, outl_page_*, outl_block_*, outl_search, outl_batch and friends) to read and write an outl workspace safely, including setup, tool naming, read-before-write, idempotent writes and error handling. Use when the agent has outl MCP tools available, when the user wants to wire outl into Claude, Cursor or another MCP host, or when a task needs structured edits to outl notes.
---

# outl MCP

`outl mcp serve` is a stdio MCP server inside the `outl` binary. It opens one workspace, speaks JSON-RPC over stdin and stdout, and writes through the same op log as every other client, so an agent's edit syncs to the user's other devices like a hand edit. Official docs: [MCP](https://outl.app/docs/mcp), [tool catalog](https://outl.app/docs/mcp-tools) and [recipes](https://outl.app/docs/mcp-recipes).

This skill lists the 48 `outl_*` tools that current `outlmd/outl` main and the commonly shipped builds both register. Some builds also add `outl_page_merge`. Call `tools/list` and treat that list as the authority.

## Set it up

Every host needs a command, its arguments and an **absolute** workspace path:

```text
command: outl
args:    ["--workspace", "/Users/you/notes", "mcp", "serve"]
```

Claude Code (note the required `--`):

```bash
claude mcp add outl --scope user -- outl --workspace /Users/you/notes mcp serve
claude mcp list
```

Claude Desktop and others take the same three values in an `mcpServers` block. GUI hosts do not read your shell profile, so use the absolute path from `which outl` as `command`. Always pass `--workspace`: leaving it out opens whatever workspace the user last used in any client.

Smoke test without a host:

```bash
printf '%s\n%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{}}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
  | outl --workspace ~/notes mcp serve
```

Two JSON lines come back, the second listing the tools. Logs go to stderr. If every tool replies `NO_WORKSPACE`, the path is not a workspace (it needs a `.outl/` folder) and the host config must be fixed. That is not recoverable from inside the conversation.

## Tool names

Hosts prefix tool names with the server name, so outl's `outl_daily_today` often appears as `mcp__outl__outl_daily_today`. A proxy that fans out to several servers adds its own prefix. Copy the exact name from the host's tool list. A wrong name in an allowlist means the tool is never allowed.

## Choose the tool

| Goal | Tools |
|---|---|
| Find | `outl_search` (blocks and pages, returns ids and `blk-` handles), `outl_query` (pages), `outl_tag_list`, `outl_tag_pages`, `outl_backlinks`, `outl_block_refs` |
| Read | `outl_page_get`, `outl_daily_today`, `outl_daily_get`, `outl_daily_range` (JSON with ids), `outl_page_render` (markdown without ids), `outl_block_get`, `outl_block_tree`, `outl_block_embed` |
| Capture | `outl_daily_append`, `outl_block_append`, `outl_block_append_tree`, `outl_asset_add` |
| Edit | `outl_block_update`, `outl_block_insert`, `outl_block_move`, `outl_block_toggle_todo`, `outl_page_update` |
| Properties | `outl_page_prop_*`, `outl_block_prop_*` (`get`, `list`, `set`, `delete`) |
| Build in one call | `outl_page_create` with `content`, `outl_block_append_tree`, `outl_batch` |
| Clean up | `outl_page_rename`, `outl_page_delete`, `outl_block_delete`, `outl_trash_list`, `outl_trash_restore` |
| Templates | `outl_template_list`, `outl_template_apply`, `outl_template_resolve`, `outl_template_run` |
| Publish | `outl_export_md`, `outl_export_json`, `outl_export_hugo` |
| Health | `outl_workspace_info`, `outl_workspace_doctor` (read only) |

Argument shapes and returns are in [TOOLS.md](references/TOOLS.md).

## Workflow: a safe structured write

1. **Read first.** Call `outl_search` for the topic and `outl_page_get` (or `outl_daily_get`) for the target. You need `outline` for block ids, because a rendered page has none.
2. **Check for the thing you are about to write.** If a block already carries your marker or the same text, update it. Do not add a second copy.
3. **Build the whole tree in one call.** Use `outl_block_append_tree` with `{ "text", "children": [{ "text", "children" }] }` or `outl_page_create` with `content`. `children` holds objects, not strings.
4. **Set properties with the property tools** after you have the ids from the reply. A child block whose text is `key:: value` is an ordinary block, not a property.
5. **Read back.** Call `outl_block_tree` with the id from the reply and compare nesting and text. The tree carries each **descendant's** properties but not the root block's own, so check the root's properties with `outl_block_prop_list`. Only then tell the user it worked.

The patterns behind these steps (markers, serialized writes, structure rules) are in the `outl-structured-notes` skill.

## Rules that prevent damage

- **Block ids come from `outline` fields**, never from rendered markdown and never from memory of an earlier turn. A guessed id gives `BLOCK_NOT_FOUND`. A reused id can hit a block that has since moved. Re-read before each block edit.
- **`outl_daily_today` and `outl_daily_get` create the journal** when the day has none. `outl_daily_range` never does and marks missing days `exists: false`. A new journal begins with one empty bullet, so appends land after it.
- **`outl_page_create` is idempotent on `slug` for the page, not for `content`.** On an existing page the forest is appended again. Do not retry a create blindly.
- **`outl_batch` can half-succeed.** It reports success at the protocol level even when `failed_at` is set. Check `applied`, `failed_at`, `failed_op` and `error`, and resend only the suffix. There is no rollback, and no `block_prop_*` or `trash_*` op inside a batch.
- **`confirm: true` is for the user's decision.** `outl_page_delete` and `outl_block_delete` refuse without it. Do not pass it on the first call. Deleting a block is a trash move you can undo with `outl_trash_restore`. `outl_page_rename` with `merge: true` has no dry run. Builds that also register `outl_page_merge` require `confirm: true` for that tool and have no dry run either.
- Three tools reach outside the workspace folder: `outl_asset_add` reads any path you can read, `outl_export_hugo` writes into any `out_dir`, and `outl_template_run` executes the code block of a callable template. Ask before using them.
- **`outl_block_update` replaces the whole text.** Keep a `TODO ` prefix if the block is a task. Use `outl_block_toggle_todo` to step through states.
- **`PAGE_MARKDOWN_AHEAD_OF_LOG` means stop.** The page's `.md` holds lines no op recorded. The error's `data` has `path`, `lines`, `sample` and `recovery_command`. Tell the user to run `outl reconcile --ahead-of-log` in a terminal inside the workspace. Do not retry.
- **Search reads the op log.** Text that sits only in a hand-edited file is not found until it is reconciled.
- **Peer edits show up on the next call**, not mid-call. If an edit is missing, ask again, and then check `outl peer status` with the user.

## One session at a time

Run exactly **one** MCP session against a workspace. A second standalone `outl mcp serve` (or a CLI write while another process holds the device's write actor) gets a throwaway actor and leaves an `ops-<ulid>.jsonl` and a lock file behind. If the machine runs `outl serve`, let it own the workspace: `outl mcp serve` then bridges to it and your host config does not change. If several scripts and agents share one device, put a lock around session open (for example `flock`) so they queue instead of racing.

A session opens the workspace once and then each call is cheap, so group your work into one session instead of opening a new one per note.

## What to allow without asking

| Allow without asking | Ask every time |
|---|---|
| every read, `outl_daily_append`, `outl_block_append*`, `outl_trash_restore` | `outl_page_delete`, `outl_block_delete`, `outl_page_rename`, `outl_asset_add`, `outl_export_hugo`, `outl_template_run` |

## Resources and prompts

Resources: `outl://workspace/info`, `outl://daily/today` (creates the journal on first read), `outl://page/{slug}` (clean markdown). Prompts: `outl-summarize-day` and `outl-blog-from-block`. The blog prompt is fixed to a pt-BR voice, so use plain messages and the tools for another voice.

## Reply shape

Success is content only: compact JSON in `content[0].text`, or raw markdown for `outl_page_render` and `outl_export_md`. An error sets `isError: true` and keeps `structuredContent: { ok: false, error: { code, message, data } }`, so read `error.data` instead of parsing prose. If a tool returns `INTERNAL`, run the same action in the CLI with `--json`: same code path, easier to read.
