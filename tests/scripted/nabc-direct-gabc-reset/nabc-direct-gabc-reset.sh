#!/usr/bin/env bash
# Verify that nabc_lines is reset between consecutive direct_gabc calls
# in the same LuaTeX run.

set -u
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

cat > "$out/test.tex" <<'EOF'
\documentclass{article}
\usepackage[allowdeprecated=false]{gregoriotex}
\begin{document}
\directlua{gregoriotex.direct_gabc("(c4) Al(fg|vi|pe|cl)le(gh|pe|cl|vi)ia(g.)", "nabc-lines:3;", true)}
\gabcsnippet{(c4) A(fg|vi)men(g.)}
\end{document}
EOF

if (cd "$out" && lualatex --shell-escape --interaction=nonstopmode --halt-on-error test.tex > "$out/run.out" 2>&1); then
    echo "Expected second direct_gabc call without nabc-lines to fail, but lualatex succeeded."
    cat "$out/test.log"
    exit 1
fi

if ! grep -q 'gre@nabc@voice@3@box' "$out/test.log" 2>/dev/null; then
    echo "Expected first direct_gabc call (nabc-lines:3;) to succeed."
    cat "$out/test.log"
    exit 1
fi

if ! grep -q 'without setting "nabc-lines" parameter' "$out/test.gsniplog" 2>/dev/null; then
    echo "Expected missing nabc-lines error message in test.gsniplog."
    cat "$out/test.gsniplog" 2>/dev/null || true
    cat "$out/test.log"
    exit 1
fi
