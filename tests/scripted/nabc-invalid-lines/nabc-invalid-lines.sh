#!/usr/bin/env bash
# Verify that gregorio rejects a negative or non-numeric nabc-lines header.

set -u
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

check_invalid_lines() {
    local name="$1"
    local value="$2"
    cat > "$out/$name.gabc" <<EOF
name: $name nabc;
nabc-lines: $value;
%%
(c4) a(g) (::)
EOF
    if "${gregorio_path:-gregorio}" -s -F gtex < "$out/$name.gabc" > "$out/$name.out" 2> "$out/$name.err"; then
        echo "$name should have failed on nabc-lines: $value"
        cat "$out/$name.err"
        exit 1
    fi
    if ! grep -q "invalid number of nabc lines" "$out/$name.err"; then
        echo "$name missing expected error 'invalid number of nabc lines'"
        cat "$out/$name.err"
        exit 1
    fi
}

check_invalid_lines "neg" "-1"
check_invalid_lines "alpha" "abc"
check_invalid_lines "trailing" "3x"
