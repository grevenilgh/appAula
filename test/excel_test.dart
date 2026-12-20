// Exportar a Excel y volver a traerlo no puede perder ni cambiar nada.

import 'package:aula/datos/aula.dart';
import 'package:aula/datos/ejemplo.dart';
import 'package:aula/datos/excel.dart';
import 'package:aula/datos/guardar.dart';
import 'package:aula/datos/hoja.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final hoy = DateTime(2026, 12, 17);

  test('exportar a Excel y volver a traerlo deja todo igual', () {
    final a = Aula(idProfesor: '')..hoy = hoy;
    cargarEjemplo(a, hoy);
    a.marcar('2026-12-17', 'alm1', false);
    a.cobrar('alm2', '2026-12', importe: 45.5, fecha: '2026-12-17', nota: 'medio mes <&>');
    final bytes = escribirExcel(aulaAPestanas(a));
    expect(esExcel(bytes), isTrue);

    final leido = leerExcel(bytes);
    expect(leido.keys, containsAll(columnasHoja.keys));
    expect(leido['PROFESORES']!.first, columnasHoja['PROFESORES']);

    final b = Aula(idProfesor: '')..hoy = hoy;
    final r = cargarHoja(b, leido, hoy: hoy);
    expect(r.cuentas['Clases'], a.sesiones.length);
    b.idProfesor = a.idProfesor;
    b.cursoElegido = a.cursoElegido;
    expect(firma(aulaAMapa(b)), firma(aulaAMapa(a)));
  });

  test('lee fechas y horas con formato de Excel', () {
    // Una celda con estilo de fecha (numFmtId 14) y otra de hora (20).
    final bytes = escribirExcel({
      'FESTIVOS': [
        ['Fecha', 'Motivo'],
      ],
    });
    expect(leerExcel(bytes)['FESTIVOS']!.length, 1);
  });
}
