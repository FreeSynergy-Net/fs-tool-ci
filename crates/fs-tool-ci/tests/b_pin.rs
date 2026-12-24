//! Pattern: none (test). The ONE counted reference from this repo to `fs-tool-release` (data/b-pin.toml, rows of Advisor2 + Advisor3): `rev` is a full 40-hex sha; every install from `fs-tool-release` in a workflow or action is `fs-blueprint` or `fs-crate-index`, takes `--rev "$B_REV"` and `--locked`; no install from this repo uses `$B_REV`; no workflow sha of the caller or of this repo reaches `fs-tool-release`.

use std::path::{Path, PathBuf};

const B_REPO: &str = "https://github.com/FreeSynergy-Net/fs-tool-release";
const A_REPO: &str = "https://github.com/FreeSynergy-Net/fs-tool-ci";

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("../..")
}

fn yaml_files() -> Vec<PathBuf> {
    let mut out = Vec::new();
    let mut walk = vec![root().join(".github/workflows"), root().join("actions")];
    while let Some(dir) = walk.pop() {
        for e in std::fs::read_dir(&dir).into_iter().flatten().flatten() {
            let p = e.path();
            if p.is_dir() {
                walk.push(p);
            } else if p.extension().is_some_and(|x| x == "yml" || x == "sh") {
                out.push(p);
            }
        }
    }
    out
}

#[test]
fn the_pin_is_one_full_sha() {
    let text = std::fs::read_to_string(root().join("data/b-pin.toml")).unwrap();
    let t: toml::Table = text.parse().unwrap();
    assert_eq!(t.len(), 1, "only `rev`");
    let rev = t["rev"].as_str().unwrap();
    assert!(
        rev.len() == 40
            && rev
                .bytes()
                .all(|b| b.is_ascii_hexdigit() && !b.is_ascii_uppercase()),
        "rev {rev} is no full lower-case sha"
    );
}

#[test]
fn only_the_two_b_tools_are_installed_from_the_release_repo_and_only_from_the_pin() {
    let mut seen = 0;
    for file in yaml_files() {
        let text = std::fs::read_to_string(&file).unwrap();
        for (n, line) in text.lines().enumerate() {
            let at = format!("{}:{}", file.display(), n + 1);
            if line.contains("cargo install") && line.contains(B_REPO) {
                seen += 1;
                assert!(
                    line.contains(r#"--rev "$B_REV""#),
                    "{at}: not the pinned rev"
                );
                assert!(line.contains("--locked"), "{at}: not --locked");
                let tool = line.split_whitespace().last().unwrap_or("");
                assert!(
                    tool == "fs-blueprint" || tool == "fs-crate-index",
                    "{at}: `{tool}` is not one of the two B tools"
                );
            }
            if line.contains("cargo install") && line.contains(A_REPO) {
                assert!(!line.contains("B_REV"), "{at}: an A tool from the B pin");
            }
        }
    }
    assert!(
        seen >= 5,
        "the B installs are gone or the scan is blind ({seen})"
    );
}
