# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A [tree-sitter](https://tree-sitter.github.io/tree-sitter/) grammar for **Sphinx**
documentation. Sphinx is built on reStructuredText, so the base syntax is
reStructuredText; Sphinx-specific support (roles, directives, domains) is added
**through queries**, not (yet) through grammar changes.

The grammar (`grammar.js`) and external scanner (`src/scanner.c`,
`src/tree_sitter_rst/`) are **vendored from
[stsewd/tree-sitter-rst](https://github.com/stsewd/tree-sitter-rst)** (MIT) and
adapted. Roadmap and known gaps live in `TODO.rst`.

## Commands

```sh
tree-sitter generate                  # regenerate src/parser.c after editing grammar.js — REQUIRED

make test                             # canonical test entry point: corpus + highlight
                                      #   + injection golden tests, all memory-guarded
make test-corpus                      # just `tree-sitter test` (corpus + highlight), guarded
make test-injections                  # just the injection golden-file harness, guarded

# Direct tree-sitter invocations (run the highlighter UNGUARDED — see the OOM
# note below; prefer `make test` or wrap with `sh test/run-guarded.sh ...`):
tree-sitter test -i 'Code block'      # run a single test by name regex
tree-sitter test --file-name sphinx.txt   # run one corpus file
tree-sitter test -u                   # accept current parser output as expected (use carefully)
tree-sitter parse examples/sample.rst # parse a file; check for ERROR nodes
sh test/injection_queries/run.sh --update   # regenerate injection goldens after a query change

# Neovim debug harness (self-contained, builds the parser on first run):
nvim -u nvim/init.lua examples/sample.rst   # then :InspectTree / :EditQuery
```

The edit→verify loop is: change `grammar.js` → `tree-sitter generate` →
`make test`. Tests run against the generated `src/parser.c`, so a stale parser
silently tests old behavior.

## Architecture / non-obvious points

- **ESM grammar.** `package.json` sets `"type": "module"`, so `grammar.js` uses
  `export default grammar({ ... })`. Upstream tree-sitter-rst is CommonJS
  (`module.exports`) — when pulling upstream changes, convert the wrapper and
  keep `name: 'sphinx'`.

- **External scanner is required and layered.** reStructuredText's
  indentation-based blocks cannot be expressed as a pure CFG. `src/scanner.c` is
  a thin wrapper that `#include`s the real hand-written block parser under
  `src/tree_sitter_rst/` (`scanner.c`, `parser.c`, `chars.c`, …). The wrapper's
  exported functions **must** be named `tree_sitter_sphinx_external_scanner_*`
  (the `tree_sitter_<grammar-name>_` prefix the generated parser expects). If the
  grammar `name` ever changes, rename these.

- **The injection model is the core feature.** A directive parses as
  `directive → name:(type), body:(body (arguments) (options) (content))`. For
  `.. code-block:: python`, `arguments` is the language and `content` is the
  code. `queries/sphinx/injections.scm` injects one into the other. This is why
  embedded code-block highlighting needed no grammar surgery — math, csv-table,
  raw, and doctest injections are all implemented query-only this way; keep
  future injections query-only too where possible.

- **Queries live in `queries/sphinx/`** (the Neovim runtime convention:
  `queries/<lang>/{highlights,injections,folds}.scm`), not in a `queries/` root.
  `tree-sitter.json` registers only `highlights` and `injections`; `folds.scm`
  is a runtime-only query (used by the nvim harness, not by tree-sitter's CLI).
  Directive and role name lists in the queries are facts from the docutils
  reference. Validate a query against the grammar with
  `tree-sitter query queries/sphinx/highlights.scm examples/sample.rst`.

- **Tests run under a memory guard.** `make test` wraps every run in
  `test/run-guarded.sh`, which caps RSS + wall-time so a known highlighter
  runaway (looping on classifier definition lists — see `TODO.rst` "Known
  issues") aborts fast instead of OOM-killing the machine. Run `tree-sitter
  test` directly only when you accept that risk.

- **Two test layers.** `tree-sitter test` runs the corpus tests
  (`test/corpus/*.txt`) *and* the highlight tests (`test/highlight/*.rst`, which
  assert scopes via `..  ^ scope` annotation comments). Injection highlighting is
  tested separately by `test/injection_queries/run.sh` (golden files), because
  asserting injected highlights would need the injected grammars
  (python/latex/csv/html) installed, which they are not. That fixture directory
  is deliberately **not** named `injections` — `tree-sitter test` reserves that
  name and would try to compile the `.rst` fixtures as query files.

- **Highlight-test gotcha.** A `..  ^ scope` annotation comment needs a blank
  line before it when it follows a paragraph, or docutils folds it into the
  paragraph and the assertion never runs. The highlights query path must also be
  wired in `tree-sitter.json` for `tree-sitter test` to find it.

- **Generated files are committed**: `src/parser.c`, `src/grammar.json`,
  `src/node-types.json`. `build/` and `*.so` are gitignored (the nvim harness
  builds `build/sphinx.so` on demand).
