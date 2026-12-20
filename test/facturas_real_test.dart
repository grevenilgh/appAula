// ignore_for_file: avoid_print
// Compara la facturación de la app nueva con la de la app web, con los datos
// REALES, solo en el PC del autor (nada de esto está en el repositorio):
//   HOJA_REAL = el JSON de la hoja · WEB_REAL = lo que calcula la web
//   (scratchpad/web-facturas.js). Sin esas variables, se salta.

import 'dart:convert';
import 'dart:io';

import 'package:aula/datos/aula.dart';
import 'package:aula/datos/hoja.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final hojaRuta = Platform.environment['HOJA_REAL'], webRuta = Platform.environment['WEB_REAL'];
  test('la facturación cuadra con la de la app web', () {
    final d = jsonDecode(File(hojaRuta!).readAsStringSync()) as Map<String, dynamic>;
    final web = jsonDecode(File(webRuta!).readAsStringSync()) as Map<String, dynamic>;
    final a = Aula(idProfesor: '')..hoy = DateTime(2026, 12, 20);
    cargarHoja(a, d, hoy: a.hoy);
    a.idProfesor = Aula.todos;
    final nombre = {for (final x in a.alumnos) x.id: x.nombre};
    var filas = 0, distintas = 0;
    for (final c in web.keys) {
      a.cursoElegido = int.parse(c);
      final meses = web[c]['meses'] as Map<String, dynamic>;
      for (final m in meses.keys) {
        final w = meses[m] as Map<String, dynamic>;
        final n = {for (final f in a.facturasMes(m)) f.alumno.id: f};
        for (final id in {...w.keys, ...n.keys}) {
          filas++;
          final fw = w[id], fn = n[id];
          final iw = fw?['importe'], inu = fn?.importeCalc;
          final hw = fw?['horas'], hn = fn?.horas;
          final ew = fw?['extra'], en = fn?.horasExtra;
          if (fw == null || fn == null || iw != inu || hw != hn || ew != en) {
            // Solo horas distintas (las duraciones guardadas como fecha, que la
            // nueva recupera): se enseñan, pero no cuentan como fallo.
            if (fw != null && fn != null && iw == inu) {
              print('(solo horas) $m ${nombre[id]}: web $hw h · nueva $hn h');
              continue;
            }
            distintas++;
            print('$m ${nombre[id]}: web ${fw == null ? '—' : '$iw € ($hw h, $ew extra)'}'
                ' · nueva ${fn == null ? '—' : '$inu € ($hn h, $en extra)'}');
          }
        }
      }
      // «Todo el curso»
      final cw = web[c]['curso'] as Map<String, dynamic>;
      final cn = {for (final x in a.cursoPagos(int.parse(c))) x.alumno.id: {for (final f in x.meses) f.mes: f.importeCalc}};
      for (final id in {...cw.keys, ...cn.keys}) {
        final w = cw[id] as Map?, n = cn[id];
        if (jsonEncode(w) != jsonEncode(n)) {
          distintas++;
          print('curso $c ${nombre[id]}: web $w · nueva $n');
        }
      }
    }
    print('$filas filas comparadas, $distintas distintas');
    expect(distintas, 0);
  }, skip: hojaRuta == null || webRuta == null ? 'sin datos reales' : false);
}
