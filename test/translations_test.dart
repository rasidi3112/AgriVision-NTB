import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, String> load(String language) {
  final flat = <String, String>{};
  void walk(Map<String, dynamic> node, String prefix) {
    node.forEach((key, value) {
      value is Map<String, dynamic>
          ? walk(value, '$prefix$key.')
          : flat['$prefix$key'] = '$value';
    });
  }

  walk(
    json.decode(File('assets/translations/$language.json').readAsStringSync())
        as Map<String, dynamic>,
    '',
  );
  return flat;
}

Set<String> placeholders(String text) => {
  for (final match in RegExp(r'\{(\w+)\}').allMatches(text)) match.group(1)!,
};

void main() {
  final indonesian = load('id');

  test('Indonesian and English have the same keys', () {
    expect(load('en').keys.toSet(), indonesian.keys.toSet());
  });

  for (final language in ['en', 'sas', 'smw', 'mbj']) {
    test('$language uses known keys and the same placeholders', () {
      load(language).forEach((key, text) {
        expect(indonesian, contains(key));
        expect(
          placeholders(text),
          placeholders(indonesian[key]!),
          reason: '$language: $key',
        );
      });
    });
  }

  test('every key used in the code exists', () {
    final pattern = RegExp(r"'([a-z_]+(?:\.[a-z0-9_]+)+)'\s*\.tr\(");
    final used = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final match in pattern.allMatches(file.readAsStringSync()))
            match.group(1)!,
    };
    expect(used, isNotEmpty);
    expect(used.difference(indonesian.keys.toSet()), isEmpty);
  });
}
