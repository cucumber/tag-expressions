import 'dart:collection';

import 'package:cucumber_tag_expressions/src/tag_expression.dart';
import 'package:test/test.dart';

void main() {
  test(
    'literal matching uses string equality instead of the set comparator',
    () {
      final tags = SplayTreeSet<String>.of(
        ['@SMOKE'],
        (left, right) => left.toLowerCase().compareTo(right.toLowerCase()),
      );

      expect(parse('@smoke').evaluate(tags), isFalse);
      expect(parse('@SMOKE').evaluate(tags), isTrue);
    },
  );

  test('whitespace-only expressions match all tags', () {
    final expression = parse(' \r\n\t');
    expect(expression.evaluate(const []), isTrue);
    expect(expression.toString(), isEmpty);
  });

  test('U+0085 separates tokens unless escaped', () {
    expect(parse('a\u0085and\u0085b').evaluate(['a', 'b']), isTrue);
    expect(parse('a\\\u0085b').evaluate(['a\u0085b']), isTrue);
  });

  test('not can be chained and takes precedence over and', () {
    final expression = parse('not not(a) and b');
    expect(expression.evaluate(['a', 'b']), isTrue);
    expect(expression.evaluate(['b']), isFalse);
    expect(expression.toString(), '( not ( not ( a ) ) and b )');
  });

  test('escaped parentheses can be standalone literals', () {
    final expression = parse(r'\( and \)');
    expect(expression.evaluate(['(', ')']), isTrue);
    expect(expression.toString(), r'( \( and \) )');
  });

  test('escaped whitespace round-trips without changing the tag', () {
    final expression = parse('@slow\\\tui');
    expect(parse(expression.toString()).evaluate(['@slow\tui']), isTrue);
  });

  test('preserves Unicode and mixed escapes next to a group', () {
    final expression = parse(r'(@🚀\\\(fast\ test\))');
    expect(expression.evaluate([r'@🚀\(fast test)']), isTrue);
    expect(expression.toString(), r'@🚀\\\(fast\ test\)');
  });

  test('an empty group cannot be used as an operand', () {
    expect(() => parse('@smoke and ()'), throwsFormatException);
  });

  test('rejects an incomplete escape at the end of a tag', () {
    expect(() => parse(r'@smoke\'), throwsFormatException);
  });
}
