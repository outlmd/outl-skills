# Use outl-skills in Grok

"Grok" covers more than one product. This page covers two of them: Grok Build, the terminal coding agent, and Grok on grok.com and in the iOS and Android apps. For Grok Bot, a separate product, see [grok-bot.md](grok-bot.md).

## Grok Build (native skills)

Grok Build is xAI's coding agent for the terminal. It loads Agent Skills (`SKILL.md` folders), plugins, marketplaces and stdio MCP servers, so this is the first-class path for this pack. Docs: [docs.x.ai/build/overview](https://docs.x.ai/build/overview).

### Install Grok Build

```sh
curl -fsSL https://x.ai/cli/install.sh | bash
```

On Windows, the official docs show `irm https://x.ai/cli/install.ps1 | iex`. Then `cd` into a project and run `grok`. Sign in with the browser on your own machine, with `grok login --device-auth` over SSH, or with `XAI_API_KEY` for scripts.

The skills that call the CLI, MCP, import and health tools need the `outl` binary on the machine that runs Grok Build. Install it from the [getting started](https://outl.app/docs/getting-started) guide, then run `outl --version`.

### Install the skills from the marketplace

```sh
grok plugin marketplace add outlmd/outl-skills
grok plugin install outl --trust
```

Then start a new `grok` session, or press `r` in the Plugins tab, and run `grok inspect` to confirm the eight skills are listed.

Not verified: these commands follow the official Grok marketplace syntax ([plugins guide](https://github.com/xai-org/grok-build/blob/main/crates/codegen/xai-grok-pager/docs/user-guide/09-plugins.md), [skills, plugins and marketplaces](https://docs.x.ai/build/features/skills-plugins-marketplaces), [CLI reference](https://docs.x.ai/build/cli/reference)) and this repository's existing `.claude-plugin/marketplace.json` (marketplace `outl-skills`, plugin `outl`). Grok reads `.grok-plugin/marketplace.json` and also accepts the `.claude-plugin/` equivalent. They have not been run end to end against a live Grok Build install in this documentation work. If the install fails, use the copy fallback below.

### Copy fallback

This follows the documented skill discovery paths.

```sh
git clone https://github.com/outlmd/outl-skills.git
mkdir -p ~/.grok/skills
cp -R outl-skills/plugins/outl/skills/* ~/.grok/skills/
```

For one repository only, copy into `.grok/skills/` at that repository root instead of `~/.grok/skills/`. Copy the whole skill folders, not just `SKILL.md`, so `references/` and `scripts/` (including `outl-append-once.py`) travel with the skill.

### Where Grok looks for skills

Grok discovers `SKILL.md` folders from, among other places:

- `./.grok/skills/`, walked up to the repository root
- `~/.grok/skills/`
- the `skills/` directory of any enabled plugin
- extra paths under `[skills] paths` in `~/.grok/config.toml`
- Claude Code skill locations, with no extra setup
- `~/.agents/skills/`

See the [skills user guide](https://github.com/xai-org/grok-build/blob/main/crates/codegen/xai-grok-pager/docs/user-guide/08-skills.md). A skill is a directory containing `SKILL.md`. User-invocable skills appear as slash commands, for example `/outl-markdown`. `grok inspect` (and `grok inspect --json`) lists the skills, plugins and MCP servers discovered for the current directory.

### Already using Claude Code?

If you installed the pack there (`claude plugin marketplace add outlmd/outl-skills` and `claude plugin install outl@outl-skills`), Grok Build is documented to read Claude Code marketplaces, plugins and skills with no extra setup. Run `grok inspect` to confirm.

### MCP in Grok Build

`outl mcp serve` is a stdio MCP server inside the outl binary. See [outl.app/docs/mcp](https://outl.app/docs/mcp) and the `outl-mcp` skill. Grok Build supports local stdio servers ([MCP docs](https://docs.x.ai/build/features/mcp-servers)). Register it with an absolute workspace path:

```sh
grok mcp add outl -- outl --workspace /Users/you/notes mcp serve
grok mcp list
```

The `--` before `outl` is required so Grok does not swallow `--workspace`. The same reason applies to `claude mcp add` in the README.

The same server in `config.toml`, which does not need that `--` token:

```toml
[mcp_servers.outl]
command = "outl"
args = ["--workspace", "/Users/you/notes", "mcp", "serve"]
```

Always pass `--workspace`. Without it, outl opens whatever workspace you last used in any outl client. Grok Build usually inherits your shell PATH. If it cannot find `outl`, put the absolute path of the binary in `command`. `grok mcp doctor` diagnoses configuration and connectivity.

## Grok on grok.com and in the iOS and Android apps

This is a chat assistant ([overview](https://docs.x.ai/grok/overview)). The overview lists chat, image and video, voice, file uploads and connectors. The official docs do not describe Agent Skills, `SKILL.md` loading, a skills folder or a plugin marketplace for it. grok.com is not documented as loading Agent Skills from disk, so there is no install step for this pack.

### Attach the files to a chat

The closest official path is a file upload ([FAQ: how do I upload files to Grok](https://docs.x.ai/grok/faq)). In any chat, use the + icon, or drag and drop on the web. You can add several files in one message.

Attach the `SKILL.md` files you need, plus the sibling `references/` or `scripts/` files for `outl-structured-notes`, `outl-markdown`, `outl-query`, `outl-cli`, `outl-mcp` and `outl-journal`. This gives Grok that chat's context only. It is not a persistent skill install.

### Projects

The FAQ mentions Projects as a grok.com feature. The official docs do not explain what a Project holds, and do not describe Projects as an Agent Skills host. This pack has no Project install steps.

### Custom MCP connectors

grok.com supports custom MCP connectors ([connectors](https://docs.x.ai/grok/connectors)): go to grok.com/connectors, click New Connector, select Custom, enter the MCP server URL and complete any authentication. The server must be reachable over the public internet. Localhost and private addresses are not enough.

This does not work with stock `outl mcp serve`. The [outl MCP docs](https://outl.app/docs/mcp) describe a JSON-RPC 2.0 loop over stdio only. There is no documented HTTP or SSE transport and no public MCP URL, so a grok.com custom connector cannot point at `outl mcp serve` today.
