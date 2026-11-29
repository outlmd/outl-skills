# Journal recipes

These are read-then-write patterns. They work with MCP tools, and the CLI has a twin for each call.

## Standup (read only)

1. `outl_daily_today` for the real date.
2. `outl_daily_range` over the last seven days ending on it.
3. Bucket the blocks:
   - Done: `todo: "DONE"` in the last six days.
   - In flight: `TODO` or `DOING` from an earlier day that is not `DONE` later.
   - Today: `TODO` or `DOING` on the end date.
   - Blocked: text with `#blocked` or `#blocker`, ending in `?`, or saying "stuck on".
4. Draft four short sections: Yesterday, Today, Blockers (only if real), Notes (only if a decision or question deserves it). Past tense and concrete verbs for Yesterday. Keep the user's wording when it is already clean.

Ignore meeting notes, link dumps and bare references unless they sit under a task.

## Capture

`outl_daily_append` with `{ "text": "<what the user said>" }`. Reply with one line: date and text.

## Meeting page

1. Pick a kebab-case slug without `/` or `.`, such as `2026-11-25-roadmap-sync`.
2. `outl_page_list` to confirm the slug is free. `outl_page_create` on an existing slug appends `content` to it, so a clash duplicates blocks.
3. `outl_page_create` with `slug`, a human `title`, and `content` as a forest of `{ text, children }`. Use the groups **Decisions**, **Actions** (each a `TODO ` block) and **Open questions**. Date links are ISO.
4. Link it from the journal: `outl_daily_append` with `Meeting: [[<slug>]]`.
5. Read the page back with `outl_page_get` and check the groups and action count. Reply with the slug and the number of actions.

## Weekly review

1. `outl_daily_today` for the real date. Work out Monday to Sunday of last week.
2. `outl_daily_range` over that week.
3. `outl_query` with `{ "tag": "project", "not_tags": ["someday"] }` for active project pages.
4. Group `todo: "DONE"` blocks by the `[[page]]` they mention. List tasks that appeared early in the week and never reached `DONE` under **Slipped**.
5. Write one page with `outl_page_create`, slug `review-<monday-iso>`, with `content` holding **Done by project**, **Slipped**, **Next week**. Omit empty sections. Check the slug is free first.

`outl_query` filters pages, not blocks. To find blocks, read the journals or use `outl_search`, or put a `query` fence on the review page (see `outl-query`).

## Decision log

1. `outl_search` for `#decision` blocks in the span the user names.
2. For each hit, read the block with `outl_block_get` and its parent context with `outl_block_tree` on the parent.
3. List them with the date (the hit's `page` is the journal slug) and a `((blk-xxxxxx))` reference so the user can jump to the source.

## Backlink check before you answer "what do I know about X"

1. `outl_search` with `in: pages` to find the page for X, and `in: blocks` for mentions.
2. `outl_backlinks` with the page slug for blocks that cite it, including person mentions written as `[[@Name]]`.
3. Quote the user's own words and cite the day.
