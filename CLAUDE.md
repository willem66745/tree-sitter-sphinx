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
tree-sitter test                      # run all corpus tests
tree-sitter test -i 'Code block'      # run a single test by name regex
tree-sitter test --file-name sphinx.txt   # run one corpus file
tree-sitter test -u                   # accept current parser output as expected (use carefully)
tree-sitter parse examples/sample.rst # parse a file; check for ERROR nodes

# Neovim debug harness (self-contained, builds the parser on first run):
nvim -u nvim/init.lua examples/sample.rst   # then :InspectTree / :EditQuery
```

The edit→verify loop is: change `grammar.js` → `tree-sitter generate` →
`tree-sitter test`. Tests run against the generated `src/parser.c`, so a stale
parser silently tests old behavior.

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
  embedded code-block highlighting needed no grammar surgery — keep new
  injections (math/csv/raw/etc.) query-only where possible.

- **Queries live in `queries/sphinx/`** (the Neovim runtime convention:
  `queries/<lang>/{highlights,injections}.scm`), not in a `queries/` root.
  Directive and role name lists in the queries are facts from the docutils
  reference. Validate a query against the grammar with
  `tree-sitter query queries/sphinx/highlights.scm examples/sample.rst`.

- **Generated files are committed**: `src/parser.c`, `src/grammar.json`,
  `src/node-types.json`. `build/` and `*.so` are gitignored (the nvim harness
  builds `build/sphinx.so` on demand).
