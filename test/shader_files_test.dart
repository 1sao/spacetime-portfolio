import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // An asset entry leaves out subfolders. Without one for each folder, the
  // tests would run old shaders after an edit to a file in it.
  test('pubspec.yaml lists every folder of shaders/include', () {
    final root = Directory('shaders/include');
    final folders = [
      root,
      ...root.listSync(recursive: true).whereType<Directory>(),
    ];
    final listedPaths = RegExp(r'^\s*- path: (\S+)', multiLine: true)
        .allMatches(File('pubspec.yaml').readAsStringSync())
        .map((match) => match[1]);
    expect(
      listedPaths,
      containsAll([for (final folder in folders) '${folder.path}/']),
    );
  });
}
