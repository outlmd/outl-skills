---
name: outl-workspace-health
description: Diagnose and repair an outl workspace with outl doctor, reconcile, recover, compact, backup and trash, understand the op log versus the Markdown files, and handle sync and device identity safely. Use when an outl write is refused (PAGE_MARKDOWN_AHEAD_OF_LOG), content is missing or shorter than expected, a page is out of sync, devices do not converge, the ops folder is huge, or the user asks to check, repair, back up or restore an outl workspace.
---

# outl workspace health

## The model in one minute

- The **op log** (`ops/ops-<actor>.jsonl`, one append-only file per device) is the source of truth. The tree is a projection of the merged logs of every device.
- The `.md` files in `pages/` and `journals/` are a **projection** you can read and edit. The `.outl` sidecar next to each holds block ids.
- Search and backlinks answer from the op log, not from the files.
- Deleting a block or page moves it to a trash node. Nothing is physically erased.
- Sync is peer to peer between paired devices, or through a shared folder. There is no server holding the notes. An always-on peer is optional.

Because the files are a projection, the dangerous direction is **file edits the log never saw**. outl refuses to overwrite such a page and tells you why instead of losing the lines. Official docs: [doctor](https://outl.app/docs/doctor), [sync](https://outl.app/docs/sync), [pairing devices](https://outl.app/docs/sync-devices), [backups](https://outl.app/docs/backups) and [troubleshooting](https://outl.app/docs/troubleshooting).

## Which command fixes what

Run `outl -w <DIR> doctor` first. It is read only and exits `1` when it finds errors. Then pick by symptom:

| Symptom | Run | Writes |
|---|---|---|
| Something feels off after a sync, a crash or a migration | `outl doctor` | nothing |
| `doctor` lists stale pages, a missing sidecar, a bad cache | `outl doctor --repair` | projections and caches only, never `ops/`. Backs up first |
| `doctor` or a write says a `.md` holds content no op recorded (`PAGE_MARKDOWN_AHEAD_OF_LOG`) | `outl reconcile --ahead-of-log` | new ops for that content |
| Block text came back shorter than you wrote it | `outl recover`, then `outl recover --apply` | a new edit per block, only with `--apply` |
| `ops/` is huge, boot or first sync is slow | `outl compact`, then `--apply` | drops provably inert ops, only with `--apply` |
| You deleted something | `outl trash list`, `outl trash restore <id>` | one op |
| You want an older state of the folder | `outl backup list`, `outl backup restore <id> --into <dir>` | never into the live workspace |
| Orphaned blocks listed | `outl reconcile` (no flags) | read only listing of `.outl/orphans.log` |

Order matters: run `reconcile --ahead-of-log` before `recover` when both apply. Take `outl backup now -m "why"` before any command that writes.

## Workflow: a write was refused with PAGE_MARKDOWN_AHEAD_OF_LOG

1. **Stop retrying.** The error means the page's `.md` holds lines that exist in no op, usually a hand edit or an edit from another tool.
2. Read `error.data`: `path`, `lines` (how many are at risk), `sample`, `recovery_command`.
3. Tell the user which page and what the sample looks like. Ask before running the fix.
4. Run `outl -w <DIR> reconcile --ahead-of-log` inside the workspace (the user's terminal, or you with approval). It turns the on-disk text into ops, so it enters the log and syncs.
5. Run `outl -w <DIR> doctor` and confirm nothing is left outside the log. Then redo the write.

`reconcile` refuses to apply a deletion that would trash more than 500 blocks of a page or more than 75% of one, because a truncated file looks exactly like a mass delete. `--allow-bulk-delete` overrides that guard. Check what the `.md` really holds before anyone uses it, and never add it yourself.

## Hand-editing files

Hand edits are allowed. The parser is permissive and keeps lines it cannot place as recovered blocks, so nothing is dropped.

- After editing, let `outl serve --once` (or a running daemon or app) ingest the files, or run `outl reconcile --ahead-of-log`.
- outl rewrites a page on its next write and sorts properties alphabetically, so a bulk external edit shows up as property reordering in version control. Run `outl doctor --repair` once after a bulk edit so the reorder lands in one commit.
- Do not write to a page while another client has it open and unsaved.
- `doctor` reports lines outside the dialect with line numbers. This includes a `remind::` rule that does not parse.

## Sync and devices

- `outl peer pair` and `outl peer pair --ticket <ticket>` pair two devices. `outl peer list`, `status`, `remove` and `revoke-all` manage them. These change what the device trusts, so **a person runs them**. `revoke-all` rotates the workspace identity and cannot be undone for devices that are not re-paired.
- `outl sync` forces a one-shot pass and exits (`3` means nothing was done because another process holds the sync endpoint, P2P is off, or no device is paired).
- Long-lived processes (`outl serve`, `outl mcp serve`, the apps) sync continuously. One process per device holds the network endpoint.
- Each device has its own actor id, stored outside the workspace in the device store (`~/.config/outl/`, or `$OUTL_DEVICE_DIR`). **Never copy one device's `ops/` files or device store onto another machine and run both.** Pair the new device and let it sync. A plain `cp -R` of a workspace or a whole-home restore just forks to a fresh actor and no ops are lost, but hand-moving op files between devices can confuse peers.
- `OUTL_DEVICE_DIR=/some/dir` gives a process a separate device identity, for tests and sandboxes. Peers paired with the real identity then see that process as offline.
- An extra `ops-<ulid>.jsonl` or `.lock-<ulid>` file means a second writer got a throwaway actor. It is harmless and untidy. The fix is to run one writer per device (see `outl-mcp`).
- `outl serve` gives one workspace owner per device. With `--no-watch` it holds no write lock while idle.

## Backups

`outl backup init` (once), `outl backup now -m "message"`, `outl backup list`, `outl backup status`. Snapshots are git commits kept outside the notes folder. `outl backup restore <id> --into <dir>` extracts next to the workspace and never overwrites it: diff, then copy back what you want. It needs `git` on the PATH.

## Reading doctor

`outl doctor --json` returns `findings` with `severity` `ok`, `info`, `warn` or `error`, plus `error_count`, `warn_count` and `repairable`. The MCP tool `outl_workspace_doctor` is the same check, read only. `info` lines such as "no snapshot yet" or per-actor lock files are normal.

## Boundaries

- Do not run `outl doctor --repair`, `outl compact --apply`, `outl recover --apply`, `outl reconcile --ahead-of-log` or any `outl peer` command unless the user asked for it or approved the exact command.
- Never delete files under `ops/`, `.outl/` or the device store by hand.
- Never push a workspace's `ops/` into a repository you do not control. Op logs hold the full history, including deleted text.
