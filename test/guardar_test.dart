// Guardar y volver a cargar los datos no puede perder ni cambiar nada.

import 'package:aula/datos/aula.dart';
import 'package:aula/datos/ejemplo.dart';
import 'package:aula/datos/guardar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final hoy = DateTime(2026, 12, 17);

  Aula ejemplo() {
    final a = Aula(idProfesor: '');
    cargarEjemplo(a, hoy);
    return a;
  }

  test('guardar y cargar deja todo exactamente igual', () {
    final a = ejemplo();
    a.marcar('2026-12-17', 'alm1', false);
    a.cobrar('alm2', '2026-12', importe: 45, fecha: '2026-12-17', nota: 'medio mes');
    a.festivos['2026-12-24'] = 'Nochebuena';
    a.elegirCurso(2025);
    final texto = aulaATexto(a);

    final b = Aula(idProfesor: '')..hoy = hoy;
    expect(cargarTexto(b, texto), isTrue);
    expect(aulaATexto(b), texto);
    expect(b.curso, 2025);
    expect(b.pago('alm2', '2026-12')!.nota, 'medio mes');
    // Y las cuentas salen igual.
    b.elegirCurso(2026);
    a.elegirCurso(2026);
    expect(
      b.facturasMes('2026-12').map((f) => f.importeCalc).toList(),
      a.facturasMes('2026-12').map((f) => f.importeCalc).toList(),
    );
    expect(b.filasHoy('2026-12-17').length, a.filasHoy('2026-12-17').length);
  });

  test('un fichero estropeado no borra lo que había', () {
    final a = ejemplo();
    final antes = aulaATexto(a);
    expect(cargarTexto(a, '{esto no es json'), isFalse);
    expect(cargarTexto(a, '{"alumnos": [{"id": 3}], "matriculas": [{"curso": "x"}]}'), isFalse);
    expect(aulaATexto(a), antes);
  });

  test('vaciar deja el aula sin datos', () {
    final a = ejemplo()..vaciar();
    expect(a.alumnos, isEmpty);
    expect(a.sesiones, isEmpty);
    expect(a.festivos, isEmpty);
  });
}
