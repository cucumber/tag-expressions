import 'package:cucumber_tag_expressions/cucumber_tag_expressions.dart';
import 'package:test/test.dart';

import 'support/test_data.dart';

void main() {
  group('parsing', () {
    for (final data in readCases('parsing')) {
      final source = data['expression'] as String;
      final formatted = data['formatted'] as String;
      test('formats "$source" as "$formatted"', () {
        final result = parse(source).toString();
        expect(result, formatted);
        expect(parse(result).toString(), formatted);
      });
    }
  });
}
