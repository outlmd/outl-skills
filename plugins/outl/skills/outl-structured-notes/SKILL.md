---
name: outl-structured-notes
description: "Write notes into outl as real nested blocks with idempotent, verified writes: one idea per block, title plus sections plus items, markers so reruns never duplicate, person links, task and reminder rules, and a read-back check. Use when an agent or automation records meeting notes, summaries, reports, digests or any recurring content in outl, when the user complains about flat or duplicated blocks, or says structure, nest, outline, idempotent or do not duplicate."
---

# Structured notes in outl

outl is an outliner. The tree **is** the document, and every block has an id, backlinks and a place in sync. Notes pasted as one big block waste all of that. This skill is how to write notes an agent can add, a person can navigate, and a rerun cannot duplicate. Format notes follow [markdown format](https://outl.app/docs/markdown-format) and [properties](https://outl.app/docs/properties).

## The shape

```markdown
- #meeting Roadmap sync | 15:00 · [Calendar](https://example.com/event)
  source-msg:: 8f31c2
  - Context
    - Q4 plan changed after the vendor delay
  - Decisions
    - keep the old queue until March
  - Next steps
    - TODO [[@Jane Doe]] send the revised plan
    - TODO [[@Sam Lee]] confirm the vendor date
```

- Title block: a tag, the subject, optionally a time and a link. Nothing else. No sentence of prose in the title.
- **Sections** are children of the title (Context, Decisions, Next steps, Open questions).
- **Items** are children of sections, one idea each.
- At most **three levels below the title**. Deeper detail becomes its own page, linked.
- The marker (`source-msg::`) is a **property of the title block**, not text.

## Rules for block text

1. **One idea per block, kept short.** A long paragraph becomes several sibling blocks.
2. No fake structure inside a block: no `\n`, no leading spaces, no `-`, `*` or `1.` list markers. Make real children instead. The single exception is a message you will copy as one piece (a drafted reply), which is one child with its lines separated by `\n`.
3. **Drop empty sections.**
4. **Each task is its own block** starting with `TODO `. Never `- [ ]` and never a task buried in a sentence.
5. Dates are ISO links: `[[2026-11-27]]`. Not `[[November 27th, 2026]]`.
6. **Properties are properties.** Set `key:: value` with the property tool after the block exists. A child block whose text is `key:: value` is just a child block. A property with an empty value is removed.
7. Deadlines: a task with a deadline has one `[[date]]` in the text, a `due::` property in ISO form (no brackets) and, if it should notify, `remind:: 9am`. Never `remind::` on a block with no date, and never two `[[dates]]` in a block with `remind::`, because each date schedules its own reminder. Put the second date in plain text or in another TODO.
8. People: `[[@Exact Title]]` of an existing page with `type:: person`. The `@` is only in the link, the page title has none. Look the page up first and reuse its title exactly, so you never create a duplicate. No page found: leave the full name as plain text, and do not create a person page unless the user asked.
9. **Quote someone** with a `> ` prefix on the block. **Mark a decision** with `==short phrase==` (no space just inside the marks).
10. **Page slugs** are kebab-case without `/` or `.` (`ai-weekly-report-2026-11-15`). The title can contain `/`.
11. **Block references** use the handle from `outl_search`: `((blk-xxxxxx))`.

## Workflow: write a structured note

1. **Read first.** `outl_search` for the topic or meeting, then read the target day or page (`outl_daily_get`, `outl_page_get`) so you have ids and know what is already there.
2. **Look for an existing block for the same thing.** A meeting that already has a block (prep, calendar link) gets its notes as a **child** of that block, not a second root block. Match by calendar event id or link, then participants, then time, then title words. When it is unclear, create a new block and say so.
3. **Check the marker.** Walk the target page's outline for a block whose property `source-msg` (your key) equals your value. If it exists, update or complete its children. Never create a second copy. `outl_search` does not see property values, so walk the outline yourself.
4. **Write the whole tree in one call** (`outl_block_append_tree` or `outl_page_create` with `content`). Nested `children` are objects.
5. **Set the marker and other properties** with the property tools, using the id the write returned.
6. **Read back** with `outl_block_tree` (it shows descendants' properties but not the root's own, so check the marker with `outl_block_prop_list`). Confirm text and child counts at every level, the title has no newline, TODOs are in their own blocks, deadlines carry one date, and no text starts with a space.
7. Report what you wrote with the page or day and the block id.

[scripts/outl-append-once.py](scripts/outl-append-once.py) implements steps 3 to 6 on top of the CLI, with a lock around the write. Read it, adapt it, and prefer it over ad hoc loops.

## Markers: how idempotency works

Choose a key per source and a value that is stable for one logical note:

| Source | Key | Value |
|---|---|---|
| a meeting transcript email | `source-msg` | the message id |
| a daily digest | `digest` | `20261127-0800` |
| a calendar event prep | `event` | the event id |

The marker lives on the root block you wrote. A rerun finds it and does nothing, or fills in missing children. Do not put the marker in visible text, and do not reuse one value for two different notes.

## One writer, one session

Funnel every write on a device through **one** path: one MCP session, one script, one lock. Concurrent writers get throwaway actors and leave stray op files. Group all of a run's writes into one session, and queue (for example with `flock`) when several jobs share a machine.

## Never

- **Never bulk import or loop-write hundreds of blocks to "fix" structure.** Use `outl import` only on a fresh workspace and only after a `--dry-run` (see `outl-import`). Never pass `--force`.
- **Never retry a create blindly.** `outl_page_create` appends content when the page exists.
- **Never claim success before the read-back.**
- **Never hand-edit the `.md` while a client or daemon runs,** unless the user asks. If you must, finish with `outl reconcile --ahead-of-log` so the lines enter the op log.

## Repair a flattened block

A block that holds a whole report as text, or fake bullets, can be fixed without losing history:

1. Read it (`outl_block_get`, or `outl_page_get` for the context) and note its parent id.
2. Split it into title, sections and items.
3. Write the structured version under the **same parent** with `outl_block_append_tree`. Existing real children are **moved** (`outl_block_move`), not recreated.
4. Read the new tree back and compare with the old text.
5. Only then delete the old block with `outl_block_delete` (a trash move you can undo, and `confirm: true` is the user's call).

If a note was duplicated, move the second block's content into the first (`outl_block_move` with `id` and `parent`) and trash the duplicate, instead of recreating anything.

## Templates for repeated structure

A template is a page with a `template::` property whose outline is the body. `outl template apply <name> --page <slug> [--block <id>]` (or `outl_template_apply`) deep-copies it under a block and substitutes `{{date}}`, `{{today}}`, `{{yesterday}}`, `{{tomorrow}}`, `{{page}}` and `{{time}}`. Use one for any structure you write more than twice, such as a one-to-one agenda. See [PATTERNS.md](references/PATTERNS.md) for examples.
