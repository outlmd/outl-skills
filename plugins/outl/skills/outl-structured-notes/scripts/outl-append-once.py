#!/usr/bin/env python3
"""Append a nested tree to an outl page or journal exactly once.

    outl-append-once.py -w ~/notes --date 2026-11-27 --marker source-msg=8f31c2 --tree note.json
    outl-append-once.py -w ~/notes --page ideas       --marker digest=20261127  --tree -
    outl-append-once.py -w ~/notes --page ideas --parent-id <block-id> --marker k=v --tree note.json

The tree is JSON: {"text": "title", "props": {"key": "value"}, "children": [...]}
A child may also be a plain string. Properties are set with `outl block prop set`
after the write, because a child block whose text is `key:: value` is not a property.

Steps:
  1. take an exclusive lock so only one writer runs at a time on this workspace
  2. look for a block carrying the marker property anywhere on the target page
  3. if found, report status "exists" and write nothing
  4. otherwise append the whole tree in one `block append-tree` call
  5. set the marker and the other properties on the ids the write returned
  6. read the tree back and compare text and child counts at every level

Exit 0 on created or exists, 1 on a failed check or outl error. Stdlib only.
"""
import argparse, fcntl, hashlib, json, os, re, subprocess, sys, tempfile


def run(cmd, stdin=None):
    p = subprocess.run(cmd, input=stdin, capture_output=True, text=True)
    try:
        out = json.loads(p.stdout)
    except ValueError:
        raise SystemExit("outl failed (%s): %s" % (" ".join(cmd[:6]), (p.stderr or p.stdout).strip()))
    if not out.get("ok"):
        e = out.get("error") or {}
        raise SystemExit("outl error %s: %s" % (e.get("code"), e.get("message")))
    return out["data"]


def norm(n):
    if isinstance(n, str):
        n = {"text": n}
    return {"text": n["text"], "props": n.get("props") or {},
            "children": [norm(c) for c in n.get("children") or []]}


def wire(n):
    return {"text": n["text"], "children": [wire(c) for c in n["children"]]}


def find_marker(nodes, key, value):
    for n in nodes:
        for k, v in n.get("properties") or []:
            if k == key and v == value:
                return n["id"]
        hit = find_marker(n.get("children") or [], key, value)
        if hit:
            return hit
    return None


def set_props(outl, spec, written):
    for k, v in spec["props"].items():
        run(outl + ["block", "prop", "set", written["id"], "%s=%s" % (k, v), "--json"])
    for s, w in zip(spec["children"], written.get("children") or []):
        set_props(outl, s, w)


TASK = re.compile(r"^(TODO|DOING|DONE) ")


def check(spec, got, path="root"):
    probs = []
    want = spec["text"]
    m = TASK.match(want)
    text = got["text"]
    if m:
        if got.get("todo") != m.group(1):
            probs.append("%s: expected task state %s, got %s" % (path, m.group(1), got.get("todo")))
        want = want[m.end():]
    if text != want:
        probs.append("%s: text %r != %r" % (path, text, want))
    kids = got.get("children") or []
    if len(kids) != len(spec["children"]):
        probs.append("%s: %d children, expected %d" % (path, len(kids), len(spec["children"])))
    else:
        for i, (s, g) in enumerate(zip(spec["children"], kids)):
            probs += check(s, g, "%s/%d" % (path, i))
    if "properties" in got:  # a tree read returns descendants' properties, but not the root's own
        have = dict((p[0], p[1]) for p in got["properties"])
        for k, v in spec["props"].items():
            if have.get(k) != v:
                probs.append("%s: property %s = %r, expected %r" % (path, k, have.get(k), v))
    return probs


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("-w", "--workspace", required=True)
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--page"); g.add_argument("--date")
    ap.add_argument("--parent-id", help="append under this block instead of the page root")
    ap.add_argument("--marker", required=True, help="key=value stored as a property on the root block")
    ap.add_argument("--tree", required=True, help="JSON file, or - for stdin")
    ap.add_argument("--outl", default="outl", help="path to the outl binary")
    a = ap.parse_args()

    key, _, value = a.marker.partition("=")
    if not key or not value:
        raise SystemExit("--marker needs key=value with a non-empty value")
    spec = norm(json.load(sys.stdin if a.tree == "-" else open(a.tree)))
    spec["props"][key] = value
    if re.search(r"[\r\n]", spec["text"]):
        raise SystemExit("the title block must not contain a newline")

    outl = [a.outl, "-w", a.workspace]
    ws = os.path.realpath(os.path.expanduser(a.workspace))
    lockp = os.path.join(tempfile.gettempdir(), "outl-write-%s.lock" % hashlib.sha1(ws.encode()).hexdigest()[:12])
    with open(lockp, "a+") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)  # one writer at a time; waits for the others
        page = a.page
        if a.date:
            day = run(outl + ["daily", "get", a.date, "--json"])
            page = day["meta"]["slug"]
        data = run(outl + ["page", "get", page, "--json"])
        hit = find_marker(data["outline"], key, value)
        if hit:
            print(json.dumps({"status": "exists", "id": hit, "page": page}))
            return
        cmd = outl + ["block", "append-tree", "--tree", "-", "--json"]
        cmd += ["--parent", a.parent_id] if a.parent_id else ["--page", page]
        written = run(cmd, stdin=json.dumps(wire(spec)))["tree"]
        set_props(outl, spec, written)
        got = run(outl + ["block", "tree", written["id"], "--json"])
        got = got.get("tree") or got
        probs = check(spec, got)
        have = dict((p["key"], p["value"]) for p in run(outl + ["block", "prop", "list", written["id"], "--json"])["properties"])
        for k, v in spec["props"].items():
            if have.get(k) != v:
                probs.append("root: property %s = %r, expected %r" % (k, have.get(k), v))
        if probs:
            print(json.dumps({"status": "mismatch", "id": written["id"], "problems": probs}), file=sys.stderr)
            sys.exit(1)
        print(json.dumps({"status": "created", "id": written["id"], "page": page}))


if __name__ == "__main__":
    main()
