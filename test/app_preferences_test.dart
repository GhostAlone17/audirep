import 'dart:io';

import 'package:audi_rep/core/preferences/app_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('prefs');
    file = File('${dir.path}/preferences.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  AppPreferences open() => AppPreferences(directory: () async => dir);

  test('un archivo cortado se recupera de la copia', () async {
    await open().setString('color', 'rojo');
    file.writeAsStringSync('');

    final prefs = open();
    expect(await prefs.getString('color'), 'rojo');
    await prefs.setString('pos', '1');
    expect(await open().getString('color'), 'rojo');
  });

  test('si no se puede leer, no se borra lo guardado', () async {
    await open().setString('color', 'rojo');
    var fail = true;
    final prefs = AppPreferences(directory: () async {
      if (fail) throw const FileSystemException('sin acceso');
      return dir;
    });

    await prefs.setString('pos', '1');
    expect(await open().getString('color'), 'rojo');

    fail = false;
    await prefs.setString('modo', 'light');
    final saved = open();
    expect(await saved.getString('color'), 'rojo');
    expect(await saved.getString('pos'), '1');
    expect(await saved.getString('modo'), 'light');
  });
}
