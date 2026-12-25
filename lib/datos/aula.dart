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

import 'dart:math';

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
    this.idProfesor = '',
    this.profesor = '',
  });
  final Alumno alumno;

  /// De qué profesor es la clase (en la vista «Todos», para distinguirlas).
  final String idProfesor, profesor;
  final num previstas; // 0 = no venía ese día
  final String entrada; // '' = sin hora
  final Sesion? sesion;
}

class Aula extends ChangeNotifier {
  Aula({required this.idProfesor});

  /// La lente: de quién son las clases que se ven y se apuntan.
  String idProfesor;

  /// El curso que se está viendo (null = el actual, según la fecha de hoy).
  int? cursoElegido;

  /// Día de hoy de la app (lo pone el arranque; las pruebas lo fijan).
  DateTime hoy = DateTime.now();

  int get cursoActual => cursoDe(hoy);
  int get curso => cursoElegido ?? cursoActual;

  /// Un curso PASADO es solo de consulta (salvo cobrar en Pagos), como en la
  /// app web: lo decidió el usuario.
  bool get soloLectura => curso < cursoActual || esTodos;

  /// La vista «Todos los profesores»: todo junto y solo consulta (salvo
  /// cobrar en Pagos), como en la app web.
  static const todos = '*';
  bool get esTodos => idProfesor == todos;

  /// Se llama cuando algo no se guarda por ser solo consulta (para avisar).
  void Function()? alBloquear;

  bool _bloqueado() {
    if (!soloLectura) return false;
    alBloquear?.call();
    return true;
  }

  void elegirCurso(int c) {
    cursoElegido = c == cursoActual ? null : c;
    notifyListeners();
  }

  void elegirProfesor(String id) {
    idProfesor = id;
    notifyListeners();
  }

  /// Cursos que se pueden elegir: los que tienen matrículas, el actual y el
  /// siguiente (para prepararlo antes de septiembre).
  List<int> get cursosDisponibles =>
      {for (final m in matriculas) m.curso, cursoActual, cursoActual + 1}.toList()..sort();

  final profesores = <Profesor>[];
  final alumnos = <Alumno>[];
  final matriculas = <Matricula>[];
  final horarios = <Horario>[];
  final sesiones = <Sesion>[];
  final agenda = <Agenda>[];
  final examenes = <Examen>[];
  final pagos = <Pago>[];
  final notasEval = <NotaEval>[];
  /// Festivos: fecha → motivo (puede ir vacío). Solo informan, no bloquean.
  final festivos = <String, String>{};

  /// Deja el aula sin datos (para cargar otros o volver a empezar).
  void vaciar() {
    for (final l in <List<Object>>[
      profesores, alumnos, matriculas, horarios, sesiones, agenda, examenes, pagos, notasEval,
    ]) {
      l.clear();
    }
    festivos.clear();
    cursoElegido = null;
  }

  /// Avisa a las pantallas (y al guardado) de que algo ha cambiado.
  void avisar() => notifyListeners();

  Profesor? get profesor => esTodos
      ? Profesor(id: todos, nombre: 'Todos')
      : profesores.where((p) => p.id == idProfesor).firstOrNull;

  Alumno? alumno(String id) => alumnos.where((a) => a.id == id).firstOrNull;

  /// Cambia el nombre del profesor actual.
  void renombrarProfesor(String nombre) {
    final p = profesor;
    if (p == null || nombre.trim().isEmpty) return;
    p.nombre = nombre.trim();
    notifyListeners();
  }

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

  /// El horario del alumno con un profesor concreto.
  Horario? horarioDe(String idAlumno, String idProf, int curso) => horarios
      .where((h) => h.idAlumno == idAlumno && h.idProfesor == idProf && h.curso == curso)
      .firstOrNull;

  /// Las filas de horario que se ven: las mías, o todas en «Todos».
  Iterable<Horario> horariosVisibles(int curso) =>
      horarios.where((h) => h.curso == curso && (esTodos || h.idProfesor == idProfesor));

  bool sesionVisible(Sesion s) => esTodos || s.idProfesor == idProfesor;

  Sesion? sesionCon(String fecha, String idAlumno, String idProf) => sesiones
      .where((s) => s.fecha == fecha && s.idAlumno == idAlumno && s.idProfesor == idProf)
      .firstOrNull;

  bool esFestivo(String fecha) => festivos.containsKey(fecha);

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
    // Parejas alumno-profesor: con la lente de un profesor, una por alumno.
    final pares = <(String, String)>{};
    if (dia != null && !festivo) {
      for (final h in horariosVisibles(curso)) {
        if ((h.horas[dia] ?? 0) > 0 && (matricula(h.idAlumno, curso)?.activo ?? false)) {
          pares.add((h.idAlumno, h.idProfesor));
        }
      }
    }
    for (final s in sesiones) {
      if (s.fecha == fecha && sesionVisible(s)) pares.add((s.idAlumno, s.idProfesor));
    }
    final filas = <FilaHoy>[];
    for (final (id, prof) in pares) {
      final a = alumno(id);
      if (a == null) continue;
      final h = horarioDe(id, prof, curso);
      filas.add(
        FilaHoy(
          alumno: a,
          previstas: (dia == null || festivo) ? 0 : (h?.horas[dia] ?? 0),
          entrada: dia == null ? '' : (h?.entrada[dia] ?? ''),
          sesion: sesionCon(fecha, id, prof),
          idProfesor: prof,
          profesor: esTodos ? (profesorDe(prof)?.nombre ?? '') : '',
        ),
      );
    }
    filas.sort((x, y) {
      final ex = x.entrada.isEmpty ? '99' : x.entrada;
      final ey = y.entrada.isEmpty ? '99' : y.entrada;
      final c = ex.compareTo(ey);
      if (c != 0) return c;
      final n = comparaNombres(x.alumno.nombre, y.alumno.nombre);
      return n != 0 ? n : x.profesor.compareTo(y.profesor);
    });
    return filas;
  }

  /// Marca asiste (true) o falta (false). Si ya estaba así, vuelve a pendiente.
  void marcar(String fecha, String idAlumno, bool valor) {
    if (_bloqueado()) return;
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
        final p = s.horasPrevistas ?? 0;
        s.duracion = p > 0 ? p : 1;
      }
    }
    notifyListeners();
  }

  /// Guarda lo trabajado y las horas. Crea la sesión si aún no existía.
  void guardarDiario(String fecha, String idAlumno, String diario, num horas) {
    if (_bloqueado()) return;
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
    if (_bloqueado()) return;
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
  /// ¿El alumno es «mío»? Con «Todos», todos lo son (como `esMio` de la web:
  /// así Pagos saca también a los matriculados que aún no tienen horario).
  bool esMio(String idAlumno, int curso) => esTodos || horario(idAlumno, curso) != null;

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
    if (_bloqueado()) return id ?? '';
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
    if (_bloqueado()) return;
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
          .where((s) => s.idAlumno == idAlumno && sesionVisible(s))
          .toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  /// Asistencia por mes del curso ('yyyy-MM' → días, asiste, faltas y horas
  /// extra). Solo cuentan las sesiones marcadas (asiste o falta).
  Map<String, ({int dias, int asiste, int faltas, num extra})> resumenMensual(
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
    final meses = r.keys.toList()..sort();
    return {
      for (final mes in meses)
        mes: (
          dias: r[mes]!.dias,
          asiste: r[mes]!.asiste,
          faltas: r[mes]!.faltas,
          // El mismo cálculo que la facturación, con las clases de la lente.
          extra: calcularMes(idAlumno, mes, soloMias: true).horasExtra,
        ),
    };
  }

  // ───────────── Exámenes ─────────────

  /// Asignaturas ya usadas (para elegir sin escribir variantes: "Mates"/"mates").
  List<String> get asignaturas {
    final vistas = <String, String>{};
    for (final x in [
      ...examenes.map((e) => e.asignatura),
      ...agenda.map((g) => g.asignatura),
      ...notasEval.map((n) => n.asignatura),
    ]) {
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
    if (_bloqueado()) return;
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
    if (_bloqueado()) return;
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
        grupo: g.grupo,
      ),
    );
    notifyListeners();
  }

  void borrarAgenda(String id) {
    if (_bloqueado()) return;
    agenda.removeWhere((g) => g.id == id);
    notifyListeners();
  }

  void borrarExamen(String id) {
    if (_bloqueado()) return;
    examenes.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  /// Cambia la fecha (y la nota, si se da) de un examen calificado.
  void editarExamen(String id, {String? fecha, num? nota}) {
    if (_bloqueado()) return;
    final e = examenes.firstWhere((x) => x.id == id);
    if (fecha != null) e.fecha = fecha;
    if (nota != null) e.nota = nota;
    notifyListeners();
  }

  // ───────────── Facturación (= calcularMesAlumno de la app web) ─────────────

  Profesor? profesorDe(String id) =>
      profesores.where((p) => p.id == id).firstOrNull;

  Pago? pago(String idAlumno, String mes) => pagos
      .where((p) => p.idAlumno == idAlumno && p.mes == mes)
      .firstOrNull;

  /// Lo que paga un alumno un mes. Cuenta las clases de TODOS sus profesores
  /// (la facturación es global), salvo `soloMias` (para la ficha, que enseña
  /// lo de la lente).
  FacturaMes calcularMes(String idAlumno, String mes, {bool soloMias = false}) {
    final a = alumno(idAlumno)!;
    final curso = cursoDe(fechaDe('$mes-15'));
    final m = matricula(idAlumno, curso);
    final modo = (m?.modoPago == 'hora' || m?.modoPago == 'dia') ? 'hora' : 'mes';
    final asistidas =
        sesiones
            .where(
              (s) =>
                  s.idAlumno == idAlumno &&
                  s.fecha.startsWith(mes) &&
                  s.asiste == true &&
                  (!soloMias || sesionVisible(s)),
            )
            .toList()
          ..sort((x, y) => x.fecha.compareTo(y.fecha));
    num horas = 0, extra = 0;
    final porProf = <String, ({num horas, num extra})>{};
    final detalle = <DiaFactura>[];
    for (final s in asistidas) {
      final dia = diaDe(fechaDe(s.fecha));
      // Las horas que le tocaban: las SELLADAS; si es una sesión antigua, las
      // del horario actual con ese profesor.
      final previstas =
          s.horasPrevistas ??
          (dia == null
              ? 0
              : horarios
                        .where(
                          (h) =>
                              h.idAlumno == idAlumno &&
                              h.idProfesor == s.idProfesor &&
                              h.curso == curso,
                        )
                        .firstOrNull
                        ?.horas[dia] ??
                    0);
      final dur = s.duracion > 0 ? s.duracion : (previstas > 0 ? previstas : 1);
      final movida = RegExp(r'\(Clase movida del \d').hasMatch(s.diario);
      final recuperadas = s.horasMovidas ?? 0;
      // Movidas de antes de existir HorasMovidas: no cuentan como extra.
      final legado = movida && s.horasMovidas == null;
      final e = legado ? 0 : max(0, dur - previstas - recuperadas);
      horas += dur;
      extra += e;
      final prof = profesorDe(s.idProfesor)?.nombre ?? '';
      final x = porProf[prof] ?? (horas: 0, extra: 0);
      porProf[prof] = (horas: x.horas + dur, extra: x.extra + e);
      detalle.add(
        DiaFactura(
          fecha: s.fecha,
          horas: dur,
          previstas: previstas,
          recuperadas: recuperadas,
          extra: e,
          movida: movida,
          profesor: prof,
        ),
      );
    }
    final tMes = m?.tarifaMes ?? 0;
    final tHora = m?.tarifaHora ?? 0;
    final tExtra = m?.tarifaHoraExtra ?? 0;
    return FacturaMes(
      alumno: a,
      mes: mes,
      modo: modo,
      baja: !(m?.activo ?? false),
      horas: horas,
      horasExtra: extra,
      tarifaMes: tMes,
      tarifaHora: tHora,
      tarifaExtra: tExtra,
      importeCalc: modo == 'hora' ? horas * tHora : tMes + extra * tExtra,
      detalle: detalle,
      porProfesor: porProf,
      pago: pago(idAlumno, mes),
    );
  }

  /// La lista de cobros de un mes: mis alumnos (o con los que di clase ese
  /// mes), activos, o de baja con clases o pago ese mes.
  List<FacturaMes> facturasMes(String mes) {
    final curso = cursoDe(fechaDe('$mes-15'));
    bool conSesiones(String id, {bool mias = false}) => sesiones.any(
      (s) =>
          s.idAlumno == id &&
          s.fecha.startsWith(mes) &&
          (!mias || sesionVisible(s)),
    );
    final l = alumnos
        .where(
          (a) =>
              (esMio(a.id, curso) || conSesiones(a.id, mias: true)) &&
              (esActivo(a.id, curso) ||
                  conSesiones(a.id) ||
                  pago(a.id, mes) != null),
        )
        .map((a) => calcularMes(a.id, mes))
        .toList();
    l.sort((x, y) => comparaNombres(x.alumno.nombre, y.alumno.nombre));
    return l;
  }

  /// Los meses del curso con algo que cobrar (o cobrado) de un alumno.
  List<FacturaMes> facturacionAlumno(
    String idAlumno,
    int curso, {
    bool soloMias = false,
  }) {
    bool delCurso(String mes) => cursoDe(fechaDe('$mes-15')) == curso;
    final meses = <String>{
      for (final s in sesiones)
        if (s.idAlumno == idAlumno && s.asiste == true) s.fecha.substring(0, 7),
      for (final p in pagos)
        if (p.idAlumno == idAlumno) p.mes,
    }.where(delCurso).toList()..sort();
    return meses
        .map((m) => calcularMes(idAlumno, m, soloMias: soloMias))
        .where((f) => f.importeCalc > 0 || f.pago != null)
        .toList();
  }

  /// Todo el curso: una fila por alumno (míos o con clases conmigo) con sus
  /// meses facturados.
  List<({Alumno alumno, List<FacturaMes> meses})> cursoPagos(int curso) {
    final l = <({Alumno alumno, List<FacturaMes> meses})>[];
    for (final a in alumnos) {
      final mio =
          esMio(a.id, curso) ||
          sesiones.any(
            (s) =>
                s.idAlumno == a.id &&
                sesionVisible(s) &&
                cursoDe(fechaDe(s.fecha)) == curso,
          );
      if (!mio) continue;
      final meses = facturacionAlumno(a.id, curso);
      if (meses.isNotEmpty) l.add((alumno: a, meses: meses));
    }
    l.sort((x, y) => comparaNombres(x.alumno.nombre, y.alumno.nombre));
    return l;
  }

  /// Apunta el cobro de un mes (o lo corrige si ya estaba).
  void cobrar(
    String idAlumno,
    String mes, {
    required num importe,
    required String fecha,
    String nota = '',
  }) {
    var p = pago(idAlumno, mes);
    if (p == null) {
      p = Pago(id: uid(), idAlumno: idAlumno, mes: mes, importe: importe);
      pagos.add(p);
    }
    p
      ..importe = importe
      ..pagado = true
      ..fechaPago = fecha
      ..nota = nota.trim();
    notifyListeners();
  }

  /// Quita el cobro: queda pendiente (se conserva el registro y su nota).
  void quitarCobro(String idAlumno, String mes) {
    final p = pago(idAlumno, mes);
    if (p == null) return;
    p
      ..pagado = false
      ..fechaPago = '';
    notifyListeners();
  }

  // ───────────── Calendario (vista Mes) ─────────────

  /// Lo que se ve un día del calendario: una entrada por alumno. Los
  /// previstos por horario solo de `hoy` en adelante (en días pasados, solo lo
  /// apuntado de verdad: el horario actual falsearía el histórico). En
  /// festivo, nadie previsto (como en Hoy).
  List<DiaAlumno> diaCalendario(String fecha, {required String hoy}) {
    final d = fechaDe(fecha);
    final dia = diaDe(d);
    final curso = cursoDe(d);
    final pares = <(String, String)>{};
    if (dia != null && fecha.compareTo(hoy) >= 0 && !esFestivo(fecha)) {
      for (final h in horariosVisibles(curso)) {
        if ((h.horas[dia] ?? 0) > 0 && esActivo(h.idAlumno, curso)) pares.add((h.idAlumno, h.idProfesor));
      }
    }
    for (final s in sesiones) {
      if (s.fecha == fecha && sesionVisible(s)) pares.add((s.idAlumno, s.idProfesor));
    }
    final l = <DiaAlumno>[];
    for (final (id, prof) in pares) {
      final a = alumno(id);
      if (a == null) continue;
      final s = sesionCon(fecha, id, prof);
      final estado = s == null
          ? 'previsto'
          : RegExp(r'\(Movida al \d').hasMatch(s.diario)
          ? 'movida'
          : s.asiste == true
          ? 'asiste'
          : s.asiste == false
          ? 'falta'
          : 'previsto';
      l.add(
        DiaAlumno(
          alumno: a,
          estado: estado,
          entrada: dia == null ? '' : (horarioDe(id, prof, curso)?.entrada[dia] ?? ''),
          sesion: s,
          idProfesor: prof,
          profesor: esTodos ? (profesorDe(prof)?.nombre ?? '') : '',
        ),
      );
    }
    l.sort((x, y) {
      final ex = x.entrada.isEmpty ? '99' : x.entrada;
      final ey = y.entrada.isEmpty ? '99' : y.entrada;
      final c = ex.compareTo(ey);
      if (c != 0) return c;
      final n = comparaNombres(x.alumno.nombre, y.alumno.nombre);
      return n != 0 ? n : x.profesor.compareTo(y.profesor);
    });
    return l;
  }

  /// Clases previstas (aún sin marcar) de cada alumno en el mes 'yyyy-MM':
  /// los puntitos grises del calendario. Están todos los alumnos que salen
  /// ese mes, también con 0.
  Map<String, int> previstasMes(String mes, {required String hoy}) {
    final p = fechaDe('$mes-01');
    final r = <String, int>{};
    for (var d = 1; d <= DateTime(p.year, p.month + 1, 0).day; d++) {
      for (final x in diaCalendario(fechaTexto(DateTime(p.year, p.month, d)), hoy: hoy)) {
        r[x.alumno.id] = (r[x.alumno.id] ?? 0) + (x.estado == 'previsto' ? 1 : 0);
      }
    }
    return r;
  }

  /// Exámenes del día de mis alumnos: apuntados sin nota y ya calificados.
  ({List<Agenda> pendientes, List<Examen> notas}) examenesDia(String fecha) {
    final curso = cursoDe(fechaDe(fecha));
    bool mio(String id) => esMio(id, curso);
    return (
      pendientes: agenda.where((g) => g.fecha == fecha && !g.hecho && mio(g.idAlumno)).toList(),
      notas: examenes.where((e) => e.fecha == fecha && mio(e.idAlumno)).toList(),
    );
  }

  /// Marca o quita un festivo.
  void ponerFestivo(String fecha, String? motivo) {
    if (_bloqueado()) return;
    if (motivo == null) {
      festivos.remove(fecha);
    } else {
      festivos[fecha] = motivo.trim();
    }
    notifyListeners();
  }

  /// Mueve la clase de un día a otro (no es falta). El origen queda sin
  /// marcar con «(Movida al dd/mm)»; el destino ACUMULA las horas y anota
  /// «(Clase movida del dd/mm)»; las horas traídas van a `horasMovidas` para
  /// que no cuenten como extra. (= apiMoverSesion de la web, con una mejora:
  /// si el destino era día de clase pero aún sin apuntar, también suma sus
  /// horas de horario; la web solo ponía las traídas.)
  void moverClase(String idAlumno, String origen, String destino) {
    if (_bloqueado()) return;
    String dm(String f) => '${f.substring(8, 10)}/${f.substring(5, 7)}';
    final notaO = '(Movida al ${dm(destino)})';
    final notaD = '(Clase movida del ${dm(origen)})';
    String junta(String a, String b) => a.isEmpty ? b : '$a $b';
    final so = sesion(origen, idAlumno);
    final sd = sesion(destino, idAlumno);
    final hO = horasPrevistas(idAlumno, origen);
    final hD = horasPrevistas(idAlumno, destino);
    final dur = (so != null && so.duracion > 0) ? so.duracion : (hO > 0 ? hO : 1);
    if (sd != null) {
      sd.duracion = (sd.duracion > 0 ? sd.duracion : (hD > 0 ? hD : 1)) + dur;
      sd.horasMovidas = (sd.horasMovidas ?? 0) + dur;
      sd.diario = junta(sd.diario, notaD);
    } else {
      sesiones.add(
        Sesion(
          id: uid(),
          fecha: destino,
          idAlumno: idAlumno,
          idProfesor: idProfesor,
          duracion: hD + dur,
          diario: notaD,
          horasPrevistas: hD,
          horasMovidas: dur,
        ),
      );
    }
    if (so != null) {
      so.asiste = null;
      so.diario = junta(so.diario, notaO);
    } else {
      sesiones.add(
        Sesion(
          id: uid(),
          fecha: origen,
          idAlumno: idAlumno,
          idProfesor: idProfesor,
          diario: notaO,
          horasPrevistas: hO,
        ),
      );
    }
    notifyListeners();
  }

  // ───────────── Agenda de exámenes (vista Exámenes) ─────────────

  /// Exámenes apuntados sin nota de mis alumnos del curso, por fecha.
  /// `futuros`: de hoy en adelante; si no, los ya pasados (falta la nota).
  List<Agenda> agendaMia(String hoy, {required bool futuros}) {
    return agenda
        .where(
          (g) =>
              !g.hecho &&
              esMio(g.idAlumno, curso) &&
              (futuros ? g.fecha.compareTo(hoy) >= 0 : g.fecha.compareTo(hoy) < 0),
        )
        .toList()
      ..sort((a, b) {
        final c = a.fecha.compareTo(b.fecha);
        return c != 0 ? c : comparaNombres(alumno(a.idAlumno)?.nombre ?? '', alumno(b.idAlumno)?.nombre ?? '');
      });
  }

  /// Notas puestas en los últimos `dias` días a mis alumnos, la última primero.
  List<Examen> notasRecientes(String hoy, {int dias = 21}) {
    final desde = fechaTexto(fechaDe(hoy).subtract(Duration(days: dias)));
    return examenes
        .where((e) => esMio(e.idAlumno, curso) && e.fecha.compareTo(desde) >= 0 && e.fecha.compareTo(hoy) <= 0)
        .toList()
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
  }

  /// Hecho sin nota (una entrega, por ejemplo): sale de la agenda.
  void archivarAgenda(String id) {
    if (_bloqueado()) return;
    agenda.firstWhere((g) => g.id == id).hecho = true;
    notifyListeners();
  }

  /// El mismo examen apuntado a varios alumnos, con un código de grupo común.
  void apuntarVarios(List<String> ids, {required String fecha, required String asignatura, String descripcion = ''}) {
    if (_bloqueado()) return;
    final grupo = ids.length > 1 ? uid() : '';
    final asig = normalizaAsignatura(asignatura);
    for (final id in ids) {
      agenda.add(
        Agenda(id: uid(), idAlumno: id, fecha: fecha, asignatura: asig, descripcion: descripcion.trim(), grupo: grupo),
      );
    }
    notifyListeners();
  }

  /// Compañeros del mismo examen de grupo a los que ofrecer el cambio de
  /// fecha: mismo grupo, MISMA fecha (al que ya se lo movieron aparte no se le
  /// arrastra) y alumno activo. Entradas de agenda y exámenes ya calificados.
  List<({String id, String idAlumno, bool calificado, num? nota})> companeros(
    String grupo,
    String idPropio,
    String fecha,
  ) {
    if (grupo.isEmpty) return [];
    final curso = cursoDe(fechaDe(fecha));
    bool vale(String id, String idAlumno, String g, String f) =>
        g == grupo && id != idPropio && f == fecha && esActivo(idAlumno, curso);
    final l = [
      for (final g in agenda)
        if (!g.hecho && vale(g.id, g.idAlumno, g.grupo, g.fecha))
          (id: g.id, idAlumno: g.idAlumno, calificado: false, nota: null as num?),
      for (final e in examenes)
        if (vale(e.id, e.idAlumno, e.grupo, e.fecha))
          (id: e.id, idAlumno: e.idAlumno, calificado: true, nota: e.nota as num?),
    ];
    l.sort((a, b) => comparaNombres(alumno(a.idAlumno)?.nombre ?? '', alumno(b.idAlumno)?.nombre ?? ''));
    return l;
  }

  /// Cambia la fecha de un examen (apuntado o calificado) y, si se dan, la de
  /// los compañeros elegidos.
  void cambiarFechaExamen(String id, String fecha, {List<String> tambien = const []}) {
    if (_bloqueado()) return;
    for (final x in [id, ...tambien]) {
      for (final g in agenda) {
        if (g.id == x) g.fecha = fecha;
      }
      for (final e in examenes) {
        if (e.id == x) e.fecha = fecha;
      }
    }
    notifyListeners();
  }

  // ───────────── Horario semanal (vista Horario) ─────────────

  /// Mi horario semanal con los alumnos activos del curso: cada día, quién
  /// entra a qué hora (minutos desde las 0:00) y hasta cuándo, y quién viene
  /// sin hora de entrada. `desde`/`hasta`: el tramo ocupado, redondeado a
  /// medias horas (null si nadie tiene hora).
  ({
    Map<String, List<({Alumno alumno, int ini, int fin, String profesor})>> eventos,
    Map<String, List<Alumno>> sinHora,
    int? desde,
    int? hasta,
  }) horarioSemanal(int curso, {String? soloProfesor}) {
    final eventos = {for (final d in diasSemana) d: <({Alumno alumno, int ini, int fin, String profesor})>[]};
    final sinHora = {for (final d in diasSemana) d: <Alumno>[]};
    int? minIni, maxFin;
    final filas = horariosVisibles(curso).where((h) => soloProfesor == null || h.idProfesor == soloProfesor);
    for (final h in filas) {
      final a = alumno(h.idAlumno);
      if (a == null || !esActivo(a.id, curso)) continue;
      // Con todos juntos, cada clase lleva el nombre de su profesor.
      final prof = esTodos && soloProfesor == null ? (profesorDe(h.idProfesor)?.nombre ?? '') : '';
      for (final d in diasSemana) {
        final dur = h.horas[d] ?? 0;
        if (dur <= 0) continue;
        final e = h.entrada[d] ?? '';
        final p = e.split(':');
        final ini = p.length == 2 ? (int.tryParse(p[0]) ?? 0) * 60 + (int.tryParse(p[1]) ?? 0) : null;
        if (e.isEmpty || ini == null) {
          sinHora[d]!.add(a);
          continue;
        }
        final fin = ini + (dur * 60).round();
        eventos[d]!.add((alumno: a, ini: ini, fin: fin, profesor: prof));
        minIni = minIni == null ? ini : min(minIni, ini);
        maxFin = maxFin == null ? fin : max(maxFin, fin);
      }
    }
    for (final l in eventos.values) {
      l.sort((x, y) {
        final c = x.ini.compareTo(y.ini);
        return c != 0 ? c : comparaNombres(x.alumno.nombre, y.alumno.nombre);
      });
    }
    for (final l in sinHora.values) {
      l.sort((x, y) => comparaNombres(x.nombre, y.nombre));
    }
    return (
      eventos: eventos,
      sinHora: sinHora,
      desde: minIni == null ? null : (minIni ~/ 30) * 30,
      hasta: maxFin == null ? null : ((maxFin + 29) ~/ 30) * 30,
    );
  }

  // ───────────── Notas de evaluación (boletín) ─────────────

  List<NotaEval> notasEvalDe(String idAlumno, int curso) =>
      notasEval.where((n) => n.idAlumno == idAlumno && n.curso == curso).toList();

  NotaEval? notaEval(String idAlumno, int curso, String asignatura, String ev) => notasEval
      .where(
        (n) =>
            n.idAlumno == idAlumno &&
            n.curso == curso &&
            n.evaluacion == ev &&
            n.asignatura.trim().toLowerCase() == asignatura.trim().toLowerCase(),
      )
      .firstOrNull;

  /// Guarda (o cambia) la nota de una asignatura en una evaluación. Devuelve
  /// true si ya había una.
  bool guardarNotaEval(String idAlumno, int curso, String asignatura, String ev, num nota, {String comentario = ''}) {
    if (_bloqueado()) return false;
    final previa = notaEval(idAlumno, curso, asignatura, ev);
    if (previa != null) {
      previa
        ..nota = nota
        ..comentario = comentario.trim();
    } else {
      notasEval.add(
        NotaEval(
          id: uid(),
          idAlumno: idAlumno,
          curso: curso,
          asignatura: normalizaAsignatura(asignatura),
          evaluacion: ev,
          nota: nota,
          comentario: comentario.trim(),
        ),
      );
    }
    notifyListeners();
    return previa != null;
  }

  void borrarNotaEval(String id) {
    if (_bloqueado()) return;
    notasEval.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  // ───────────── Profesores y alumnos compartidos ─────────────

  String nuevoProfesor(String nombre) {
    final p = Profesor(id: uid(), nombre: nombre.trim());
    profesores.add(p);
    notifyListeners();
    return p.id;
  }

  /// Profesores del alumno en el curso (los que tienen fila de horario).
  List<Profesor> profesoresDe(String idAlumno, int curso) => [
    for (final h in horarios)
      if (h.idAlumno == idAlumno && h.curso == curso) ?profesorDe(h.idProfesor),
  ];

  /// Alumnos de otro profesor que aún no son míos (para compartir).
  List<Alumno> alumnosDe(String idOtro, int curso) => alumnos
      .where(
        (a) =>
            matricula(a.id, curso) != null &&
            horarios.any((h) => h.idAlumno == a.id && h.idProfesor == idOtro && h.curso == curso) &&
            !esMio(a.id, curso),
      )
      .toList()
    ..sort((a, b) => comparaNombres(a.nombre, b.nombre));

  /// Compartir: el alumno pasa a ser también mío (fila de horario vacía).
  void compartirAlumno(String idAlumno, int curso) {
    if (_bloqueado() || esMio(idAlumno, curso)) return;
    horarios.add(Horario(id: uid(), idAlumno: idAlumno, idProfesor: idProfesor, curso: curso));
    notifyListeners();
  }

  /// «Quitarme este alumno»: borra mi fila de horario (su historial se queda).
  void quitarmeAlumno(String idAlumno, int curso) {
    if (_bloqueado()) return;
    horarios.removeWhere((h) => h.idAlumno == idAlumno && h.idProfesor == idProfesor && h.curso == curso);
    notifyListeners();
  }

  /// Alumnos con matrícula el curso anterior y aún sin ella en `curso`.
  List<Alumno> paraTraer(int curso) => alumnos
      .where((a) => matricula(a.id, curso - 1) != null && matricula(a.id, curso) == null)
      .toList()
    ..sort((a, b) => comparaNombres(a.nombre, b.nombre));

  /// Monta el curso: copia la matrícula del curso anterior (tarifas, nivel, que
  /// luego se ajusta) y mi horario de entonces (o uno vacío conmigo).
  void traerDelCursoAnterior(List<String> ids, int curso) {
    if (_bloqueado()) return;
    for (final id in ids) {
      final m = matricula(id, curso - 1);
      if (m == null || matricula(id, curso) != null) continue;
      matriculas.add(
        Matricula(
          id: uid(),
          idAlumno: id,
          curso: curso,
          nivel: m.nivel,
          modoPago: m.modoPago,
          tarifaMes: m.tarifaMes,
          tarifaHora: m.tarifaHora,
          tarifaHoraExtra: m.tarifaHoraExtra,
        ),
      );
      final h = horario(id, curso - 1);
      horarios.add(
        Horario(
          id: uid(),
          idAlumno: id,
          idProfesor: idProfesor,
          curso: curso,
          horas: h == null ? null : Map.of(h.horas),
          entrada: h == null ? null : Map.of(h.entrada),
        ),
      );
    }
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

/// Un día asistido dentro de la facturación del mes.
class DiaFactura {
  DiaFactura({
    required this.fecha,
    required this.horas,
    required this.previstas,
    required this.recuperadas,
    required this.extra,
    required this.movida,
    required this.profesor,
  });
  final String fecha, profesor;
  final num horas, previstas, recuperadas, extra;
  final bool movida;
}

/// La facturación de un alumno en un mes.
class FacturaMes {
  FacturaMes({
    required this.alumno,
    required this.mes,
    required this.modo,
    required this.baja,
    required this.horas,
    required this.horasExtra,
    required this.tarifaMes,
    required this.tarifaHora,
    required this.tarifaExtra,
    required this.importeCalc,
    required this.detalle,
    required this.porProfesor,
    required this.pago,
  });
  final Alumno alumno;
  final String mes, modo; // modo: 'mes' | 'hora'
  final bool baja;
  final num horas, horasExtra, tarifaMes, tarifaHora, tarifaExtra, importeCalc;
  final List<DiaFactura> detalle;
  final Map<String, ({num horas, num extra})> porProfesor;
  final Pago? pago;

  bool get pagado => pago?.pagado ?? false;

  /// Lo cobrado si está pagado (manda sobre lo calculado); si no, lo calculado.
  num get importe => pagado ? pago!.importe : importeCalc;

  /// pagado / parcial (cobrado distinto de lo calculado) / pendiente.
  String get estado => !pagado
      ? 'pendiente'
      : ((pago!.importe - importeCalc).abs() > 0.005 ? 'parcial' : 'pagado');
}

/// Un alumno en un día del calendario. `estado`: asiste, falta, previsto
/// (o sin marcar) o movida.
class DiaAlumno {
  DiaAlumno({
    required this.alumno,
    required this.estado,
    required this.entrada,
    this.sesion,
    this.idProfesor = '',
    this.profesor = '',
  });
  final Alumno alumno;
  final String estado, entrada, idProfesor;

  /// Nombre del profesor (solo en la vista «Todos»).
  final String profesor;
  final Sesion? sesion;
}

/// Orden de los cursos: Primaria, ESO, Bachillerato (y lo demás), y dentro de
/// cada etapa por número: "6º Primaria" < "1º ESO" < "2º Bachillerato".
int comparaNiveles(String x, String y) {
  int etapa(String n) {
    final t = sinAcentos(n);
    if (t.contains('infantil')) return 0;
    if (t.contains('primaria')) return 1;
    if (t.contains('eso')) return 2;
    if (t.contains('bach')) return 3;
    return 4;
  }

  int numero(String n) => int.tryParse(RegExp(r'\d+').firstMatch(n)?.group(0) ?? '') ?? 0;
  final c = etapa(x).compareTo(etapa(y));
  if (c != 0) return c;
  final d = numero(x).compareTo(numero(y));
  return d != 0 ? d : x.compareTo(y);
}
