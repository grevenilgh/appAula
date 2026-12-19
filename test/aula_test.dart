import 'package:aula/datos/aula.dart';
import 'package:aula/datos/ejemplo.dart';
import 'package:aula/datos/modelo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Jueves 17 de diciembre de 2026.
  final jueves = DateTime(2026, 12, 17);
  const f = '2026-12-17';

  Aula nueva() {
    final a = Aula(idProfesor: '');
    cargarEjemplo(a, jueves);
    // Sin las marcas de ejemplo, para partir de limpio.
    a.sesiones.clear();
    return a;
  }

  test('fechas en texto y día de la semana', () {
    expect(fechaTexto(DateTime(2026, 3, 5)), '2026-03-05');
    expect(diaDe(jueves), 'J');
    expect(diaDe(DateTime(2026, 12, 19)), isNull); // sábado
    expect(cursoDe(DateTime(2026, 9, 1)), 2026);
    expect(cursoDe(DateTime(2026, 8, 31)), 2025);
    expect(horasTexto(1.5), '1,5 h');
    expect(horasTexto(2), '2 h');
  });

  test('uid nunca es solo cifras', () {
    for (var i = 0; i < 200; i++) {
      expect(RegExp(r'^\d+$').hasMatch(uid()), isFalse);
    }
  });

  test('previstos del jueves por hora de entrada y nombre', () {
    final a = nueva();
    final nombres = a.filasHoy(f).map((x) => x.alumno.nombre).toList();
    expect(nombres, [
      'Hugo García',
      'Lucía Martínez',
      'Pablo Ruiz',
      'Sara Torres',
      'Daniel López',
      'Martina Cano',
    ]);
  });

  test('fin de semana y festivo: nadie previsto', () {
    final a = nueva();
    expect(a.filasHoy('2026-12-19'), isEmpty);
    a.festivos.add(f);
    expect(a.filasHoy(f), isEmpty);
  });

  test('marcar asiste crea la sesión con las horas del horario selladas', () {
    final a = nueva();
    a.marcar(f, 'alm1', true);
    final s = a.sesion(f, 'alm1')!;
    expect(s.asiste, isTrue);
    expect(s.duracion, 1.5);
    expect(s.horasPrevistas, 1.5);
    expect(s.idProfesor, 'pana');
  });

  test('pulsar lo ya marcado vuelve a pendiente sin borrar el diario', () {
    final a = nueva();
    a.marcar(f, 'alm1', true);
    a.guardarDiario(f, 'alm1', 'Fracciones', 2);
    a.marcar(f, 'alm1', true);
    final s = a.sesion(f, 'alm1')!;
    expect(s.asiste, isNull);
    expect(s.diario, 'Fracciones');
    expect(s.duracion, 2);
    a.marcar(f, 'alm1', false);
    expect(a.sesion(f, 'alm1')!.asiste, isFalse);
  });

  test('alumno no previsto: entra en la lista como que asiste', () {
    final a = nueva();
    expect(a.filasHoy(f).any((x) => x.alumno.id == 'alm7'), isFalse);
    a.anadirNoPrevisto(f, 'alm7');
    final fila = a.filasHoy(f).firstWhere((x) => x.alumno.id == 'alm7');
    expect(fila.previstas, 0);
    expect(fila.sesion!.asiste, isTrue);
    expect(fila.sesion!.duracion, 1);
  });

  test('alumno inactivo no sale previsto, pero sí si tiene sesión', () {
    final a = nueva();
    a.alumno('alm1')!.activo = false;
    expect(a.filasHoy(f).any((x) => x.alumno.id == 'alm1'), isFalse);
    a.marcar(f, 'alm1', true);
    expect(a.filasHoy(f).any((x) => x.alumno.id == 'alm1'), isTrue);
  });

  test('examen cercano: solo los próximos 7 días', () {
    final a = nueva();
    expect(a.examenCerca('alm5', f)!.asignatura, 'Inglés');
    expect(a.examenCerca('alm5', '2026-12-30'), isNull);
    expect(a.examenCerca('alm2', f), isNull);
  });
}
