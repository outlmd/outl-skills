#!/usr/bin/env python3
"""Write every `### pages/x.md` / `### journals/x.md` example from a Markdown file into a workspace.

    extract-examples.py EXAMPLES.md WORKSPACE_DIR

The example sits in the first fenced block after the heading. The fence may be three or
more backticks, so an example can contain a fenced block of its own.
"""
import re, sys, pathlib

src, ws = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
text = src.read_text()
pat = re.compile(r"^### ((?:pages|journals)/[\w./-]+\.md)\n\n(`{3,})markdown\n(.*?)\n?\2\n", re.S | re.M)
n = 0
for m in pat.finditer(text):
    rel, body = m.group(1), m.group(3) + "\n"
    out = ws / rel
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(body)
    print(rel)
    n += 1
if not n:
    sys.exit("no examples found in %s" % src)
