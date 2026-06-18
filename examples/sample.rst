Welcome
=======

A paragraph with a :ref:`cross reference` and ``inline literal``, plus
*emphasis* and **strong** text. See :py:func:`os.path.join` and
:cpp:class:`Container` for domain-qualified roles.

.. note::

   This is a Sphinx admonition.

.. code-block:: python
   :linenos:

   def hello(name):
       return f"Hello {name}"

.. code-block:: c

   int main(void) {
       return 0;
   }

.. math::

   E = mc^2

Inline math like :math:`\alpha + \beta` appears mid-paragraph, and the
single-line argument form is :math:`x` shown below.

.. math:: a^2 + b^2 = c^2
   :label: pythagoras

* a list item with embedded math:

  .. math::

     \sum_{i=1}^{n} i = \frac{n(n+1)}{2}

.. py:function:: spam(eggs)

   A domain-qualified directive.

.. versionadded:: 2.0
   The *spam* parameter.

.. toctree::
   :maxdepth: 2

   intro
   usage

Lists
-----

* bullet one
* bullet two

#. ordered one
#. ordered two
