# Command reference

Run `outl <command> --help` for the exact usage of your installed version. Full docs: https://outl.app/docs/cli, plus the [quickstart](https://outl.app/docs/cli-quickstart), [recipes](https://outl.app/docs/cli-recipes) and [troubleshooting](https://outl.app/docs/cli-troubleshooting).

## Page

| Command | Notes |
|---|---|
| `page get <slug> [--json]` | meta plus outline with block ids |
| `page create <slug> --title=... [--icon=...] [--content=<JSON\|->] [--slugify]` | `content` is a forest of `{text, children}`. Appends on an existing slug |
| `page update <slug> [--title=...] [--icon=...]` | blank title is `INVALID_ARG` |
| `page rename <old> <new> [--merge]` | rewrites `[[old]]`, `[[@old]]` and `#old` in every block, reports `rewritten_refs` |
| `page merge <source> <target> --confirm` | moves blocks, keeps names as aliases, trashes the source. No dry run |
| `page delete <slug> --confirm` | moves the root to the trash |
| `page list [--filter=tag:foo\|kind:journal\|kind:page]` | prints slug and title |
| `page render <slug>` | clean `.md` projection |
| `page history <slug> [--limit=N]` | what changed and when |
| `page prop set\|get\|list\|delete` | page properties, `key=value` |

## Block

| Command | Notes |
|---|---|
| `block get <id>` | text, parent, `todo`, child count |
| `block append --page=<slug> --text=... [--parent=<id>]` | page or parent, never both |
| `block append-tree --page=<slug> --tree=<JSON\|->` | root plus nested children in one session |
| `block insert --after=<id> --text=...` | sibling right after |
| `block update <id> --text=...` | replaces the whole text |
| `block move <id> [--parent=<id>] [--after=<id>]` | `CYCLE_REJECTED` if it would nest under itself |
| `block delete <id> --confirm` | to the trash |
| `block toggle-todo <id>` | one step of none, TODO, DOING, DONE, none |
| `block tree <id>` | block plus descendants |
| `block history <id>` | edits and moves |
| `block prop set\|get\|list\|delete` | block properties, alphabetical on write |

Multi-line `--text` is stored as one block with continuation lines. Lines in it that look like structure are escaped with a backslash on disk. Prefer sibling blocks.

## Daily

`daily today`, `daily get <date>`, `daily append --text=... [--date=...]`, `daily range --from=... --to=...`. `today` and `get` create the day's journal when it is missing. `range` never does and marks missing days `exists: false`. A new journal starts with one empty bullet, so an append lands after it.

## Capture

`outl capture <text>` (or `-` for stdin), `outl capture --list`. Writes to `<workspace>/.outl/captures/` without opening the workspace. A capture is always one line (newlines become spaces). It becomes a block at the end of the journal for the day it was **captured**, the next time an app drains the inbox.

## Search, query, links, tags

| Command | Notes |
|---|---|
| `search "<q>" [--in=blocks\|pages\|all] [--limit=N]` | full text, answers from the op log. Prints `((blk-handle))` and the page |
| `query [--tag --not-tag --prop --not-prop --since --not-since --kind --not-kind ...]` | filters **pages**. See `outl-query` |
| `backlinks page <slug>` / `backlinks block <id>` / `backlinks embed <id\|blk-handle>` | who links, who cites, expanded embed |
| `tag list` / `tag pages <tag>` | counts, pages |

`search` and `backlinks` read the op log, not the files. A line that exists only in a hand-edited `.md` is invisible until `outl reconcile` or `outl serve` ingests it.

## Assets, templates, export

| Command | Notes |
|---|---|
| `asset add <file> [--page=<slug>] [--daily]` | copies into `assets/<hash>.<ext>`, appends the link as a block. Defaults to today's journal. Max 100 MiB by default |
| `template list` | pages with a `template::` property |
| `template apply <name> --page <slug> [--block <id>]` | deep copy with `{{date}}`, `{{today}}`, `{{yesterday}}`, `{{tomorrow}}`, `{{page}}`, `{{time}}` |
| `template resolve <name>` / `template run ...` | callable templates. `run` **executes code**: ask first |
| `export md <slug>` / `export json <slug>` / `export hugo <slug> --out=<dir>` | `hugo` writes a file anywhere you can write |

## Trash

`trash list` shows deleted blocks with `restorable` and a `refusal` reason. `trash restore <id>` puts a block back. A deleted page cannot be restored this way.

## Workspace

`workspace info`, `doctor`, `reconcile`, `recover`, `compact`, `backup`, `serve`, `mcp serve`, `peer`, `sync`, `import`, `plugin`, `telemetry`, `theme`. See `outl-workspace-health`, `outl-mcp` and `outl-import`.

## Error codes

| Code | Meaning | Do |
|---|---|---|
| `CONFIRM_REQUIRED` | destructive command without `--confirm` | ask the user |
| `PAGE_NOT_FOUND` | no page with that slug | check `page list`. A title is not a slug |
| `BLOCK_NOT_FOUND`, `INVALID_BLOCK_ID` | bad or stale id | re-read the page |
| `NO_WORKSPACE` | `-w` path has no `.outl/` folder | fix the path |
| `INVALID_ARG`, `INVALID_DATE` | bad argument or date | read the message. Dates are ISO |
| `SLUG_CONFLICT` | rename onto an existing page | pick another slug or ask about `--merge` |
| `PROP_NOT_FOUND` | `prop get` on a missing key | not an error to retry |
| `NOT_TRASHED`, `TRASH_*` | restore refused | read the refusal text |
| `CYCLE_REJECTED` | move under own descendant | pick another parent |
| `PAGE_MARKDOWN_AHEAD_OF_LOG` | `.md` has lines no op recorded | stop, run `outl reconcile --ahead-of-log` |
| `INTERNAL` | anything else | rerun with `--json` and report both outputs |
