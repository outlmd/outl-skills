# outl

Skills for working with outl workspaces: the outl Markdown dialect, block queries, the CLI, the MCP server, journals, structured notes, import and workspace health. Product docs: [outl.app/docs](https://outl.app/docs).

## Install

In Claude Code, run:

```
/plugin marketplace add outlmd/outl-skills
/plugin install outl@outl-skills
```

In Codex, run `codex plugin marketplace add outlmd/outl-skills` and install outl from the plugin directory. In the OpenAI plugin directory the plugin is "Desktop only" and needs the `outl` binary installed.

In Antigravity, run `agy plugin install https://github.com/outlmd/outl-skills`.

In Grok Build, run `grok plugin marketplace add outlmd/outl-skills` and `grok plugin install outl --trust`. These commands have not been run against a live install; see [docs/grok.md](../../docs/grok.md).

In Grok Bot, ask the Bot to save each skill as a private skill; see [docs/grok-bot.md](../../docs/grok-bot.md).

For GitHub Copilot, OpenCode, Cursor and other agents, run `npx skills add https://github.com/outlmd/outl-skills`.

## Requirements

The CLI, MCP, import and health skills run the `outl` command, which must be installed on the machine that runs the agent. See https://github.com/outlmd/outl#install. They need a host that can run local commands, such as Claude Code, Codex or Cursor.

The Markdown and query skills only describe file formats, so they also work in chat.

None of the tools is bundled. When `outl` is missing, the skills tell you how to install it instead of guessing a package name.

## Included skills

- outl-markdown: blocks, properties, tasks, links, mentions, block references and embeds.
- outl-query: live ` ```query ` blocks and page-level queries.
- outl-cli: the `outl` command line, with safe write habits.
- outl-mcp: the MCP server tools, setup and safety.
- outl-journal: daily journals, capture, standups and reviews.
- outl-structured-notes: nested, idempotent, verified writes.
- outl-import: Roam, Logseq and Obsidian migration.
- outl-workspace-health: doctor, reconcile, recover, backup, sync and device identity.

## Scope

In Claude Code and Gemini CLI this plugin loads skills only. In Codex, Cursor and Grok Build it also declares one MCP server, `outl`: `scripts/outl-mcp` runs `outl mcp serve` on your computer, with the workspace in `OUTL_WORKSPACE`, or the one you last opened in the outl app. Set `OUTL_WORKSPACE` if you never opened one there or use more than one. Other hosts that read an Agent Plugins `mcp.json` may start it too. There are no hooks. Using it can bring note content you ask about into the conversation, and that content is processed by the AI model you use, not only on your computer. The skills never ask an agent to run `outl import --force`, `outl peer`, `outl doctor --repair` or any `--confirm` command without your say.

Source: https://github.com/outlmd/outl-skills
