import 'dart:io';

import 'package:yaml/yaml.dart';

/// Reads the test cases in `testdata/<name>.yml` at the repository root.
Iterable<YamlMap> readCases(String name) {
  final file = File('../testdata/$name.yml');
  final contents = loadYaml(file.readAsStringSync()) as YamlList;
  return contents.cast<YamlMap>();
}
