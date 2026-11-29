# Tasks and reminders

## Task states

A task is a text prefix on the block, not a separate field.

```markdown
- TODO write the RFC
- DOING ship the parser
- DONE read the paper
```

The checkbox spellings `[ ]`, `[/]`, `[x]` and `[X]` are accepted on read and mean TODO, DOING and DONE. The file keeps the bytes you typed until you act on the block. The first toggle rewrites it to the word form, and it does not go back to brackets. A checkbox block is a task everywhere a `TODO` block is. `[x](https://example.com)` with no space is a link, not a task.

`outl block toggle-todo` and `outl_block_toggle_todo` move one step along `none, TODO, DOING, DONE, none`. Reaching `DONE` from a plain block takes three calls. To jump, use `block update` with the new text, and keep the prefix.

## Dates

`[[2026-12-12]]` is a link to that day's journal and gives the block a backlink there. It is good for recall and does nothing at that time on its own.

## Reminders

`remind::` is the opt-in that makes the OS notify you.

```markdown
- TODO #fup [[@jane]] about project abc [[2026-12-12]]
  remind:: 3pm every 1h until DONE
```

| Block has a date | Has `remind::` | Result |
|---|---|---|
| `[[2026-12-12]]` | no | nothing, backlink only |
| `[[2026-12-12]]` | `remind:: 10am` | one fire on that day at 10:00 |
| `[[2026-12-12]]` | `remind:: 10am every 1h` | repeats until DONE |
| none | `remind:: 10am` | fires today at 10:00 |
| none | no | nothing |

Grammar:

```
remind   ::= TIME ("every" INTERVAL)? ("until" STOP)? ("max" N)?
TIME     ::= "now" | "10am" | "3pm" | "15:00" | "1:30pm"
INTERVAL ::= N ("min" | "h" | "d")
STOP     ::= "DONE" | TIME | ISO_DATE
```

- Case-insensitive. `until DONE` is the default.
- A 24-hour time needs the colon: `15:00`, not `15`.
- `every` has a one minute floor. `max` is capped at 10.
- **Two `[[dates]]` in one block schedule twice.** For a single reminder, keep one `[[date]]` in the block and put any other date in plain text without brackets, or split into two TODO blocks.
- A rule that does not parse never costs you the block: it stays on disk and just does not schedule. `outl doctor` names the line.
- Flipping `TODO` to `DONE` cancels every pending fire. Editing the rule or the date reschedules.
- Delivery needs the app running (desktop, mobile, or the TUI). A reminder for a day nobody opens outl is not delivered.

Writing a task with a deadline and a reminder:

```markdown
- TODO [[@Jane Doe]] send the budget by [[2026-11-27]]
  due:: 2026-11-27
  remind:: 9am
```
