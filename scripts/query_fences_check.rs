//! Parses every ```query fence in this repository with outl's real query runtime.
//!
//! Not part of the skills themselves. `scripts/validate.sh` copies this file into an outl
//! checkout (`$OUTL_SRC/crates/outl-exec/tests/`) and runs it, then removes it again.
//!
//!   OUTL_SKILLS_DIR=/path/to/outl-skills cargo test -p outl-exec --test skill_query_fences
#![cfg(feature = "lang-query")]

use std::path::{Path, PathBuf};

use outl_exec::{ExecContext, RuntimeRegistry};
use outl_md::index::WorkspaceIndex;
use tempfile::TempDir;

fn markdown_files(dir: &Path, out: &mut Vec<PathBuf>) {
    for entry in std::fs::read_dir(dir).unwrap() {
        let path = entry.unwrap().path();
        if path.is_dir() {
            if path.file_name().is_some_and(|n| n == ".git") {
                continue;
            }
            markdown_files(&path, out);
        } else if path.extension().is_some_and(|e| e == "md") {
            out.push(path);
        }
    }
}

/// Bodies of every fence whose info string is `query`, de-indented by the opener's indent.
fn query_fences(text: &str) -> Vec<(usize, String)> {
    let mut found = Vec::new();
    let mut lines = text.lines().enumerate();
    while let Some((i, line)) = lines.next() {
        let trimmed = line.trim_start();
        if trimmed.starts_with("```query") {
            let indent = line.len() - trimmed.len();
            let mut body = Vec::new();
            for (_, inner) in lines.by_ref() {
                if inner.trim() == "```" {
                    break;
                }
                body.push(inner.get(indent..).unwrap_or(inner.trim_start()));
            }
            found.push((i + 1, body.join("\n")));
        }
    }
    found
}

/// What the runtime says about a fence body: the stdout of a run, or the error it raised.
fn run(source: &str, root: &Path, index: &WorkspaceIndex) -> Result<String, String> {
    let runtime = RuntimeRegistry::with_builtins()
        .get("query")
        .expect("the query runtime is registered");
    let ctx = ExecContext {
        workspace_root: root.to_path_buf(),
        index: Some(index),
        ..Default::default()
    };
    runtime
        .execute(source, &ctx)
        .map(|o| o.stdout)
        .map_err(|e| e.to_string())
}

#[test]
fn every_query_fence_in_the_skills_parses() {
    let dir = PathBuf::from(std::env::var("OUTL_SKILLS_DIR").expect("set OUTL_SKILLS_DIR"));
    let tmp = TempDir::new().unwrap();
    std::fs::create_dir_all(tmp.path().join("pages")).unwrap();
    let index = WorkspaceIndex::default();

    let mut files = Vec::new();
    markdown_files(&dir, &mut files);
    let (mut ok, mut bad) = (0, Vec::new());
    for file in files {
        let text = std::fs::read_to_string(&file).unwrap();
        for (line, body) in query_fences(&text) {
            match run(&body, tmp.path(), &index) {
                Ok(_) => ok += 1,
                Err(e) => bad.push(format!("{}:{line}: {e}\n{body}", file.display())),
            }
        }
    }
    println!("{ok} query fence(s) parsed");
    assert!(bad.is_empty(), "fences that do not parse:\n{}", bad.join("\n---\n"));
    assert!(ok > 0, "found no query fences, the walker is broken");
}

/// The error rows in `outl-query` are claims about the runtime. Check each one.
#[test]
fn documented_mistakes_are_rejected_and_documented_spellings_are_not() {
    let tmp = TempDir::new().unwrap();
    std::fs::create_dir_all(tmp.path().join("pages")).unwrap();
    let index = WorkspaceIndex::default();
    for rejected in [
        "STATUS: TODO",
        "status: TODO",
        "tags: ops",
        "status todo",
        "not-tag: research # parked",
        "not-prop: status:",
        "not-sort: page",
        "not-not-tag: x",
    ] {
        let r = run(rejected, tmp.path(), &index);
        println!("{rejected:?} -> {r:?}");
        assert!(r.is_err(), "expected {rejected:?} to be rejected, got {r:?}");
    }
    for accepted in [
        "status: open",
        "status: doing",
        "not-since: 7d\nkind: journal",
        "not-prop: status",
        "prop: owner: jane",
        "prop: status:: done",
        "not-tag: #research",
        "tag: ops\nnot-tag: ops",
        "since: 2w",
        "since: 3m",
        "# only a comment\nstatus: todo",
        "sort: page, status\nlimit: 5",
    ] {
        let r = run(accepted, tmp.path(), &index);
        println!("{accepted:?} -> {r:?}");
        assert!(r.is_ok(), "expected {accepted:?} to parse, got {r:?}");
    }
}
