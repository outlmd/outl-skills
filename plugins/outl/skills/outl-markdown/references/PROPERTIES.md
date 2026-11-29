# Properties

A property is a `key:: value` line. At the top of a file it describes the **page**. Directly under a bullet it describes that **block**.

```markdown
title:: Interview notes
type:: meeting
pinned:: true

- TODO send feedback
  due:: 2026-12-01
  remind:: 3pm every 1h until DONE
```

Any key you invent is stored, synced and shown as a chip on the block. Keys are matched as written (`Remind::` is not `remind::`) and cannot contain spaces.

## Keys that do something

| Key | On | What it does |
|---|---|---|
| `title` | page | The name shown everywhere. The file name is the slug. |
| `alias` | page | Comma-separated other names the page answers to. `alias:: [[Speak, then listen]], Talk` keeps a comma inside one name. |
| `type` | page | `person` puts the page in the `@` mention picker. Other values are free-form labels. |
| `icon` | page | One emoji or a short string shown beside the page. |
| `pinned` | page | `true`, `yes`, `1` or `on` pins the page to the sidebar. Journals cannot be pinned. |
| `tags` | page | Plain page metadata. `outl export hugo` turns it into a TOML array. |
| `template` | page | Makes the page a template. The value is the name you apply it by. |
| `params` | page | Parameters a callable template accepts. |
| `remind` | block | Turns the block into a notification. The only property the parser validates. |
| `from-template` | block | Written by outl on a stamped template root. Do not edit. |
| `auto-run`, `source-hash` | block | Code block bookkeeping. Do not edit `source-hash`. |

`due::` is **not** special. It is a convention: write ISO dates without brackets (`due:: 2026-12-01`) so the value stays a plain field. The date that anchors a reminder is the `[[date]]` in the block text, see [TASKS-AND-REMINDERS.md](TASKS-AND-REMINDERS.md).

## Rules that bite

- A page header ends at the first blank line or first bullet. A property after a blank line is not a page property.
- A block property must come right after the bullet line, before any continuation text.
- A property value is one line. A newline in a block property value is rejected (`INVALID_ARG`). Keep page property values to one line too: a multi-line value lands as a stray line in the header and the next write to that page is refused with `PAGE_MARKDOWN_AHEAD_OF_LOG`.
- A `::` inside a value is kept: `url:: https://a::b` reads back as `https://a::b`.
- Setting a value to nothing removes the key everywhere.
- Properties are rewritten alphabetically by key. Not a bug.

## Property or tag

A property is a fact about one block or page you want to filter or read as a field (`due`, `owner`, `status`). A tag is a topic you browse by (`#ops`). A query can filter on both.

## Reading properties

| You want | Use |
|---|---|
| Page properties | `outl page prop list <slug>`, `outl_page_prop_list` |
| Block properties | `outl block prop list <id>`, `outl_block_prop_list` |
| Pages with a property | `outl query --prop key=value` (page properties, case-sensitive) |
| Blocks with a property | a `query` fence with `prop: key: value` (block properties, case-insensitive) |

Page properties and block properties are different sets: `prop: type: person` in a fence finds blocks carrying `type:: person`, not person pages.

## Keys outl keeps out of the file

`page-slug`, `page-kind`, `page-source` and `page-frontmatter` exist on a page but are never written to the `.md`. Fold state is not a property either. There is no `id::` in a file, ever.
