// The tokens of Tsootr that a regular expression can't describe: comments inside each other, the
// parts of a text between its values, and the `<` of type arguments in an expression.

#include "tree_sitter/parser.h"

enum { BLOCK_COMMENT, RAW_STRING, TEXT, LONG_TEXT, OPEN_TYPE_ARGUMENTS, CASE_DOT, NEVER };

static bool is_space(int32_t c) { return c == ' ' || c == '\n' || c == '\t' || c == '\r'; }
static bool is_upper(int32_t c) { return c >= 'A' && c <= 'Z'; }
static bool is_word(int32_t c) {
    return is_upper(c) || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_';
}
static void next(TSLexer *l) { l->advance(l, false); }

// From the `*` of `/*` on (R2704).
static bool block_comment(TSLexer *l) {
    next(l);
    for (unsigned depth = 1; depth > 0;) {
        if (l->eof(l)) return false;
        int32_t c = l->lookahead;
        next(l);
        if (c == '/' && l->lookahead == '*') { next(l); depth++; }
        else if (c == '*' && l->lookahead == '/') { next(l); depth--; }
    }
    l->mark_end(l);
    l->result_symbol = BLOCK_COMMENT;
    return true;
}

// `r"…"`, `re"…"` and the same with three quotes (R2716, R2717), from the `r` on.
static bool raw_string(TSLexer *l) {
    next(l);
    if (l->lookahead == 'e') next(l);
    if (l->lookahead != '"') return false;
    l->result_symbol = RAW_STRING;
    next(l);
    bool is_long = false;
    if (l->lookahead == '"') {
        next(l);
        l->mark_end(l);
        if (l->lookahead != '"') return true;
        next(l);
        is_long = true;
    }
    for (unsigned quotes = 0; !l->eof(l);) {
        int32_t c = l->lookahead;
        if (!is_long && c == '\n') return false;
        next(l);
        quotes = c == '"' ? quotes + 1 : 0;
        if (quotes == (is_long ? 3 : 1)) { l->mark_end(l); return true; }
    }
    return false;
}

// What stands in a text up to its end, an escape or a value.
static bool text(TSLexer *l, bool is_long) {
    bool some = false;
    l->result_symbol = is_long ? LONG_TEXT : TEXT;
    for (;; some = true) {
        int32_t c = l->lookahead;
        if (l->eof(l) || c == '\\' || c == '{' || c == '}' || (!is_long && (c == '"' || c == '\n'))) break;
        if (c == '"') {
            l->mark_end(l);
            next(l);
            if (l->lookahead == '"') {
                next(l);
                if (l->lookahead == '"') return some;
            }
            continue;
        }
        next(l);
    }
    l->mark_end(l);
    return some;
}

// Whether the `<` opens type arguments (R2722): a matching `>` follows with only types and
// numbers between them, and behind it one of `( . { ? ) ] , ; }`.
static bool type_arguments(TSLexer *l) {
    next(l);
    l->mark_end(l);
    l->result_symbol = OPEN_TYPE_ARGUMENTS;
    if (l->lookahead == '=' || l->lookahead == '<') return false;
    int depth = 1, brackets = 0;
    for (unsigned n = 0; n < 1000 && !l->eof(l); n++) {
        int32_t c = l->lookahead;
        next(l);
        if (c == '-') {
            if (l->lookahead == '>') next(l);
            else if (!(l->lookahead >= '0' && l->lookahead <= '9')) return false;
        } else if (c == '=') {
            if (l->lookahead == '>' || l->lookahead == '=') return false;
        } else if (c == '<') depth++;
        else if (c == '(' || c == '[') brackets++;
        else if (c == ')' || c == ']') { if (--brackets < 0) return false; }
        else if (c == '>') {
            if (--depth > 0) continue;
            if (brackets != 0) return false;
            while (is_space(l->lookahead)) next(l);
            c = l->lookahead;
            return c == '(' || c == '.' || c == '{' || c == '?' || c == ')' || c == ']' || c == ',' || c == ';' || c == '}';
        } else if (!(is_word(c) || is_space(c) || c == ',' || c == '.' || c == ';' || c == '+')) return false;
    }
    return false;
}

void *tree_sitter_tsootr_external_scanner_create(void) { return NULL; }
void tree_sitter_tsootr_external_scanner_destroy(void *p) { (void)p; }
unsigned tree_sitter_tsootr_external_scanner_serialize(void *p, char *b) { (void)p; (void)b; return 0; }
void tree_sitter_tsootr_external_scanner_deserialize(void *p, const char *b, unsigned n) { (void)p; (void)b; (void)n; }

bool tree_sitter_tsootr_external_scanner_scan(void *p, TSLexer *l, const bool *valid) {
    (void)p;
    // After a mistake, tree-sitter says that everything is possible.
    bool lost = valid[NEVER];
    if (!lost && valid[TEXT]) return text(l, false);
    if (!lost && valid[LONG_TEXT]) return text(l, true);
    while (is_space(l->lookahead) || l->lookahead == 0xFEFF) l->advance(l, true);
    switch (l->lookahead) {
        case '/':
            next(l);
            return l->lookahead == '*' && valid[BLOCK_COMMENT] && block_comment(l);
        case 'r': return valid[RAW_STRING] && raw_string(l);
        case '<': return !lost && valid[OPEN_TYPE_ARGUMENTS] && type_arguments(l);
        case '.':
            if (!valid[CASE_DOT]) return false;
            next(l);
            l->mark_end(l);
            l->result_symbol = CASE_DOT;
            return is_upper(l->lookahead);
        default: return false;
    }
}
