#!/usr/bin/env bash
# Pattern: Specification - one rule says whether a tag may be released: the newest run of the check workflow of this repository for exactly this tag push is green.
# Only that run counts (push, head_branch = tag, head_sha = tagged commit; the list shows its latest attempt): it runs the `release` test profile,
# a branch or main run of the same commit does not. Missing, running or API error: wait; any other end: no release. Check re-run green: re-run this job.
set -euo pipefail
: "${GITHUB_REPOSITORY:?}" "${GITHUB_SHA:?}" "${TAG:?}"
die() { echo "::error::tag-check: $*"; exit 1; }
if [ "${GITHUB_REF_TYPE:-}" != tag ]; then
  [ "${DRY_RUN:-false}" != true ] || { echo "tag-check: dry-run outside a tag run, nothing is published"; exit 0; }
  die "not a tag run: only the run of the pushed tag may publish"
fi
[ "$TAG" = "${GITHUB_REF_NAME:-}" ] || die "tag $TAG is released from the run of ${GITHUB_REF_NAME:-nothing}"
# Which workflow file is the check of this repository: a CLOSED table that lives next to this script, i.e. in the pinned version of the action
# (the `uses:` sha of release.yml), never in the checkout of the caller and never an input of the caller. Default: check.yml.
table="${GITHUB_ACTION_PATH:-$(dirname "${BASH_SOURCE[0]}")}/check-workflows.tsv"
[ -f "$table" ] || die "table missing: $table (it ships with the pinned action; an action without it is broken, nothing is waited for)"
WF_PATH=$(awk -F'\t' -v r="$GITHUB_REPOSITORY" '$1 == r { print $2; exit }' "$table") || die "table unreadable: $table"
WF_PATH="${WF_PATH:-.github/workflows/check.yml}"
case "$WF_PATH" in .github/workflows/*.yml) ;; *) die "the table names no workflow file: $WF_PATH" ;; esac
WF_FILE="${WF_PATH##*/}"
export TAG GITHUB_SHA WF_PATH
# the run is identified by its file PATH (not by its name), event push, head_branch = the tag, head_sha = the tagged commit; its conclusion covers every job
pick='[.workflow_runs[] | select(.event == "push" and .head_branch == env.TAG and .head_sha == env.GITHUB_SHA and ((.path // "") | split("@")[0]) == env.WF_PATH)]
  | max_by(.run_number) | if . == null then "missing" elif .status != "completed" then "open" else .conclusion // "unknown" end'
SECONDS=0 # the wait counts from here, not from the start of the shell (a slow start made a loop of 1 s run zero rounds)
while (( SECONDS < ${WAIT_SECONDS:-9000} )); do
  # a branch of the same name has runs with the same head_branch: refuse; asked in every round, before a green run counts
  branch=$(gh api "repos/$GITHUB_REPOSITORY/git/matching-refs/heads/$TAG" --jq 'any(.[]; .ref == "refs/heads/" + env.TAG)') || branch=api-error
  [ "$branch" != true ] || die "a branch named $TAG exists, its check run cannot be told from the tag's - delete the branch"
  state=$(gh api -X GET "repos/$GITHUB_REPOSITORY/actions/workflows/$WF_FILE/runs" -f event=push -f branch="$TAG" -f head_sha="$GITHUB_SHA" -f per_page=100 --jq "$pick") || state=api-error
  [ "$branch" = false ] || state=api-error
  case "$state" in
    success) echo "tag-check: $WF_FILE of tag $TAG is green"; exit 0 ;;
    missing | open | api-error | "") echo "tag-check: $WF_FILE of $TAG: ${state:-empty answer}, waiting"; sleep "${PAUSE_SECONDS:-30}" ;;
    *) die "$WF_FILE of tag $TAG ended with '$state' - no release" ;;
  esac
done
die "no green $WF_FILE run of tag $TAG for $GITHUB_SHA within the wait - no release (the repo needs $WF_PATH, running on tag pushes)"
