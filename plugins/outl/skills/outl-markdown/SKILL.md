---
name: outl-markdown
description: "Read and write the outl Markdown dialect, which is outline-first Markdown with blocks, key:: value properties, TODO/DOING/DONE tasks, [[page]] links, #tags, [[@person]] mentions and ((blk-xxxxxx)) block references. Use when working with outl pages or journals as .md text, when generating block text for the outl CLI or MCP tools, or when the user mentions outl, outliner blocks, properties, backlinks or block references."
---

# outl Markdown

outl stores every page as plain Markdown that any text editor can read. The dialect is small and strict about structure: everything is a bullet, bullets nest by two spaces, and metadata is `key:: value`. This skill covers what is specific to outl. Ordinary inline Markdown (bold, italic, code, links, tables) works as you expect. Official docs: [markdown format](https://outl.app/docs/markdown-format), [properties](https://outl.app/docs/properties), [reminders](https://outl.app/docs/reminders) and [templates](https://outl.app/docs/templates).

Block ids are never in the file. They live in a sidecar (`pages/foo.outl`) next to each `.md`, so do not invent `id::` lines or HTML comments.

## Workflow: writing outl text

1. **Pick the write path first.** Prefer the outl CLI or MCP tools over editing files by hand, because they write through the op log and sync. See the `outl-cli` and `outl-mcp` skills. Edit a `.md` file directly only when the user asks for it, and expect to run `outl reconcile --ahead-of-log` afterwards (see `outl-workspace-health`).
2. **Shape the text as an outline.** One idea per block, children for detail. Do not simulate structure inside a block with leading spaces or `-` characters.
3. **Add properties and links** with the syntax below.
4. **Read it back.** Render or fetch the page and check the tree has the nesting you intended.

## Layout of a page

```markdown
title:: Project X
type:: project
status:: active

- objective #okr
  priority:: high
  owner:: [[Jane Doe]]
  - metric: 30% lower cost
  - deadline: [[2026-06-30]]
- risks
  - depends on [[Vendor Y]] #risk
```

- **Page properties** are the first lines of the file, as `key:: value`. They end at the first blank line or the first `- ` bullet.
- **Blocks** are `- text` lines. Indent is two spaces per level. A tab is read as two spaces.
- **Block properties** are `key:: value` lines directly under a bullet, indented one level deeper than the bullet. They are properties of that block, not children.
- Outl writes properties alphabetically by key when it rewrites a file. Any order is accepted on read.
- A value that is empty is written as a bare `key::`. Setting a property to nothing through the CLI or MCP removes it.

## Multi-line block text

A block can span lines. Continuation lines have no marker and sit one level deeper than the bullet:

```markdown
- first line of the block
  second line of the same block
```

A truly empty line (no indent) ends the block. Prefer several sibling blocks over long multi-line blocks. Use multi-line text only for a message you will copy as one piece, such as a drafted reply.

A continuation line that looks like structure (`- item`, a fence opener, `key:: value`) is escaped with one backslash on disk: `\- item`. Never put a `- ` line inside a block's text when you mean text, because it splits the block in two.

## Tasks

A task is a prefix on the block text:

| Write | Meaning |
|---|---|
| `TODO write the RFC` | open task |
| `DOING ship the parser` | started |
| `DONE read the paper` | finished |
| `[ ]`, `[/]`, `[x]` before the text | the same three states, accepted on read. The file keeps what you typed until the first toggle rewrites it to the word form |

Use the word form when you write, so every client and query reads it the same way. `block update` replaces the whole text, so keep the `TODO ` prefix when you edit a task. A due date and a notification are separate: see [TASKS-AND-REMINDERS.md](references/TASKS-AND-REMINDERS.md).

## Links, tags, people

| Write | Meaning |
|---|---|
| `[[Page name]]` | link to a page (created on first follow) |
| `[[2026-11-25]]` | link to the journal for that day. Always ISO |
| `#tag`, `#ops/deploy` | tag, nested with `/` |
| `[[@Jane Doe]]` | mention of a person page |
| `((blk-r6s4a1))` | reference to one block, shows its text |
| `!((blk-r6s4a1))` | embed of a block and its children |
| `![[Page name]]` | embed of a whole page, read only |
| `[text](https://example.com)` | external link |
| `> text` | blockquote prefix on a block |
| `==highlight==` | highlight; the inside cannot start or end with a space |

Details, slug rules and the person-page contract are in [LINKS-AND-EMBEDS.md](references/LINKS-AND-EMBEDS.md).

Person pages carry `type:: person` and their title has **no** `@`. The `@` exists only in the link: `[[@Jane Doe]]` opens the page titled `Jane Doe`. Reuse the existing page title exactly, so you do not create a duplicate.

## Code fences and queries

A fenced block inside a bullet is kept verbatim: no `-`, no `key::`, no inline syntax inside. A fence whose language is `query` runs a live block query, see the `outl-query` skill.

## What is not in the file

- No `id::` lines, no `<!-- uid -->` comments, no `outl` metadata fences.
- No YAML front matter as outl syntax. A `---` YAML fence written by another tool is preserved byte for byte, but use `key:: value` for your own metadata.
- Fold state is not in the file. It syncs through the op log.

## Permissive parsing

A line that does not fit the dialect (a stray `# heading`, a paragraph) is kept as a recovered block and reported as a warning. Nothing is dropped. `outl doctor` lists the warnings with line numbers. Do not rely on this: write valid bullets.

## Slugs

A page's file name is its slug: lowercase, accents stripped, anything else becomes `-`, collapsed. `[[São Paulo]]` is `pages/sao-paulo.md`. The original spelling stays in `title::`. `/` in a name makes a title namespace but folds to `-` in the slug (`[[os/linux]]` is `pages/os-linux.md`). CLI and MCP commands take the **slug**, never the title.

## References

- [PROPERTIES.md](references/PROPERTIES.md): properties that change behavior, page versus block, reading rules.
- [TASKS-AND-REMINDERS.md](references/TASKS-AND-REMINDERS.md): task states, `due::`, `remind::` grammar.
- [LINKS-AND-EMBEDS.md](references/LINKS-AND-EMBEDS.md): links, namespaces, block refs, embeds, assets, emoji.
- [EXAMPLES.md](references/EXAMPLES.md): complete pages, each one checked against a real outl build.
