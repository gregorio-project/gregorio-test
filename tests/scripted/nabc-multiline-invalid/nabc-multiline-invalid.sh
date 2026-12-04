#!/usr/bin/env bash
# Verify that \gresetnabclines rejects duplicate or non-positive voice numbers
# and keeps the previous specification, that a voice omitted from
# \gresetnabclines is reported, and that gregorio rejects invalid nabc-lines.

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

# An invalid specification must not replace the previous valid one.
cat > "$out/keep.tex" <<'EOF'
\documentclass{article}
\usepackage[allowdeprecated=false]{gregoriotex}
\makeatletter
\begin{document}
\gresetnabclines{1,3}{2}
\gresetnabclines{1,1}{}
\typeout{SPEC=[\gre@nabc@above@spec][\gre@nabc@below@spec]}
\end{document}
EOF
lualatex --interaction=nonstopmode --output-directory="$out" "$out/keep.tex" > "$out/keep.out" 2>&1
if ! grep -qF 'SPEC=[1,3][2]' "$out/keep.log"; then
    echo "keep: an invalid \\gresetnabclines replaced the previous specification"
    cat "$out/keep.log"
    exit 1
fi

# A voice of the score left out of \gresetnabclines is reported.
cat > "$out/omit.tex" <<'EOF'
\documentclass{article}
\usepackage[allowdeprecated=false]{gregoriotex}
\begin{document}
\gresetnabclines{1}{2}
\directlua{gregoriotex.direct_gabc("(c4) A(g|vi|pe|cl)", "nabc-lines:3;", true)}
\end{document}
EOF
if ! (cd "$out" && lualatex --shell-escape --interaction=nonstopmode --halt-on-error omit.tex > omit.out 2>&1); then
    echo "omit: lualatex failed"
    cat "$out/omit.log"
    exit 1
fi
if ! grep -q "NABC voice 3 is not placed" "$out/omit.log"; then
    echo "omit: missing warning about NABC voice 3"
    cat "$out/omit.log"
    exit 1
fi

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
