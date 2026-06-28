-- Self-contained Neovim harness for debugging tree-sitter-sphinx.
--
-- Usage (does not touch your global config):
--     nvim -u nvim/init.lua examples/sample.rst
--
-- Then try:
--     :InspectTree        -- live syntax tree of the buffer
--     :EditQuery          -- interactive query editor (Neovim >= 0.10)
--
-- The Python `.. code-block:: python` body should be highlighted as Python,
-- proving the injection in queries/sphinx/injections.scm works.

-- Locate the repo root from this script's path (nvim/init.lua -> repo root).
local script = debug.getinfo(1, "S").source:sub(2)
local repo_root = vim.fn.fnamemodify(script, ":p:h:h")
local parser_path = repo_root .. "/build/sphinx.so"

-- Build the parser if it is missing (fresh clone) or stale (src/parser.c newer
-- than the built object), so the harness never highlights with an old parser.
local parser_src = repo_root .. "/src/parser.c"
local stale = vim.fn.getftime(parser_path) < vim.fn.getftime(parser_src)
if vim.fn.filereadable(parser_path) == 0 or stale then
  if vim.fn.executable("tree-sitter") == 0 then
    error("tree-sitter CLI not found; run `tree-sitter build --output build/sphinx.so .` first")
  end
  vim.notify("Building sphinx parser...", vim.log.levels.INFO)
  local out = vim.fn.system({ "tree-sitter", "build", "--output", parser_path, repo_root })
  if vim.v.shell_error ~= 0 then
    error("Failed to build parser:\n" .. out)
  end
end

-- Make our queries/sphinx/*.scm discoverable.
vim.opt.runtimepath:prepend(repo_root)

-- Register the parser and map the `rst` filetype to the `sphinx` language.
vim.treesitter.language.add("sphinx", { path = parser_path })
vim.treesitter.language.register("sphinx", "rst")

-- Demonstrate sphinx_injections: register embedded-language highlighting for a few
-- custom directives (see examples/custom-directive.rst). This extends the bundled
-- injections.scm rather than replacing it, so the built-in injections still work.
require("sphinx_injections").setup({
  directives = {
    mermaid = "mermaid",
    ["my-code"] = { language_from = "arguments" },
    kroki = { language_from = { option = "type" } },
  },
})

-- Sensible defaults for inspecting trees.
vim.opt.termguicolors = true
vim.cmd.colorscheme("default")
vim.opt.number = true

-- Start tree-sitter (highlighting + injections) on every rst buffer.
vim.api.nvim_create_autocmd("FileType", {
  pattern = "rst",
  callback = function(args)
    vim.treesitter.start(args.buf, "sphinx")
  end,
})
