#include "scanner.h"

#include <stdio.h>
#include <string.h>

#include "chars.c"
#include "parser.c"
#include "tokens.h"

/// Build a new `RSTScanner` object.
///
/// `destroy_rst_scanner` should be called to safely destroy this object.
static RSTScanner* new_rst_scanner()
{
  RSTScanner* scanner = malloc(sizeof(RSTScanner));

  scanner->advance = rst_scanner_advance;
  scanner->skip = rst_scanner_skip;

  scanner->indent_stack = malloc(sizeof(int) * RST_SCANNER_STACK_MAX_CAPACITY);
  scanner->length = 0;

  scanner->push = rst_scanner_push;
  scanner->pop = rst_scanner_pop;
  scanner->back = rst_scanner_back;

  scanner->lb_stack = malloc(sizeof(int) * RST_SCANNER_STACK_MAX_CAPACITY);
  scanner->lb_length = 0;

  scanner->lb_push = rst_scanner_lb_push;
  scanner->lb_pop = rst_scanner_lb_pop;
  scanner->lb_back = rst_scanner_lb_back;

  scanner->serialize = rst_scanner_serialize;
  scanner->deserialize = rst_scanner_deserialize;
  scanner->scan = rst_scanner_scan;

  return scanner;
}

static void destroy_rst_scanner(RSTScanner* scanner)
{
  free(scanner->indent_stack);
  free(scanner->lb_stack);
  free(scanner);
}

static void rst_scanner_advance(RSTScanner* scanner)
{
  TSLexer* lexer = scanner->lexer;
  scanner->previous = scanner->lookahead;
  lexer->advance(lexer, false);
  // Skip over the \r char in \r\n.
  if (lexer->lookahead == CHAR_CARRIAGE_RETURN) {
    lexer->advance(lexer, false);
  }
  scanner->lookahead = lexer->lookahead;
}

static void rst_scanner_skip(RSTScanner* scanner)
{
  TSLexer* lexer = scanner->lexer;
  scanner->previous = scanner->lookahead;
  lexer->advance(lexer, true);
  scanner->lookahead = lexer->lookahead;
}

static void rst_scanner_push(RSTScanner* scanner, int value)
{
  if (scanner->length >= RST_SCANNER_STACK_MAX_CAPACITY) {
    return;
  }
  scanner->indent_stack[scanner->length++] = value;
}

static int rst_scanner_pop(RSTScanner* scanner)
{
  if (scanner->length <= 0) {
    return 0;
  }
  return scanner->indent_stack[--scanner->length];
}

static int rst_scanner_back(const RSTScanner* scanner)
{
  if (scanner->length <= 0) {
    return 0;
  }
  return scanner->indent_stack[scanner->length - 1];
}

static void rst_scanner_lb_push(RSTScanner* scanner, int value)
{
  if (scanner->lb_length >= RST_SCANNER_STACK_MAX_CAPACITY) {
    return;
  }
  scanner->lb_stack[scanner->lb_length++] = value;
}

static int rst_scanner_lb_pop(RSTScanner* scanner)
{
  if (scanner->lb_length <= 0) {
    return 0;
  }
  return scanner->lb_stack[--scanner->lb_length];
}

static int rst_scanner_lb_back(const RSTScanner* scanner)
{
  if (scanner->lb_length <= 0) {
    return 0;
  }
  return scanner->lb_stack[scanner->lb_length - 1];
}

// Layout: [uint32 indent_count][indent ints...][lb ints...]. The header lets
// deserialize split the two stacks; the line-block tail is whatever remains.
static unsigned rst_scanner_serialize(RSTScanner* scanner, char* buffer)
{
  unsigned header = sizeof(uint32_t);
  unsigned indent_bytes = scanner->length * sizeof(int);
  unsigned lb_bytes = scanner->lb_length * sizeof(int);

  // Drop the line-block tail first, then the indent tail, if we run out of room.
  if (header + indent_bytes + lb_bytes > TREE_SITTER_SERIALIZATION_BUFFER_SIZE) {
    lb_bytes = 0;
  }
  if (header + indent_bytes + lb_bytes > TREE_SITTER_SERIALIZATION_BUFFER_SIZE) {
    indent_bytes = TREE_SITTER_SERIALIZATION_BUFFER_SIZE - header;
    indent_bytes -= indent_bytes % sizeof(int);
  }

  uint32_t indent_count = indent_bytes / sizeof(int);
  unsigned offset = 0;
  memcpy(buffer + offset, &indent_count, header);
  offset += header;
  memcpy(buffer + offset, scanner->indent_stack, indent_bytes);
  offset += indent_bytes;
  memcpy(buffer + offset, scanner->lb_stack, lb_bytes);
  offset += lb_bytes;
  return offset;
}

static void rst_scanner_deserialize(RSTScanner* scanner, const char* buffer, unsigned length)
{
  scanner->length = 0;
  scanner->lb_length = 0;

  if (buffer == NULL || length < sizeof(uint32_t)) {
    return;
  }

  unsigned header = sizeof(uint32_t);
  uint32_t indent_count = 0;
  memcpy(&indent_count, buffer, header);

  unsigned indent_bytes = indent_count * sizeof(int);
  memcpy(scanner->indent_stack, buffer + header, indent_bytes);
  scanner->length = indent_count;

  unsigned lb_bytes = length - header - indent_bytes;
  memcpy(scanner->lb_stack, buffer + header + indent_bytes, lb_bytes);
  scanner->lb_length = lb_bytes / sizeof(int);
}

static bool rst_scanner_scan(RSTScanner* scanner)
{
  TSLexer* lexer = scanner->lexer;
  const bool* valid_symbols = scanner->valid_symbols;
  int32_t current = lexer->lookahead;

  // If all valid symbols are true, tree-sitter is in correction mode,
  // we fallback to parse the content as a text node.
  // TODO: We don't want to parse anything in this case,
  // we should move the text node parsing to JS.
  if (valid_symbols[T_INVALID_TOKEN]) {
    if (!is_space(current) && valid_symbols[T_TEXT]) {
      return parse_text(scanner, true);
    }
    return false;
  }

  // A line block can end at a line that is neither blank nor a `|` line — a
  // dedent out of the block with no blank line between (e.g. an unindented
  // paragraph right after). No newline is consumed here, so parse_indent never
  // runs; close the still-open levels before the content is lexed. A dedent-out
  // line sits at a column below the block's base content column, while in-block
  // content sits at or beyond it, so the column comparison distinguishes them.
  if (scanner->lb_length > 0 && current != '|' && !is_space(current)
      && lexer->get_column(lexer) < (uint32_t)scanner->lb_stack[0]) {
    // Nested levels carry a grammar wrapper, closed one per scan...
    if (scanner->lb_length > 1 && valid_symbols[T_LINE_BLOCK_DEDENT]) {
      lexer->mark_end(lexer);
      scanner->lb_pop(scanner);
      lexer->result_symbol = T_LINE_BLOCK_DEDENT;
      return true;
    }
    // ...then drop the (wrapper-less) base level; fall through to normal lexing.
    scanner->lb_length = 0;
  }

  if (is_adornment_char(current)
      && (valid_symbols[T_OVERLINE] || valid_symbols[T_TRANSITION])) {
    return parse_overline(scanner);
  }

  if (is_adornment_char(current)
      && (valid_symbols[T_UNDERLINE] || valid_symbols[T_TRANSITION])) {
    return parse_underline(scanner);
  }

  if (is_adornment_char(current) && valid_symbols[T_QUOTED_LITERAL_BLOCK]) {
    return parse_quoted_literal_block(scanner);
  }

  if (current == '.' && valid_symbols[T_EXPLICIT_MARKUP_START]) {
    return parse_explict_markup_start(scanner);
  }

  if (is_attribution_mark(current) && valid_symbols[T_ATTRIBUTION_MARK]) {
    return parse_attribution_mark(scanner);
  }

  if (current == '['
      && (valid_symbols[T_FOOTNOTE_LABEL] || valid_symbols[T_CITATION_LABEL])) {
    return parse_label(scanner);
  }

  if (current == '_' && valid_symbols[T_TARGET_NAME]) {
    return parse_target_name(scanner);
  }

  if (current == '_' && valid_symbols[T_ANONYMOUS_TARGET_MARK]) {
    return parse_anonymous_target_mark(scanner);
  }

  if (current == '|' && valid_symbols[T_SUBSTITUTION_MARK]) {
    return parse_substitution_mark(scanner);
  }

  if (current == '|'
      && (valid_symbols[T_LINE_BLOCK_MARK]
          || valid_symbols[T_LINE_BLOCK_INDENT]
          || valid_symbols[T_LINE_BLOCK_DEDENT])) {
    return parse_line_block(scanner);
  }

  if (current == '>' && valid_symbols[T_DOCTEST_BLOCK_MARK]) {
    return parse_doctest_block_mark(scanner);
  }

  if (is_alphanumeric(current) && valid_symbols[T_DIRECTIVE_NAME]) {
    return parse_directive_name(scanner);
  }

  if (is_inline_markup_start_char(current)
      && (valid_symbols[T_EMPHASIS]
          || valid_symbols[T_STRONG]
          || valid_symbols[T_INTERPRETED_TEXT]
          || valid_symbols[T_INTERPRETED_TEXT_PREFIX]
          || valid_symbols[T_LITERAL]
          || valid_symbols[T_SUBSTITUTION_REFERENCE]
          || valid_symbols[T_INLINE_TARGET]
          || valid_symbols[T_FOOTNOTE_REFERENCE]
          || valid_symbols[T_CITATION_REFERENCE]
          || valid_symbols[T_REFERENCE])) {
    return parse_inline_markup(scanner);
  }

  if ((is_numeric_bullet(current) || current == '(')
      && valid_symbols[T_NUMERIC_BULLET]) {
    return parse_numeric_bullet(scanner);
  }

  if (is_char_bullet(current)
      && (valid_symbols[T_CHAR_BULLET]
          || (current == '-' && valid_symbols[T_OPTION_MARK]))) {
    return parse_char_bullet(scanner);
  }

  // A DOS/VMS ``/V`` option list marker in a context where the adornment path
  // is inactive (``/`` is an adornment char, so at top level it is handled via
  // fallback_adornment instead).
  if (current == '/' && valid_symbols[T_OPTION_MARK]) {
    scanner->advance(scanner);  // consume '/'
    if (parse_option_marker(scanner)) {
      return true;
    }
    return parse_text(scanner, true);
  }

  if (current == ':' && (valid_symbols[T_LITERAL_INDENTED_BLOCK_MARK] || valid_symbols[T_LITERAL_QUOTED_BLOCK_MARK])) {
    return parse_literal_block_mark(scanner);
  }

  if (current == ':' && (valid_symbols[T_ROLE_NAME_PREFIX] || valid_symbols[T_ROLE_NAME_SUFFIX])) {
    return parse_role(scanner);
  }

  if (current == ':' && valid_symbols[T_FIELD_MARK]) {
    return parse_field_mark(scanner);
  }

  if (current == ':' && valid_symbols[T_FIELD_MARK_END]) {
    return parse_field_mark_end(scanner);
  }

  if (is_abc(current) && valid_symbols[T_STANDALONE_HYPERLINK]) {
    return parse_standalone_hyperlink(scanner);
  }

  if (!is_space(current)
      && !is_internal_reference_char(current)
      && !is_start_char(current)
      && !is_end_char(current)
      && valid_symbols[T_REFERENCE]) {
    return parse_reference(scanner);
  }

  if (!is_space(current) && valid_symbols[T_TEXT]) {
    return parse_text(scanner, true);
  }

  if (is_space(current)) {
    return parse_indent(scanner);
  }

  return false;
}
