load test_helper.bash

setup() {
    setup_scratch_repo
}

@test "--help prints usage and exits 0" {
    run "$GBM" --help
    [ "$status" -eq 0 ]
    [[ "$output" == *"Usage: gbm"* ]]
}

@test "-h prints usage and exits 0" {
    run "$GBM" -h
    [ "$status" -eq 0 ]
    [[ "$output" == *"Usage: gbm"* ]]
}

@test "--version prints a version string and exits 0" {
    run "$GBM" --version
    [ "$status" -eq 0 ]
    [[ "$output" == "gbm "* ]]
}

@test "-v prints a version string and exits 0" {
    run "$GBM" -v
    [ "$status" -eq 0 ]
    [[ "$output" == "gbm "* ]]
}

@test "refuses to run outside a git repository" {
    cd "$BATS_TEST_TMPDIR"
    run "$GBM"
    [ "$status" -eq 1 ]
    [[ "$output" == *"Not inside a git repository."* ]]
}

@test "refuses to run without a tty" {
    run bash -c "'$GBM' </dev/null >/dev/null 2>&1; echo \$?"
    [[ "$output" == *"1"* ]]
}

@test "enter checks out the selected branch" {
    run run_expect checkout_down.exp
    [ "$status" -eq 0 ]
    [ "$(git -C "$REPO" branch --show-current)" = "main" ]
}

@test "d refuses to delete the currently checked-out branch" {
    run run_expect delete_current_refused.exp
    [ "$status" -eq 0 ]
    git -C "$REPO" show-ref --verify --quiet refs/heads/main
}

@test "d deletes a merged branch" {
    run run_expect delete_merged.exp
    [ "$status" -eq 0 ]
    ! git -C "$REPO" show-ref --verify --quiet refs/heads/merged-feature
}

@test "D force-deletes an unmerged branch after y confirmation" {
    run run_expect force_delete_confirm.exp
    [ "$status" -eq 0 ]
    ! git -C "$REPO" show-ref --verify --quiet refs/heads/unmerged-feature
}

@test "D cancels on non-y confirmation" {
    run run_expect force_delete_cancel.exp
    [ "$status" -eq 0 ]
    git -C "$REPO" show-ref --verify --quiet refs/heads/unmerged-feature
}

@test "r renames the selected branch" {
    run run_expect rename.exp
    [ "$status" -eq 0 ]
    ! git -C "$REPO" show-ref --verify --quiet refs/heads/unmerged-feature
    git -C "$REPO" show-ref --verify --quiet refs/heads/renamed-branch
}

@test "/ filters the branch list and enter checks out the filtered match" {
    run run_expect filter_checkout.exp
    [ "$status" -eq 0 ]
    [ "$(git -C "$REPO" branch --show-current)" = "unmerged-feature" ]
}

@test "q quits cleanly" {
    run run_expect quit.exp
    [ "$status" -eq 0 ]
}
