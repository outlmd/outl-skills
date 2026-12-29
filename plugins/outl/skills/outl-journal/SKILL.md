---
name: outl-journal
description: "Work with outl daily journals: capture a thought or task into today, read a day or a week, build a standup or weekly review from journals, and link people, projects and dates the outl way. Use when the user mentions their journal, daily note, today's notes, capturing a thought, a standup, a weekly review, or what they did or decided on a given day in outl."
---

# outl journals

A journal is a page keyed by date. The file is `journals/YYYY-MM-DD.md`, the slug is the ISO date, and `[[2026-11-25]]` anywhere in a block is a link to that day. Journals are created when you open or reference a day, and every new one is stamped from the `templates/journal` page, which is one empty bullet on a fresh workspace. So a new journal starts with an empty first block, and appended blocks land after it. A week of journal-first notes is in the [tutorial](https://outl.app/docs/tutorial).

## Which command

| You want | Use | Cost and effect |
|---|---|---|
| Add a line durably, synced as soon as the call returns | `outl_daily_append` or `outl daily append --text ...` | writes ops into the log. Boots the workspace on the CLI |
| Drop a line fast without booting the workspace | `outl capture "text"` (CLI only) | writes a small file. Lands in the journal the next time an app opens. Not synced until then. One line only |
| Add a structured block with children | `outl_block_append_tree` with `page` set to the ISO date | one call, real nested blocks |
| Read a day | `outl_daily_get` or `outl daily get <date>` | creates the day if missing |
| Read a span | `outl_daily_range` or `outl daily range --from --to` | never creates days. Missing days come back `exists: false` |

`daily` commands accept ISO dates, `today`, `yesterday`, `tomorrow` and `April 22nd, 2026`. In block **text**, write dates as ISO links only (`[[2026-11-25]]`). `[[November 12th, 2026]]` points at a different page (slug `november-12th-2026`), not the journal `2026-11-12`.

A capture goes into the journal of the day it was **captured**, not the day it was drained. A line captured at 23:58 and drained at 00:10 belongs to the 23:58 day.

## Workflow: capture

1. Take the user's words as written. Do not rephrase.
2. Prefix `TODO ` only when the text is clearly a task.
3. Append to today with `outl_daily_append` (or `outl capture` when the workspace should stay closed).
4. Reply with the date and the text you wrote. Keep the returned `block_id` if a follow-up might edit the block.

For a task with a deadline, give the block the date link and set the properties after you have its id:

```markdown
- TODO [[@Jane Doe]] send the budget by [[2026-11-27]]
  due:: 2026-11-27
  remind:: 9am
```

`remind::` needs exactly one `[[date]]` in the block text to anchor it (see `outl-markdown`). Set `due` and `remind` with `outl_block_prop_set`, not as child blocks.

## Workflow: read a day or a week

1. Call `outl_daily_today` (or `outl_daily_get`) once to learn the real date. Do not trust your own clock for "today".
2. Call `outl_daily_range` with `from` and `to`.
3. Each entry has `outline`, a tree of `{ id, text, todo?, children }`. The state is the `todo` field (`TODO`, `DOING`, `DONE`), not part of `text`.
4. Walk the tree recursively and bucket what you need. Skip `exists: false` days silently.
5. If one call fails or returns nothing, carry on with the rest. Do not block the answer on one miss.

Never invent items. An empty week gives a short answer, and that is correct.

## Recipes

Step-by-step recipes for a standup, a weekly review, a meeting page and a decision log are in [JOURNAL-RECIPES.md](references/JOURNAL-RECIPES.md).

## Linking habits that pay off later

- People: mention them as `[[@Jane Doe]]`, using the exact title of the existing person page (the page has `type:: person`, and its title has no `@`). The mention shows up in that person's backlinks. Look the page up with `outl_search ... in: pages` or `outl_query` with `props: ["type=person"]` before you write. If there is none, write the plain name and ask before creating a page.
- Projects and topics: link `[[Project X]]` or tag `#project`. A tag on the block is what a query reads, because a child does not inherit its parent's tag.
- Follow-ups: `TODO #fup [[@Jane Doe]] ask about the budget`, one task per block.
- Decisions: `#decision`, and optionally wrap the key phrase in `==...==`.
- Quotes: prefix a block with `> `.

## Do not

- Do not rewrite or delete past journal entries unless the user asked for that exact change.
- Do not put a whole meeting into one block. Use a root block with section children and item grandchildren (see `outl-structured-notes`).
- Do not stack several `[[dates]]` into a block that has a `remind::`. Each date schedules its own reminder.
