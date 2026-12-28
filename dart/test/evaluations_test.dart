import 'package:cucumber_tag_expressions/cucumber_tag_expressions.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'support/test_data.dart';

void main() {
  group('evaluation', () {
    for (final fixture in readCases('evaluations')) {
      final source = fixture['expression'] as String;
      for (final data in (fixture['tests'] as YamlList).cast<YamlMap>()) {
        final tags = (data['variables'] as YamlList).cast<String>();
        final result = data['result'] as bool;
        test('evaluates "$source" with $tags to $result', () {
          expect(parse(source).evaluate(tags), result);
        });
      }
    }
  });
}
