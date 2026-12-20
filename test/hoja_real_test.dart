// ignore_for_file: avoid_print
// Prueba con los datos REALES, solo en el PC del autor: no está en el
// repositorio ningún dato (se lee de la variable HOJA_REAL, un fichero fuera
// del proyecto). Sin esa variable, la prueba se salta.

import 'dart:convert';
import 'dart:io';

import 'package:aula/datos/aula.dart';
import 'package:aula/datos/guardar.dart';
import 'package:aula/datos/hoja.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ruta = Platform.environment['HOJA_REAL'];
  test('importa la hoja real y vuelve igual tras guardar', () {
    final d = jsonDecode(File(ruta!).readAsStringSync()) as Map<String, dynamic>;
    final a = Aula(idProfesor: '');
    final r = cargarHoja(a, d, hoy: DateTime(2026, 12, 20));
    print(r);
    for (final x in r.avisos) {
      print('· $x');
    }
    final b = Aula(idProfesor: '');
    expect(cargarTexto(b, aulaATexto(a)), isTrue);
    expect(aulaATexto(b), aulaATexto(a));
  }, skip: ruta == null ? 'sin HOJA_REAL' : false);
}
