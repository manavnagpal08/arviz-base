#!/usr/bin/env bash
set -euo pipefail

script="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/codecov-upload.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

git init -q "$tmp/source"
git -C "$tmp/source" config user.name Test
git -C "$tmp/source" config user.email test@example.invalid
tree="$(printf '' | git -C "$tmp/source" mktree)"
base="$(git -C "$tmp/source" commit-tree "$tree" -m base)"
head="$(git -C "$tmp/source" commit-tree "$tree" -p "$base" -m head)"
merge="$(git -C "$tmp/source" commit-tree "$tree" -p "$base" -p "$head" -m merge)"
git -C "$tmp/source" update-ref refs/heads/test "$merge"
git init -q "$tmp/work"
git -C "$tmp/work" fetch -q --depth=1 "$tmp/source" refs/heads/test
git -C "$tmp/work" checkout -q --detach FETCH_HEAD
cd "$tmp/work"

cat >codecov <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" >upload.args
EOF
chmod +x codecov

export BUILD_REASON=PullRequest BUILD_SOURCEBRANCH=refs/pull/1/merge BUILD_SOURCEVERSION="$merge"
bash "$script" 'External latest'
printf '%s\n' -n 'External latest' -C "$head" >expected
diff -u expected upload.args

export BUILD_REASON=IndividualCI
bash "$script" 'External special'
printf '%s\n' -n 'External special' >expected
diff -u expected upload.args

expect_failure() {
    rm -f upload.args
    if bash "$script" test; then
        echo 'Expected failure' >&2
        exit 1
    fi
    [[ ! -e upload.args ]]

}

export BUILD_REASON=PullRequest BUILD_SOURCEBRANCH=refs/heads/main
expect_failure
export BUILD_SOURCEBRANCH=refs/pull/1/merge BUILD_SOURCEVERSION=wrong
expect_failure
root="$(git -c user.name=Test -c user.email=test@example.invalid commit-tree "$(git rev-parse HEAD^{tree})" -m root)"
git checkout -q --detach "$root"
export BUILD_SOURCEVERSION="$root"
expect_failure
echo 'Codecov upload tests passed'
