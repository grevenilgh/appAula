// Todos los datos del aula en memoria y las reglas que los cambian. Las
// pantallas solo leen de aquí y llaman a sus métodos; cuando haya Firebase,
// cada método guardará además su cambio en la nube.
//
// Reglas traídas de la app web (aula-app/docs/ARQUITECTURA.md):
// - Previstos del día = alumnos activos con matrícula en el curso y horas ese
//   día en el horario del profesor, salvo festivo.
// - Pulsar «Asiste» o «Falta» cuando ya está marcado lo deja pendiente
//   (asiste = null), sin borrar la sesión ni el diario.
// - Las horas previstas se SELLAN al crear la sesión.

import 'package:flutter/foundation.dart';

import 'modelo.dart';

/// Una fila de la pantalla Hoy: el alumno, sus horas de horario ese día y su
/// sesión si ya existe.
class FilaHoy {
  FilaHoy({
    required this.alumno,
    required this.previstas,
    required this.entrada,
    required this.sesion,
  });
  final Alumno alumno;
  final num previstas; // 0 = no venía ese día
  final String entrada; // '' = sin hora
  final Sesion? sesion;
}

class Aula extends ChangeNotifier {
  Aula({required this.idProfesor});

  /// La lente: de quién son las clases que se ven y se apuntan.
  String idProfesor;

  final profesores = <Profesor>[];
  final alumnos = <Alumno>[];
  final matriculas = <Matricula>[];
  final horarios = <Horario>[];
  final sesiones = <Sesion>[];
  final agenda = <Agenda>[];
  final examenes = <Examen>[];
  final festivos = <String>{};

  Profesor? get profesor =>
      profesores.where((p) => p.id == idProfesor).firstOrNull;

  Alumno? alumno(String id) => alumnos.where((a) => a.id == id).firstOrNull;

  Matricula? matricula(String idAlumno, int curso) => matriculas
      .where((m) => m.idAlumno == idAlumno && m.curso == curso)
      .firstOrNull;

  String nivelDe(String idAlumno, int curso) =>
      matricula(idAlumno, curso)?.nivel ?? '';

  Horario? horario(String idAlumno, int curso) => horarios
      .where(
        (h) =>
            h.idAlumno == idAlumno &&
            h.idProfesor == idProfesor &&
            h.curso == curso,
      )
      .firstOrNull;

  bool esFestivo(String fecha) => festivos.contains(fecha);

  Sesion? sesion(String fecha, String idAlumno) => sesiones
      .where(
        (s) =>
            s.fecha == fecha &&
            s.idAlumno == idAlumno &&
            s.idProfesor == idProfesor,
      )
      .firstOrNull;

  /// Horas que el alumno tiene en su horario ese día (0 si no viene).
  num horasPrevistas(String idAlumno, String fecha) {
    final d = fechaDe(fecha);
    final dia = diaDe(d);
    if (dia == null) return 0;
    return horario(idAlumno, cursoDe(d))?.horas[dia] ?? 0;
  }

  /// Lo que enseña la pantalla Hoy: previstos + quien tenga sesión ese día,
  /// por hora de entrada y luego por nombre.
  List<FilaHoy> filasHoy(String fecha) {
    final d = fechaDe(fecha);
    final dia = diaDe(d);
    final curso = cursoDe(d);
    final festivo = esFestivo(fecha);
    final filas = <FilaHoy>[];
    for (final a in alumnos) {
      final h = horario(a.id, curso);
      final prev = (dia == null || festivo) ? 0 : (h?.horas[dia] ?? 0);
      final s = sesion(fecha, a.id);
      final previsto = a.activo && prev > 0 && matricula(a.id, curso) != null;
      if (!previsto && s == null) continue;
      filas.add(
        FilaHoy(
          alumno: a,
          previstas: prev,
          entrada: dia == null ? '' : (h?.entrada[dia] ?? ''),
          sesion: s,
        ),
      );
    }
    filas.sort((x, y) {
      final ex = x.entrada.isEmpty ? '99' : x.entrada;
      final ey = y.entrada.isEmpty ? '99' : y.entrada;
      final c = ex.compareTo(ey);
      return c != 0 ? c : x.alumno.nombre.compareTo(y.alumno.nombre);
    });
    return filas;
  }

  /// Marca asiste (true) o falta (false). Si ya estaba así, vuelve a pendiente.
  void marcar(String fecha, String idAlumno, bool valor) {
    final s = sesion(fecha, idAlumno);
    if (s == null) {
      final prev = horasPrevistas(idAlumno, fecha);
      sesiones.add(
        Sesion(
          id: uid(),
          fecha: fecha,
          idAlumno: idAlumno,
          idProfesor: idProfesor,
          asiste: valor,
          duracion: prev > 0 ? prev : 1,
          horasPrevistas: prev,
        ),
      );
    } else {
      s.asiste = s.asiste == valor ? null : valor;
      if (s.asiste == true && s.duracion == 0) {
        s.duracion = s.horasPrevistas > 0 ? s.horasPrevistas : 1;
      }
    }
    notifyListeners();
  }

  /// Guarda lo trabajado y las horas. Crea la sesión si aún no existía.
  void guardarDiario(String fecha, String idAlumno, String diario, num horas) {
    var s = sesion(fecha, idAlumno);
    if (s == null) {
      s = Sesion(
        id: uid(),
        fecha: fecha,
        idAlumno: idAlumno,
        idProfesor: idProfesor,
        horasPrevistas: horasPrevistas(idAlumno, fecha),
      );
      sesiones.add(s);
    }
    s.diario = diario.trim();
    s.duracion = horas;
    notifyListeners();
  }

  /// Alumno que viene un día que no le tocaba: se apunta como que asiste.
  void anadirNoPrevisto(String fecha, String idAlumno) {
    if (sesion(fecha, idAlumno) != null) return;
    sesiones.add(
      Sesion(
        id: uid(),
        fecha: fecha,
        idAlumno: idAlumno,
        idProfesor: idProfesor,
        asiste: true,
        duracion: 1,
        horasPrevistas: horasPrevistas(idAlumno, fecha),
      ),
    );
    notifyListeners();
  }

  /// El examen pendiente más cercano del alumno entre `desde` y 7 días después.
  Agenda? examenCerca(String idAlumno, String desde) {
    final hasta = fechaTexto(fechaDe(desde).add(const Duration(days: 7)));
    final l =
        agenda
            .where(
              (e) =>
                  e.idAlumno == idAlumno &&
                  e.fecha.compareTo(desde) >= 0 &&
                  e.fecha.compareTo(hasta) <= 0,
            )
            .toList()
          ..sort((a, b) => a.fecha.compareTo(b.fecha));
    return l.firstOrNull;
  }
}
