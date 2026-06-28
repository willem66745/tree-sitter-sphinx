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

(complete)


Phase 2 — close grammar gaps
============================

Known limitations inherited from the upstream grammar:

- [ ] Nested line blocks.
- [ ] Option lists.
- [ ] Citation / footnote reference refactor.
- [ ] Definition list with classifiers separated by a blank line.
- [ ] Directives/roles nested inside another directive's *content* are not
  re-parsed (the content is an opaque indented text block), so their injections
  and highlights don't fire. Math/code in body contexts (list items, sections,
  block quotes) parse fine; only directive-in-directive-content is affected. This
  also blocks highlighting the *term definitions* inside a ``.. glossary::`` body
  (the definition list is part of that opaque content); the ``:term:``
  cross-reference role and its referenced text are already highlighted.


Known issues
============

- **Highlighter OOM on classifier definition lists.** Running ``tree-sitter test``
  with a highlight assertion (``^`` / ``<-``) that targets a *classifier*
  definition list (a ``term : classifier`` line) drives the tree-sitter CLI
  highlighter into an unbounded-memory loop that OOM-kills the run. Minimal repro
  (``test/highlight/x.rst``)::

      term : classifier
         A definition.

      ..   ^ markup.italic

  Plain ``tree-sitter parse`` is unaffected — only the highlight-assertion path
  loops. Either ingredient alone is safe (classifier without an assertion;
  def-list without a classifier; classifier plus a plain ``..`` comment). Until the
  upstream CLI is fixed, do **not** add such assertions, and run tests through
  ``test/run-guarded.sh`` (wired into the Makefile ``test`` targets), which caps
  memory + wall-time so a recurrence aborts fast instead of taking down the machine.

- **Bullet marker highlights as punctuation, not ``markup.list``.** A raw
  ``tree-sitter query`` of ``highlights.scm`` matches ``"bullet" @markup.list`` on a
  ``-`` list marker, but the highlighter resolves the same position to
  ``punctuation.special``. The bullet capture is therefore effectively shadowed, so
  ``markup.list`` is left untested in ``test/highlight/blocks.rst``. Needs
  investigation (capture precedence / which node the marker actually is) before the
  bullet can be asserted.


Phase 3 — Sphinx-specific syntax
================================

- [ ] Note on MyST (Markdown) Sphinx sources — out of scope or a sibling
  grammar?


Phase 4 — packaging & ecosystem
===============================

- [ ] CI running ``tree-sitter test`` (and highlight tests) on every push.
- [ ] WASM build for the playground.
- [ ] Upstream queries to nvim-treesitter / Helix / Zed where useful.
- [ ] Publish bindings (npm, crates.io, PyPI) once the grammar stabilises.


Editor integration
==================

``highlights.scm``, ``injections.scm`` and ``folds.scm`` ship today. Remaining:

- [ ] ``indents.scm`` and ``locals.scm`` queries.
- [ ] Declare the supported Neovim version floor (the committed parser is
  ABI 15 → Neovim ≥ 0.11) in packaging metadata, not just the README.
