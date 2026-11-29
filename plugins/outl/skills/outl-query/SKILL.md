---
name: outl-query
description: Write and debug outl block queries (query code fences with status, tag, prop, kind, since, text, sort and limit directives, plus not- negatives) and use the page-level outl query command. Use when the user wants a live task list, a rollup of tagged blocks, a standup or review built from outl notes, or mentions query blocks, filters, tasks across pages, or outl query.
---

# outl queries

outl has two query surfaces. They share a name and **not** a matcher, so pick the right one first. Official docs: [query](https://outl.app/docs/query).

| You want | Use | Returns |
|---|---|---|
| A live list of **blocks** (tasks, tagged items) inside a page | a ` ```query ` fence | embeds of the original blocks, refreshed on every page load |
| A list of **pages** by tag, property, date or kind | `outl query` or the `outl_query` MCP tool | page metadata |
| Free text anywhere | `outl search` or `outl_search` | block and page hits with ids |

## Workflow: add a live task list to a page

1. **Decide the filter** in plain words: "open work tasks, minus anything parked".
2. **Write the fence** as a child of a bullet, one `key: value` directive per line.
3. **Add `sort: page`** (and a `limit`) so the order is stable. Without `sort` the order is unspecified.
4. **Check the result.** Open the page in the TUI, desktop or mobile app. Each match appears as a `!((blk-xxxxxx))` embed under the fence. A fence that does not parse puts an `error: line N: ...` message in the result child, with N counted from the first line of the fence body. `(0 blocks)` means nothing matched every line.

```markdown
- open work
  ```query
  # open work tasks, minus the parking lot
  status: todo
  tag: work
  not-tag: someday
  not-prop: status: parked
  sort: page
  limit: 100
  ```
```

Query fences run when a client loads the page. They never run from the CLI or the MCP server, so a headless agent cannot see the result. To get blocks from a script, use `outl_search` for text or read the journals with `outl_daily_range` and filter the `todo` field yourself.

## Directives

Each line is `key: value`. Lines are ANDed. Blank lines and lines starting with `#` are ignored. Keys and the fixed values (`todo`, `journal`, `page`) are literal lowercase: `STATUS: TODO` is a parse error.

| Key | Example | Meaning |
|---|---|---|
| `status` | `status: todo` | `todo`, `doing`, `done`, or `open` (any task, DONE included) |
| `tag` | `tag: ops` | block carries `#ops` or a nested tag like `#ops/deploy` (`#opsec` does not match) |
| `prop` | `prop: owner` or `prop: owner: jane` | block has the property, optionally with that value |
| `kind` | `kind: journal` | hosting page is a `journal` or a `page` |
| `since` | `since: 7d` | journal dated within N days. `w` is 7 days, `m` is 30 days |
| `text` | `text: deploy` | case-insensitive substring of the block text, task marker included |
| `sort` | `sort: page, status` | left to right, keys `page`, `status`, `text` |
| `limit` | `limit: 50` | maximum results |

Every filter has a `not-` twin (`not-tag`, `not-prop`, `not-status`, `not-kind`, `not-since`, `not-text`) that is its exact complement. Repeated lines exclude more: three `not-tag:` lines mean "carries none of them". `sort` and `limit` have no negative.

Things that trip people:

- **`status: todo` excludes `DOING`.** A started task answers to `doing`. Use `status: open` for all tasks.
- **A task is a block starting with `TODO `, `DOING `, `DONE `** or the checkbox forms `[ ]`, `[/]`, `[x]`.
- **Results are blocks, not pages.** A child does not inherit its parent's tag. Put the tag on the block you want back.
- **No OR across positive filters.** "Tagged `#a` or `#b`" takes two fences.
- **`not-since: 7d` is `!since`**, not "older than". It also matches every ordinary page. Pair it with `kind: journal`.
- **A trailing comment is part of the value.** `not-tag: research # parked` is an error. Put comments on their own line.
- **A dangling colon is an error.** `not-prop: status:` is rejected. Write `not-prop: status` for any value.
- **`text: todo` matches every task**, because the word is in the text. Use `status:`.

More fences, error messages and the page-level filters: [QUERY-RECIPES.md](references/QUERY-RECIPES.md).

## Page-level queries from the CLI or MCP

```bash
outl -w ~/notes query --kind journal
outl -w ~/notes query --prop type=person
outl -w ~/notes query --tag roadmap --not-tag someday
```

- Filters: `--tag`, `--not-tag`, `--prop key[=value]`, `--not-prop`, `--since`, `--not-since`, `--kind page|journal`, `--not-kind`, `--priority`, `--not-priority`.
- `--tag` matches **exactly and case-sensitively** against tags in the page's subtree. `ops` does not match `ops/deploy` or `Ops`.
- `--prop` reads the **page's own** property, case-sensitively, with `key=value`. The fence spelling `key: value` is rejected here.
- `--since 7d` keeps dated pages on or after the cutoff **and every undated page**.
- The MCP tool takes `tag`, `not_tags`, `props`, `not_props`, `since`, `kind` and so on. A wrong type is `INVALID_ARG`, never a silently dropped filter.
- `--raw` is reserved and always rejected today.

## Verify

- The fence is a child of a bullet and indented under it. Its closing line is exactly three backticks at the same indent as the opener.
- Directives use `:` followed by a space, with lowercase keys.
- You did not combine `tag: x` with `not-tag: x` (it returns nothing).
