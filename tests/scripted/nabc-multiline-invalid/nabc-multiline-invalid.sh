#!/usr/bin/env bash
# Verify that \gresetnabclines rejects duplicate or non-positive voice numbers.

set -u
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

check_invalid() {
    local name="$1"
    local call="$2"
    local expect="$3"
    cat > "$out/$name.tex" <<EOF
\\documentclass{article}
\\usepackage[allowdeprecated=false]{gregoriotex}
\\begin{document}
$call
\\end{document}
EOF
    if lualatex --interaction=nonstopmode --halt-on-error --output-directory="$out" "$out/$name.tex" > "$out/$name.out" 2>&1; then
        echo "$name should have failed: $call"
        cat "$out/$name.log"
        exit 1
    fi
    if ! grep -q "$expect" "$out/$name.log"; then
        echo "$name missing expected error '$expect'"
        cat "$out/$name.log"
        exit 1
    fi
}

check_invalid "dup" '\gresetnabclines{1,2}{2}' "Duplicate NABC voice 2"
check_invalid "zero" '\gresetnabclines{0}{1}' 'Invalid voice number "0"'

cat > "$out/neg.gabc" <<'EOF'
name: neg nabc;
nabc-lines: -1;
%%
(c4) a(g) (::)
EOF
if "${gregorio_path:-gregorio}" -s -F gtex < "$out/neg.gabc" > "$out/neg.out" 2> "$out/neg.err"; then
    echo "neg should have failed on negative nabc-lines"
    cat "$out/neg.err"
    exit 1
fi
if ! grep -q "invalid number of nabc lines" "$out/neg.err"; then
    echo "neg missing expected error 'invalid number of nabc lines'"
    cat "$out/neg.err"
    exit 1
fi
