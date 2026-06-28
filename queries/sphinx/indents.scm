; Indentation hints for tree-sitter-sphinx (Neovim's `indents.scm` runtime
; query). reStructuredText indentation is whitespace-significant and not fully
; expressible here, so this is deliberately conservative: it indents the bodies
; of the container constructs and leaves raw/opaque blocks to plain autoindent.
; Node names are shared with reStructuredText (see src/node-types.json).

; Containers whose children sit one indent level deeper than the marker line:
; a directive's body, list-item continuations, field bodies, block quotes,
; definitions and line blocks.
[
  (directive)
  (list_item)
  (field)
  (block_quote)
  (definition)
  (line_block)
] @indent.begin

; Raw / opaque blocks: keep the text exactly as typed (fall back to autoindent
; rather than recomputing structure inside them).
[
  (literal_block)
  (doctest_block)
  (comment)
] @indent.auto
