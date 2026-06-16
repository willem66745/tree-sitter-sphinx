==========================
tree-sitter-sphinx roadmap
==========================

A phased plan for growing this grammar into solid Sphinx support. Sphinx is
built on reStructuredText, so the base syntax comes from reStructuredText
(vendored from `tree-sitter-rst`_); the Sphinx-specific value is added mostly
through queries and a few incremental grammar additions.

References:

- reStructuredText spec: https://docutils.sourceforge.io/
- Sphinx docs: https://www.sphinx-doc.org/en/master/index.html

.. _tree-sitter-rst: https://github.com/stsewd/tree-sitter-rst


Phase 0 — bootstrap (done)
==========================

- [x] Assess prior art; vendor the mature MIT ``tree-sitter-rst`` grammar +
  external scanner as the base, renamed to ``sphinx``.
- [x] Regenerate the parser and confirm a clean build on the installed
  tree-sitter CLI.
- [x] ``queries/sphinx/injections.scm`` — embedded language injection for
  ``.. code-block::`` / ``code`` / ``sourcecode`` / ``raw``, ``.. math::`` and
  ``:math:`` (LaTeX), ``.. csv-table::`` (CSV), doctest blocks (Python).
- [x] ``queries/sphinx/highlights.scm`` — directives, roles, sections, inline
  markup, lists, references, comments.
- [x] Self-contained Neovim debug harness (``nvim/init.lua``).
- [x] Example document and corpus tests (carried over + Sphinx cases).


Phase 1 — Sphinx roles & directives
===================================

- [ ] Flesh out highlighting for Sphinx roles/domains: ``:ref:``, ``:doc:``,
  ``:py:func:``, ``:py:class:``, ``:cpp:*``, ``:c:*``, etc.
- [ ] Recognise more Sphinx directives (``automodule``, ``autoclass``,
  ``literalinclude``, ``versionadded``, ``deprecated``, ``seealso`` …).
- [ ] Polish ``math`` injection (block + inline) and verify nested injections.
- [ ] Highlight tests (``test/highlight/``) so query regressions are caught.


Phase 2 — close grammar gaps
============================

Known limitations inherited from the upstream grammar:

- [ ] Blank lines between list items.
- [ ] Nested line blocks.
- [ ] Option lists.
- [ ] Citation / footnote reference refactor.
- [ ] Definition list with classifiers separated by a blank line.


Phase 3 — Sphinx-specific syntax
================================

- [ ] Substitutions and substitution references (``|name|``) in a Sphinx light.
- [ ] Glossary terms and ``:term:`` cross-references.
- [ ] Field-list metadata (``:author:``, ``:orphan:`` …) awareness.
- [ ] Note on MyST (Markdown) Sphinx sources — out of scope or a sibling
  grammar?


Phase 4 — packaging & ecosystem
===============================

- [ ] CI running ``tree-sitter test`` (and highlight tests) on every push.
- [ ] WASM build for the playground.
- [ ] Upstream queries to nvim-treesitter / Helix / Zed where useful.
- [ ] Publish bindings (npm, crates.io, PyPI) once the grammar stabilises.
