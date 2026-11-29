# Query recipes

Every fence below is a child of a bullet. They were parsed with outl's own query runtime when this pack was built.

## Open tasks, stable order

```markdown
- open tasks
  ```query
  status: todo
  sort: page
  ```
```

## What is in progress

```markdown
- in progress
  ```query
  status: doing
  sort: page
  ```
```

## Today's tasks in journals

```markdown
- today
  ```query
  status: todo
  kind: journal
  since: 1d
  ```
```

## All tasks, any state, for one tag

```markdown
- sprint
  ```query
  status: open
  tag: sprint-planning
  sort: page, status
  limit: 100
  ```
```

## Blocks mentioning a word in the last week

```markdown
- deploy notes
  ```query
  text: deploy
  kind: journal
  since: 7d
  ```
```

## Done this week (for a review)

```markdown
- shipped
  ```query
  status: done
  kind: journal
  since: 7d
  sort: page
  ```
```

## Follow-ups owned by someone

```markdown
- follow-ups
  ```query
  status: open
  tag: fup
  prop: owner
  sort: page
  ```
```

## Open work, minus the parking lot

```markdown
- work
  ```query
  status: todo
  tag: work
  not-tag: research
  not-tag: future
  not-tag: someday
  sort: page, status
  limit: 100
  ```
```

## Error messages

| You see | Cause | Fix |
|---|---|---|
| `unknown key: 'tags'` | the key is `tag` | use the singular |
| `status must be 'todo', 'doing', 'done', or 'open'` | uppercase or typo | lowercase, one of four |
| `expected 'key: value'` | a line without a colon | add the colon, or start the line with `#` |
| `tag 'research # parked' contains ' '` | trailing comment | own-line comment |
| `prop 'status:' has no value` | dangling colon | drop the colon |
| `unknown key: 'not-sort'` | `sort` and `limit` have no negative | remove the line |
| `(0 blocks)` | every line ANDs and nothing matched | remove lines until results appear |

## Page-level equivalents

| Goal | Command |
|---|---|
| All person pages | `outl query --prop type=person` |
| Journals only | `outl query --kind journal` |
| Pages under a tag, not parked | `outl query --tag project --not-tag someday` |
| Pages with a status field | `outl query --prop status` |
