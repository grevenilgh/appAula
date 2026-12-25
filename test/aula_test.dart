import 'package:aula/datos/aula.dart';
import 'package:aula/datos/ejemplo.dart';
import 'package:aula/datos/modelo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Jueves 17 de diciembre de 2026.
  final jueves = DateTime(2026, 12, 17);
  const f = '2026-12-17';

  Aula nueva() {
    final a = Aula(idProfesor: '')..hoy = jueves;
    cargarEjemplo(a, jueves);
    // Sin las marcas de ejemplo, para partir de limpio.
    a.sesiones.clear();
    a.pagos.clear();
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
    a.festivos[f] = 'Puente';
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
    a.matricula('alm1', 2026)!.activo = false;
    expect(a.filasHoy(f).any((x) => x.alumno.id == 'alm1'), isFalse);
    a.marcar(f, 'alm1', true);
    expect(a.filasHoy(f).any((x) => x.alumno.id == 'alm1'), isTrue);
  });

  test('examen cercano: solo los próximos 7 días', () {
    final a = nueva();
    expect(a.examenCerca('alm5', f)!.asignatura, 'Inglés');
    expect(a.examenCerca('alm5', '2026-12-30'), isNull);
    expect(a.examenCerca('alm7', f), isNull); // sin exámenes
  });

  test('lista de alumnos: activos primero, buscador sin acentos', () {
    final a = nueva();
    final l = a.listaAlumnos(2026);
    expect(l.last.nombre, 'Irene Vidal'); // de baja, al final
    expect(a.listaAlumnos(2026, buscar: 'lucia').single.nombre, 'Lucía Martínez');
    expect(a.listaAlumnos(2026, buscar: 'SÁN').single.nombre, 'Carla Sánchez');
    expect(a.alumnosDelCurso(2026).any((x) => x.id == 'alm9'), isFalse);
  });

  test('alumno nuevo: matrícula del curso y horario conmigo', () {
    final a = nueva();
    final id = a.guardarAlumno(
      curso: 2026, nombre: ' Ana Pérez ', nivel: '1º ESO', telefono: '', observaciones: '',
      activo: true, modoPago: 'hora', tarifaMes: 0, tarifaHora: 10, tarifaHoraExtra: 0,
    );
    expect(a.alumno(id)!.nombre, 'Ana Pérez');
    expect(a.matricula(id, 2026)!.tarifaHora, 10);
    expect(a.esMio(id, 2026), isTrue);
    a.guardarHorario(id, 2026, {'L': 1, 'M': 0}, {'L': '17:00', 'M': '18:00'});
    final h = a.horario(id, 2026)!;
    expect(h.horas, {'L': 1});
    expect(h.entrada, {'L': '17:00'}); // sin horas ese día, sin hora de entrada
    expect(a.filasHoy('2026-12-14').any((x) => x.alumno.id == id), isTrue); // lunes
  });

  test('examen sin nota queda pendiente; al calificar pasa a la ficha', () {
    final a = nueva();
    a.apuntarExamen(idAlumno: 'alm7', fecha: f, asignatura: 'mates', descripcion: 'T4');
    a.apuntarExamen(idAlumno: 'alm7', fecha: f, asignatura: 'Lengua', nota: 7.5);
    expect(a.examenesDe('alm7').last.nota, 7.5);
    final g = a.pendientesDe('alm7').single;
    a.calificar(g.id, 6);
    expect(a.pendientesDe('alm7'), isEmpty);
    final e = a.examenesDe('alm7').firstWhere((x) => x.asignatura == 'mates');
    expect(e.nota, 6);
    expect(e.comentario, 'T4');
  });

  test('asignatura con otras mayúsculas usa la que ya había', () {
    final a = nueva();
    a.apuntarExamen(idAlumno: 'alm2', fecha: f, asignatura: 'matemáticas ', nota: 5);
    expect(a.examenesDe('alm2').last.asignatura, 'Matemáticas');
  });

  test('resumen mensual solo con clases marcadas', () {
    final a = nueva();
    a.marcar('2026-12-14', 'alm1', true);
    a.marcar('2026-12-16', 'alm1', false);
    a.guardarDiario('2026-12-17', 'alm1', 'solo nota', 1); // sin marcar
    final r = a.resumenMensual('alm1', 2026)['2026-12']!;
    expect((r.dias, r.asiste, r.faltas), (2, 1, 1));
  });

  group('facturación', () {
    // Lucía: mensualidad 90 €, extra 12 €/h; L X J 1,5 h.
    test('mensualidad + horas extra (lo que pasa de su horario)', () {
      final a = nueva();
      a.marcar('2026-12-14', 'alm1', true); // lunes 1,5
      a.guardarDiario('2026-12-16', 'alm1', 'largo', 2.5); // miércoles: 1 h extra
      a.marcar('2026-12-16', 'alm1', true);
      final f = a.calcularMes('alm1', '2026-12');
      expect(f.horas, 4);
      expect(f.horasExtra, 1);
      expect(f.importeCalc, 90 + 12);
      expect(f.estado, 'pendiente');
    });

    test('día suelto que no le tocaba: cuenta entero como extra', () {
      final a = nueva();
      a.anadirNoPrevisto('2026-12-15', 'alm1'); // martes, no viene
      final f = a.calcularMes('alm1', '2026-12');
      expect(f.horasExtra, 1);
    });

    test('clase movida: las horas recuperadas no son extra', () {
      final a = nueva();
      a.marcar('2026-12-14', 'alm1', true);
      final s = a.sesion('2026-12-14', 'alm1')!
        ..duracion = 3
        ..horasMovidas = 1.5
        ..diario = 'Repaso (Clase movida del 10/12)';
      expect(s.horasPrevistas, 1.5);
      expect(a.calcularMes('alm1', '2026-12').horasExtra, 0);
      // Sesión antigua importada (sin HorasMovidas): exenta entera.
      s
        ..horasMovidas = null
        ..duracion = 5;
      expect(a.calcularMes('alm1', '2026-12').horasExtra, 0);
    });

    test('sesión antigua sin horas selladas: usa el horario', () {
      final a = nueva();
      a.marcar('2026-12-14', 'alm1', true);
      a.sesion('2026-12-14', 'alm1')!
        ..horasPrevistas = null
        ..duracion = 2;
      expect(a.calcularMes('alm1', '2026-12').horasExtra, .5);
    });

    test('por horas: horas asistidas × tarifa; las faltas no cuentan', () {
      final a = nueva();
      a.matricula('alm1', 2026)!
        ..modoPago = 'hora'
        ..tarifaHora = 10;
      a.marcar('2026-12-14', 'alm1', true);
      a.marcar('2026-12-16', 'alm1', false);
      a.marcar('2026-12-17', 'alm1', true);
      final f = a.calcularMes('alm1', '2026-12');
      expect(f.horas, 3);
      expect(f.importeCalc, 30);
      expect(f.horasExtra, 0);
    });

    test('cobrar, cobro distinto (parcial) y quitar el cobro', () {
      final a = nueva();
      a.cobrar('alm2', '2026-12', importe: 90, fecha: '2026-12-05');
      expect(a.calcularMes('alm2', '2026-12').estado, 'pagado');
      a.cobrar('alm2', '2026-12', importe: 45, fecha: '2026-12-05', nota: 'medio mes');
      final f = a.calcularMes('alm2', '2026-12');
      expect(f.estado, 'parcial');
      expect(f.importe, 45);
      expect(a.pagos.length, 1);
      a.quitarCobro('alm2', '2026-12');
      final g = a.calcularMes('alm2', '2026-12');
      expect(g.estado, 'pendiente');
      expect(g.importe, 90);
      expect(g.pago!.nota, 'medio mes');
    });

    test('lista del mes: activos sí; de baja solo con clases o pago', () {
      final a = nueva();
      List<String> ids() => a.facturasMes('2026-12').map((f) => f.alumno.id).toList();
      expect(ids(), isNot(contains('alm9')));
      expect(ids(), contains('alm1'));
      a.anadirNoPrevisto('2026-12-14', 'alm9');
      expect(ids(), contains('alm9'));
      expect(a.facturasMes('2026-12').firstWhere((f) => f.alumno.id == 'alm9').baja, isTrue);
    });

    test('todo el curso: meses con clases o pagos de cada alumno', () {
      final a = nueva();
      a.marcar('2026-10-05', 'alm1', true);
      a.marcar('2026-12-14', 'alm1', true);
      a.cobrar('alm1', '2026-10', importe: 90, fecha: '2026-10-03');
      final fila = a.cursoPagos(2026).firstWhere((x) => x.alumno.id == 'alm1');
      expect(fila.meses.map((f) => f.mes), ['2026-10', '2026-12']);
      expect(a.cursoPagos(2025), isEmpty);
    });

    test('el resumen mensual trae las horas extra', () {
      final a = nueva();
      a.guardarDiario('2026-12-16', 'alm1', '', 2.5);
      a.marcar('2026-12-16', 'alm1', true);
      expect(a.resumenMensual('alm1', 2026)['2026-12']!.extra, 1);
    });
  });

  group('calendario', () {
    test('previstos solo de hoy en adelante; en el pasado, solo lo apuntado', () {
      final a = nueva();
      // Lucía viene L X J. Hoy = jueves 17.
      List<String> dia(String fe) =>
          a.diaCalendario(fe, hoy: f).map((x) => x.alumno.id).toList();
      expect(dia('2026-12-21'), contains('alm1')); // lunes futuro
      expect(dia('2026-12-14'), isNot(contains('alm1'))); // lunes pasado sin apuntar
      a.marcar('2026-12-14', 'alm1', false);
      final x = a.diaCalendario('2026-12-14', hoy: f).single;
      expect((x.alumno.id, x.estado), ('alm1', 'falta'));
    });

    test('previstas del mes: horario sin festivos ni lo ya marcado', () {
      final a = nueva();
      int previstas() => a.previstasMes('2027-01', hoy: f)['alm1']!;
      expect(previstas(), 12); // enero: 4 L + 4 X + 4 J
      a.ponerFestivo('2027-01-06', 'Reyes');
      expect(previstas(), 11);
      // Al marcar, deja de ser prevista y cuenta en el resumen: total igual.
      a.marcar('2027-01-04', 'alm1', false);
      expect(previstas(), 10);
      expect(a.resumenMensual('alm1', 2026)['2027-01']!.dias, 1);
      // Movida dentro del mes: sigue siendo una sola clase.
      a.moverClase('alm1', '2027-01-07', '2027-01-08');
      expect(previstas(), 10);
    });

    test('mover una clase: origen «movida», destino con las horas', () {
      final a = nueva();
      a.moverClase('alm1', '2026-12-14', '2026-12-15'); // lunes → martes
      final o = a.sesion('2026-12-14', 'alm1')!;
      expect(o.asiste, isNull);
      expect(o.diario, '(Movida al 15/12)');
      final d = a.sesion('2026-12-15', 'alm1')!;
      expect(d.duracion, 1.5);
      expect(d.horasMovidas, 1.5);
      expect(d.diario, '(Clase movida del 14/12)');
      expect(
        a.diaCalendario('2026-12-14', hoy: '2026-12-01').firstWhere((x) => x.alumno.id == 'alm1').estado,
        'movida',
      );
      // Al venir el martes, esas horas no son extra.
      a.marcar('2026-12-15', 'alm1', true);
      expect(a.calcularMes('alm1', '2026-12').horasExtra, 0);
    });

    test('mover a un día que ya tenía clase: se acumulan las horas', () {
      final a = nueva();
      a.moverClase('alm1', '2026-12-14', '2026-12-16'); // lunes → miércoles (ya viene)
      final d = a.sesion('2026-12-16', 'alm1')!;
      expect(d.duracion, 3);
      expect(d.horasMovidas, 1.5);
      a.marcar('2026-12-16', 'alm1', true);
      expect(a.calcularMes('alm1', '2026-12').horasExtra, 0);
    });

    test('exámenes del día y festivos', () {
      final a = nueva();
      // El ejemplo ya trae alguno para hoy: se cuenta lo que se añade.
      final antes = a.examenesDia(f).pendientes.length;
      a.apuntarExamen(idAlumno: 'alm1', fecha: f, asignatura: 'Inglés');
      a.apuntarExamen(idAlumno: 'alm2', fecha: f, asignatura: 'Lengua', nota: 8);
      final x = a.examenesDia(f);
      expect(x.pendientes.length, antes + 1);
      expect(x.notas.single.nota, 8);
      a.ponerFestivo('2026-12-21', 'Fiesta local');
      expect(a.esFestivo('2026-12-21'), isTrue);
      expect(a.diaCalendario('2026-12-21', hoy: f), isEmpty); // festivo: nadie previsto
      a.ponerFestivo(f, 'x');
      a.ponerFestivo(f, null);
      expect(a.esFestivo(f), isFalse);
    });
  });

  group('agenda de exámenes', () {
    test('próximos y pasados sin nota, solo de mis alumnos', () {
      final a = nueva();
      a.agenda.clear();
      a.apuntarExamen(idAlumno: 'alm1', fecha: '2026-12-21', asignatura: 'Inglés');
      a.apuntarExamen(idAlumno: 'alm2', fecha: '2026-12-10', asignatura: 'Lengua');
      expect(a.agendaMia(f, futuros: true).single.idAlumno, 'alm1');
      expect(a.agendaMia(f, futuros: false).single.idAlumno, 'alm2');
      a.archivarAgenda(a.agendaMia(f, futuros: false).single.id);
      expect(a.agendaMia(f, futuros: false), isEmpty);
    });

    test('examen para varios: mismo grupo; cambiar la fecha a los compañeros', () {
      final a = nueva();
      a.agenda.clear();
      a.apuntarVarios(['alm1', 'alm4', 'alm6'], fecha: '2026-12-22', asignatura: 'Matemáticas');
      final l = a.agendaMia(f, futuros: true);
      expect(l.length, 3);
      expect(l.map((g) => g.grupo).toSet().length, 1);
      final lucia = l.firstWhere((g) => g.idAlumno == 'alm1');
      a.calificar(l.firstWhere((g) => g.idAlumno == 'alm6').id, 7); // Daniel ya tiene nota
      final comp = a.companeros(lucia.grupo, lucia.id, lucia.fecha);
      expect(comp.map((c) => (c.idAlumno, c.calificado)), [('alm6', true), ('alm4', false)]);
      a.cambiarFechaExamen(lucia.id, '2026-12-23', tambien: [comp.last.id]);
      expect(a.agenda.where((g) => g.fecha == '2026-12-23').length, 2);
      expect(a.examenes.last.fecha, '2026-12-22'); // a Daniel no se le cambió
      // A quien ya se le movió aparte, no se le ofrece.
      expect(a.companeros(lucia.grupo, lucia.id, '2026-12-23').single.idAlumno, 'alm4');
    });

    test('un alumno solo: sin grupo', () {
      final a = nueva();
      a.agenda.clear();
      a.apuntarVarios(['alm1'], fecha: '2026-12-22', asignatura: 'Lengua');
      expect(a.agenda.single.grupo, '');
    });
  });

  test('orden de los cursos: Primaria, ESO, Bachillerato', () {
    final l = ['2º Bachillerato', '1º ESO', '6º Primaria', '3º Primaria', '4º ESO']..sort(comparaNiveles);
    expect(l, ['3º Primaria', '6º Primaria', '1º ESO', '4º ESO', '2º Bachillerato']);
  });

  test('horario semanal: entradas, duración, sin hora y tramo ocupado', () {
    final a = nueva();
    a.guardarHorario('alm2', 2026, {'L': 1}, {}); // Hugo: lunes sin hora
    final h = a.horarioSemanal(2026);
    final lunes = h.eventos['L']!;
    expect(lunes.first.alumno.nombre, 'Lucía Martínez'); // 16:00, antes que Carla 16:30
    final lucia = lunes.firstWhere((e) => e.alumno.id == 'alm1');
    expect((lucia.ini, lucia.fin), (16 * 60, 17 * 60 + 30));
    expect(h.sinHora['L']!.map((x) => x.id), ['alm2']);
    expect(h.desde, 16 * 60);
    expect(h.hasta, 21 * 60); // Mario: 19:00 + 2 h
    expect(h.eventos['L']!.any((e) => e.alumno.id == 'alm9'), isFalse); // de baja
  });

  group('varios profesores y cursos', () {
    test('cada profesor ve sus alumnos; el compartido sale a los dos', () {
      final a = nueva();
      expect(a.listaAlumnos(2026).any((x) => x.id == 'alm10'), isFalse); // de Luis
      a.elegirProfesor('pluis');
      expect(a.listaAlumnos(2026).map((x) => x.id), ['alm6', 'alm10']); // Daniel y Noa
      expect(a.profesoresDe('alm6', 2026).map((p) => p.nombre), ['Ana', 'Luis']);
    });

    test('compartir y quitarme un alumno', () {
      final a = nueva();
      expect(a.alumnosDe('pluis', 2026).map((x) => x.id), ['alm10']);
      a.compartirAlumno('alm10', 2026);
      expect(a.esMio('alm10', 2026), isTrue);
      expect(a.horario('alm10', 2026)!.horas, isEmpty); // sin horario aún conmigo
      a.quitarmeAlumno('alm10', 2026);
      expect(a.esMio('alm10', 2026), isFalse);
      expect(a.horarios.any((h) => h.idAlumno == 'alm10'), isTrue); // sigue con Luis
    });

    test('la facturación cuenta las clases de todos sus profesores', () {
      final a = nueva();
      a.marcar('2026-12-14', 'alm6', true); // con Ana, 1,5 h
      a.elegirProfesor('pluis');
      a.marcar('2026-12-17', 'alm6', true); // con Luis, 1 h
      final f = a.calcularMes('alm6', '2026-12');
      expect(f.horas, 2.5);
      expect(f.porProfesor.keys.toSet(), {'Ana', 'Luis'});
    });

    test('traer del curso anterior: tarifa, curso y horario', () {
      final a = nueva();
      expect(a.paraTraer(2026).map((x) => x.id), ['alm11']);
      a.traerDelCursoAnterior(['alm11'], 2026);
      expect(a.matricula('alm11', 2026)!.nivel, '5º Primaria');
      expect(a.matricula('alm11', 2026)!.tarifaMes, 85);
      expect(a.horario('alm11', 2026)!.horas, {'L': 1, 'X': 1});
      expect(a.paraTraer(2026), isEmpty);
    });

    test('un curso pasado es solo consulta, salvo cobrar', () {
      final a = nueva();
      var avisos = 0;
      a.alBloquear = () => avisos++;
      a.elegirCurso(2025);
      expect(a.soloLectura, isTrue);
      a.marcar('2025-12-15', 'alm1', true);
      expect(a.sesion('2025-12-15', 'alm1'), isNull);
      expect(avisos, 1);
      a.cobrar('alm1', '2025-12', importe: 85, fecha: '2025-12-20');
      expect(a.pago('alm1', '2025-12')!.pagado, isTrue);
      a.elegirCurso(2026);
      expect(a.cursoElegido, isNull);
      expect(a.cursosDisponibles, [2025, 2026, 2027]);
    });

    test('notas del boletín: guardar, cambiar sin duplicar y borrar', () {
      final a = nueva();
      a.notasEval.clear();
      expect(a.guardarNotaEval('alm1', 2026, 'Matemáticas', '1', 6), isFalse);
      expect(a.guardarNotaEval('alm1', 2026, 'matemáticas ', '1', 7, comentario: 'mejora'), isTrue);
      final n = a.notasEvalDe('alm1', 2026).single;
      expect((n.nota, n.comentario), (7, 'mejora'));
      a.guardarNotaEval('alm1', 2026, 'Matemáticas', 'F', 8);
      expect(a.notasEvalDe('alm1', 2026).length, 2);
      a.borrarNotaEval(n.id);
      expect(a.notaEval('alm1', 2026, 'Matemáticas', '1'), isNull);
      expect(evaluacionDe(DateTime(2027, 2, 1)), '2');
    });
  });

  group('vista «Todos los profesores»', () {
    test('Pagos: la facturación de toda la academia, y se puede cobrar', () {
      final a = nueva();
      a.marcar('2026-12-14', 'alm6', true); // Daniel con Ana
      a.elegirProfesor('pluis');
      a.marcar('2026-12-14', 'alm10', true); // Noa con Luis
      a.marcar('2026-12-17', 'alm6', true); // Daniel con Luis
      a.elegirProfesor(Aula.todos);
      final ids = a.facturasMes('2026-12').map((f) => f.alumno.id).toList();
      // Todos los activos de Ana y de Luis, una sola vez cada uno.
      expect(ids.toSet(), {'alm1', 'alm2', 'alm3', 'alm4', 'alm5', 'alm6', 'alm7', 'alm8', 'alm10'});
      expect(ids.length, ids.toSet().length);
      expect(a.calcularMes('alm6', '2026-12').horas, 2.5); // las de los dos profesores
      a.cobrar('alm10', '2026-12', importe: 110, fecha: '2026-12-20');
      expect(a.pago('alm10', '2026-12')!.pagado, isTrue);
      expect(a.cursoPagos(2026).any((x) => x.alumno.id == 'alm10'), isTrue);
    });

    test('Hoy: una fila por alumno y profesor, con su nombre; solo consulta', () {
      final a = nueva();
      a.elegirProfesor(Aula.todos);
      final jueves = a.filasHoy(f);
      final daniel = jueves.where((x) => x.alumno.id == 'alm6').toList();
      expect(daniel.map((x) => x.profesor), ['Ana', 'Luis']);
      var avisos = 0;
      a.alBloquear = () => avisos++;
      a.marcar(f, 'alm1', true);
      expect(a.sesiones, isEmpty);
      expect(avisos, 1);
      expect(a.soloLectura, isTrue);
    });

    test('Alumnos, calendario y horario juntan a todos los profesores', () {
      final a = nueva();
      a.elegirProfesor(Aula.todos);
      expect(a.listaAlumnos(2026).any((x) => x.id == 'alm10'), isTrue);
      expect(a.diaCalendario('2026-12-21', hoy: f).any((x) => x.alumno.id == 'alm10' && x.profesor == 'Luis'), isTrue);
      final h = a.horarioSemanal(2026);
      expect(h.eventos['J']!.where((e) => e.alumno.id == 'alm6').map((e) => e.profesor).toSet(), {'Ana', 'Luis'});
      final soloLuis = a.horarioSemanal(2026, soloProfesor: 'pluis');
      expect(soloLuis.eventos['L']!.map((e) => e.alumno.id), ['alm10']);
    });
  });
}
