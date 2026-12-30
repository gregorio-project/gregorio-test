# A GABC field can span multiple glyphs. Empty NABC fields must not
# extend the preceding span. See gregorio-project/gregorio#1665.
set -eo pipefail
boundaries() {
    printf 'name: Fields;\nnabc-lines: 1;\n%%%%\n(c4) %s\n' "$1" |
        "$gregorio_path" -s -F gtex |
        awk '/\\GreGlyph\{/ { ++glyphs }
             /\\GreNABCCenterEnd/ { print glyphs }'
}

whole=$(boundaries 'word(ababab|pu|cdcdcd|pu)')
split=$(boundaries 'word(ababa|pu|b||cdcdc|pu|d|)')
[[ "$whole" == $'2\n4' && "$split" == $'1\n3' ]]
