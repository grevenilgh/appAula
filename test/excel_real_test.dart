// ignore_for_file: avoid_print
// Solo en el PC del autor, con datos reales fuera del repositorio:
// EXCEL_REAL = el .xlsx bajado de la hoja · HOJA_REAL = el mismo pasado por
// aula-app/local/excel-a-datos.js. La app tiene que leerlo igual.

import 'dart:convert';
import 'dart:io';

import 'package:aula/datos/excel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final xlsx = Platform.environment['EXCEL_REAL'], json = Platform.environment['HOJA_REAL'];
  test('lee el Excel real igual que el convertidor de la web', () {
    final mio = leerExcel(File(xlsx!).readAsBytesSync());
    final suyo = jsonDecode(File(json!).readAsStringSync()) as Map<String, dynamic>;
    var distintas = 0;
    for (final p in suyo.keys) {
      final a = suyo[p] as List, b = mio[p] ?? const [];
      if (a.length != b.length) print('$p: ${a.length} filas en la web, ${b.length} en la app');
      for (var i = 0; i < a.length && i < b.length; i++) {
        if (jsonEncode(a[i]) != jsonEncode(b[i])) {
          if (distintas++ < 15) print('$p fila $i:\n  web ${jsonEncode(a[i])}\n  app ${jsonEncode(b[i])}');
        }
      }
    }
    print('filas distintas: $distintas');
    expect(distintas, 0);
  }, skip: xlsx == null || json == null ? 'sin datos reales' : false);
}
