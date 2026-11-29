# Patterns

## Meeting notes under an existing meeting block

Before:

```markdown
- #meeting Roadmap sync | 15:00 · [Calendar](https://example.com/event)
```

After (the notes became a child, the root count did not grow):

```markdown
- #meeting Roadmap sync | 15:00 · [Calendar](https://example.com/event)
  - Notes · transcript
    source-msg:: 8f31c2
    - Decisions
      - keep the old queue until March
    - Next steps
      - TODO [[@Jane Doe]] send the revised plan
```

Create the child with `outl_block_append_tree` and `parent` set to the meeting block's id. Drop the tag from the child title. The marker sits on the child, and the idempotency check finds it at any depth.

## Drafted reply (the one multi-line block)

```markdown
- #reply to [[@Jane Doe]] about the budget
  - hi Jane, got the numbers.
    the revised plan is attached, and I moved the vendor date to March.
    can you confirm by Friday?
  - TODO follow up if no answer by [[2026-12-04]]
```

The message is **one** child whose lines are separated by a newline inside the block. Tasks and context notes are siblings of that child, never inside the message.

## Report page

```markdown
title:: Weekly report 2026-11-23
type:: report

- Highlights
  - shipped the sync fix
  - closed 12 issues
- Risks
  - vendor date may slip
- Next week
  - TODO draft the Q1 plan
```

Build it with one `outl_page_create` call (`slug`, `title`, `content`), then set `type` with `outl_page_prop_set`. Check the slug is free first.

## Fixing a flat block

Flat:

```markdown
- Meeting summary: Decisions: keep the queue. Actions: Jane sends the plan, Sam confirms the date. Open: who owns billing?
```

Structured:

```markdown
- Meeting summary
  - Decisions
    - keep the queue
  - Actions
    - TODO [[@Jane Doe]] send the plan
    - TODO [[@Sam Lee]] confirm the date
  - Open questions
    - who owns billing?
```

## Pre-flight checklist

- [ ] I read the target and searched for an existing block or marker.
- [ ] The title has no newline and carries only tag, subject, time, link.
- [ ] Every item is one idea, every task its own `TODO ` block.
- [ ] Dates are ISO links, deadlines have one date, `due::` and optionally `remind::`.
- [ ] People link to existing pages with `[[@Exact Title]]`.
- [ ] Properties were set with the property tools after the write.
- [ ] I read the tree back and counted children at every level.
