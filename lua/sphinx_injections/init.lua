-- sphinx_injections: configure embedded-language highlighting for custom Sphinx
-- directives without hand-writing tree-sitter queries.
--
-- Usage (from your Neovim config, after the sphinx parser is installed):
--
--     require("sphinx_injections").setup({
--       directives = {
--         mermaid     = "mermaid",                       -- fixed language
--         ["my-code"] = { language_from = "arguments" }, -- like .. code-block::
--         kroki       = { language_from = { option = "type" } }, -- .. kroki:: + :type:
--       },
--     })
--
-- This generates the matching injection patterns and registers them on top of the
-- bundled queries/sphinx/injections.scm, so the built-in injections (code-block,
-- math, csv-table, …) keep working alongside your custom ones.

local generate = require("sphinx_injections.generate")

local M = {}

-- Read and concatenate the bundled injection query from every copy on the
-- runtimepath. `vim.treesitter.query.set` *replaces* the runtime query rather than
-- merging, so we must carry the built-in patterns forward ourselves.
local function bundled_injections()
  local files = vim.api.nvim_get_runtime_file("queries/sphinx/injections.scm", true)
  local parts = {}
  for _, file in ipairs(files) do
    local fd = io.open(file, "r")
    if fd then
      parts[#parts + 1] = fd:read("*a")
      fd:close()
    end
  end
  return table.concat(parts, "\n")
end

-- Build the combined query text (bundled + generated) for a config, without
-- registering it. Exposed for inspection/testing.
function M.build(config)
  local generated = generate.generate(config)
  local base = bundled_injections()
  if base == "" then
    return generated
  end
  return base .. "\n" .. generated
end

-- Generate injection patterns for the configured custom directives and register
-- them as the `sphinx` injections query. Idempotent: each call rebuilds from the
-- bundled base plus the full config.
function M.setup(config)
  config = config or {}
  if config.directives == nil then
    config.directives = {}
  end
  local combined = M.build(config)
  vim.treesitter.query.set("sphinx", "injections", combined)
  return combined
end

return M
