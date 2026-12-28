/// A parsed Cucumber tag expression that can be evaluated against tags.
sealed class TagExpression {
  /// Creates a node in a parsed expression.
  const TagExpression();

  /// Returns whether this expression matches [tags].
  ///
  /// Tag names are matched exactly, including the `@` prefix when present.
  bool evaluate(Iterable<String> tags);

  /// Formats the expression with explicit grouping and escaping.
  @override
  String toString();
}

/// Parses [expression] into a [TagExpression].
///
/// An empty or whitespace-only expression matches every tag collection.
/// Escape parentheses, backslashes, or whitespace in a tag with a backslash.
/// Throws a [FormatException] for invalid syntax, including a trailing
/// unescaped backslash.
TagExpression parse(String expression) {
  final tokens = _tokenize(expression);
  if (tokens.isEmpty) {
    return const _True();
  }

  // Shunting yard: reduce pending operators into expression tree nodes.
  final operators = <_Symbol>[];
  final operands = <TagExpression>[];
  var expectsOperand = true;

  void expect({required bool operand}) {
    if (expectsOperand != operand) {
      _syntaxError(
        expression,
        'Expected ${expectsOperand ? 'operand' : 'operator'}',
      );
    }
  }

  void reduce() {
    final operator = operators.removeLast();
    final right = operands.removeLast();
    operands.add(
      operator == _Symbol.not
          ? _Not(right)
          : _Binary(operands.removeLast(), operator, right),
    );
  }

  for (final token in tokens) {
    switch (token) {
      case final _Symbol symbol && (_Symbol.not || _Symbol.openGroup):
        expect(operand: true);
        operators.add(symbol);
      case final _Symbol operator && (_Symbol.and || _Symbol.or):
        expect(operand: false);
        while (operators.isNotEmpty &&
            operators.last.precedence >= operator.precedence) {
          reduce();
        }
        operators.add(operator);
        expectsOperand = true;
      case _Symbol.closeGroup:
        expect(operand: false);
        while (operators.isNotEmpty && operators.last != _Symbol.openGroup) {
          reduce();
        }
        if (operators.isEmpty) {
          _syntaxError(expression, 'Unmatched )');
        }
        operators.removeLast();
      case _LiteralToken(:final value):
        expect(operand: true);
        operands.add(_Literal(value));
        expectsOperand = false;
    }
  }

  if (expectsOperand && tokens.last != _Symbol.openGroup) {
    _syntaxError(expression, 'Expected operand');
  }
  while (operators.isNotEmpty) {
    if (operators.last == _Symbol.openGroup) {
      _syntaxError(expression, 'Unmatched (');
    }
    reduce();
  }
  return operands.single;
}

sealed class _Token {}

final class _LiteralToken implements _Token {
  const _LiteralToken(this.value);

  final String value;
}

enum _Symbol implements _Token {
  openGroup(-1),
  closeGroup(-1),
  or(0),
  and(1),
  not(2);

  const _Symbol(this.precedence);

  final int precedence;
}

List<_Token> _tokenize(String expression) {
  final tokens = <_Token>[];
  final literal = StringBuffer();
  var escaped = false;

  void flushLiteral() {
    if (literal.isEmpty) {
      return;
    }
    final value = literal.toString();
    tokens.add(switch (value) {
      'and' => _Symbol.and,
      'or' => _Symbol.or,
      'not' => _Symbol.not,
      _ => _LiteralToken(value),
    });
    literal.clear();
  }

  for (final rune in expression.runes) {
    final character = String.fromCharCode(rune);
    if (escaped) {
      if (!_escapable.hasMatch(character)) {
        _syntaxError(expression, 'Illegal escape before "$character"');
      }
      literal.write(character);
      escaped = false;
    } else if (character == r'\') {
      escaped = true;
    } else if (character == '(' || character == ')') {
      flushLiteral();
      tokens.add(character == '(' ? _Symbol.openGroup : _Symbol.closeGroup);
    } else if (_escapable.hasMatch(character)) {
      flushLiteral();
    } else {
      literal.write(character);
    }
  }
  if (escaped) {
    _syntaxError(expression, 'Illegal escape before "<end-of-input>"');
  }
  flushLiteral();
  return tokens;
}

// ECMAScript's \s does not include U+0085 (next line).
final _escapable = RegExp(r'[\s\u0085\\()]');

Never _syntaxError(String expression, String reason) {
  throw FormatException(
    'Tag expression "$expression" could not be parsed '
    'because of syntax error: $reason.',
  );
}

final class _Literal extends TagExpression {
  const _Literal(this.value);

  final String value;

  @override
  bool evaluate(Iterable<String> tags) => tags.any((tag) => tag == value);

  @override
  String toString() => value.replaceAllMapped(
    _escapable,
    (match) => '\\${match[0]}',
  );
}

final class _Binary extends TagExpression {
  const _Binary(this.left, this.operator, this.right);

  final TagExpression left;
  final _Symbol operator;
  final TagExpression right;

  @override
  bool evaluate(Iterable<String> tags) => operator == _Symbol.and
      ? left.evaluate(tags) && right.evaluate(tags)
      : left.evaluate(tags) || right.evaluate(tags);

  @override
  String toString() => '( $left ${operator.name} $right )';
}

final class _Not extends TagExpression {
  const _Not(this.operand);

  final TagExpression operand;

  @override
  bool evaluate(Iterable<String> tags) => !operand.evaluate(tags);

  @override
  String toString() => operand is _Binary ? 'not $operand' : 'not ( $operand )';
}

final class _True extends TagExpression {
  const _True();

  @override
  bool evaluate(Iterable<String> tags) => true;

  @override
  String toString() => '';
}
