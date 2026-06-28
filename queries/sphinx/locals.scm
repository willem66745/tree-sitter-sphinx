; Scope / definition tracking for tree-sitter-sphinx (Neovim's `locals.scm`
; runtime query). reStructuredText has no lexical scoping, so this is modest: it
; wires up the document-wide name spaces rST actually has — hyperlink targets,
; substitutions, footnotes and citations — so definition↔reference navigation
; works. Node names are shared with reStructuredText (see src/node-types.json).

(document) @local.scope

; Definitions
(target
  name: (name) @local.definition)

(substitution_definition
  name: (substitution) @local.definition)

(footnote
  name: (label) @local.definition)

(citation
  name: (label) @local.definition)

; References
(reference) @local.reference

(substitution_reference) @local.reference

(footnote_reference) @local.reference

(citation_reference) @local.reference
