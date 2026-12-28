import 'package:cucumber_tag_expressions/cucumber_tag_expressions.dart';
import 'package:test/test.dart';

import 'support/test_data.dart';

void main() {
  group('syntax errors', () {
    for (final fixture in readCases('errors')) {
      final source = fixture['expression'] as String;
      final message = fixture['error'] as String;
      test('rejects "$source"', () {
        expect(
          () => parse(source),
          throwsA(
            isA<FormatException>().having((e) => e.message, 'message', message),
          ),
        );
      });
    }
  });
}
