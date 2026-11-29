---
name: outl-import
description: Move notes from Roam Research, Logseq (file or DB graphs) or an Obsidian vault into a new outl workspace with outl import, always measuring with a dry run first and reading the reconciliation report. Use when the user wants to migrate, import or convert a Roam, Logseq or Obsidian graph into outl.
---

# outl import

`outl import` reads a Roam, Logseq or Obsidian graph and writes a new outl workspace. The source is only read, never changed. The importer keeps pages, journals, nesting, tasks, properties, links, block references and attachments, and it counts what it could not carry over. Official docs: [importing a graph](https://outl.app/docs/import).

This is a one-time migration, not a sync. It is CLI only and stays out of MCP on purpose. Run it only when the user has asked for the migration.

## Workflow

1. **Identify the source.**

   | The user has | Command | `<src>` is |
   |---|---|---|
   | A Roam backup | `outl import roam <file> <dst>` | the `.json` from Roam's "Export all, JSON" |
   | A Logseq file graph | `outl import logseq <dir> <dst>` | the graph folder (has `pages/` and `journals/`) |
   | A Logseq 2.x DB graph | `outl import logseq-db <file> <dst>` | the `.edn` from "Export graph, Export EDN file" |
   | An Obsidian vault | `outl import obsidian <dir> <dst>` | the vault folder |
   | Not sure | `outl import auto <src> <dst>` | any of the above |

2. **Choose a fresh destination.** A real import refuses a workspace that already has pages. `<dst>` is created if it is missing.
3. **Measure first. Always.**

   ```bash
   outl import auto ~/path/to/graph ~/notes --dry-run
   ```

   A dry run parses and reports and writes nothing.
4. **Read the report.** The line that matters is `reconciliation`. `pages: 3/3 emitted` and `blocks: 5/5 emitted` mean everything the source held is in the output. `UNACCOUNTED CONTENT` means something is missing with no explanation. Stop and show the user. Use `--json` for the full report with every warning and its location.
5. **Checkpoint** if the destination already exists: `outl -w ~/notes backup now -m "before import"`.
6. **Import for real** with the same command minus `--dry-run`.
7. **Confirm** with `outl -w ~/notes doctor`. On a real run the last report line, `in the op log`, confirms the blocks reached the log and not just the files.

## Flags

| Flag | Use it when |
|---|---|
| `--dry-run` | always first |
| `--json` | you want the whole report in a file |
| `--preserve-timestamps` | keep source create and edit times as `created::` and `edited::` |
| `--no-assets` | leave links as written, copy no files |
| `--download-remote-assets` | store remote images locally (off by default) |
| `--keep-source-ids` | Roam only: keep each block's uid as `roam-uid::` |
| `--force` | **never by default.** Replaces pages in a non-empty destination, with no undo |

## Never

- **Never use `--force` on your own.** Importing twice is destructive. If the user insists, back up first and tell them what will be replaced.
- **Never import into the user's live workspace.** Use a fresh folder and let sync or a manual copy bring it over.
- **Never delete the source.** Keep it until the user has checked the result.
- **Never loop `outl_block_append` over an exported file** as a home-made import. It loses nesting, references and reconciliation, and it floods the op log.

## What translates

- Roam `((uid))` references and `{{embed}}` become real `((blk-xxxxxx))` handles. Folded blocks stay folded.
- Roam `__italic__` becomes `*italic*`. Flat `{{[[query]]}}` becomes a `query` fence.
- Logseq `DOING` and `NOW` become `DOING`. `LATER` and `WAITING` become `TODO` plus a `state::` property. `CANCELED` becomes `DONE` plus `state::`. `[#A]` becomes `priority::`. `SCHEDULED:` and `DEADLINE:` become a `[[date]]` link plus a `scheduled::` or `deadline::` property.
- Obsidian `![[image.png]]` becomes `![image.png](assets/...)`.
- Page names come from file names. Logseq's `___` becomes `/` in the title.

## Troubleshooting

| You see | Do |
|---|---|
| `<dst> already holds N page(s)` | import into a fresh folder |
| `the import stopped partway and <dst> is left half-populated` | rerun the same command, it resumes without `--force`. To start over, delete `<dst>` |
| `roam backup JSON: invalid type: map, expected a sequence` | the file is not a Roam "Export all, JSON" backup |
| `unknown import source` | use `roam`, `logseq`, `logseq-db`, `obsidian` or `auto` |
| Logseq says "DB graph" | use `logseq-db` with the EDN export |
| warnings about unreadable attachments | rerun with `-v` to log each path. The links keep their original text |

Full reference: https://outl.app/docs/import
