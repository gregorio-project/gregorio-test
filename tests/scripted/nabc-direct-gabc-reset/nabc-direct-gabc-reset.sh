#!/usr/bin/env bash
# Verify that nabc_lines is reset between consecutive direct_gabc calls
# in the same LuaTeX run.

set -u
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

nabc_call='\directlua{gregoriotex.direct_gabc("(c4) Al(fg|vi|pe|cl)le(gh|pe|cl|vi)ia(g.)", "nabc-lines:3;", true)}'

# The call with nabc-lines must succeed on its own.
cat > "$out/ok.tex" <<EOF
\\documentclass{article}
\\usepackage[allowdeprecated=false]{gregoriotex}
\\begin{document}
$nabc_call
\\end{document}
EOF

if ! (cd "$out" && lualatex --shell-escape --interaction=nonstopmode --halt-on-error ok.tex > ok.out 2>&1); then
    echo "Expected direct_gabc call with nabc-lines:3; to succeed."
    cat "$out/ok.log"
    exit 1
fi

# A following snippet with NABC but without nabc-lines must then fail,
# instead of inheriting nabc-lines from the previous call.
cat > "$out/fail.tex" <<EOF
\\documentclass{article}
\\usepackage[allowdeprecated=false]{gregoriotex}
\\begin{document}
$nabc_call
\\gabcsnippet{(c4) A(fg|vi)men(g.)}
\\end{document}
EOF

if (cd "$out" && lualatex --shell-escape --interaction=nonstopmode --halt-on-error fail.tex > fail.out 2>&1); then
    echo "Expected second direct_gabc call without nabc-lines to fail, but lualatex succeeded."
    cat "$out/fail.log"
    exit 1
fi

if ! grep -q 'without setting "nabc-lines" parameter' "$out/fail.gsniplog" 2>/dev/null; then
    echo "Expected missing nabc-lines error message in fail.gsniplog."
    cat "$out/fail.gsniplog" 2>/dev/null || true
    cat "$out/fail.log"
    exit 1
fi
