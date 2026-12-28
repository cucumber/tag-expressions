import 'package:cucumber_tag_expressions/cucumber_tag_expressions.dart';
import 'package:test/test.dart';

void main() {
  test('a parsed expression can filter scenarios by their tags', () {
    final expression = parse('@smoke and not @slow');
    final scenarios = {
      'sign in': ['@smoke'],
      'import data': ['@smoke', '@slow'],
      'change settings': ['@regression'],
      'sign out': ['@smoke', '@regression'],
    };

    final matches = scenarios.entries
        .where((scenario) => expression.evaluate(scenario.value))
        .map((scenario) => scenario.key);
    expect(matches, ['sign in', 'sign out']);
  });
}
