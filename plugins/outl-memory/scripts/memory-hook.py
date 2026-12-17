#!/usr/bin/env python3
"""Helper for the outl-memory hook scripts. Standard library only, never writes anywhere.

    memory-hook.py dir < hook-input.json
        print the first workspace root (Cursor, Grok Build) or cwd (Claude Code) from the hook input
    memory-hook.py stop <cursor|claude> < hook-input.json
        exit 0 when a save reminder may fire now, 1 when it must stay quiet
    memory-hook.py render <cursor|claude> <max-chars> <label=file>...
        read `outl page get --json` replies, drop superseded memories, print the hook output JSON

Every failure ends in `{}` or a quiet exit status, so a hook never blocks the session.
"""

import json
import sys

SKILL_LINE = (
    "Use the outl-memory skill to recall more and to save durable decisions, "
    "preferences, conventions and learnings. Never save secrets."
)
TRUNCATED = "(older memories left out, read the page with outl_page_get)"


def load(fp):
    try:
        data = json.load(fp)
    except ValueError:
        return {}
    return data if isinstance(data, dict) else {}


def hook_dir(data):
    for root in data.get("workspace_roots") or []:
        path = root.get("path") if isinstance(root, dict) else root
        if isinstance(path, str) and path:
            return path
    cwd = data.get("cwd")
    return cwd if isinstance(cwd, str) else ""


def should_stop_remind(host, data):
    if host == "claude":
        return not data.get("stop_hook_active")
    return data.get("loop_count") == 0


def prop_pairs(block):
    props = block.get("properties") or []
    if isinstance(props, dict):
        return list(props.items())
    pairs = []
    for p in props:
        if isinstance(p, (list, tuple)) and len(p) == 2:
            pairs.append((p[0], p[1]))
        elif isinstance(p, dict):
            pairs.append((p.get("key"), p.get("value")))
    return pairs


def superseded(block):
    return any(
        k == "memory-status" and str(v).strip().lower() == "superseded"
        for k, v in prop_pairs(block)
    )


def lines_for(block, depth=0):
    text = " ".join(str(block.get("text") or "").split())
    if not text:
        return []
    out = ["  " * depth + "- " + text]
    if depth < 1:
        for child in block.get("children") or []:
            out += lines_for(child, depth + 1)
    return out


def page_entries(path):
    try:
        with open(path) as fp:
            reply = json.load(fp)
    except (OSError, ValueError):
        return []
    if not isinstance(reply, dict) or not reply.get("ok"):
        return []
    outline = (reply.get("data") or {}).get("outline") or []
    entries = []
    for block in outline:
        if isinstance(block, dict) and not superseded(block):
            lines = lines_for(block)
            if lines:
                entries.append("\n".join(lines))
    return entries


def render(host, limit, specs):
    pages = []
    for spec in specs:
        label, _, path = spec.partition("=")
        entries = page_entries(path)
        if entries:
            pages.append([label, entries])
    if not pages:
        return {}

    def size(page):
        return len(page[0]) + 4 + sum(len(e) + 1 for e in page[1])

    dropped = False
    while sum(size(p) for p in pages) > limit:
        pages = [p for p in pages if p[1]]
        if not pages:
            return {}
        biggest = max(pages, key=size)
        if len(biggest[1]) == 1 and len(pages) == 1:
            break
        biggest[1].pop(0)
        dropped = True
    pages = [p for p in pages if p[1]]

    parts = [
        "Persistent memory from your outl workspace (superseded entries left out):"
    ]
    for label, entries in pages:
        parts.append("## " + label)
        parts += entries
    if dropped:
        parts.append(TRUNCATED)
    parts.append(SKILL_LINE)
    text = "\n".join(parts)
    if host == "claude":
        return {
            "hookSpecificOutput": {
                "hookEventName": "SessionStart",
                "additionalContext": text,
            }
        }
    return {"additional_context": text}


def main(argv):
    mode = argv[1] if len(argv) > 1 else ""
    if mode == "dir":
        print(hook_dir(load(sys.stdin)))
        return 0
    if mode == "stop" and len(argv) > 2:
        return 0 if should_stop_remind(argv[2], load(sys.stdin)) else 1
    if mode == "render" and len(argv) > 3:
        try:
            limit = int(argv[3])
        except ValueError:
            limit = 4000
        print(json.dumps(render(argv[2], max(limit, 200), argv[4:])))
        return 0
    return 2


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv))
    except Exception:
        # Stay quiet: render prints `{}` below, dir and stop must not print anything else.
        if len(sys.argv) > 1 and sys.argv[1] == "render":
            print("{}")
            sys.exit(0)
        sys.exit(1)
