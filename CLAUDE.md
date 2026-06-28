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
                                      #   + injection + plugin golden tests, memory-guarded
make test-corpus                      # just `tree-sitter test` (corpus + highlight), guarded
make test-injections                  # just the injection golden-file harness, guarded
make test-plugin                      # sphinx_injections generator unit tests + golden harness

# Direct tree-sitter `test`/`highlight` invocations exercise the highlighter and
# can OOM-kill the machine (see the guard note below) — ALWAYS wrap them in the
# guard. `tree-sitter parse`/`query` don't run the highlighter and are safe.
sh test/run-guarded.sh tree-sitter test -i 'Code block'   # single test by name regex
sh test/run-guarded.sh tree-sitter test --file-name sphinx.txt  # one corpus file
sh test/run-guarded.sh tree-sitter test -u            # accept current output as expected (carefully)
tree-sitter parse examples/sample.rst # parse a file; check for ERROR nodes (safe, unguarded)
sh test/injection_queries/run.sh --update   # regenerate injection goldens after a query change
nvim -l test/plugin/generate_spec.lua       # plugin generator unit tests (pure Lua, no parser)
sh test/plugin/run.sh --update              # regenerate plugin goldens after a generator change

# Neovim debug harness (self-contained, builds the parser on first run):
nvim -u nvim/init.lua examples/sample.rst   # then :InspectTree / :EditQuery
nvim -u nvim/init.lua examples/custom-directive.rst  # custom-directive injection demo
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

- **`lua/sphinx_injections/` is a Neovim plugin, not part of the grammar.** It
  lets users add injections for *custom* directives without editing
  `injections.scm`. `generate.lua` is **pure Lua** (no `vim.*`, so `nvim -l`
  unit-tests it) and emits one of three patterns per directive — fixed language
  (`#set!`), language-from-`(arguments)`, or language-from-option (the
  `.. kroki::` + `:type:` case, which keys on `(field_name)`/`(field_body
  (paragraph))`). `init.lua`'s `setup()` reads the bundled `injections.scm` via
  `nvim_get_runtime_file` and concatenates it before `vim.treesitter.query.set`,
  because `query.set` *replaces* (doesn't merge) the runtime query — so dropping
  the base would silently disable the built-in injections. Keep generated
  patterns byte-compatible with `injections.scm`. Tested by `make test-plugin`
  (generator unit tests + a `tree-sitter query` golden harness under
  `test/plugin/`, same rationale as `test/injection_queries/`).

- **Queries live in `queries/sphinx/`** (the Neovim runtime convention:
  `queries/<lang>/{highlights,injections,folds}.scm`), not in a `queries/` root.
  `tree-sitter.json` registers only `highlights` and `injections`; `folds.scm`
  is a runtime-only query (used by the nvim harness, not by tree-sitter's CLI).
  Directive and role name lists in the queries are facts from the docutils
  reference. Validate a query against the grammar with
  `tree-sitter query queries/sphinx/highlights.scm examples/sample.rst`.

- **Always run the highlighter under the memory guard — never unguarded.**
  Any command that exercises the highlighter (`tree-sitter test`,
  `tree-sitter highlight`) can hit a known unbounded-memory runaway (looping on
  classifier definition lists *and* on a `markup.list` bullet assertion — see
  `TODO.rst` "Known issues"). It WILL OOM-kill the machine if unguarded. So
  **always** go through `make test` / `make test-corpus`, or wrap the invocation
  in `sh test/run-guarded.sh <cmd>`. The guard prefers a real cgroup cap via
  `systemd-run --user --scope -p MemoryMax=… -p MemorySwapMax=0` (confirmed
  working on this machine) and falls back to `ulimit -v`; it also applies a
  `timeout` wall-clock backstop. Do not run `tree-sitter test`/`highlight`
  directly. Tune with `GUARD_MEM_MB` / `GUARD_TIMEOUT`.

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
