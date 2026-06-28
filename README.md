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
| `queries/sphinx/indents.scm` | Indentation hints (directive/list/quote bodies). |
| `queries/sphinx/locals.scm` | Definition↔reference tracking (targets, footnotes, …). |
| `lua/sphinx_injections/` | Neovim plugin: configure embedded-language injection for custom directives. |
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
(tracked in [`TODO.rst`](TODO.rst)), so install it manually. Neovim discovers
queries from the runtimepath, so all five query files
(`highlights`, `injections`, `folds`, `indents`, `locals`) are picked up
automatically once `queries/sphinx/` is on the runtimepath — no extra
registration needed.

**1. Build the parser** onto the runtimepath (requires the `tree-sitter` CLI):

```sh
tree-sitter build --output ~/.local/share/nvim/site/parser/sphinx.so /path/to/tree-sitter-sphinx
```

**2. Install the queries** by copying them onto the runtimepath:

```sh
mkdir -p ~/.local/share/nvim/site/queries
cp -r /path/to/tree-sitter-sphinx/queries/sphinx ~/.local/share/nvim/site/queries/
```

**3. Register the language and start highlighting** in your `init.lua`:

```lua
-- Treat the `rst` filetype as the `sphinx` language. (If the parser is not on
-- the standard `parser/` runtimepath, add it explicitly with
-- `vim.treesitter.language.add("sphinx", { path = "/abs/path/sphinx.so" })`.)
vim.treesitter.language.register("sphinx", "rst")

vim.api.nvim_create_autocmd("FileType", {
  pattern = "rst",
  callback = function(args)
    vim.treesitter.start(args.buf, "sphinx")
    -- Optional: tree-sitter folds (folds.scm).
    vim.wo.foldmethod = "expr"
    vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
  end,
})
```

#### lazy.nvim

Until it lands in the nvim-treesitter registry, you can point
[lazy.nvim](https://github.com/folke/lazy.nvim) straight at the repo and build
the parser/queries on install:

```lua
{
  "willem66745/tree-sitter-sphinx",
  build = function(plugin)
    vim.fn.system({
      "tree-sitter", "build", "--output",
      vim.fn.stdpath("data") .. "/site/parser/sphinx.so", plugin.dir,
    })
  end,
  ft = "rst",
  config = function()
    vim.treesitter.language.register("sphinx", "rst")
    vim.api.nvim_create_autocmd("FileType", {
      pattern = "rst",
      callback = function(args) vim.treesitter.start(args.buf, "sphinx") end,
    })
  end,
}
```

lazy.nvim already adds the plugin directory to the runtimepath, so
`queries/sphinx/` is found without copying.

See `nvim/init.lua` for the same wiring used by the debug harness.

### Custom directive injections

The bundled `injections.scm` highlights embedded code only for the standard
directives (`code-block`, `raw`, `math`, `csv-table`, doctest). If your project
defines **custom** directives that embed another language — `.. mermaid::`,
`.. kroki::`, a project-specific `.. my-code::` — the `sphinx_injections` Lua
module generates the matching injection patterns from a declarative config and
registers them on top of the bundled queries (the built-ins keep working). No
grammar changes, no hand-written tree-sitter queries:

```lua
require("sphinx_injections").setup({
  directives = {
    -- 1. Fixed language: the whole body is highlighted as this language.
    mermaid = "mermaid",

    -- 2. Language from the directive argument, like `.. code-block:: <lang>`.
    ["my-code"] = { language_from = "arguments" },

    -- 3. Language from a directive option, e.g. `.. kroki::` with `:type: plantuml`.
    kroki = { language_from = { option = "type" } },
  },
})
```

Call `setup()` once (e.g. in the `config` block above, after the parser is
registered); it is idempotent and rebuilds from the bundled base each time. The
embedded grammars themselves (mermaid, plantuml, …) must be installed separately
for the injected highlighting to render.

## Credits

The grammar (`grammar.js`) and external scanner (`src/scanner.c`,
`src/tree_sitter_rst/`) are derived from
[tree-sitter-rst](https://github.com/stsewd/tree-sitter-rst) by
Santos Gallegos ([@stsewd](https://github.com/stsewd)), used under the MIT
license. See [`LICENSE`](LICENSE).

## License

MIT — see [`LICENSE`](LICENSE).
