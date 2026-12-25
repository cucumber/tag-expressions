import 'dart:io';

import 'package:cucumber_tag_expressions/cucumber_tag_expressions.dart';

void main() {
  final expression = parse('(@smoke or @regression) and not @slow');

  stdout
    ..writeln(expression.evaluate(['@smoke']))
    ..writeln(expression.evaluate(['@regression', '@slow']));
}
