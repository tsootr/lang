/**
 * The grammar of Tsootr for tree-sitter, used by Neovim and Zed.
 *
 * It follows the pages L0086 to L0091 of the reference (docs/reference). It accepts more than
 * the compiler: an editor shows programs that aren't finished yet.
 */
/// <reference types="tree-sitter-cli/dsl" />
// @ts-check

// The levels of the operators (R2136). A higher one binds tighter.
const P = {
  closure: 1, low: 2, catch: 3, orElse: 4, or: 5, and: 6, compare: 7, range: 8, bitOr: 9,
  bitXor: 10, bitAnd: 11, shift: 12, add: 13, multiply: 14, unary: 15, postfix: 16,
};

/** The reserved words (R2735). After a `.`, and as the name of a function or field, they are names (R0119). */
const WORDS = [
  'as', 'bench', 'break', 'capability', 'catch', 'comptime', 'continue', 'contract', 'defer', 'derive',
  'else', 'errdefer', 'export', 'fail', 'fails', 'false', 'fn', 'for', 'fuzz', 'guard', 'if', 'impl',
  'import', 'in', 'is', 'loop', 'match', 'mut', 'none', 'own', 'parallel', 'quote', 'return', 'scope',
  'select', 'self', 'Self', 'spawn', 'struct', 'subscript', 'test', 'trait', 'true', 'try', 'type',
  'using', 'val', 'variant', 'where', 'while', 'with', 'yield',
];

/** Words that are special in one place only (R2736), where an expression or a name can stand as well. */
const LOCAL = ['timeout', 'race', 'measure', 'after', 'default', 'invariant', 'helper'];

const ALL = [...WORDS, ...LOCAL];

/** A name, which the tree calls `as`: an ordinary one, or one of these words. */
const named = (/** @type {any} */ identifier, /** @type {any} */ as, /** @type {string[]} */ words) =>
  choice(alias(identifier, as), alias(choice(...words), as));

/** `a, b, c,` @param {RuleOrLiteral} rule */
const sep1 = (rule) => seq(rule, repeat(seq(',', rule)), optional(','));
/** @param {RuleOrLiteral} rule */
const sep = (rule) => optional(sep1(rule));
/** The same where a `,` at the end belongs to something else. @param {RuleOrLiteral} rule */
const list = (rule) => prec.right(seq(rule, repeat(seq(',', rule))));

module.exports = grammar({
  name: 'tsootr',

  word: $ => $.identifier,

  externals: $ => [
    $.block_comment,
    $.raw_string,
    $._text,
    $._long_text,
    $._open_type_arguments,
    $._case_dot,
    $._never,
  ],

  extras: $ => [/[\s\uFEFF]/, $.line_comment, $.doc_comment, $.block_comment],

  supertypes: $ => [$._expression, $._type, $._pattern],

  conflicts: $ => [
    [$._ident, $._type_name, $.timeout_expression],
    [$._type_name, $.select_arm],
    [$._field_name, $._case_name],
    [$._ident, $.labeled],
    [$._ident, $._type_name, $.measure_expression],
    [$._ident, $._type_name, $.race_expression],
    [$._ident, $._type_name],
    [$._type_name, $.measure_expression],
    [$._type_name, $.race_expression],
    [$.fails_clause],
    [$.effects],
    [$.effects, $.sum_type],
    [$.fails_clause, $.sum_type],
    [$._value, $._argument],
    [$.contract_clause],
    [$.negative_number, $._literal_token],
    [$.tuple_expression, $.tuple_pattern],
    [$._binding, $.changing_pattern],
    [$._expression, $._pattern_literal],
    [$._expression, $.wildcard],
    [$.block, $.match_body],
    [$._value, $.assignment],
    [$._pattern, $.range_pattern],
    [$._name, $.labeled],
    [$._expression, $.struct_expression],
    [$._expression, $._binding],
    [$.tuple_expression, $.arguments],
    [$.list_expression, $.list_pattern],
    [$._ident, $.timeout_expression],
  ],

  rules: {
    // In a file there are only declarations. Examples in documents have statements, too.
    source_file: $ => seq(repeat($._statement), optional(field('value', $._operand))),

    // ---- Comments and names ------------------------------------------------------------

    line_comment: _ => token(prec(0, seq('//', /[^\n]*/))),
    doc_comment: _ => token(prec(1, choice(/\/\/\/([^\/\n][^\n]*)?/, /\/\/![^\n]*/))),

    identifier: _ => /[A-Za-z_][A-Za-z0-9_]*/,

    _ident: $ => named($.identifier, $.identifier, LOCAL),
    // The name of a function, a method, a field or a named argument.
    _name: $ => named($.identifier, $.identifier, ALL),
    _field_name: $ => named($.identifier, $.field_identifier, ALL),
    _member: $ => named($.identifier, $.field_identifier, ALL.filter(w => w !== 'spawn')),
    _type_name: $ => named($.identifier, $.type_identifier, LOCAL),
    _case_name: $ => named($.identifier, $.case_identifier, ALL),
    _attribute_name: $ => named($.identifier, $.attribute_name, ALL),
    _namespace: $ => alias($.identifier, $.namespace),

    // ---- Declarations ------------------------------------------------------------------

    _declaration: $ => choice(
      $.import_declaration,
      $.function_declaration,
      $.struct_declaration,
      $.variant_declaration,
      $.trait_declaration,
      $.impl_declaration,
      $.type_declaration,
      $.contract_declaration,
      $.derive_declaration,
      $.subscript_declaration,
      $.test_declaration,
      $.bench_declaration,
      $.fuzz_declaration,
      $.attribute,
      $.attribute_block,
    ),

    import_declaration: $ => seq(
      'import',
      field('path', $.import_path),
      optional(seq('.', '{', sep($.import_name), '}')),
      optional(seq('as', field('alias', $.identifier))),
      ';',
    ),
    import_path: $ => seq(choice('~', $._segment), repeat(seq('/', $._segment))),
    _segment: $ => alias(token(prec(-1, /[A-Za-z_][A-Za-z0-9_]*([.\-][A-Za-z_][A-Za-z0-9_]*)*/)), $.namespace),
    import_name: $ => seq(field('name', $._ident), optional(seq('as', field('alias', $._ident)))),

    // Which of them fit a declaration is for the compiler.
    _modifiers: $ => repeat1(choice($.visibility, 'helper', 'capability')),
    visibility: _ => prec.right(seq('export', optional(seq('(', 'package', ')')), optional(choice('readonly', 'opaque')))),

    attribute: $ => prec.right(1, seq(
      choice(seq('@', field('name', $._attribute_name)), alias('@system', $.system_mark)),
      optional(field('arguments', $.arguments)),
    )),
    attribute_block: $ => seq('@', '{', sep($.attribute_entry), '}'),
    attribute_entry: $ => seq(
      field('name', $._attribute_name),
      optional(choice(
        seq(':', field('value', $._operand)),
        prec.dynamic(1, seq(':', field('arguments', $.arguments))),
      )),
    ),

    function_declaration: $ => seq(
      optional($._modifiers),
      optional('comptime'),
      'fn',
      field('name', $._name),
      optional(field('type_parameters', $.type_parameters)),
      field('parameters', $.parameters),
      optional(seq('->', field('return_type', $._type))),
      repeat($._promise),
      choice(field('body', $.block), seq('=>', field('body', $._value), ';'), ';'),
    ),
    _promise: $ => choice($.fails_clause, $.effects, $.where_clause, $.contract_clause),
    parameters: $ => seq('(', sep(choice($.self_parameter, $.parameter)), ')'),
    self_parameter: $ => seq(optional($._convention), 'self'),
    parameter: $ => seq(
      optional(choice('comptime', $._convention)),
      field('name', choice($._ident, '_')),
      ':',
      field('type', $._type),
      optional(seq('=', field('default', $._operand))),
    ),
    _convention: _ => choice('mut', 'own'),
    // In a function type, the list goes on unless a name with `:` follows (R2728).
    fails_clause: $ => seq('fails', $._type, repeat(seq(',', $._type))),
    effects: $ => seq('with', $._type, repeat(seq(',', $._type))),
    where_clause: $ => seq('where', list(seq($._type, ':', $.bounds))),
    bounds: $ => $._type,
    contract_clause: $ => seq(choice('requires', 'ensures'), list($.clause), optional(',')),
    clause: $ => prec.right(seq($._operand, optional(seq('else', $._operand)))),

    type_parameters: $ => seq('<', sep1($.type_parameter), '>'),
    type_parameter: $ => seq(
      optional('comptime'),
      field('name', $._type_name),
      optional(seq(':', field('bounds', $.bounds))),
      optional(seq('=', field('default', $._type))),
    ),

    struct_declaration: $ => seq(
      optional($._modifiers),
      'struct',
      field('name', $._type_name),
      optional(field('type_parameters', $.type_parameters)),
      optional($.where_clause),
      choice(field('body', $.field_list), seq(field('body', $.tuple_fields), ';'), ';'),
    ),
    field_list: $ => seq('{', sep(seq(repeat($._attributes), choice($.field_declaration, $.invariant))), '}'),
    _attributes: $ => choice($.attribute, $.attribute_block),
    field_declaration: $ => seq(
      field('name', $._field_name),
      ':',
      field('type', $._type),
      optional(seq('=', field('default', $._operand))),
    ),
    invariant: $ => seq('invariant', $.clause),
    tuple_fields: $ => seq('(', sep(seq(repeat($._attributes), $._type)), ')'),

    variant_declaration: $ => seq(
      optional($._modifiers),
      'variant',
      field('name', $._type_name),
      optional(field('type_parameters', $.type_parameters)),
      optional($.where_clause),
      field('body', $.case_list),
    ),
    case_list: $ => seq('{', sep(seq(repeat($._attributes), $.case_declaration)), '}'),
    case_declaration: $ => seq(
      field('name', $._case_name),
      optional(field('fields', $.case_fields)),
      optional(seq('=', field('value', $._operand))),
    ),
    case_fields: $ => seq('(', sep($.case_field), ')'),
    case_field: $ => seq(repeat($._attributes), optional(seq(field('name', $._field_name), ':')), field('type', $._type)),

    trait_declaration: $ => seq(
      optional($._modifiers),
      'trait',
      field('name', $._type_name),
      optional(field('type_parameters', $.type_parameters)),
      optional(seq(':', field('bounds', $.bounds))),
      optional($.where_clause),
      field('body', $.member_list),
    ),
    impl_declaration: $ => seq(
      'impl',
      optional(field('type_parameters', $.type_parameters)),
      optional(seq(field('trait', $._type), 'for')),
      field('type', $._type),
      repeat(choice($.effects, $.where_clause)),
      field('body', $.member_list),
    ),
    member_list: $ => seq('{', repeat(choice(
      $.function_declaration,
      $.subscript_declaration,
      $.contract_declaration,
      $.type_declaration,
      $.let_statement,
      $._attributes,
    )), '}'),
    subscript_declaration: $ => seq(
      optional($._modifiers),
      'subscript',
      optional(field('type_parameters', $.type_parameters)),
      field('parameters', $.parameters),
      '->',
      field('return_type', $._type),
      repeat($._promise),
      choice(field('body', $.block), seq('=>', field('body', $._value), ';'), ';'),
    ),

    type_declaration: $ => seq(
      optional($._modifiers),
      'type',
      field('name', $._type_name),
      optional(field('type_parameters', $.type_parameters)),
      optional(seq(':', $.bounds)),
      optional(seq('=', field('type', $._type))),
      ';',
    ),
    contract_declaration: $ => seq(
      optional($._modifiers),
      'contract',
      field('name', $._ident),
      optional(field('type_parameters', $.type_parameters)),
      field('parameters', $.parameters),
      choice(seq('=', $.clause, ';'), seq('{', repeat(seq($.clause, ';')), '}')),
    ),
    derive_declaration: $ => seq(
      optional($._modifiers),
      'derive',
      field('name', $._type_name),
      field('parameters', $.parameters),
      '->',
      field('return_type', $._type),
      repeat(choice($.fails_clause, $.effects)),
      optional(seq('attrs', field('attributes', $.field_list))),
      field('body', $.block),
    ),

    test_declaration: $ => seq('test', choice(
      seq('group', field('name', $._string), field('body', $.block)),
      seq(
        field('name', $._string),
        optional(seq(
          'for', field('pattern', $._pattern), 'in', field('inputs', $._operand),
          optional(seq('where', $._operand)),
        )),
        optional($.effects),
        field('body', $.block),
      ),
    )),
    bench_declaration: $ => seq('bench', field('name', $._string), optional($.effects), field('body', $.block)),
    fuzz_declaration: $ => seq('fuzz', field('name', $._string), field('parameters', $.parameters), optional($.effects), field('body', $.block)),

    // ---- Types -------------------------------------------------------------------------

    _type: $ => choice($._base_type, $.sum_type),
    sum_type: $ => prec.left(seq($._type, '+', $._base_type)),
    _base_type: $ => choice($._path_type, $.generic_type, $.tuple_type, $.array_type, $.function_type),
    _path_type: $ => choice($._type_name, alias('Self', $.type_identifier), $.scoped_type),
    scoped_type: $ => seq(choice($._namespace, alias('Self', $.type_identifier), $.scoped_type), '.', alias($.identifier, $.type_identifier)),
    generic_type: $ => prec(1, seq(field('name', $._path_type), field('arguments', $.type_arguments))),
    type_arguments: $ => seq('<', $._type_argument_list, '>'),
    _type_argument_list: $ => sep1(choice($._type, $.number, $.associated_type, $.block)),
    associated_type: $ => seq(field('name', $._type_name), '=', field('type', $._type)),
    tuple_type: $ => seq('(', sep($._type), ')'),
    array_type: $ => seq('[', $._type, ';', $._operand, ']'),
    function_type: $ => prec.right(seq(
      'fn', '(', sep(seq(optional($._convention), $._type)), ')', '->', field('return_type', $._type),
      optional($.fails_clause), optional($.effects),
    )),

    // ---- Statements --------------------------------------------------------------------

    block: $ => seq('{', repeat($._statement), optional(field('value', $._value)), '}'),

    _statement: $ => choice(
      ';',
      $._declaration,
      $.let_statement,
      $.defer_statement,
      $.guard_statement,
      $.expression_statement,
    ),
    expression_statement: $ => choice(seq($._value, ';'), prec(1, $._ends_with_block)),
    _value: $ => choice($._expression, $.assignment),

    let_statement: $ => seq(
      optional($._modifiers),
      choice('val', 'mut'),
      field('pattern', $._pattern),
      optional(seq(':', field('type', $._type))),
      optional(seq('=', field('value', $._operand))),
      ';',
    ),
    assignment: $ => prec.right(seq(
      field('left', $._expression),
      field('operator', choice('=', '+=', '-=', '*=', '/=', '%=', '+%=', '-%=', '*%=', '&=', '|=', '^=', '<<=', '>>=')),
      field('right', $._expression),
    )),
    defer_statement: $ => seq(choice('defer', 'errdefer'), choice(prec(1, $.block), seq($._value, ';'))),
    guard_statement: $ => seq('guard', field('condition', $._operand), 'else', field('body', $.block)),

    // ---- Expressions -------------------------------------------------------------------

    _expression: $ => choice(
      $._ident,
      $.self,
      alias('Self', $.type_identifier),
      '_',
      $._literal,
      $.unary_expression,
      $.binary_expression,
      $.range_expression,
      $.is_expression,
      $.catch_expression,
      $.try_expression,
      $.jump_expression,
      $.comptime_expression,
      $.call_expression,
      $.index_expression,
      $.field_expression,
      $.generic_expression,
      $.spawn_in_expression,
      $.case_expression,
      $.struct_expression,
      $.list_expression,
      $.array_expression,
      $.map_expression,
      $.tuple_expression,
      $.closure,
      $._ends_with_block,
    ),
    // An expression as a part of something else. One rule for all places makes the parser smaller.
    _operand: $ => $._expression,
    self: _ => 'self',

    unary_expression: $ => prec(P.unary, seq(field('operator', choice('-', '!', '~', '&')), field('operand', $._expression))),

    binary_expression: $ => {
      /** @type {[number, string[]][]} */
      const levels = [
        [P.or, ['||']], [P.and, ['&&']], [P.compare, ['==', '!=', '<', '<=', '>', '>=', 'in']],
        [P.bitOr, ['|']], [P.bitXor, ['^']], [P.bitAnd, ['&']], [P.shift, ['<<', '>>']],
        [P.add, ['+', '-', '+%', '-%']], [P.multiply, ['*', '/', '%', '*%']],
      ];
      /** @param {string[]} words */
      const all = (words) => seq(
        field('left', $._expression), field('operator', words.length > 1 ? choice(...words) : words[0]), field('right', $._expression),
      );
      return choice(prec.right(P.orElse, all(['??'])), ...levels.map(([level, words]) => prec.left(level, all(words))));
    },
    range_expression: $ => prec.left(P.range, choice(
      seq($._expression, choice('..', '..='), $._expression),
      seq($._expression, '..'),
      seq(choice('..', '..='), $._expression),
      '..',
    )),
    is_expression: $ => prec.left(P.compare, seq(field('value', $._expression), 'is', field('pattern', $._pattern))),

    catch_expression: $ => prec.left(P.catch, seq(field('value', $._expression), $.catch_clause)),
    catch_clause: $ => prec.right(P.catch, seq('catch', choice(
      prec.dynamic(2, seq(field('name', choice($.identifier, '_')), field('body', $.block))),
      prec.dynamic(1, field('body', $.match_body)),
      field('value', $._operand),
    ))),

    try_expression: $ => prec.right(P.low, seq('try', $._operand, optional(seq('context', $._string)))),
    jump_expression: $ => prec.right(P.low, choice(
      seq(choice('return', 'break'), optional($._operand)),
      seq('continue', optional($.identifier)),
      seq(choice('fail', 'yield'), $._operand),
    )),
    comptime_expression: $ => prec.right(P.unary, seq('comptime', choice($._expression, seq('.', field('name', $._field_name))))),

    call_expression: $ => prec(P.postfix, seq(field('function', $._expression), field('arguments', $.arguments))),
    arguments: $ => seq('(', sep($._argument), ')'),
    _argument: $ => choice($._expression, $.named_argument),
    named_argument: $ => seq(field('name', $._name), ':', field('value', $._operand)),
    index_expression: $ => prec(P.postfix, seq(field('value', $._expression), '[', sep1($._argument), ']')),
    field_expression: $ => prec(P.postfix, seq(
      field('value', $._expression),
      choice('.', '?.'),
      field('field', choice($._member, alias(/\d+/, $.number))),
    )),
    generic_expression: $ => prec(P.postfix, seq(
      field('value', $._expression),
      field('arguments', alias($._open_arguments, $.type_arguments)),
    )),
    _open_arguments: $ => seq(alias($._open_type_arguments, '<'), $._type_argument_list, '>'),
    spawn_in_expression: $ => prec(P.postfix, seq(
      field('scope', $._expression), '.', 'spawn', field('value', $._spawned),
    )),
    _spawned: $ => prec.right(P.low, $._expression),
    case_expression: $ => seq(alias(choice($._case_dot, '.'), '.'), field('name', $._case_name)),

    // After a condition, a `{` opens the block (R2724), so this comes second.
    struct_expression: $ => prec.dynamic(-1, seq(
      field('type', choice(
        $._type_name, alias('Self', $.type_identifier), $.field_expression, $.generic_expression,
      )),
      field('body', $.field_values),
    )),
    field_values: $ => seq('{', sep(choice($.field_value, $.shorthand_field, $.rest)), '}'),
    field_value: $ => seq(field('name', $._field_name), ':', field('value', $._operand)),
    shorthand_field: $ => $._ident,
    rest: $ => seq('..', optional($._operand)),

    list_expression: $ => seq('[', sep($._expression), ']'),
    array_expression: $ => seq('[', $._operand, ';', $._operand, ']'),
    map_expression: $ => choice(seq('[', ':', ']'), seq('[', sep1($.map_entry), ']')),
    map_entry: $ => seq(field('key', $._operand), ':', field('value', $._operand)),
    tuple_expression: $ => seq('(', sep($._value), ')'),

    closure: $ => prec.right(P.closure, seq(
      'fn',
      optional($.captures),
      field('parameters', $.closure_parameters),
      optional(seq('->', field('return_type', $._type))),
      repeat(choice($.fails_clause, $.effects)),
      choice(seq('=>', field('body', $._value)), field('body', $.block)),
    )),
    captures: $ => seq('[', sep(seq($._ident, optional(seq('=', $._operand)))), ']'),
    closure_parameters: $ => seq('(', sep($.closure_parameter), ')'),
    closure_parameter: $ => seq(optional('own'), field('pattern', $._pattern), optional(seq(':', field('type', $._type)))),

    _ends_with_block: $ => choice(
      $.block,
      $.if_expression,
      $.match_expression,
      $.labeled,
      $._loop,
      $.scope_expression,
      $.timeout_expression,
      $.race_expression,
      $.measure_expression,
      $.select_expression,
      $.using_expression,
      $.system_block,
      $.spawn_expression,
      $.quote_expression,
    ),

    if_expression: $ => prec.right(seq(
      'if', field('condition', $._operand), field('then', $.block),
      optional(seq('else', field('else', choice($.block, $.if_expression)))),
    )),
    match_expression: $ => seq('match', field('value', $._operand), field('body', $.match_body)),
    match_body: $ => seq('{', repeat($.match_arm), optional(alias($.last_arm, $.match_arm)), '}'),
    _arm_head: $ => seq(field('pattern', $._pattern), optional(seq('if', field('condition', $._operand))), '=>'),
    match_arm: $ => seq($._arm_head, choice(
      seq(field('value', $._value), ','),
      prec(1, seq(field('value', $._ends_with_block), optional(','))),
    )),
    last_arm: $ => seq($._arm_head, field('value', $._value)),

    labeled: $ => seq(field('label', alias($.identifier, $.label)), ':', $._loop),
    _loop: $ => choice($.loop_expression, $.for_expression, $.while_expression, $.parallel_expression),
    parallel_expression: $ => seq('parallel', optional(field('arguments', $.arguments)), $.for_expression),
    loop_expression: $ => seq('loop', field('body', $.block)),
    while_expression: $ => seq('while', field('condition', $._operand), field('body', $.block)),
    for_expression: $ => seq(
      'for',
      optional('mut'),
      field('pattern', list($._pattern)),
      'in',
      optional('own'),
      field('value', $._operand),
      field('body', $.block),
    ),
    scope_expression: $ => seq('scope', optional(seq('as', field('name', $._ident))), field('body', $.block)),
    timeout_expression: $ => prec.dynamic(1, seq('timeout', '(', $._operand, ')', field('body', $.block))),
    race_expression: $ => prec.dynamic(1, seq('race', field('body', $.block))),
    measure_expression: $ => prec.dynamic(1, seq('measure', field('body', $.block))),
    spawn_expression: $ => prec.right(P.low, seq('spawn', $._operand)),
    system_block: $ => prec(2, seq(alias('@system', $.system_mark), field('body', $.block))),
    using_expression: $ => seq('using', list(seq(field('name', $._type), '=', field('value', $._operand))), field('body', $.block)),
    select_expression: $ => seq('select', '{', repeat($.select_arm), '}'),
    select_arm: $ => seq(
      choice(seq(field('pattern', $._pattern), '=', $._operand), seq('after', '(', $._operand, ')'), 'default'),
      '=>',
      choice(seq(field('value', $._value), ','), prec(1, seq(field('value', $._ends_with_block), optional(',')))),
    ),

    // What stands in `quote` is code that a derive makes: here it is only a list of tokens.
    quote_expression: $ => seq('quote', $.quoted),
    quoted: $ => seq('{', repeat($._quoted), '}'),
    _quoted: $ => choice(
      $.quoted,
      seq('(', repeat($._quoted), ')'),
      seq('[', repeat($._quoted), ']'),
      $.identifier, $.self, $._literal_token,
      ...WORDS.filter(w => !['self', 'true', 'false', 'none'].includes(w)),
      /[@.,;:=<>+\-*\/%&|^!~?_]/, '->', '=>', '==', '!=', '<=', '>=', '&&', '||', '..', '..=', '??', '?.',
    ),

    // ---- Patterns ----------------------------------------------------------------------

    _pattern: $ => choice(
      $._binding,
      $.wildcard,
      $.either_pattern,
      $.named_pattern,
      $.changing_pattern,
      $.case_pattern,
      $.struct_pattern,
      $.tuple_pattern,
      $.list_pattern,
      $.range_pattern,
      $._pattern_literal,
    ),
    _binding: $ => $._ident,
    wildcard: _ => '_',
    _pattern_literal: $ => choice($._literal, alias($.negative_number, $.number)),
    negative_number: $ => seq('-', $.number),
    either_pattern: $ => prec.left(1, seq($._pattern, '|', $._pattern)),
    named_pattern: $ => prec(2, seq(field('name', $._ident), '@', $._pattern)),
    changing_pattern: $ => seq('mut', $._ident),
    _pattern_path: $ => prec(1, choice($._type_name, alias('Self', $.type_identifier), $.pattern_path)),
    pattern_path: $ => prec.left(3, seq($._pattern_path, optional($.type_arguments), '.', $._case_name)),
    case_pattern: $ => prec.right(3, choice(
      seq(alias(choice($._case_dot, '.'), '.'), field('name', $._case_name), optional($.pattern_fields)),
      seq(field('name', $._pattern_path), $.pattern_fields),
      $.pattern_path,
    )),
    pattern_fields: $ => seq('(', sep(choice($.pattern_field, $._pattern, $.rest_pattern)), ')'),
    pattern_field: $ => seq(field('name', $._field_name), ':', field('pattern', $._pattern)),
    rest_pattern: _ => '..',
    struct_pattern: $ => prec.dynamic(-1, prec(3, seq(
      field('type', $._pattern_path), optional($.type_arguments),
      '{', sep(choice($.pattern_field, seq(optional('mut'), $.shorthand_field), $.rest_pattern)), '}',
    ))),
    tuple_pattern: $ => seq('(', sep(choice($._pattern, $.typed_pattern)), ')'),
    typed_pattern: $ => seq($._ident, ':', $._type),
    list_pattern: $ => seq('[', sep(choice($._pattern, $.rest_pattern)), ']'),
    range_pattern: $ => seq($._pattern_literal, choice('..', '..='), $._pattern_literal),

    // ---- Literals ----------------------------------------------------------------------

    _literal: $ => choice($._literal_token),
    _literal_token: $ => choice($.number, $.duration, $.boolean, $.none, $.character, $.byte_string, $._string),
    number: _ => token(choice(
      /0x[0-9a-fA-F][0-9a-fA-F_]*/, /0o[0-7][0-7_]*/, /0b[01][01_]*/,
      /\d[\d_]*(\.\d[\d_]*)?([eE][+-]?\d[\d_]*)?/,
    )),
    duration: _ => token(/\d[\d_]*(\.\d[\d_]*)?([eE][+-]?\d[\d_]*)?(ns|us|ms|s|m|h|d)/),
    boolean: _ => choice('true', 'false'),
    none: _ => 'none',
    character: _ => token(/b?'([^'\\\n]|\\([^u]|x[0-9a-fA-F]{2}|u\{[0-9a-fA-F]*\}))'/),
    byte_string: _ => token(/b"([^"\\\n]|\\[^\n])*"/),

    _string: $ => choice($.string, $.raw_string, $.tagged_string),
    string: $ => choice($._short, $._long),
    _short: $ => seq('"', repeat(choice(alias($._text, $.string_content), $.escape_sequence, $.interpolation)), token.immediate('"')),
    _long: $ => seq('"""', repeat(choice(alias($._long_text, $.string_content), $.escape_sequence, $.interpolation)), token.immediate('"""')),
    // A tag touches its text (R2718).
    tagged_string: $ => prec(P.postfix, seq(field('tag', $.identifier), field('text', alias($._touching, $.string)))),
    _touching: $ => choice(
      seq(token.immediate('"'), repeat(choice(alias($._text, $.string_content), $.escape_sequence, $.interpolation)), token.immediate('"')),
      seq(token.immediate('"""'), repeat(choice(alias($._long_text, $.string_content), $.escape_sequence, $.interpolation)), token.immediate('"""')),
    ),
    escape_sequence: _ => token.immediate(choice('{{', '}}', /\\([^u\n]|x[0-9a-fA-F]{2}|u\{[0-9a-fA-F]*\})/)),
    interpolation: $ => seq(token.immediate('{'), $._operand, optional($.format), '}'),
    format: _ => token(prec(1, /:[^}"\n]*/)),
  },
});
