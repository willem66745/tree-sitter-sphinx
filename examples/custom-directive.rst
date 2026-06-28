Custom directive injections
===========================

These directives are not built into ``injections.scm``; the debug harness
registers them via ``sphinx_injections.setup()`` so their bodies highlight as the
embedded language. Open this file with ``nvim -u nvim/init.lua`` and run
``:InspectTree`` (or just look at the highlighting).

Language from the directive argument (like ``code-block``):

.. my-code:: python

   def greet(name: str) -> str:
       return f"hello, {name}"

Language from a directive option (the kroki pattern):

.. kroki::
   :type: plantuml

   @startuml
   Alice -> Bob: hello
   Bob --> Alice: hi
   @enduml

Fixed language (no argument, no option):

.. mermaid::

   graph TD
       A[Start] --> B{Decision}
       B -->|yes| C[Done]
