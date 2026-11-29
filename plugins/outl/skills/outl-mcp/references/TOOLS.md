# Tool reference

This is the stable set: 48 tools present both on current `outlmd/outl` main and on the commonly shipped builds. Check `tools/list` on your build. `Mutates` means the call appends ops. `Confirm` means it refuses without `confirm: true`.

## Pages

| Tool | Arguments | Returns / notes |
|---|---|---|
| `outl_page_get` | `slug` | `{ icon, meta, outline }`. `outline` has block ids |
| `outl_page_list` | `filter?` (`tag:foo`, `kind:journal`, `kind:page`) | `{ pages: [meta] }` |
| `outl_page_create` | `slug`, `title?`, `icon?`, `content?` | Mutates. Reuses an existing slug and appends `content` again |
| `outl_page_update` | `slug`, `title?`, `icon?` | Mutates. Blank title is `INVALID_ARG` |
| `outl_page_rename` | `old_slug`, `new_slug`, `merge?` | Mutates. Rewrites `[[old]]` and `#old`, lists `rewritten_refs`. `SLUG_CONFLICT` unless `merge` |
| `outl_page_delete` | `slug`, `confirm` | Mutates, Confirm. Trash move |
| `outl_page_render` | `slug` | raw markdown, no ids |

## Blocks

| Tool | Arguments | Notes |
|---|---|---|
| `outl_block_get` | `id` | `{ id, parent, text, raw_text, todo, child_count }` |
| `outl_block_tree` | `id` | block plus descendants, same shape as `outline` |
| `outl_block_append` | `text`, `page?` or `parent?` | Mutates. Last child. Give one of `page` or `parent` |
| `outl_block_append_tree` | `tree`, `page?` or `parent?` | Mutates. `tree` is `{ text, children?: [tree] }`. Reply has ids at every node |
| `outl_block_insert` | `after`, `text` | Mutates. Sibling right after |
| `outl_block_update` | `id`, `text` | Mutates. Replaces the whole text |
| `outl_block_move` | `id`, `parent?`, `after?` | Mutates. `after` must share the target parent. `CYCLE_REJECTED` on a self-nesting move |
| `outl_block_toggle_todo` | `id` | Mutates. One step: none, TODO, DOING, DONE, none |
| `outl_block_delete` | `id`, `confirm` | Mutates, Confirm. Trash move |
| `outl_block_embed` | `id_or_handle` | source block and children |
| `outl_block_refs` | `id` | blocks that cite `((blk-...))` for this block |

## Journals

| Tool | Arguments | Notes |
|---|---|---|
| `outl_daily_today` | none | `{ date, meta, outline, md }`. Creates today's journal on first call |
| `outl_daily_get` | `date` | ISO, `today`, `yesterday`, `tomorrow`, or `April 22nd, 2026`. Creates the day |
| `outl_daily_append` | `text`, `date?` | Mutates. Returns `{ block_id, date, text }` |
| `outl_daily_range` | `from`, `to` | inclusive, never creates days. `from` after `to` is `INVALID_ARG` |

## Search, query, links

| Tool | Arguments | Notes |
|---|---|---|
| `outl_search` | `query`, `in?` (`blocks`, `pages`, `all`), `limit?` | `{ blocks: [{ id, handle, page, path, text }], pages }`. Limit applies per category |
| `outl_query` | `tag`, `not_tags`, `props`, `not_props`, `since`, `not_since`, `kind`, `not_kind`, `priority`, `not_priority` | filters **pages**. `raw` is rejected |
| `outl_backlinks` | `slug` | citing blocks, ancestors, pages |
| `outl_tag_list`, `outl_tag_pages` | none, `tag` | tag counts, pages under a tag |

## Properties

`outl_page_prop_set|get|list|delete` take `page` and `key` (`value` for set). `outl_block_prop_set|get|list|delete` take `id`, `key`, `value`. An empty value removes the key. A newline, carriage return or null byte in a block value is `INVALID_ARG`. `get` on a missing key is `PROP_NOT_FOUND`.

## Trash

`outl_trash_list` returns entries with `restorable` and a `refusal` sentence. `outl_trash_restore` takes the entry `id` and needs no confirm. A deleted page, or a block whose parent is also trashed, is refused.

## Files in and out

`outl_asset_add` (`path`, `page?`) copies a file from the machine running the server into `assets/`. `outl_export_md` and `outl_export_json` take `slug`. `outl_export_hugo` takes `slug` and `out_dir` and writes a file.

## Templates

`outl_template_list`, `outl_template_apply` (`name`, `page`, `block?`), `outl_template_resolve` (`name`), `outl_template_run` (`name`, `page`, `block`, `params?`, executes code).

## Batch

`outl_batch` takes `{ ops: [{ op, args }] }`. `op` is one of `page_create`, `page_update`, `page_delete`, `page_rename`, `block_append`, `block_append_tree`, `block_insert`, `block_update`, `block_move`, `block_delete`, `block_toggle_todo`, `daily_append`, `page_prop_set`, `page_prop_delete`. Stops at the first error and does not roll back.

## Workspace

`outl_workspace_info` returns root, actor, counts. `outl_workspace_doctor` returns `findings` with `severity` `ok`, `info`, `warn` or `error`. Repair is a terminal command.

## Newer builds

Some builds also register `outl_page_merge` (`source`, `target`, `confirm`). It mutates, requires `confirm: true`, has no dry run, and keeps the target's property values (conflicts are listed). Those builds also accept `page_merge` as an `outl_batch` op. Skip it when `tools/list` does not include it.
