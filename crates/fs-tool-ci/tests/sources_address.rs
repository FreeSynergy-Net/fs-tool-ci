//! Pattern: none (test). Gate 1 `check-sources`: our crate index is a closed set of exactly two addresses (the new sparse index, the old git index until R6); every look-alike is red.
#![cfg(unix)] // the support code runs stubs and links of a Unix system

mod support;

use fs_tool_ci::sources::{Gate, Kind};
use support::sources::{lock, of, REG};

const NEW: &str =
    "sparse+https://raw.githubusercontent.com/FreeSynergy-Net/Repository/main/crates/";

fn findings(src: &str) -> Vec<String> {
    let l = lock(&[("fs-types", "0.1.0", src)]);
    of(&[("Cargo.lock", &l)], Kind::Program, Gate::Lock)
        .into_iter()
        .map(|f| f.message)
        .collect()
}

#[test]
fn the_new_index_is_green() {
    assert!(findings(NEW).is_empty(), "{:?}", findings(NEW));
    let no_slash = NEW.trim_end_matches('/');
    assert!(findings(no_slash).is_empty(), "{:?}", findings(no_slash));
}

#[test]
fn the_old_index_is_green() {
    assert!(findings(REG).is_empty(), "{:?}", findings(REG));
}

#[test]
fn mutant_look_alikes_of_the_new_index_are_red() {
    let look_alikes = [
        "sparse+https://raw.githubusercontent.com/FreeSynergy-Net/Repository-x/main/crates/",
        "sparse+https://raw.githubusercontent.com/FreeSynergy-Net/Repository/dev/crates/",
        "sparse+https://raw.githubusercontent.com/FreeSynergy-Net/Repository/main/crates-x/",
        "sparse+https://raw.githubusercontent.com/FreeSynergy-Net/Repository/main/",
        "sparse+https://raw.githubusercontent.com/FreeSynergy-Net-evil/Repository/main/crates/",
        "sparse+http://raw.githubusercontent.com/FreeSynergy-Net/Repository/main/crates/",
        "sparse+https://raw.githubusercontent.com/FreeSynergy-Net/Repository/main/crates.git",
        "git+https://raw.githubusercontent.com/FreeSynergy-Net/Repository/main/crates/",
    ];
    for src in look_alikes {
        let g = findings(src);
        assert!(
            g.iter().any(|m| m.contains("not from the registry")),
            "{src}: {g:?}"
        );
    }
}
