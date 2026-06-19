.. NOTE: do not add a highlight assertion marker that targets a classifier
.. definition list (a "term : classifier" line). That combination drives
.. tree-sitter's highlighter into an unbounded-memory loop that OOM-kills the
.. test run. See TODO.rst, Known issues. Plain parsing is fine; only the
.. highlight-assertion path loops.

::

   literal text

..    ^ markup.raw.block

Intro paragraph.

   A plain block quote.

..    ^ markup.quote

Another paragraph.

   Quoted with attribution.

   -- Some Author

..       ^ markup.italic

| line one
| line two

..  ^ markup.raw.block
