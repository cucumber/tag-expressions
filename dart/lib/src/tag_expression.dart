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
  const precedence = {'(': -1, 'or': 0, 'and': 1, 'not': 2};
  final operators = <String>[];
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
      operator == 'not'
          ? _Not(right)
          : _Binary(operands.removeLast(), operator, right),
    );
  }

  for (final token in tokens) {
    switch (token) {
      case 'not' || '(':
        expect(operand: true);
        operators.add(token);
      case 'and' || 'or':
        expect(operand: false);
        while (operators.isNotEmpty &&
            precedence[operators.last]! >= precedence[token]!) {
          reduce();
        }
        operators.add(token);
        expectsOperand = true;
      case ')':
        expect(operand: false);
        while (operators.isNotEmpty && operators.last != '(') {
          reduce();
        }
        if (operators.isEmpty) {
          _syntaxError(expression, 'Unmatched )');
        }
        operators.removeLast();
      default:
        expect(operand: true);
        operands.add(_Literal(token));
        expectsOperand = false;
    }
  }

  if (expectsOperand && tokens.last != '(') {
    _syntaxError(expression, 'Expected operand');
  }
  while (operators.isNotEmpty) {
    if (operators.last == '(') {
      _syntaxError(expression, 'Unmatched (');
    }
    reduce();
  }
  return operands.single;
}

// Keep escapes so standalone \( and \) remain distinct from grouping.
List<String> _tokenize(String expression) {
  final tokens = <String>[];
  final runes = expression.runes.iterator;
  var start = 0;

  while (runes.moveNext()) {
    final character = runes.currentAsString;
    if (character == r'\') {
      if (!runes.moveNext()) {
        _syntaxError(expression, 'Illegal escape before "<end-of-input>"');
      }
      if (!_isEscapable(runes.currentAsString)) {
        _syntaxError(
          expression,
          'Illegal escape before "${runes.currentAsString}"',
        );
      }
    } else if (_isEscapable(character)) {
      if (start < runes.rawIndex) {
        tokens.add(expression.substring(start, runes.rawIndex));
      }
      if (character == '(' || character == ')') {
        tokens.add(character);
      }
      start = runes.rawIndex + character.length;
    }
  }
  if (start < expression.length) {
    tokens.add(expression.substring(start));
  }
  return tokens;
}

bool _isEscapable(String character) =>
    character == r'\' ||
    character == '(' ||
    character == ')' ||
    character.trim().isEmpty;

Never _syntaxError(String expression, String reason) {
  throw FormatException(
    'Tag expression "$expression" could not be parsed '
    'because of syntax error: $reason.',
  );
}

final class _Literal extends TagExpression {
  _Literal(this.token) : value = _unescape(token);

  final String token;
  final String value;

  static String _unescape(String token) {
    if (!token.contains(r'\')) {
      return token;
    }
    final result = StringBuffer();
    for (var i = 0; i < token.length; i++) {
      if (token[i] == r'\') {
        i++;
      }
      result.write(token[i]);
    }
    return result.toString();
  }

  @override
  bool evaluate(Iterable<String> tags) => tags.any((tag) => tag == value);

  @override
  String toString() => token;
}

final class _Binary extends TagExpression {
  const _Binary(this.left, this.operator, this.right);

  final TagExpression left;
  final String operator;
  final TagExpression right;

  @override
  bool evaluate(Iterable<String> tags) => operator == 'and'
      ? left.evaluate(tags) && right.evaluate(tags)
      : left.evaluate(tags) || right.evaluate(tags);

  @override
  String toString() => '( $left $operator $right )';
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
