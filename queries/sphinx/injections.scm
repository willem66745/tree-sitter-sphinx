; Language injections for tree-sitter-sphinx.
;
; The headline feature: `.. code-block:: <lang>` (and `code` / `sourcecode`)
; embeds another language. The directive argument is the language name and the
; directive content is the code, so we inject one into the other directly.

; Code blocks: argument selects the embedded language.
((directive
   name: (type) @_type
   body: (body
     (arguments) @injection.language
     (content) @injection.content))
 (#any-of? @_type "code" "code-block" "sourcecode"))

; `.. raw:: <format>` also takes the format as its argument.
((directive
   name: (type) @_type
   body: (body
     (arguments) @injection.language
     (content) @injection.content))
 (#eq? @_type "raw"))

; `.. math::` content is LaTeX.
((directive
   name: (type) @_type
   body: (body
     (content) @injection.content))
 (#eq? @_type "math")
 (#set! injection.language "latex"))

; Inline `:math:` role content is LaTeX (prefix and suffix forms).
((interpreted_text
   (role) @_role
   "interpreted_text" @injection.content)
 (#eq? @_role ":math:")
 (#set! injection.language "latex"))

((interpreted_text
   "interpreted_text" @injection.content
   (role) @_role)
 (#eq? @_role ":math:")
 (#set! injection.language "latex"))

; `.. csv-table::` content is CSV.
((directive
   name: (type) @_type
   body: (body
     (content) @injection.content))
 (#eq? @_type "csv-table")
 (#set! injection.language "csv"))

; Doctest blocks are Python.
((doctest_block) @injection.content
 (#set! injection.language "python"))
