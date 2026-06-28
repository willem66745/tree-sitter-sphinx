; Folds for tree-sitter-sphinx.
;
; Fold the structural, multi-line blocks: sections, directives (and their
; literal/quote bodies), the list families, and comments. Node names are shared
; with reStructuredText (see src/node-types.json).

[
  (section)
  (directive)
  (comment)
  (literal_block)
  (block_quote)
  (line_block)
  (bullet_list)
  (enumerated_list)
  (definition_list)
  (field_list)
] @fold
