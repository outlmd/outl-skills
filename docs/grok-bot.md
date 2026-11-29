# Use outl-skills in Grok Bot

Grok Bot is AI teammates on a persistent cloud computer ([overview](https://docs.x.ai/grok-bot/overview)). It is not the same product as Grok on grok.com or in the Grok mobile apps ([FAQ](https://docs.x.ai/grok/faq)), and it is not Grok Build, the terminal agent. For those, see [grok.md](grok.md).

## Save the skills

A skill is a reusable set of instructions for how to do a task. Skills are available across all of your Bots ([skills, routines and automations](https://docs.x.ai/grok-bot/skills-routines-and-automations)). You can ask the Bot to save a skill from written instructions, for example:

> Save the process we just used as a skill called "Weekly account health."

For this pack, open a one-to-one chat and ask the Bot to save each skill as a private skill. Paste the `SKILL.md` or link the GitHub file, and include the sibling `references/` or `scripts/` files when the skill has them. This matters most for `outl-structured-notes`, which ships `scripts/outl-append-once.py`.

Example (adapted from the official wording, not an official template for this pack):

> Save this as a private skill called outl-markdown. Use the SKILL.md at https://github.com/outlmd/outl-skills/blob/main/plugins/outl/skills/outl-markdown/SKILL.md and the files in the references folder next to it.

The eight skills:

- outl-markdown: https://github.com/outlmd/outl-skills/blob/main/plugins/outl/skills/outl-markdown/SKILL.md
- outl-query: https://github.com/outlmd/outl-skills/blob/main/plugins/outl/skills/outl-query/SKILL.md
- outl-cli: https://github.com/outlmd/outl-skills/blob/main/plugins/outl/skills/outl-cli/SKILL.md
- outl-mcp: https://github.com/outlmd/outl-skills/blob/main/plugins/outl/skills/outl-mcp/SKILL.md
- outl-journal: https://github.com/outlmd/outl-skills/blob/main/plugins/outl/skills/outl-journal/SKILL.md
- outl-structured-notes: https://github.com/outlmd/outl-skills/blob/main/plugins/outl/skills/outl-structured-notes/SKILL.md
- outl-import: https://github.com/outlmd/outl-skills/blob/main/plugins/outl/skills/outl-import/SKILL.md
- outl-workspace-health: https://github.com/outlmd/outl-skills/blob/main/plugins/outl/skills/outl-workspace-health/SKILL.md

## Use a skill

Ask the Bot for the skill by name, for example:

> Use outl-journal and add a TODO on today's journal.

Private skills are one library shared by all of your Bots. If the Bot cannot find a private skill, open Connect apps in the sidebar, select the connected count next to the title, and enable it for the current Bot under Private skills.

## MCP

A Bot can add an MCP server that is not in the catalog, by URL or by a command that runs on its computer ([computer and apps](https://docs.x.ai/grok-bot/computer-and-apps)). A server started by a command is available to your other Bots too.

In the desktop app, open Connect apps, then Add a custom connector at the bottom. Enter a Name, then pick a Type:

- Remote HTTPS takes a Server URL, with optional HTTP headers and OAuth.
- Command takes a Command and its Arguments. Choose Add plugin to save it.

You can also ask in chat. For outl:

> Add a custom MCP server named outl. Use the Command type. The command is outl. The arguments are --workspace /absolute/path/to/notes mcp serve.

Constraints, all from official sources:

- A command connector runs on the Bot's cloud computer, which the docs say is separate from the Mac or Windows computer in front of you ("Your local computer is separate"). The `outl` binary and the workspace path have to exist on that cloud computer. Notes that live only on your laptop are not visible there unless you have put them there.
- Remote HTTPS does not work with stock `outl mcp serve`. The [outl MCP docs](https://outl.app/docs/mcp) describe stdio only, with no documented HTTP or SSE URL.
- The Markdown and query skills still help in chat when MCP is not connected. The CLI, MCP, import and health skills need the `outl` binary on the machine that runs the agent.

More: [how Grok Bot works](https://docs.x.ai/grok-bot/how-grok-bot-works).
