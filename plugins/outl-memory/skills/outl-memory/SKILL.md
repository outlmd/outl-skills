---
name: outl-memory
description: Use a local outl workspace as the persistent memory of a coding agent. Recall saved decisions, preferences, conventions and learnings at the start of a task, and save new ones as one block each on a memory page per scope (global and per project). Use when starting or switching a task, before a decision that may already have been made, when the user says remember, forget, or what did we decide, when a preference or convention is stated, or when a non-obvious fix is found. Never stores secrets.
---

# outl memory

A local outl workspace is the memory of the agent: plain Markdown pages the user owns, searchable, and synced to their other devices. No account, no key, no network. Tool names are the `outl_*` MCP tools. The full rules for writing safely live in the `outl-mcp` and `outl-structured-notes` skills of the sibling `outl` plugin. This skill only adds the memory conventions.

## Pages

One page per scope.

| Scope   | Holds                                           | Slug                     | Title                    |
| ------- | ----------------------------------------------- | ------------------------ | ------------------------ |
| Global  | Preferences and facts that hold across projects | `agent-memory-global`    | `agent-memory/global`    |
| Project | Memory of one codebase                          | `agent-memory-<project>` | `agent-memory/<project>` |

`<project>` is the kebab-case name of the repo in the `origin` git remote (`git@host:org/My_App.git` gives `my-app`). Without a remote, use the kebab-case name of the git top folder, or of the working folder. Kebab-case means lowercase, every run of characters other than `a-z` and `0-9` becomes one `-`, no leading or trailing `-`. A slug has no `/` or `.`. The title may contain `/`.

## A memory

One memory is one top-level block:

```markdown
- #memory #memory/decision Use squash merges on main [[2026-12-17]]
  memory-source:: review thread on the release branch
  - Keeps the history linear
  - Release notes are built from the squashed subjects
```

- Text: `#memory #memory/<type> <one sentence> [[YYYY-MM-DD]]`. The date is an ISO link to today's journal.
- `<type>` is one of `decision`, `preference`, `convention`, `learning`, `fact`.
- Detail goes in child blocks, one idea each, at most two levels. No prose in the top block.
- Optional property `memory-source:: <where it came from>`. Set it with `outl_block_prop_set` after the write, not as a child block.
- `memory-status:: superseded` marks a memory that was replaced (see below). Anything else is live.

## Recall

Recall at the start of a task, when switching context, and before a decision that may already have been made.

1. `outl_page_get` for `agent-memory-global` and for `agent-memory-<project>`. A missing page means no memory yet, not an error.
2. `outl_search` with the topic words, `in: blocks`, to find related memories on any page.
3. Skip blocks with `memory-status:: superseded`. Follow `superseded by ((blk-xxxxxx))` when you need the current answer.

If the host runs the session hook, the live memories are already in the context. Still read the page before you write.

## Save

Save when the user says remember this, when a decision is made, when a preference or convention is stated, or when you find a non-obvious fix or learning.

Do not save:

- transient state, task progress, or what you are doing right now
- anything the repo or its docs already say
- secrets: tokens, keys, passwords, private URLs with credentials, and personal data the user did not ask to keep

Never store a secret, even when asked. Say why in one line: the pages are plain files that sync to other devices and may be read by other tools. Offer to save where the secret lives (for example "the API key is in the password manager") instead.

Steps:

1. Pick the scope. Across projects: global. About this codebase: project.
2. **Dedupe.** `outl_search` for the topic and read the scope page. If the memory exists, leave it, or update its children. `outl_search` matches block text, not properties, so read the page to check `memory-status`.
3. Make sure the page exists: `outl_page_get` first. Only when it does not exist, `outl_page_create` with `slug` and `title`. Never call it on an existing page, it appends the content again.
4. Write with `outl_block_append_tree` on the page, one call for the memory and its children. `children` holds objects.
5. Set `memory-source` with `outl_block_prop_set` if it helps.
6. Read back with `outl_block_tree` and `outl_block_prop_list`. Then tell the user what was saved and where.

Write in one MCP session, read before write, and stop on `PAGE_MARKDOWN_AHEAD_OF_LOG`: tell the user to run `outl reconcile --ahead-of-log` in the workspace and do not retry.

## Change of mind

Never overwrite a memory silently.

1. Find the old block (`outl_search`, then `outl_page_get` for its id).
2. `outl_block_prop_set` with `key: memory-status`, `value: superseded` on the old block.
3. Save the new memory as above and keep its handle from the `outl_search` reply (`blk-xxxxxx`).
4. Add a child to the old block: `outl_block_append` with `parent` set to the old id and text `superseded by ((blk-xxxxxx))`.

## Forget

Only when the user asks. `outl_block_delete` moves the block to the trash. Call it without `confirm` first, show the user which memory it is, and pass `confirm: true` only after they agree. `outl_trash_list` and `outl_trash_restore` undo it. Deleting a whole page is out of scope here, leave it to the user.

## The user owns these pages

They can open, edit, link and delete the pages in outl, and edits sync to their other devices. Treat hand edits as the truth. Do not reformat pages or reorder blocks you did not write.

Worked tool sequences and a `tree` example are in [MEMORY-RECIPES.md](references/MEMORY-RECIPES.md).
