# fs-tool-ci

The CI half of the FreeSynergy tool: the reusable workflows and actions that every repo of the organisation calls (`uses: FreeSynergy-Net/fs-tool-ci/<path>@<sha>`), the gates they run, and the command-line tool `fs-ci` (crate `fs-tool-ci`).

It was born from `fs-tool-release` as one clean first commit (see `CHANGELOG.md`); the earlier history stays in that repo. The release half (the chain, the crate index, the lander) stays in `fs-tool-release`. This repo has ONE counted reference to it: `data/b-pin.toml` names a pinned revision of `fs-tool-release` from which two tools that still live there (`fs-blueprint` and `fs-crate-index`) are installed; nothing else is taken from that repo, and the reference goes away with those two tools.

## What is here

- `actions/` and `.github/workflows/`: setup-rust, check, release (with its `_release-*` jobs), the gates, the Windows check and the platform checks.
- `crates/`: `fs-tool-ci` (binary `fs-ci`), `fs-tool-sys` (shared base), `fs-tool-allow-list`, `fs-tool-architecture-check`, `fs-tool-gate-check`, `fs-tool-neutral-check`, `fs-tool-texts-pack`, `fs-tool-program-rule`, `fs-tool-bin-build`, `fs-tool-pointer-text`.
- `data/`: the data files of owner `ci` and `shared` (`file-owners.toml` of the split names the owner of each file).
- `configs/`, `templates/`, `examples/callers/`, `scripts/` (only what the actions and workflows use).

## Part of FreeSynergy

FreeSynergy is a family of programs that are free for everyone and keep your data yours. The documentation and the overall plan live in [fs-documentation](https://github.com/FreeSynergy-Net/fs-documentation).

## AI participation

This repo was prepared with the help of an AI assistant (Claude, by Anthropic). Texts and plans written by it are marked as such, and a person reviews what is published.
