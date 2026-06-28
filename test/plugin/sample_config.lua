-- Sample config exercising all three injection templates. Shared by the golden
-- harness (test/plugin/run.sh) and as living documentation of the config shape.
return {
  directives = {
    mermaid = "mermaid", -- fixed language
    ["my-code"] = { language_from = "arguments" }, -- like .. code-block::
    kroki = { language_from = { option = "type" } }, -- .. kroki:: + :type:
  },
}
