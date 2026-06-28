# tree-sitter-sphinx

A [tree-sitter](https://tree-sitter.github.io/tree-sitter/) grammar for
[Sphinx](https://www.sphinx-doc.org/) documentation.

Sphinx is built on
[reStructuredText](https://docutils.sourceforge.io/rst.html), so this grammar
shares the reStructuredText base syntax and layers Sphinx specifics (roles,
directives, domains) on top — primarily through the bundled queries.

> **Status:** early / bootstrap. The grammar parses real-world reStructuredText
> and Sphinx documents today; Sphinx-specific polish is tracked in
> [`TODO.rst`](TODO.rst).

## Features

- Parses reStructuredText / Sphinx: sections, directives, roles, lists, fields,
  literal blocks, comments, references, inline markup.
- **Embedded language injection in `.. code-block::`** (and `code` /
  `sourcecode` / `raw`): the directive argument selects the language and the
  body is highlighted as that language. `.. math::` and `:math:` inject LaTeX;
  `.. csv-table::` injects CSV; doctest blocks inject Python.

## Layout

| Path | Purpose |
| --- | --- |
| `grammar.js` | Grammar definition (editable source). |
| `src/scanner.c`, `src/tree_sitter_rst/` | External scanner (indentation-aware blocks). |
| `queries/sphinx/highlights.scm` | Syntax highlighting. |
| `queries/sphinx/injections.scm` | Embedded-language injection (code-block, math, …). |
| `queries/sphinx/folds.scm` | Folding (sections, directives, lists, …). |
| `nvim/init.lua` | Self-contained Neovim debug harness. |
| `examples/sample.rst` | Sample document. |
| `test/corpus/` | Parser corpus tests. |

## Development

```sh
tree-sitter generate          # regenerate src/parser.c from grammar.js
tree-sitter test              # run the corpus tests
tree-sitter parse examples/sample.rst
```

## Neovim

The committed parser targets tree-sitter **ABI 15**, so it requires
**Neovim ≥ 0.11**.

### Debug harness

The harness is self-contained and does not touch your global config. It builds
the parser on first run — and rebuilds it whenever `src/parser.c` is newer than
the built object — so you never debug against a stale parser (requires the
`tree-sitter` CLI):

```sh
nvim -u nvim/init.lua examples/sample.rst
```

Then:

- `:InspectTree` — view the live syntax tree.
- `:EditQuery` — experiment with queries (Neovim ≥ 0.10).

The Python `.. code-block:: python` body should be highlighted as Python,
confirming injection works.

### Use in your own config

This grammar is not yet in the
[nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) registry
(tracked in [`TODO.rst`](TODO.rst)). To try it locally, build the parser, place
it on the runtimepath as `sphinx`, map the `rst` filetype to it, and copy
`queries/sphinx/` into your runtimepath — see `nvim/init.lua` for a minimal
working example.

## Credits

The grammar (`grammar.js`) and external scanner (`src/scanner.c`,
`src/tree_sitter_rst/`) are derived from
[tree-sitter-rst](https://github.com/stsewd/tree-sitter-rst) by
Santos Gallegos ([@stsewd](https://github.com/stsewd)), used under the MIT
license. See [`LICENSE`](LICENSE).

## License

MIT — see [`LICENSE`](LICENSE).
