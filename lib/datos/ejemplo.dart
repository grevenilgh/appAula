// Datos INVENTADOS para probar y para las capturas. Nunca datos reales: son
// de menores.

import 'aula.dart';
import 'modelo.dart';

/// Llena el aula con alumnos de ejemplo alrededor de `hoy`.
void cargarEjemplo(Aula aula, DateTime hoy) {
  aula.hoy = hoy;
  final curso = cursoDe(hoy);
  aula.profesores.add(Profesor(id: 'pana', nombre: 'Ana'));
  aula.idProfesor = 'pana';

  // [id, nombre, nivel, {día: horas}, hora de entrada]
  const lista = [
    ['alm1', 'Lucía Martínez', '2º ESO', {'L': 1.5, 'X': 1.5, 'J': 1.5}, '16:00'],
    ['alm2', 'Hugo García', '5º Primaria', {'L': 1, 'M': 1, 'J': 1, 'V': 1}, '16:00'],
    ['alm3', 'Sara Torres', '4º ESO', {'M': 2, 'J': 2}, '17:00'],
    ['alm4', 'Pablo Ruiz', '1º ESO', {'L': 1, 'X': 1, 'J': 1}, '17:00'],
    ['alm5', 'Martina Cano', '6º Primaria', {'M': 1, 'J': 1, 'V': 1}, '18:00'],
    ['alm6', 'Daniel López', '3º ESO', {'L': 1.5, 'M': 1.5, 'X': 1.5, 'J': 1.5, 'V': 1.5}, '18:00'],
    ['alm7', 'Carla Sánchez', '3º Primaria', {'L': 1, 'X': 1, 'V': 1}, '16:30'],
    ['alm8', 'Mario Navarro', '2º Bachillerato', {'M': 2, 'X': 2}, '19:00'],
    ['alm9', 'Irene Vidal', '4º Primaria', {'L': 1}, '16:00'], // de baja
  ];
  for (final f in lista) {
    final id = f[0] as String;
    aula.alumnos.add(
      Alumno(
        id: id,
        nombre: f[1] as String,
        telefono: '600000000',
        observaciones: id == 'alm1' ? 'Le cuestan los problemas con letra. Madre: Carmen.' : '',
      ),
    );
    aula.matriculas.add(
      Matricula(
        id: 'm$id',
        idAlumno: id,
        curso: curso,
        nivel: f[2] as String,
        tarifaMes: 90,
        tarifaHoraExtra: 12,
        activo: id != 'alm9',
      ),
    );
    final horas = (f[3] as Map).cast<String, num>();
    aula.horarios.add(
      Horario(
        id: 'h$id',
        idAlumno: id,
        idProfesor: 'pana',
        curso: curso,
        horas: Map.of(horas),
        entrada: {for (final d in horas.keys) d: f[4] as String},
      ),
    );
  }

  // Otro profesor, Luis, con una alumna suya y Daniel compartido (los jueves
  // también da una hora con él).
  aula.profesores.add(Profesor(id: 'pluis', nombre: 'Luis'));
  aula.alumnos.add(Alumno(id: 'alm10', nombre: 'Noa Ferrer', telefono: '600000000'));
  aula.matriculas.add(Matricula(id: 'malm10', idAlumno: 'alm10', curso: curso, nivel: '1º Bachillerato', tarifaMes: 110, tarifaHoraExtra: 14));
  aula.horarios.addAll([
    Horario(id: 'halm10', idAlumno: 'alm10', idProfesor: 'pluis', curso: curso, horas: {'L': 2, 'X': 2}, entrada: {'L': '17:00', 'X': '17:00'}),
    Horario(id: 'halm6l', idAlumno: 'alm6', idProfesor: 'pluis', curso: curso, horas: {'J': 1}, entrada: {'J': '19:30'}),
  ]);

  // El curso pasado: casi los mismos alumnos (un curso menos) y Nora, que no
  // ha seguido (para probar «Traer del curso anterior»).
  aula.alumnos.add(Alumno(id: 'alm11', nombre: 'Nora Gil', telefono: '600000000'));
  const antes = {
    'alm1': '1º ESO', 'alm2': '4º Primaria', 'alm3': '3º ESO', 'alm4': '6º Primaria',
    'alm6': '2º ESO', 'alm11': '5º Primaria',
  };
  for (final e in antes.entries) {
    aula.matriculas.add(Matricula(id: 'p${e.key}', idAlumno: e.key, curso: curso - 1, nivel: e.value, tarifaMes: 85, tarifaHoraExtra: 12));
    aula.horarios.add(Horario(id: 'ph${e.key}', idAlumno: e.key, idProfesor: 'pana', curso: curso - 1, horas: {'L': 1, 'X': 1}, entrada: {'L': '17:00', 'X': '17:00'}));
  }

  // Notas del boletín de Lucía (1ª evaluación).
  for (final (asig, nota) in [('Matemáticas', 6), ('Inglés', 5.5), ('Lengua', 7), ('Física y Química', 4)]) {
    aula.notasEval.add(NotaEval(id: 'ne$asig', idAlumno: 'alm1', curso: curso, asignatura: asig, evaluacion: '1', nota: nota));
  }

  final h = fechaTexto(hoy);
  String dentro(int dias) => fechaTexto(hoy.add(Duration(days: dias)));
  aula.agenda.addAll([
    Agenda(id: 'ag1', idAlumno: 'alm1', fecha: dentro(4), asignatura: 'Matemáticas', descripcion: 'Ecuaciones'),
    Agenda(id: 'ag2', idAlumno: 'alm5', fecha: dentro(1), asignatura: 'Inglés', descripcion: 'Unit 4'),
    Agenda(id: 'ag3', idAlumno: 'alm3', fecha: dentro(2), asignatura: 'Historia'),
    Agenda(id: 'ag5', idAlumno: 'alm1', fecha: dentro(0), asignatura: 'Lengua', descripcion: 'Tema 4'),
    Agenda(id: 'ag6', idAlumno: 'alm1', fecha: dentro(1), asignatura: 'Inglés', descripcion: 'Unit 5'),
    Agenda(id: 'ag7', idAlumno: 'alm1', fecha: dentro(0), asignatura: 'Física y Química', descripcion: 'Tema 4'),
    Agenda(id: 'ag8', idAlumno: 'alm2', fecha: dentro(0), asignatura: 'Matemáticas', descripcion: 'Divisiones'),
  ]);

  // Un examen de grupo (la misma clase de matemáticas) dentro de dos semanas.
  aula.apuntarVarios(
    ['alm1', 'alm4', 'alm6'],
    fecha: dentro(13),
    asignatura: 'Matemáticas',
    descripcion: 'Tema 5',
  );

  // Notas de Lucía y de Hugo en meses anteriores.
  String haceDias(int d) => fechaTexto(hoy.subtract(Duration(days: d)));
  aula.examenes.addAll([
    Examen(id: 'ex1', idAlumno: 'alm1', fecha: haceDias(80), asignatura: 'Matemáticas', nota: 4.5, comentario: 'Fracciones'),
    Examen(id: 'ex2', idAlumno: 'alm1', fecha: haceDias(55), asignatura: 'Inglés', nota: 5.5, comentario: 'Unit 2'),
    Examen(id: 'ex3', idAlumno: 'alm1', fecha: haceDias(40), asignatura: 'Matemáticas', nota: 6.2),
    Examen(id: 'ex4', idAlumno: 'alm1', fecha: haceDias(20), asignatura: 'Lengua', nota: 7),
    Examen(id: 'ex5', idAlumno: 'alm1', fecha: haceDias(7), asignatura: 'Física y Química', nota: 8.1, comentario: 'Tema 3'),
    Examen(id: 'ex6', idAlumno: 'alm2', fecha: haceDias(12), asignatura: 'Lengua', nota: 6),
    // Más de Lucía, para que se vea cómo va cada asignatura en la gráfica.
    Examen(id: 'ex7', idAlumno: 'alm1', fecha: haceDias(95), asignatura: 'Inglés', nota: 4),
    Examen(id: 'ex8', idAlumno: 'alm1', fecha: haceDias(65), asignatura: 'Lengua', nota: 5.5),
    Examen(id: 'ex9', idAlumno: 'alm1', fecha: haceDias(25), asignatura: 'Inglés', nota: 6.8),
    Examen(id: 'ex10', idAlumno: 'alm1', fecha: haceDias(14), asignatura: 'Matemáticas', nota: 5.8),
    Examen(id: 'ex11', idAlumno: 'alm1', fecha: haceDias(3), asignatura: 'Matemáticas', nota: 7.4, comentario: 'Ecuaciones'),
  ]);
  aula.agenda.add(
    Agenda(id: 'ag4', idAlumno: 'alm1', fecha: haceDias(3), asignatura: 'Inglés', descripcion: 'Unit 4'),
  );

  // Festivos (antes de las clases: esos días no hay).
  aula.festivos['${hoy.year}-12-08'] = 'Inmaculada';
  aula.festivos['${hoy.year}-12-25'] = 'Navidad';

  // Clases de las semanas anteriores: todos asisten salvo alguna falta.
  final temas = [
    'Deberes y repaso del día',
    'Fichas de refuerzo',
    'Preparar examen',
    'Lectura comprensiva',
    'Problemas',
  ];
  for (var d = 45; d >= 1; d--) {
    final dia = hoy.subtract(Duration(days: d));
    final fd = fechaTexto(dia);
    for (final (i, fila) in aula.filasHoy(fd).indexed) {
      final falta = (d + i) % 11 == 0;
      aula.marcar(fd, fila.alumno.id, !falta);
      if (!falta) {
        aula.guardarDiario(fd, fila.alumno.id, temas[(d + i) % temas.length], fila.previstas);
      }
    }
  }

  // Algún día que se quedó más rato (horas extra) y la tarifa por horas de Mario.
  final ultimoJueves = aula.sesionesDe('alm3').where((x) => x.asiste == true).firstOrNull;
  if (ultimoJueves != null) ultimoJueves.duracion = 3;
  aula.matricula('alm8', curso)!
    ..modoPago = 'hora'
    ..tarifaHora = 14;

  // Cobros: el mes pasado casi todo pagado (Hugo, medio mes; Sara, pendiente);
  // este mes, algunos ya han pagado.
  final mesPasado = fechaTexto(DateTime(hoy.year, hoy.month - 1, 1)).substring(0, 7);
  final esteMes = h.substring(0, 7);
  for (final f in aula.facturasMes(mesPasado)) {
    final id = f.alumno.id;
    if (id == 'alm3') continue;
    aula.cobrar(
      id,
      mesPasado,
      importe: id == 'alm2' ? f.importeCalc / 2 : f.importeCalc,
      fecha: '$mesPasado-05',
      nota: id == 'alm2' ? 'Entró a mitad de mes' : '',
    );
  }
  for (final id in ['alm2', 'alm4', 'alm5', 'alm6']) {
    aula.cobrar(id, esteMes, importe: aula.calcularMes(id, esteMes).importeCalc, fecha: '$esteMes-03');
  }

  // Pablo cambia una clase de la semana que viene (de lunes a martes).
  final lunes = hoy.add(Duration(days: 8 - hoy.weekday));
  aula.moverClase('alm4', fechaTexto(lunes), fechaTexto(lunes.add(const Duration(days: 1))));

  // Un par de alumnos ya marcados hoy, para que se vea cómo queda.
  for (final a in aula.filasHoy(h).take(2)) {
    aula.marcar(h, a.alumno.id, true);
  }
  final marcados = aula.filasHoy(h);
  if (marcados.isNotEmpty) {
    aula.guardarDiario(h, marcados[0].alumno.id, 'Ecuaciones de 2º grado, fichas 4-6', marcados[0].previstas);
  }
  if (marcados.length > 2) aula.marcar(h, marcados[2].alumno.id, false);
}
