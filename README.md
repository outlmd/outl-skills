# outl-skills

Skills that teach an agent how to read and write an [outl](https://outl.app) workspace.

[outl](https://outl.app) is a local-first outliner. Your notes are plain Markdown in a folder you own, and devices sync with each other. Docs: [outl.app/docs](https://outl.app/docs).

The skills follow the [Agent Skills specification](https://agentskills.io/specification). They work in any host that loads skills from this repository.

## Skills

| Skill | What it teaches | When it triggers |
| --- | --- | --- |
| [outl-markdown](plugins/outl/skills/outl-markdown) | The outl Markdown dialect: bullets, `key:: value` properties, `TODO`/`DOING`/`DONE`, `[[page]]` links, `#tags`, `[[@person]]` mentions, block references and embeds | When reading or writing `.md` pages or journals, or when composing block text for the CLI or MCP |
| [outl-query](plugins/outl/skills/outl-query) | `query` fences (`status`, `tag`, `prop`, `kind`, `since`, `text`, `sort`, `limit`, and the `not-` forms) and the page-level `outl query` | When the user wants a live task list, a tagged rollup, a standup or review, or mentions a query block |
| [outl-cli](plugins/outl/skills/outl-cli) | The `outl` command line, the `{ok,data,error}` JSON envelope, exit codes and safe write habits | When the user wants to search or edit notes from the terminal, or mentions `outl page`, `outl block`, `outl daily`, `outl search` or `outl capture` |
| [outl-mcp](plugins/outl/skills/outl-mcp) | `outl mcp serve` and the stable `outl_*` tool set: setup, naming, read-before-write, composite writes and errors | When MCP tools are available, when wiring outl into a host, or when a task needs structured edits |
| [outl-journal](plugins/outl/skills/outl-journal) | Daily journals: `capture` versus `daily append`, reading a day or a week, standups, and linking people, projects and dates | When the user mentions the journal, today's notes, a standup, a weekly review, or what happened on a given day |
| [outl-structured-notes](plugins/outl/skills/outl-structured-notes) | Nested blocks with one idea each, markers so a rerun does not duplicate, and a read-back check. Includes `scripts/outl-append-once.py` | When recording a meeting, a summary, a digest or any recurring note, or when the user says not to flatten or duplicate |
| [outl-import](plugins/outl/skills/outl-import) | Migrating a Roam, Logseq or Obsidian graph with `outl import` | When the user wants to import or convert an existing graph |
| [outl-workspace-health](plugins/outl/skills/outl-workspace-health) | `doctor`, `reconcile`, `recover`, `compact`, `backup`, trash, sync and device identity | When a write is refused, a page looks short or out of date, devices do not converge, or the user asks to check, repair or restore a workspace |

## Install

The Markdown and query skills only describe formats, so they also work in chat. The CLI, MCP, import and health skills call the `outl` binary, which has to be installed on the machine that runs the agent. Install it from the [getting started](https://outl.app/docs/getting-started) guide, then run `outl --version`.

### Claude Code

```sh
claude plugin marketplace add outlmd/outl-skills
claude plugin install outl@outl-skills
```

From inside a Claude Code session:

```sh
/plugin marketplace add outlmd/outl-skills
/plugin install outl@outl-skills
```

To pick up new skills later: `claude plugin update outl@outl-skills`.

### Codex / ChatGPT

On OpenAI hosts the `outl` plugin also declares a local MCP server. `scripts/outl-mcp` starts `outl mcp serve` on your computer, so the `outl` binary has to be installed there.

The plugin is not in the OpenAI plugin directory yet. Until it is, install it from this repository's marketplace, `.agents/plugins/marketplace.json`:

```sh
codex plugin marketplace add outlmd/outl-skills
```

Then install the `outl` plugin from the plugin directory in Codex.

In the OpenAI plugin directory it will show as "Desktop only": it installs from the ChatGPT desktop app, runs in local threads, and needs the `outl` binary on that computer.

The server opens the workspace in `OUTL_WORKSPACE`, or the one you last opened in the outl app. If you never opened one there, it finds no workspace, so set `OUTL_WORKSPACE` to your notes folder. Set it too if you use more than one workspace, because the last one can change under you. Desktop apps do not read your shell `PATH`, so `scripts/outl-mcp` also looks in the Homebrew, Nix profile and `~/.local/bin` locations. Set `OUTL_BIN` to use another binary.

### Cursor

There is no Cursor Marketplace listing yet. Install with [npx skills](https://github.com/vercel-labs/skills), which can copy the skills into Cursor:

```sh
npx skills add https://github.com/outlmd/outl-skills
```

### Antigravity

```sh
agy plugin install https://github.com/outlmd/outl-skills
```

### Gemini CLI

Gemini CLI installs from the latest GitHub release. That release must attach exactly one file, `outl-gemini.tar.gz` (the `Gemini release archive` workflow builds it, with `gemini-extension.json` at the root). After the first release exists:

```sh
gemini extensions install https://github.com/outlmd/outl-skills
```

### OpenCode and other agents

```sh
npx skills add https://github.com/outlmd/outl-skills
```

The command asks which agents to install into.

To install by hand, copy the folders in `plugins/outl/skills/` into your agent's skills folder, for example `~/.config/opencode/skills/` for OpenCode or `~/.copilot/skills/` for GitHub Copilot.

To let an agent edit your notes through MCP, register the server once with an absolute workspace path:

```sh
claude mcp add outl --scope user -- outl --workspace /Users/you/notes mcp serve
```

The `outl-mcp` skill covers other hosts.

### Grok

Grok Build, xAI's terminal coding agent, loads skills natively:

```sh
grok plugin marketplace add outlmd/outl-skills
grok plugin install outl --trust
```

These commands follow the official Grok marketplace syntax but have not been run against a live Grok Build install. A copy fallback and the MCP setup are in [docs/grok.md](docs/grok.md). Grok on grok.com and in the Grok apps has no documented Agent Skills loader, and a custom connector there cannot use stdio `outl mcp serve`. Details are on the same page.

### Grok Bot

Grok Bot is a separate product from Grok. In a one-to-one chat, ask the Bot to save each skill as a private skill, linking the `SKILL.md` on GitHub. The steps, the skill links and the MCP limits are in [docs/grok-bot.md](docs/grok-bot.md).

## outl-memory plugin

`outl-memory` makes a local outl workspace the persistent memory of a coding agent. The agent recalls saved decisions, preferences and conventions at the start of a task, and saves new ones as blocks on plain Markdown pages you own. No account, no API key, no network. It uses the `outl mcp serve` server and the `outl` CLI you already have.

Install it next to, or instead of, the `outl` plugin:

| Host | Install | Notes |
| --- | --- | --- |
| Claude Code | `claude plugin marketplace add outlmd/outl-skills`, then `claude plugin install outl-memory@outl-skills` | Skill, MCP server and hooks |
| Codex | `codex plugin marketplace add outlmd/outl-skills`, then install `outl-memory` | Skill and MCP server, no hooks (Codex does not wire hooks from plugins) |
| Grok Build | `grok plugin install outl-memory --trust` | Skill, MCP server and hooks. Not run against a live install |

Setting: `workspace`, optional. Empty by default, and then outl opens the workspace you used last. The `outl-mcp` skill advises always passing `--workspace`, because the last workspace can change under you. Set it if you use more than one. The plugin passes it to the server as `OUTL_MEMORY_WORKSPACE`.

Page layout: one page per scope, `agent-memory-global` for what holds across projects and `agent-memory-<project>` for one codebase. One memory is one top-level block, `#memory #memory/<type> <sentence> [[YYYY-MM-DD]]`, with detail in child blocks.

Hooks (Claude Code and Grok Build): `sessionStart` adds the live memories to the context, `preCompact` reminds the agent to save before the context is summarised, and `stop` asks once at the end of a loop to save. The `stop` reminder is off by default because it adds a turn to every loop. Turn it on with the `save_reminder` setting or `OUTL_MEMORY_SAVE_REMINDER=1`. The hooks read with `outl page get`, never write, and need `python3`. Without it, or without outl, they print `{}` and do nothing.

Privacy: the plugin makes no network call. Recalled memory enters the conversation and is processed by the model you use. The skill never saves secrets.

More in [plugins/outl-memory](plugins/outl-memory/README.md).

## Quick example

Ask the agent:

> Add a TODO on today's journal: Jane Doe should send the Project X budget by 30 November 2026.

The agent appends one block, for example with `outl daily append --text "TODO [[@Jane Doe]] send the budget by [[2026-11-30]]"`, then sets the block properties. This is a validated example from `outl-markdown`:

```markdown
- TODO [[@Jane Doe]] send the budget by [[2026-11-30]]
  due:: 2026-11-30
  remind:: 9am
```

`[[@Jane Doe]]` is the mention form for a page titled `Jane Doe` with `type:: person`. The date in the block text is an ISO journal link, `[[2026-11-30]]`.

## Safety

- Read the page or journal before you write, and read it back after.
- One idea per block. Nest with two-space indented bullets. Do not fake a list inside a single block.
- Make appends idempotent: look for a marker or the same text first, and do not add a second copy. `outl-append-once.py` does this for the CLI.
- For an import, run a dry run first and read the report. Never run `outl import --force`.

## How the examples are checked

Every example page in `outl-markdown` is written into a fresh outl workspace, ingested by a real `outl` build and rendered back. It must come back byte for byte identical, with no parser warnings. Every `query` fence is run through outl's own query runtime. The CLI commands shown in `outl-cli` and `outl-structured-notes` are run against a scratch workspace. `scripts/validate.sh` repeats all of that:

```sh
OUTL_SRC=~/src/outl ./scripts/validate.sh     # with an outl checkout, also checks the query fences
./scripts/validate.sh                          # structure, manifests and examples only
```

## Contributing

Open a pull request on this repository. Do not invent outl syntax: add or change examples only if a real `outl` build accepts them. Run the script above before you send the PR.

Update a plugin version in every manifest with `./scripts/bump.sh patch`, or `./scripts/bump.sh outl-memory patch` for the memory plugin. The script also accepts `major`, `minor`, or an explicit version like `0.2.0`.

Build the ZIP for the OpenAI plugin directory with `./scripts/package-openai.sh`. It writes `dist/outl-openai-<version>.zip`, with `plugin.json` and `mcp.json` at the root and no other host's manifest. `scripts/validate.sh` builds it too and checks the listing limits.

Gemini CLI reads the latest GitHub release. Publish a release tagged with the version number (for example `0.1.0`). The workflow attaches `outl-gemini.tar.gz`. Do not attach any other file to that release.

## License

[MIT](LICENSE). Copyright (c) 2026 Avelino. The same license as outl.
