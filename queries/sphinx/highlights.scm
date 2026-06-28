; Syntax highlighting for tree-sitter-sphinx.
;
; Node names are shared with reStructuredText; the directive/role name lists
; come from the docutils reference:
;   https://docutils.sourceforge.io/docs/ref/rst/directives.html
;   https://docutils.sourceforge.io/docs/ref/rst/roles.html

; Punctuation / markup
[
  ".."
  "|"
  "--"
  "__"
  ":"
  "::"
  (transition)
] @punctuation.special

"bullet" @markup.list

; Sections & titles
[
  (title)
  "adornment"
] @markup.heading

; Directives
(directive
  name: (type) @function)

(directive
  body: (body
    (arguments) @variable.parameter))

((directive
   name: (type) @keyword.import)
 (#eq? @keyword.import "include"))

(directive
  name: (type) @function.builtin
  (#any-of? @function.builtin
    "attention" "caution" "danger" "error" "hint" "important" "note" "tip"
    "warning" "admonition" "image" "figure" "topic" "sidebar" "line-block"
    "parsed-literal" "code" "code-block" "sourcecode" "math" "rubric" "epigraph"
    "highlights" "pull-quote" "compound" "container" "table" "csv-table"
    "list-table" "contents" "sectnum" "section-numbering" "header" "footer"
    "target-notes" "meta" "replace" "unicode" "date" "raw" "class" "role"
    "default-role" "title"
    ; Common Sphinx directives
    "toctree" "versionadded" "versionchanged" "versionremoved" "deprecated"
    "seealso" "glossary" "index" "centered" "highlight" "literalinclude"
    "autoclass" "autofunction" "automodule" "automethod" "autodata"
    "autosummary" "autoattribute" "autoexception" "autodecorator" "autoproperty"
    "module" "currentmodule" "option" "envvar" "cmdoption" "confval"
    "productionlist" "only" "ifconfig" "tabularcolumns" "hlist" "acks"))

; Domain-qualified directives (.. py:function::, .. cpp:class::, .. c:member::,
; .. js:method::, .. rst:directive::, .. std:option::, …). The scanner keeps
; `domain:name` as one directive-name token, so match the whole token by domain
; prefix. Unlike roles, directive names carry no surrounding colons.
(directive
  name: (type) @function.builtin
  (#match? @function.builtin "^(py|c|cpp|js|rst|std):[A-Za-z][A-Za-z0-9_-]*(:[A-Za-z][A-Za-z0-9_-]*)?$"))

; Field lists (directive options and document fields)
(field
  (field_name) @constant)

; Recognized Sphinx / docutils document-metadata field names (document-level
; field lists only — directive options stay @constant via the rule above).
; `#any-of?` is case-sensitive; we match canonical lowercase names (docutils
; field names are case-insensitive, but lowercase is the universal convention).
(field_list
  (field
    (field_name) @constant.builtin
    (#any-of? @constant.builtin
      ; docutils bibliographic fields
      "author" "authors" "organization" "contact" "address" "version"
      "revision" "status" "date" "copyright" "dedication" "abstract"
      ; Sphinx file-wide metadata
      "orphan" "nocomments" "tocdepth" "nosearch")))

; Option lists (the whole option spec, e.g. `-o file, --output=file`)
(option_list_item
  (option_group) @constant)

; Blocks
[
  (literal_block)
  (line_block)
] @markup.raw.block

(block_quote
  (attribution)? @markup.italic) @markup.quote

; Targets, footnotes, citations, substitutions
(substitution_definition
  name: (substitution) @constant)

(footnote
  name: (label) @constant)

(citation
  name: (label) @constant)

(target
  name: (name)? @markup.link.label
  link: (_)? @markup.link)

; Definition lists
(list_item
  (term) @markup.strong
  (classifier)? @markup.italic)

; Inline markup
(emphasis) @markup.italic

(strong) @markup.strong

(standalone_hyperlink) @string.special.url

(role) @function

((role) @function.builtin
  (#any-of? @function.builtin
    ":emphasis:" ":literal:" ":code:" ":math:" ":pep-reference:" ":PEP:"
    ":rfc-reference:" ":RFC:" ":strong:" ":subscript:" ":sub:" ":superscript:"
    ":sup:" ":title-reference:" ":title:" ":t:" ":raw:"
    ; Common Sphinx roles
    ":ref:" ":doc:" ":mod:" ":func:" ":class:" ":meth:" ":attr:" ":data:"
    ":exc:" ":obj:" ":term:" ":download:" ":command:" ":file:" ":kbd:"
    ":menuselection:" ":guilabel:" ":abbr:" ":samp:"
    ":numref:" ":eq:" ":envvar:" ":option:" ":program:" ":makevar:" ":dfn:"
    ":keyword:" ":token:" ":productionlist:" ":rfc:" ":pep:" ":manpage:"
    ":regexp:"))

; Domain-qualified roles (:py:func:, :cpp:class:, :c:member:, :js:meth:,
; :rst:dir:, :std:doc:, …). The scanner keeps `domain:name` as one role token,
; so they are matched on the whole token by domain prefix.
((role) @function.builtin
  (#match? @function.builtin "^:(py|c|cpp|js|rst|std):[A-Za-z][A-Za-z0-9_-]*:$"))

[
  "interpreted_text"
  (literal)
] @markup.raw

; Cross-reference roles: unlike formatting roles (:emphasis:, :literal:, :math:,
; …) these name a target elsewhere — a glossary term, label, document, Python
; object, PEP/RFC, … — so highlight the interpreted text as a link rather than
; raw inline text. Placed after the @markup.raw rule above so the later pattern
; wins. Prefix (:term:`x`) and suffix (`x`:term:) forms are covered separately,
; mirroring injections.scm. The role name token itself stays @function.builtin.
; The role token is captured as @function.builtin (matching the dedicated role
; patterns above) rather than a helper capture, so that this later pattern does
; not repaint the role name when it wins the interpreted-text node.
((interpreted_text
   (role) @function.builtin
   "interpreted_text" @markup.link)
 (#any-of? @function.builtin
   ":ref:" ":doc:" ":term:" ":numref:" ":download:" ":any:"
   ":keyword:" ":option:" ":envvar:" ":token:"
   ":pep:" ":PEP:" ":pep-reference:" ":rfc:" ":RFC:" ":rfc-reference:"
   ":mod:" ":func:" ":class:" ":meth:" ":attr:" ":data:" ":exc:" ":obj:" ":const:"))

((interpreted_text
   "interpreted_text" @markup.link
   (role) @function.builtin)
 (#any-of? @function.builtin
   ":ref:" ":doc:" ":term:" ":numref:" ":download:" ":any:"
   ":keyword:" ":option:" ":envvar:" ":token:"
   ":pep:" ":PEP:" ":pep-reference:" ":rfc:" ":RFC:" ":rfc-reference:"
   ":mod:" ":func:" ":class:" ":meth:" ":attr:" ":data:" ":exc:" ":obj:" ":const:"))

; Domain-qualified cross-reference roles (:py:func:`x`, :cpp:class:`y`,
; :std:doc:`z`, …) — same treatment, matched on the whole token by domain prefix.
((interpreted_text
   (role) @function.builtin
   "interpreted_text" @markup.link)
 (#match? @function.builtin "^:(py|c|cpp|js|rst|std):[A-Za-z][A-Za-z0-9_-]*:$"))

((interpreted_text
   "interpreted_text" @markup.link
   (role) @function.builtin)
 (#match? @function.builtin "^:(py|c|cpp|js|rst|std):[A-Za-z][A-Za-z0-9_-]*:$"))

[
  (inline_target)
  (substitution_reference)
  (footnote_reference)
  (citation_reference)
  (reference)
] @markup.link

; Sphinx predefined substitutions resolve to built-in project values.
((substitution_reference) @constant.builtin
  (#any-of? @constant.builtin "|release|" "|version|" "|today|"))

; Comments
(comment) @comment

(comment
  "..") @comment

; Parse errors — clearly mark malformed markup, most commonly a missing blank
; line around a directive (a directive glued to adjacent text, or unindented
; content where an indented directive body was expected). reStructuredText makes
; blank lines structurally significant, so these trivial mistakes surface as ERROR
; nodes. Placed last so @error wins over any inner directive/role captures and the
; whole malformed span reads as one clear region.
(ERROR) @error
