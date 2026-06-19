#!/bin/sh
# Golden-file tests for queries/sphinx/injections.scm.
#
# Why this harness instead of tree-sitter's highlight tests: asserting injected
# highlights requires the *injected* grammars (python, latex, csv, html) to be
# installed and configured, which they are not here and which CI does not yet do.
# `tree-sitter query` resolves the injection query with no external grammars and
# prints, per match, the captured `injection.content`, the `injection.language`
# capture (code-block / raw), and the `_type` / `_role` capture that pins the
# `#set!`-based languages (math -> latex, csv-table -> csv, doctest -> python).
#
# Limitation: `tree-sitter query` does not print `#set!` values, so for the
# `#set!` rules the golden proves the right node was selected and the pattern
# fired (which hard-codes the language in injections.scm), not the literal
# language string. Multi-line captures also print no `text:`; the capture name
# alone is asserted there.
#
# Each test/injection_queries/<case>.rst is queried, output normalized (drop the
# file-path header, `pattern: N` lines, capture indices and byte positions) and
# diffed against <case>.expected. Run with --update to (re)generate goldens.

set -eu

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo=$(CDPATH= cd -- "$here/../.." && pwd)
query="$repo/queries/sphinx/injections.scm"

update=0
[ "${1:-}" = "--update" ] && update=1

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

  if printf '%s\n' "$actual" | diff -u "$expected" - > /tmp/inj-diff.$$ 2>&1; then
    echo "ok   $name"
  else
    echo "FAIL $name"
    cat /tmp/inj-diff.$$
    fail=1
  fi
  rm -f /tmp/inj-diff.$$
done

[ "$update" -eq 1 ] && exit 0
exit $fail
