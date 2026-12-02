# Worktree command tests
# Spec: command_line.md (worktree command)

section "worktree"

# Create a fake git repo for worktree tests
FAKE_REPO=$(mktemp -d)
mkdir -p "$FAKE_REPO/.git"

# Test: worktree with name emits git worktree add
output=$(cd "$FAKE_REPO" && try_run --path="$TEST_TRIES" exec worktree myfeature 2>&1)
if echo "$output" | grep -q "worktree add"; then
    pass
else
    fail "worktree should emit git worktree add" "worktree add command" "$output" "command_line.md#worktree"
fi

# Test: worktree uses date-prefixed name
if echo "$output" | grep -qE "[0-9]{4}-[0-9]{2}-[0-9]{2}-myfeature"; then
    pass
else
    fail "worktree should use date-prefixed name" "YYYY-MM-DD-myfeature" "$output" "command_line.md#worktree"
fi

# Test: worktree from non-git dir still creates directory safely
# The worktree add is guarded by rev-parse check so it gracefully skips
PLAIN_DIR=$(mktemp -d)
output=$(cd "$PLAIN_DIR" && try_run --path="$TEST_TRIES" exec worktree plaindir 2>&1)
if echo "$output" | grep -q "mkdir"; then
    pass
else
    fail "worktree from non-git dir should still mkdir" "mkdir command" "$output" "command_line.md#worktree"
fi

# Test: worktree without .git still creates directory
if echo "$output" | grep -q "mkdir"; then
    pass
else
    fail "worktree without .git should still mkdir" "mkdir command" "$output" "command_line.md#worktree"
fi

# Test: dot shorthand (try . <name>) works like worktree
output=$(cd "$FAKE_REPO" && try_run --path="$TEST_TRIES" exec . dotfeature 2>&1)
if echo "$output" | grep -q "worktree add"; then
    pass
else
    fail "try . <name> should emit git worktree add" "worktree add command" "$output" "command_line.md#worktree"
fi

# Test: bare dot (try .) requires name argument
output=$(cd "$FAKE_REPO" && try_run --path="$TEST_TRIES" exec . 2>&1)
if echo "$output" | grep -qi "name"; then
    pass
else
    fail "try . without name should show error" "error about name" "$output" "command_line.md#worktree"
fi

# Test: try . <name> inside a git subdirectory still emits git worktree add
mkdir -p "$FAKE_REPO/sub/nested"
output=$(cd "$FAKE_REPO/sub/nested" && try_run --path="$TEST_TRIES" exec . subfeature 2>&1)
if echo "$output" | grep -q "worktree add"; then
    pass
else
    fail "try . <name> in git subdir should emit git worktree add" "worktree add command" "$output" "command_line.md#worktree"
fi

# Test: try ./nonexistent inside a git repo does not falsely detect parent .git
output=$(cd "$FAKE_REPO" && try_run --path="$TEST_TRIES" exec ./does-not-exist nonexist-try 2>&1)
if echo "$output" | grep -q "worktree add"; then
    fail "try ./does-not-exist should not emit git worktree add" "plain mkdir without worktree add" "$output" "command_line.md#worktree"
else
    pass
fi

# Test: dot-prefixed query (e.g. .env) is treated as search, not worktree path
output=$(try_run --path="$TEST_TRIES" --and-exit exec .env 2>&1)
if echo "$output" | grep -q "mkdir -p"; then
    fail "try .env should open selector instead of mkdir" "TUI output without mkdir -p" "$output" "command_line.md#worktree"
else
    pass
fi

# Test: worktree with spaces and single quotes in repo/tries paths executes cleanly
SPACE_ROOT=$(mktemp -d)
SPACE_REPO="$SPACE_ROOT/my repo's dir"
SPACE_TRIES="$SPACE_ROOT/my tries's dir"
mkdir -p "$SPACE_REPO" "$SPACE_TRIES"
git -C "$SPACE_REPO" init -q
git -C "$SPACE_REPO" -c user.name=test -c user.email=test@example.com commit --allow-empty -q -m "init"
wt_script=$(cd "$SPACE_REPO" && try_run --path="$SPACE_TRIES" exec . space-wt)
if echo "$wt_script" | bash -n 2>/dev/null; then
    (cd "$SPACE_REPO" && eval "$(echo "$wt_script" | grep -v '^#')") >/dev/null 2>&1
    wt_created=$(find "$SPACE_TRIES" -maxdepth 1 -type d -name "*-space-wt" | head -1)
    if [ -n "$wt_created" ] && git -C "$wt_created" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        pass
    else
        fail "worktree with spaces/quotes should create real git worktree" "valid git worktree" "$wt_script" "command_line.md#worktree"
    fi
else
    fail "worktree script with spaces/quotes should be valid bash" "valid bash syntax" "$wt_script" "command_line.md#worktree"
fi

# Cleanup
rm -rf "$FAKE_REPO" "$PLAIN_DIR" "$SPACE_ROOT"
