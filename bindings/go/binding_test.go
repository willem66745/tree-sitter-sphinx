package tree_sitter_sphinx_test

import (
	"testing"

	tree_sitter "github.com/tree-sitter/go-tree-sitter"
	tree_sitter_sphinx "github.com/willem66745/tree-sitter-sphinx/bindings/go"
)

func TestCanLoadGrammar(t *testing.T) {
	language := tree_sitter.NewLanguage(tree_sitter_sphinx.Language())
	if language == nil {
		t.Errorf("Error loading Sphinx grammar")
	}
}
