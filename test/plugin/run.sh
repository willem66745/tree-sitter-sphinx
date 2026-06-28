#!/bin/sh
# Golden-file tests for the sphinx_injections generator.
#
# The generator (lua/sphinx_injections/generate.lua) turns the declarative config
# in sample_config.lua into injection-query text. This harness proves that text is
# well-formed against the *real* grammar and selects the right nodes: it generates
# the query, then runs `tree-sitter query` over each fixture and diffs the captures
# against a golden. As with test/injection_queries, no injected grammars need to be
# installed — `tree-sitter query` resolves the query alone.
#
# Limitation (same as the injection harness): `tree-sitter query` does not print
# `#set!` values, so for the fixed-language template (mermaid -> mermaid) the golden
# proves the right node fired, not the literal language string (which the generator
# hard-codes). Multi-line captures print no `text:`; the capture name alone is
# asserted there.
#
# Run with --update to (re)generate goldens.

set -eu

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

update=0
[ "${1:-}" = "--update" ] && update=1

# Generate the injection query once from sample_config.lua.
query=$(mktemp)
trap 'rm -f "$query"' EXIT
nvim -l "$here/_gen.lua" > "$query"

# Normalize `tree-sitter query` output to stable lines: keep capture name and
# `text: ...` (when present), drop the numeric index and start/end positions.
normalize() {
  awk '
    /capture:/ {
      line = $0
      sub(/.*capture: /, "", line)      # strip leading "  capture: "
      sub(/^[0-9]+ - /, "", line)       # strip "N - " index prefix, if any
      name = line
      sub(/,.*/, "", name)              # name runs up to the first comma
      text = ""
      if (match($0, /text: `.*`$/)) text = substr($0, RSTART)
      if (text != "") print name "  " text
      else print name
    }
  '
}

fail=0
for rst in "$here"/*.rst; do
  name=$(basename "$rst" .rst)
  expected="$here/$name.expected"
  actual=$(tree-sitter query "$query" "$rst" 2>/dev/null | normalize)

  if [ "$update" -eq 1 ]; then
    printf '%s\n' "$actual" > "$expected"
    echo "updated $name.expected"
    continue
  fi

  if [ ! -f "$expected" ]; then
    echo "MISSING golden: $name.expected (run with --update)"
    fail=1
    continue
  fi

  if printf '%s\n' "$actual" | diff -u "$expected" - > "/tmp/plugin-diff.$$" 2>&1; then
    echo "ok   $name"
  else
    echo "FAIL $name"
    cat "/tmp/plugin-diff.$$"
    fail=1
  fi
  rm -f "/tmp/plugin-diff.$$"
done

[ "$update" -eq 1 ] && exit 0
exit $fail
