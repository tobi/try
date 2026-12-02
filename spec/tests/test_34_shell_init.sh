# Shell init tests
# Tests: fish?, init, extract_option_with_value!

section "shell-init"

# Test: SHELL=fish emits fish function
output=$(SHELL=/usr/local/bin/fish try_run init "$TEST_TRIES" 2>&1)
if echo "$output" | grep -q "function try"; then
    pass
else
    fail "SHELL=fish should emit fish function" "function try" "$output" "shell_init"
fi

# Test: SHELL=zsh emits bash/zsh function
output=$(SHELL=/bin/zsh try_run init "$TEST_TRIES" 2>&1)
if echo "$output" | grep -q "try() {"; then
    pass
else
    fail "SHELL=zsh should emit bash/zsh function" "try() {" "$output" "shell_init"
fi

# Test: --path with space form
INIT_DIR=$(mktemp -d)
output=$(try_run --path "$INIT_DIR" --and-exit exec 2>&1)
exit_code=$?
# Should not error - the path was accepted
if [ $exit_code -ne 2 ]; then
    pass
else
    fail "--path with space form should work" "no error exit" "exit=$exit_code" "shell_init"
fi

# Test: --path with = form
output=$(try_run --path="$INIT_DIR" --and-exit exec 2>&1)
exit_code=$?
if [ $exit_code -ne 2 ]; then
    pass
else
    fail "--path with = form should work" "no error exit" "exit=$exit_code" "shell_init"
fi

# Test: --path= form uses correct directory contents
INIT_DIR2=$(mktemp -d)
mkdir -p "$INIT_DIR2/unique-marker-dir"
output=$(try_run --path="$INIT_DIR2" --and-exit exec 2>&1)
if echo "$output" | grep -q "unique-marker-dir"; then
    pass
else
    fail "--path= form should show directories from specified path" "unique-marker-dir in output" "$output" "shell_init"
fi

# Test: init accepts relative path and expands it
REL_BASE=$(mktemp -d)
rel_out=$(cd "$REL_BASE" && SHELL=/bin/bash try_run init ./my-rel-tries 2>&1)
if echo "$rel_out" | grep -qF -- "--path '$REL_BASE/my-rel-tries'"; then
    pass
else
    fail "init should expand relative path" "--path '$REL_BASE/my-rel-tries'" "$rel_out" "shell_init"
fi

# Test: init safely escapes paths containing single quotes
quote_out=$(SHELL=/bin/bash try_run init "/tmp/it's-tries" 2>&1)
if echo "$quote_out" | bash -n 2>/dev/null && echo "$quote_out" | grep -qF "'\"'\"'"; then
    pass
else
    fail "init should safely escape single-quoted paths in bash" "valid bash syntax" "$quote_out" "shell_init"
fi

# Cleanup
rm -rf "$INIT_DIR" "$INIT_DIR2" "$REL_BASE"
