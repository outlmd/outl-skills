# Examples

Complete pages. Each file below was dropped into a fresh outl workspace, ingested, and rendered back with a real build. They came back byte for byte identical (properties are already in the alphabetical order outl writes). `scripts/validate.sh` in this repository repeats that check.

### pages/project-x.md

```markdown
alias:: PX
status:: active
title:: Project X
type:: project

- objective #okr
  owner:: [[@Jane Doe]]
  priority:: high
  - metric: 30% lower cost
  - deadline: [[2026-06-30]]
- risks
  - depends on [[Vendor Y]] #risk
  - TODO ask [[@Sam Lee]] for the vendor timeline
- decisions
  - ==keep the old queue until March== #decision
  - > "we will not migrate before the audit" (the steering group)
```

### pages/jane-doe.md

```markdown
alias:: Jane
title:: Jane Doe
type:: person

- works on [[Project X]]
- prefers async updates
```

### journals/2026-11-27.md

```markdown
-
- standup notes
  - DONE ship the sync fix #work
  - DOING review [[Project X]] plan
  - TODO [[@Jane Doe]] send the budget by [[2026-11-30]]
    due:: 2026-11-30
    remind:: 9am
- met [[@Sam Lee]] about the vendor
```

### pages/task-states.md

```markdown
title:: Task states

- TODO write the RFC
- DOING ship the parser
- DONE read the paper
- [ ] checkbox spelling of TODO
- [/] checkbox spelling of DOING
- [x] checkbox spelling of DONE
```

### pages/inline-syntax.md

```markdown
title:: Inline syntax

- link to [[Project X]] and to the day [[2026-11-27]]
- nested tag #os/linux/debian and a nested page [[programming-language/rust]]
- mention [[@Jane Doe]]
- external [outl](https://outl.app) link
- highlight ==this decision== and shortcode :tada:
- **bold**, *italic*, ~~strike~~ and `code`
- the same page embedded: ![[Project X]]
- identifiers stay plain: chamados_chat and inc_lag1
```

### pages/multi-line.md

```markdown
title:: Multi line

- first line of the block
  second line of the same block
  third line
- next block
```

### pages/code-and-query.md

````markdown
title:: Code and query

- a snippet
  ```python
  # kept verbatim: no - bullets, no key:: value, no [[links]] are read in here
  print("hello")
  ```
- open work
  ```query
  status: todo
  not-tag: someday
  sort: page
  ```
````
