GBM="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/gbm"
FIXTURES="$(cd "$(dirname "${BASH_SOURCE[0]}")/fixtures" && pwd)"

# CI runners spawn steps without a TERM set, which makes gbm's `tput lines`/
# `tput cols` calls fail and crash the script before expect can drive it.
export TERM="${TERM:-xterm}"

# Sets up main with a merged-feature branch (ancestor of main, safe to -d) and
# an unmerged-feature branch (newest commit, so it sorts first in gbm's list).
# Commit dates are set explicitly (spaced a day apart) since gbm sorts branches
# by -committerdate and commits made in the same test can otherwise tie,
# leaving the resulting branch order unspecified.
setup_scratch_repo() {
    export REPO="$BATS_TEST_TMPDIR/repo"
    mkdir -p "$REPO"
    cd "$REPO" || return 1
    git init -q -b main
    git config user.email "test@example.com"
    git config user.name "Test"

    export GIT_AUTHOR_DATE="2024-01-01T00:00:00" GIT_COMMITTER_DATE="2024-01-01T00:00:00"
    echo one > file.txt
    git add file.txt
    git commit -q -m "initial"

    git branch merged-feature

    export GIT_AUTHOR_DATE="2024-01-02T00:00:00" GIT_COMMITTER_DATE="2024-01-02T00:00:00"
    echo two >> file.txt
    git commit -q -am "second"

    git checkout -q -b unmerged-feature
    export GIT_AUTHOR_DATE="2024-01-03T00:00:00" GIT_COMMITTER_DATE="2024-01-03T00:00:00"
    echo three >> file.txt
    git commit -q -am "third"
    git checkout -q main
    unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE
}
