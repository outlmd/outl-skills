# outl-memory

Makes a local [outl](https://outl.app) workspace the persistent memory of a coding agent. Decisions, preferences, conventions and learnings are saved as blocks on plain Markdown pages you own, and recalled at the start of a task. No account, no API key, no network.

## Install

In Claude Code, run:

```
/plugin marketplace add outlmd/outl-skills
/plugin install outl-memory@outl-skills
```

In Codex, run `codex plugin marketplace add outlmd/outl-skills` and install outl-memory from the plugin directory. Codex gets the skill and the MCP server. It does not wire hooks from plugins, so there is no session recall or reminder there: ask the agent to check its memory. If the server does not show up in `codex mcp list`, register it once with `codex mcp add outl -- outl mcp serve`.

In Grok Build, run `grok plugin marketplace add outlmd/outl-skills` and `grok plugin install outl-memory --trust`. These commands have not been run against a live install.

Other agents can copy `skills/outl-memory` and register `outl mcp serve` by hand. See the `outl-mcp` skill of the `outl` plugin.

## Requirements

The `outl` binary on the machine that runs the agent, from https://outl.app/docs/getting-started. Set `OUTL_BIN` to use a binary that is not on `PATH`. The session hooks also need `python3`. Without it they do nothing.

## Components

- Skill `outl-memory`: the page layout, how to recall, save, supersede and forget.
- MCP server `outl`: `scripts/outl-memory-mcp` runs `outl mcp serve`. It adds `--workspace` only when you set a workspace.
- MCP config, one file per host because each expands a different root variable: `claude-mcp.json` (Claude Code), `cursor-mcp.json` (Cursor and Grok Build), `mcp.json` (Agent Plugins, used by Codex). Codex has no plugin settings, so it only honours `OUTL_MEMORY_WORKSPACE` from its environment.
- Rule `rules/outl-memory.mdc`: always on, four lines.
- Hooks, for Claude Code and for Cursor or Grok Build, running the same scripts:

| Hook           | What it does                                                                                                                                                        |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `sessionStart` | Reads the global page and the project page with `outl page get`, drops superseded memories, and adds the rest to the context, capped at 4000 characters. Read only. |
| `preCompact`   | Reminds the agent to keep durable decisions so they can be saved. Claude Code uses the text as compaction instructions.                                             |
| `stop`         | Off by default. Asks the agent once to save durable memories.                                                                                                       |

All hooks fail open: on any problem they print `{}` and exit 0.

## Settings

All optional.

| Setting         | Meaning                                                                                                                                     |
| --------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| `workspace`     | Absolute path of the workspace. Empty means outl opens the workspace you used last, which may not be the one you expect. Set it to be sure. |
| `context_chars` | Size cap for the session context. Default 4000. Environment: `OUTL_MEMORY_CONTEXT_CHARS`.                                                   |
| `save_reminder` | Turns the `stop` reminder on. Environment: `OUTL_MEMORY_SAVE_REMINDER=1`.                                                                   |

The `stop` reminder adds one turn at the end of every loop, which costs time and tokens, so it is off. When on, it fires only on the first stop of a loop (`loop_count` 0 in Cursor and Grok Build, `stop_hook_active` false in Claude Code).

## Pages

| Scope   | Slug                     | Title                    |
| ------- | ------------------------ | ------------------------ |
| Global  | `agent-memory-global`    | `agent-memory/global`    |
| Project | `agent-memory-<project>` | `agent-memory/<project>` |

`<project>` is the kebab-case name of the `origin` remote repo, or of the folder when there is no remote. One memory is one top-level block:

```markdown
- #memory #memory/decision Use squash merges on main [[2026-12-17]]
  memory-source:: review thread on the release branch
  - Keeps the history linear
```

Types are `decision`, `preference`, `convention`, `learning` and `fact`. A replaced memory gets `memory-status:: superseded` and a child `superseded by ((blk-xxxxxx))`. You can open, edit, link and delete these pages in outl, and edits sync to your other devices.

## Privacy

Everything stays in your workspace and on your devices. The plugin makes no network call. Memory that the agent recalls enters the conversation, and is processed by the model you use. The skill never saves secrets, even when asked.

Source: https://github.com/outlmd/outl-skills
