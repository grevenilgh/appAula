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
      final previsto = prev > 0 && (matricula(a.id, curso)?.activo ?? false);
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
      return c != 0 ? c : comparaNombres(x.alumno.nombre, y.alumno.nombre);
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
                  !e.hecho &&
                  e.fecha.compareTo(desde) >= 0 &&
                  e.fecha.compareTo(hasta) <= 0,
            )
            .toList()
          ..sort((a, b) => a.fecha.compareTo(b.fecha));
    return l.firstOrNull;
  }

  // ───────────── Alumnos ─────────────

  /// ¿Da clase conmigo? (tiene fila de horario conmigo en ese curso)
  bool esMio(String idAlumno, int curso) => horario(idAlumno, curso) != null;

  bool esActivo(String idAlumno, int curso) =>
      matricula(idAlumno, curso)?.activo ?? false;

  /// Mis alumnos activos del curso, por nombre (para elegir en listas).
  List<Alumno> alumnosDelCurso(int curso) =>
      alumnos.where((a) => esMio(a.id, curso) && esActivo(a.id, curso)).toList()
        ..sort((a, b) => comparaNombres(a.nombre, b.nombre));

  /// La lista de la pantalla Alumnos: mis matriculados del curso, activos
  /// primero, por nombre; `buscar` sin mayúsculas ni acentos.
  List<Alumno> listaAlumnos(int curso, {String buscar = ''}) {
    final q = sinAcentos(buscar.trim());
    final l = alumnos
        .where(
          (a) =>
              matricula(a.id, curso) != null &&
              esMio(a.id, curso) &&
              sinAcentos(a.nombre).contains(q),
        )
        .toList();
    l.sort((a, b) {
      final x = (esActivo(b.id, curso) ? 1 : 0) - (esActivo(a.id, curso) ? 1 : 0);
      return x != 0 ? x : comparaNombres(a.nombre, b.nombre);
    });
    return l;
  }

  /// Crea (id == null) o actualiza un alumno con su matrícula del curso.
  /// Devuelve el id.
  String guardarAlumno({
    String? id,
    required int curso,
    required String nombre,
    required String nivel,
    required String telefono,
    required String observaciones,
    required bool activo,
    required String modoPago,
    required num tarifaMes,
    required num tarifaHora,
    required num tarifaHoraExtra,
  }) {
    final a = id == null ? Alumno(id: uid(), nombre: '') : alumno(id)!;
    if (id == null) alumnos.add(a);
    a
      ..nombre = nombre.trim()
      ..telefono = telefono.trim()
      ..observaciones = observaciones.trim();
    var m = matricula(a.id, curso);
    if (m == null) {
      m = Matricula(id: uid(), idAlumno: a.id, curso: curso, nivel: '');
      matriculas.add(m);
    }
    m
      ..nivel = nivel.trim()
      ..activo = activo
      ..modoPago = modoPago
      ..tarifaMes = tarifaMes
      ..tarifaHora = tarifaHora
      ..tarifaHoraExtra = tarifaHoraExtra;
    // Un alumno nuevo es mío: se le crea su fila de horario (vacía).
    if (horario(a.id, curso) == null) {
      horarios.add(
        Horario(id: uid(), idAlumno: a.id, idProfesor: idProfesor, curso: curso),
      );
    }
    notifyListeners();
    return a.id;
  }

  /// Cambia mi horario con el alumno: horas por día (0 = no viene) y hora de
  /// entrada opcional.
  void guardarHorario(
    String idAlumno,
    int curso,
    Map<String, num> horas,
    Map<String, String> entrada,
  ) {
    var h = horario(idAlumno, curso);
    if (h == null) {
      h = Horario(id: uid(), idAlumno: idAlumno, idProfesor: idProfesor, curso: curso);
      horarios.add(h);
    }
    h.horas
      ..clear()
      ..addAll({
        for (final e in horas.entries)
          if (e.value > 0) e.key: e.value,
      });
    h.entrada
      ..clear()
      ..addAll({
        for (final e in entrada.entries)
          if (e.value.isNotEmpty && (h.horas[e.key] ?? 0) > 0) e.key: e.value,
      });
    notifyListeners();
  }

  // ───────────── Sesiones del alumno ─────────────

  /// Mis sesiones con el alumno, de la más reciente a la más antigua.
  List<Sesion> sesionesDe(String idAlumno) =>
      sesiones
          .where((s) => s.idAlumno == idAlumno && s.idProfesor == idProfesor)
          .toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  /// Asistencia por mes del curso ('yyyy-MM' → días, asiste, faltas). Solo
  /// cuentan las sesiones marcadas (asiste o falta).
  Map<String, ({int dias, int asiste, int faltas})> resumenMensual(
    String idAlumno,
    int curso,
  ) {
    final r = <String, ({int dias, int asiste, int faltas})>{};
    for (final s in sesionesDe(idAlumno)) {
      if (s.asiste == null || cursoDe(fechaDe(s.fecha)) != curso) continue;
      final mes = s.fecha.substring(0, 7);
      final x = r[mes] ?? (dias: 0, asiste: 0, faltas: 0);
      r[mes] = (
        dias: x.dias + 1,
        asiste: x.asiste + (s.asiste! ? 1 : 0),
        faltas: x.faltas + (s.asiste! ? 0 : 1),
      );
    }
    return Map.fromEntries(
      r.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
  }

  // ───────────── Exámenes ─────────────

  /// Asignaturas ya usadas (para elegir sin escribir variantes: "Mates"/"mates").
  List<String> get asignaturas {
    final vistas = <String, String>{};
    for (final x in [...examenes.map((e) => e.asignatura), ...agenda.map((g) => g.asignatura)]) {
      final t = x.trim();
      if (t.isNotEmpty) vistas.putIfAbsent(t.toLowerCase(), () => t);
    }
    return vistas.values.toList()..sort(comparaNombres);
  }

  /// Si ya existe con otras mayúsculas, se usa la que había.
  String normalizaAsignatura(String a) {
    final t = a.trim();
    return asignaturas.where((x) => x.toLowerCase() == t.toLowerCase()).firstOrNull ?? t;
  }

  /// Exámenes apuntados sin nota del alumno, por fecha.
  List<Agenda> pendientesDe(String idAlumno) =>
      agenda.where((g) => g.idAlumno == idAlumno && !g.hecho).toList()
        ..sort((a, b) => a.fecha.compareTo(b.fecha));

  /// Exámenes con nota del alumno, por fecha.
  List<Examen> examenesDe(String idAlumno) =>
      examenes.where((e) => e.idAlumno == idAlumno).toList()
        ..sort((a, b) => a.fecha.compareTo(b.fecha));

  /// Apunta un examen. Sin nota queda pendiente (agenda); con nota va directo
  /// a la ficha y la descripción pasa a comentario.
  void apuntarExamen({
    required String idAlumno,
    required String fecha,
    required String asignatura,
    String descripcion = '',
    num? nota,
  }) {
    final asig = normalizaAsignatura(asignatura);
    if (nota == null) {
      agenda.add(
        Agenda(
          id: uid(),
          idAlumno: idAlumno,
          fecha: fecha,
          asignatura: asig,
          descripcion: descripcion.trim(),
        ),
      );
    } else {
      examenes.add(
        Examen(
          id: uid(),
          idAlumno: idAlumno,
          fecha: fecha,
          asignatura: asig,
          nota: nota,
          comentario: descripcion.trim(),
        ),
      );
    }
    notifyListeners();
  }

  /// Pone nota a un examen apuntado: crea el examen y archiva la entrada.
  void calificar(String idAgenda, num nota) {
    final g = agenda.firstWhere((x) => x.id == idAgenda);
    g.hecho = true;
    examenes.add(
      Examen(
        id: uid(),
        idAlumno: g.idAlumno,
        fecha: g.fecha,
        asignatura: g.asignatura.isNotEmpty ? g.asignatura : (g.descripcion.isNotEmpty ? g.descripcion : 'Examen'),
        nota: nota,
        comentario: g.asignatura.isNotEmpty ? g.descripcion : '',
      ),
    );
    notifyListeners();
  }

  void borrarAgenda(String id) {
    agenda.removeWhere((g) => g.id == id);
    notifyListeners();
  }

  void borrarExamen(String id) {
    examenes.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  /// Cambia la fecha (y la nota, si se da) de un examen calificado.
  void editarExamen(String id, {String? fecha, num? nota}) {
    final e = examenes.firstWhere((x) => x.id == id);
    if (fecha != null) e.fecha = fecha;
    if (nota != null) e.nota = nota;
    notifyListeners();
  }
}

/// Texto en minúsculas y sin acentos, para buscar.
String sinAcentos(String s) {
  const de = 'áàäâéèëêíìïîóòöôúùüûñç';
  const a = 'aaaaeeeeiiiioooouuuunc';
  final b = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    final i = de.indexOf(c);
    b.write(i < 0 ? c : a[i]);
  }
  return b.toString();
}

/// Orden alfabético como en español (la Á junto a la A).
int comparaNombres(String x, String y) {
  final c = sinAcentos(x).compareTo(sinAcentos(y));
  return c != 0 ? c : x.compareTo(y);
}
