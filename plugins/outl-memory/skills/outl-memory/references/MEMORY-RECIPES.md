# Memory recipes

Tool sequences for the five flows. Argument names follow the `outl-mcp` tool reference. Handles and ids are examples, always take them from a reply.

## Recall

```text
outl_page_get      { "slug": "agent-memory-global" }
outl_page_get      { "slug": "agent-memory-my-app" }
outl_search        { "query": "merge", "in": "blocks", "limit": 10 }
```

A page that is not found is empty memory. The `outline` of `outl_page_get` has block ids and each block's `properties`.

## Save

Check the page, then create it only if it is missing:

```text
outl_page_get      { "slug": "agent-memory-my-app" }       # not found
outl_page_create   { "slug": "agent-memory-my-app", "title": "agent-memory/my-app" }
```

Append one memory with its detail in one call:

```json
{
  "page": "agent-memory-my-app",
  "tree": {
    "text": "#memory #memory/decision Use squash merges on main [[2026-12-17]]",
    "children": [
      { "text": "Keeps the history linear" },
      { "text": "Release notes are built from the squashed subjects" }
    ]
  }
}
```

That is the argument object of `outl_block_append_tree`. Then, with the root id from the reply:

```text
outl_block_prop_set   { "id": "<root id>", "key": "memory-source", "value": "review thread on the release branch" }
outl_block_tree       { "id": "<root id>" }
outl_block_prop_list  { "id": "<root id>" }
```

Compare text and child counts, and confirm the property is there.

## Supersede

```text
outl_search           { "query": "squash merges", "in": "blocks" }     # old id and handle
outl_block_prop_set   { "id": "<old id>", "key": "memory-status", "value": "superseded" }
outl_block_append_tree { "page": "agent-memory-my-app", "tree": { "text": "#memory #memory/decision Use rebase merges on main [[2026-12-18]]" } }
outl_search           { "query": "rebase merges", "in": "blocks" }     # new handle, blk-xxxxxx
outl_block_append     { "parent": "<old id>", "text": "superseded by ((blk-xxxxxx))" }
```

## Forget

```text
outl_block_delete   { "id": "<id>" }                      # refused without confirm, show the user the block
outl_block_delete   { "id": "<id>", "confirm": true }     # only after the user agrees
outl_trash_list     {}                                    # find the entry
outl_trash_restore  { "id": "<trash entry id>" }          # undo
```

## Errors

| Error                        | Do                                                                                |
| ---------------------------- | --------------------------------------------------------------------------------- |
| `NO_WORKSPACE`               | The workspace path in the plugin setting is not an outl workspace. Tell the user. |
| `PAGE_MARKDOWN_AHEAD_OF_LOG` | Stop. Tell the user to run `outl reconcile --ahead-of-log` in the workspace.      |
| `BLOCK_NOT_FOUND`            | The id was stale. Read the page again and retry once.                             |
