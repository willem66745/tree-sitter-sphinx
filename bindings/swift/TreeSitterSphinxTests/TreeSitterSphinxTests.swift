import XCTest
import SwiftTreeSitter
import TreeSitterSphinx

final class TreeSitterSphinxTests: XCTestCase {
    func testCanLoadGrammar() throws {
        let parser = Parser()
        let language = Language(language: tree_sitter_sphinx())
        XCTAssertNoThrow(try parser.setLanguage(language),
                         "Error loading Sphinx grammar")
    }
}
