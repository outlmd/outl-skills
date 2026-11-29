# Links, tags, mentions, references and embeds

## Page links and tags

`[[name]]` and `#name` resolve through the same decision tree: slug match, slugified match, case-insensitive title or alias match, then create. Both count as backlinks. A tag additionally shows up in tag counts and filters.

Aliases come from `alias::` on the page, so `[[Ave]]` can open the page titled `Avelino`. A name that is already another page's slug or title belongs to that page.

## Nested names

A `/` nests a tag or a page reference at any depth:

```markdown
- installed on #os/linux/debian today
- see [[programming-language/rust]] for the borrow checker notes
```

On disk this changes nothing: `os/linux` is the single file `pages/os-linux.md`. The namespace lives in the page's `title::`. `#os` and `#os/linux` are different tags, and the parent page lists its descendants.

Tag characters: letters, digits, `-`, `_` and `/`. A `#` inside a code span is not a tag, `**#ops**` is.

## Journal links

`[[2026-05-24]]` links to the journal `journals/2026-05-24.md`. Use ISO dates only. `[[November 12th, 2026]]` points at a different page (slug `november-12th-2026`), not the journal `2026-11-12`.

## Mentions

`[[@name]]` is a normal page reference whose target starts with `@`. The page is `pages/<slug>.md` with `title:: <name>` and `type:: person`. The `@` is not part of the page identity. Backlinks on a person page include blocks that wrote `[[@name]]`. A plain page does not collect the `@` form.

Mid-word `@` (an email like `a@b.com`) is never a mention.

## Block references and embeds

```markdown
- decide which database to use #decision
- in [[Project X]], see ((blk-r6s4a1)) for context
- the whole thread: !((blk-r6s4a1))
```

- `((blk-XXXXXX))` renders the source block's text and links to it.
- `!((blk-XXXXXX))` renders the source block and its subtree.
- The handle is `blk-` plus six lowercase characters. It is stored in the sidecar, so it stays valid.
- An orphaned handle (the block is gone) renders dimmed, and `outl doctor` flags it.
- The CLI takes the 26 character block id for block commands. Only `outl backlinks embed` accepts a handle. `outl search` prints both.

## Page embeds

`![[Page name]]` expands a whole page read-only, four levels deep at most. It counts as a reference to that page. It is not editable through the embed and cannot embed part of a page: embed a block instead.

## Assets

Attach files with `outl asset add` or the `outl_asset_add` tool. Images become `![name](assets/<hash>.<ext>)` and render inline. Other files become `[name](assets/<hash>.<ext>)` and render as a chip. Never reference a local path outside `assets/`.

## Emoji

`:tada:` shortcodes (GitHub gemoji names) are stored as the shortcode and rendered as the glyph. Unknown shortcodes stay text.

## Underscores

`_italic_` needs word boundaries. `chamados_chat` or `inc_lag1` stay plain. Use `*italic*` next to word-like tokens.
