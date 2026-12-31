#!/usr/bin/env bash
set -euo pipefail

if [[ "${BUILD_REASON:-}" != "PullRequest" ]]; then
    exec ./codecov -n "$1"
fi

if [[ ! "${BUILD_SOURCEBRANCH:-}" =~ ^refs/pull/[0-9]+/merge$ ]]; then
    echo "Unexpected pull request source branch: ${BUILD_SOURCEBRANCH:-<unset>}" >&2
    exit 1
fi

if [[ "$(git rev-parse HEAD)" != "${BUILD_SOURCEVERSION:-}" ]]; then
    echo "Checkout does not match BUILD_SOURCEVERSION" >&2
    exit 1
fi

# GitHub's synthetic merge has the PR head as its second parent.
# Raw commit headers retain parent IDs even in a shallow checkout.
mapfile -t parents < <(git cat-file -p HEAD | sed -n '/^$/q; s/^parent //p')
if [[ ${#parents[@]} -ne 2 ]]; then
    echo "Expected a two-parent PR merge commit" >&2
    exit 1
fi
exec ./codecov -n "$1" -C "${parents[1]}"
