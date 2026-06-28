-- Print the injection query generated from test/plugin/sample_config.lua.
-- Used by run.sh; invoke with Neovim's Lua interpreter: `nvim -l test/plugin/_gen.lua`.
local script = debug.getinfo(1, "S").source:sub(2)
local here = script:match("(.*)/[^/]*$") or "."
local root = here .. "/../.."
package.path = root .. "/lua/?.lua;" .. root .. "/lua/?/init.lua;" .. package.path

local generate = require("sphinx_injections.generate")
local config = dofile(here .. "/sample_config.lua")
io.write(generate(config))
