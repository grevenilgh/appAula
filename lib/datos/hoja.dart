// Traer los datos de la hoja de Google de la app web. Entra el Excel de la hoja
// pasado a JSON por `aula-app/local/excel-a-datos.js`: { PESTAÑA: [cabecera,
// fila, fila…] }. Se hacen las mismas migraciones que la app web al arrancar
// (Code.gs: apiMigrarCursos, apiMigrarProfesores) para que todo cuadre igual.

import 'aula.dart';
import 'modelo.dart';

/// Lo que se ha traído, para enseñarlo antes de confirmar.
class ResumenHoja {
  final cuentas = <String, int>{};
  final avisos = <String>[];

  @override
  String toString() => cuentas.entries.map((e) => '${e.key}: ${e.value}').join(' · ');
}

/// Las filas de una pestaña como mapas columna → valor (sin filas vacías).
List<Map<String, Object?>> _pestana(Map<String, dynamic> d, String nombre) {
  final filas = d[nombre] as List? ?? const [];
  if (filas.isEmpty) return [];
  final cab = [for (final c in filas.first as List) c.toString()];
  return [
    for (final f in filas.skip(1))
      if ((f as List).any((v) => v != '' && v != null))
        {for (var i = 0; i < cab.length; i++) cab[i]: i < f.length ? f[i] : ''},
  ];
}

String _t(Object? v) => v == null ? '' : v.toString().trim();

bool _b(Object? v) => v == true || _t(v).toUpperCase() == 'TRUE';

/// Número; vacío o raro → null.
num? _numONull(Object? v) {
  if (v is num) return v;
  final t = _t(v).replaceAll(',', '.');
  return t.isEmpty ? null : num.tryParse(t);
}

num _num(Object? v) => _numONull(v) ?? 0;

/// Horas de un día del horario (legado: TRUE = 1 h), como `horas_` de Code.gs.
num _horas(Object? v) => v == true || _t(v).toUpperCase() == 'TRUE' ? 1 : _num(v);

/// Una duración que la hoja convirtió en fecha: «1,5» escrito en español se
/// guarda como 1 de mayo → '2026-05-01'. Se recupera como día,mes = 1,5.
num? _duracionDeFecha(String t) {
  final m = RegExp(r'^\d{4}-(\d{2})-(\d{2})$').firstMatch(t);
  if (m == null) return null;
  return num.parse('${int.parse(m[2]!)}.${int.parse(m[1]!)}');
}

/// Mes de un cobro: Sheets a veces lo convierte en fecha ('2025-09-01').
String _mes(Object? v) {
  final t = _t(v);
  return t.length >= 7 ? t.substring(0, 7) : t;
}

/// Vacía el aula y la llena con los datos de la hoja. `hoy` decide el curso
/// actual para las migraciones (como `cursoActual_()` de la web).
ResumenHoja cargarHoja(Aula a, Map<String, dynamic> d, {required DateTime hoy}) {
  final r = ResumenHoja();
  final cursoHoy = cursoDe(hoy);
  a.vaciar();

  for (final f in _pestana(d, 'PROFESORES')) {
    a.profesores.add(Profesor(id: _t(f['ID']), nombre: _t(f['Nombre'])));
  }
  final alumnosHoja = _pestana(d, 'ALUMNOS');
  for (final f in alumnosHoja) {
    a.alumnos.add(
      Alumno(
        id: _t(f['ID']),
        nombre: _t(f['Nombre']),
        telefono: _t(f['Telefono']),
        observaciones: _t(f['Observaciones']),
      ),
    );
  }

  // Matrículas; si no hay ninguna (hoja sin migrar), una por alumno con sus
  // columnas de legado, como apiMigrarCursos.
  final matriculas = _pestana(d, 'MATRICULAS');
  for (final f in matriculas) {
    a.matriculas.add(
      Matricula(
        id: _t(f['ID']),
        idAlumno: _t(f['IDAlumno']),
        curso: _num(f['Curso']).toInt(),
        nivel: _t(f['Nivel']),
        modoPago: _t(f['ModoPago']).isEmpty ? 'mes' : _t(f['ModoPago']),
        tarifaMes: _num(f['TarifaMes']),
        tarifaHora: _num(f['TarifaHora']),
        tarifaHoraExtra: _num(f['TarifaHoraExtra']),
        activo: _b(f['Activo']),
      ),
    );
  }
  if (matriculas.isEmpty) {
    for (final f in alumnosHoja) {
      a.matriculas.add(
        Matricula(
          id: uid(),
          idAlumno: _t(f['ID']),
          curso: cursoHoy,
          nivel: _t(f['Curso']),
          modoPago: _t(f['ModoPago']).isEmpty ? 'mes' : _t(f['ModoPago']),
          tarifaMes: _num(f['TarifaMes']),
          tarifaHora: _num(_t(f['TarifaHora']).isEmpty ? f['TarifaDia'] : f['TarifaHora']),
          tarifaHoraExtra: _num(f['TarifaHoraExtra']),
          activo: _b(f['Activo']),
        ),
      );
    }
    r.avisos.add('La hoja no tenía matrículas: se han creado con los datos de cada alumno.');
  }

  // Sin profesores (hoja muy antigua): uno, como apiMigrarProfesores.
  if (a.profesores.isEmpty) {
    a.profesores.add(Profesor(id: uid(), nombre: 'Profesor'));
    r.avisos.add('La hoja no tenía profesores: se ha creado uno («Profesor»).');
  }
  final primero = a.profesores.first.id;

  for (final f in _pestana(d, 'HORARIOS')) {
    final curso = _numONull(f['Curso'])?.toInt() ?? cursoHoy;
    a.horarios.add(
      Horario(
        id: _t(f['ID']),
        idAlumno: _t(f['IDAlumno']),
        idProfesor: _t(f['IDProfesor']).isEmpty ? primero : _t(f['IDProfesor']),
        curso: curso,
        horas: {
          for (final dia in diasSemana)
            if (_horas(f[dia]) > 0) dia: _horas(f[dia]),
        },
        entrada: {
          for (final dia in diasSemana)
            if (_t(f['Hora$dia']).isNotEmpty) dia: _t(f['Hora$dia']),
        },
      ),
    );
  }
  // Alumnos con horario de legado (columnas L..V de ALUMNOS) y sin fila en
  // HORARIOS: se copia con el primer profesor, como apiMigrarProfesores.
  var legado = 0;
  for (final f in alumnosHoja) {
    final id = _t(f['ID']);
    if (a.horarios.any((h) => h.idAlumno == id)) continue;
    final horas = {
      for (final dia in diasSemana)
        if (_horas(f[dia]) > 0) dia: _horas(f[dia]),
    };
    if (horas.isEmpty) continue;
    a.horarios.add(
      Horario(
        id: uid(),
        idAlumno: id,
        idProfesor: primero,
        curso: cursoHoy,
        horas: horas,
        entrada: {
          for (final dia in diasSemana)
            if (_t(f['Hora$dia']).isNotEmpty) dia: _t(f['Hora$dia']),
        },
      ),
    );
    legado++;
  }
  if (legado > 0) r.avisos.add('$legado horarios antiguos pasados a la lista de horarios.');

  var sinProfesor = 0, duracionesFecha = 0;
  for (final f in _pestana(d, 'SESIONES')) {
    var prof = _t(f['IDProfesor']);
    if (prof.isEmpty) {
      prof = primero;
      sinProfesor++;
    }
    final durT = _t(f['Duracion']);
    var dur = _numONull(f['Duracion']);
    if (dur == null && durT.isNotEmpty) {
      dur = _duracionDeFecha(durT);
      if (dur != null) duracionesFecha++;
    }
    final asiste = _t(f['Asiste']);
    a.sesiones.add(
      Sesion(
        id: _t(f['ID']),
        fecha: _t(f['Fecha']),
        idAlumno: _t(f['IDAlumno']),
        idProfesor: prof,
        asiste: asiste.isEmpty ? null : _b(f['Asiste']),
        duracion: dur ?? 0,
        diario: _t(f['Diario']),
        horasPrevistas: _numONull(f['HorasPrevistas']),
        horasMovidas: _numONull(f['HorasMovidas']),
      ),
    );
  }
  if (sinProfesor > 0) {
    r.avisos.add('$sinProfesor clases antiguas sin profesor: se les pone «${a.profesores.first.nombre}».');
  }
  if (duracionesFecha > 0) {
    r.avisos.add('$duracionesFecha clases tenían la duración guardada como fecha (p. ej. «1,5» → 1 de mayo): recuperadas.');
  }

  for (final f in _pestana(d, 'AGENDA')) {
    a.agenda.add(
      Agenda(
        id: _t(f['ID']),
        idAlumno: _t(f['IDAlumno']),
        fecha: _t(f['Fecha']),
        asignatura: _t(f['Asignatura']),
        descripcion: _t(f['Descripcion']),
        hecho: _b(f['Hecho']),
        grupo: _t(f['Grupo']),
      ),
    );
  }
  for (final f in _pestana(d, 'EXAMENES')) {
    a.examenes.add(
      Examen(
        id: _t(f['ID']),
        idAlumno: _t(f['IDAlumno']),
        fecha: _t(f['Fecha']),
        asignatura: _t(f['Asignatura']),
        nota: _num(f['Nota']),
        comentario: _t(f['Comentario']),
        grupo: _t(f['Grupo']),
      ),
    );
  }
  for (final f in _pestana(d, 'PAGOS')) {
    a.pagos.add(
      Pago(
        id: _t(f['ID']),
        idAlumno: _t(f['IDAlumno']),
        mes: _mes(f['Mes']),
        importe: _num(f['Importe']),
        pagado: _b(f['Pagado']),
        fechaPago: _t(f['FechaPago']),
        nota: _t(f['Nota']),
      ),
    );
  }
  for (final f in _pestana(d, 'NOTAS_EVAL')) {
    a.notasEval.add(
      NotaEval(
        id: _t(f['ID']),
        idAlumno: _t(f['IDAlumno']),
        curso: _num(f['Curso']).toInt(),
        asignatura: _t(f['Asignatura']),
        evaluacion: _t(f['Evaluacion']),
        nota: _num(f['Nota']),
        comentario: _t(f['Comentario']),
      ),
    );
  }
  for (final f in _pestana(d, 'FESTIVOS')) {
    final fecha = _t(f['Fecha']);
    if (fecha.isNotEmpty) a.festivos[fecha] = _t(f['Motivo']);
  }

  // Filas sin ID: no se pueden guardar en la nube (el ID es el documento).
  for (final l in <List<Object>>[a.alumnos, a.matriculas, a.horarios, a.sesiones, a.agenda, a.examenes, a.pagos, a.notasEval]) {
    final antes = l.length;
    l.removeWhere((x) => (x as dynamic).id == '');
    if (l.length < antes) r.avisos.add('${antes - l.length} filas sin ID se han dejado fuera.');
  }

  r.cuentas
    ..['Alumnos'] = a.alumnos.length
    ..['Matrículas'] = a.matriculas.length
    ..['Profesores'] = a.profesores.length
    ..['Horarios'] = a.horarios.length
    ..['Clases'] = a.sesiones.length
    ..['Exámenes con nota'] = a.examenes.length
    ..['Exámenes apuntados'] = a.agenda.length
    ..['Cobros'] = a.pagos.length
    ..['Notas del boletín'] = a.notasEval.length
    ..['Festivos'] = a.festivos.length;
  if (_pestana(d, 'EXAMENES_REVISAR').isNotEmpty) {
    r.avisos.add('La pestaña EXAMENES_REVISAR (exámenes por revisar de la importación antigua) no se trae.');
  }
  return r;
}
