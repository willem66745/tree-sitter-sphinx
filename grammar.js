/**
 * @file Sphinx grammar for tree-sitter
 * @author Willem van Mourik
 * @license MIT
 */

/// <reference types="tree-sitter-cli/dsl" />
// @ts-check

export default grammar({
  name: "sphinx",

  rules: {
    // TODO: add the actual grammar rules
    source_file: $ => "hello"
  }
});
