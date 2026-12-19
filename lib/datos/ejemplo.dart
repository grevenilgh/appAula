// Datos INVENTADOS para probar y para las capturas. Nunca datos reales: son
// de menores.

import 'aula.dart';
import 'modelo.dart';

/// Llena el aula con alumnos de ejemplo alrededor de `hoy`.
void cargarEjemplo(Aula aula, DateTime hoy) {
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
  ];
  for (final f in lista) {
    final id = f[0] as String;
    aula.alumnos.add(Alumno(id: id, nombre: f[1] as String, telefono: '600000000'));
    aula.matriculas.add(
      Matricula(id: 'm$id', idAlumno: id, curso: curso, nivel: f[2] as String, tarifaMes: 90, tarifaHoraExtra: 12),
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

  final h = fechaTexto(hoy);
  String dentro(int dias) => fechaTexto(hoy.add(Duration(days: dias)));
  aula.agenda.addAll([
    Agenda(id: 'ag1', idAlumno: 'alm1', fecha: dentro(4), asignatura: 'Matemáticas', descripcion: 'Ecuaciones'),
    Agenda(id: 'ag2', idAlumno: 'alm5', fecha: dentro(1), asignatura: 'Inglés', descripcion: 'Unit 4'),
    Agenda(id: 'ag3', idAlumno: 'alm3', fecha: dentro(2), asignatura: 'Historia'),
  ]);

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
