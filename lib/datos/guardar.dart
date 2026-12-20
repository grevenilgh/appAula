// Pasar todos los datos del aula a texto (JSON) y volver a leerlos. Lo usa el
// guardado en el móvil (lib/datos/fichero.dart) para que las pruebas no se
// pierdan al cerrar la app. Los nombres son los de las columnas de la hoja,
// los mismos que tendrá Firestore.

import 'dart:convert';

import 'aula.dart';
import 'modelo.dart';

/// Versión del formato, por si cambia más adelante.
const versionDatos = 1;

Map<String, Object?> aulaAMapa(Aula a) => {
  'version': versionDatos,
  'idProfesor': a.idProfesor,
  'cursoElegido': a.cursoElegido,
  'profesores': [
    for (final p in a.profesores) {'id': p.id, 'nombre': p.nombre},
  ],
  'alumnos': [
    for (final x in a.alumnos)
      {
        'id': x.id,
        'nombre': x.nombre,
        'telefono': x.telefono,
        'observaciones': x.observaciones,
      },
  ],
  'matriculas': [
    for (final m in a.matriculas)
      {
        'id': m.id,
        'idAlumno': m.idAlumno,
        'curso': m.curso,
        'nivel': m.nivel,
        'modoPago': m.modoPago,
        'tarifaMes': m.tarifaMes,
        'tarifaHora': m.tarifaHora,
        'tarifaHoraExtra': m.tarifaHoraExtra,
        'activo': m.activo,
      },
  ],
  'horarios': [
    for (final h in a.horarios)
      {
        'id': h.id,
        'idAlumno': h.idAlumno,
        'idProfesor': h.idProfesor,
        'curso': h.curso,
        'horas': h.horas,
        'entrada': h.entrada,
      },
  ],
  'sesiones': [
    for (final s in a.sesiones)
      {
        'id': s.id,
        'fecha': s.fecha,
        'idAlumno': s.idAlumno,
        'idProfesor': s.idProfesor,
        'asiste': s.asiste,
        'duracion': s.duracion,
        'diario': s.diario,
        'horasPrevistas': s.horasPrevistas,
        'horasMovidas': s.horasMovidas,
      },
  ],
  'agenda': [
    for (final g in a.agenda)
      {
        'id': g.id,
        'idAlumno': g.idAlumno,
        'fecha': g.fecha,
        'asignatura': g.asignatura,
        'descripcion': g.descripcion,
        'hecho': g.hecho,
        'grupo': g.grupo,
      },
  ],
  'examenes': [
    for (final e in a.examenes)
      {
        'id': e.id,
        'idAlumno': e.idAlumno,
        'fecha': e.fecha,
        'asignatura': e.asignatura,
        'nota': e.nota,
        'comentario': e.comentario,
        'grupo': e.grupo,
      },
  ],
  'pagos': [
    for (final p in a.pagos)
      {
        'id': p.id,
        'idAlumno': p.idAlumno,
        'mes': p.mes,
        'importe': p.importe,
        'pagado': p.pagado,
        'fechaPago': p.fechaPago,
        'nota': p.nota,
      },
  ],
  'notasEval': [
    for (final n in a.notasEval)
      {
        'id': n.id,
        'idAlumno': n.idAlumno,
        'curso': n.curso,
        'asignatura': n.asignatura,
        'evaluacion': n.evaluacion,
        'nota': n.nota,
        'comentario': n.comentario,
      },
  ],
  'festivos': a.festivos,
};

String aulaATexto(Aula a) => jsonEncode(aulaAMapa(a));

/// Vacía el aula y la llena con lo guardado. Devuelve false (y deja el aula
/// como estaba) si el texto no se entiende.
bool cargarTexto(Aula a, String texto) {
  final Map<String, dynamic> d;
  try {
    d = jsonDecode(texto) as Map<String, dynamic>;
    _comprobar(d);
  } catch (_) {
    return false;
  }
  a.vaciar();
  cargarMapa(a, d);
  return true;
}

// Lee una copia de prueba para no dejar el aula a medias si algo falla.
void _comprobar(Map<String, dynamic> d) => cargarMapa(Aula(idProfesor: ''), d);

List<Map<String, dynamic>> _l(Map<String, dynamic> d, String k) => [
  for (final x in (d[k] as List? ?? const [])) x as Map<String, dynamic>,
];

String _s(Map<String, dynamic> m, String k) => (m[k] ?? '').toString();
num _n(Map<String, dynamic> m, String k) => (m[k] as num?) ?? 0;

void cargarMapa(Aula a, Map<String, dynamic> d) {
  a.idProfesor = _s(d, 'idProfesor');
  a.cursoElegido = d['cursoElegido'] as int?;
  for (final m in _l(d, 'profesores')) {
    a.profesores.add(Profesor(id: _s(m, 'id'), nombre: _s(m, 'nombre')));
  }
  for (final m in _l(d, 'alumnos')) {
    a.alumnos.add(
      Alumno(
        id: _s(m, 'id'),
        nombre: _s(m, 'nombre'),
        telefono: _s(m, 'telefono'),
        observaciones: _s(m, 'observaciones'),
      ),
    );
  }
  for (final m in _l(d, 'matriculas')) {
    a.matriculas.add(
      Matricula(
        id: _s(m, 'id'),
        idAlumno: _s(m, 'idAlumno'),
        curso: m['curso'] as int,
        nivel: _s(m, 'nivel'),
        modoPago: _s(m, 'modoPago'),
        tarifaMes: _n(m, 'tarifaMes'),
        tarifaHora: _n(m, 'tarifaHora'),
        tarifaHoraExtra: _n(m, 'tarifaHoraExtra'),
        activo: m['activo'] as bool? ?? true,
      ),
    );
  }
  for (final m in _l(d, 'horarios')) {
    a.horarios.add(
      Horario(
        id: _s(m, 'id'),
        idAlumno: _s(m, 'idAlumno'),
        idProfesor: _s(m, 'idProfesor'),
        curso: m['curso'] as int,
        horas: {
          for (final e in (m['horas'] as Map? ?? {}).entries)
            e.key as String: e.value as num,
        },
        entrada: {
          for (final e in (m['entrada'] as Map? ?? {}).entries)
            e.key as String: e.value as String,
        },
      ),
    );
  }
  for (final m in _l(d, 'sesiones')) {
    a.sesiones.add(
      Sesion(
        id: _s(m, 'id'),
        fecha: _s(m, 'fecha'),
        idAlumno: _s(m, 'idAlumno'),
        idProfesor: _s(m, 'idProfesor'),
        asiste: m['asiste'] as bool?,
        duracion: _n(m, 'duracion'),
        diario: _s(m, 'diario'),
        horasPrevistas: m['horasPrevistas'] as num?,
        horasMovidas: m['horasMovidas'] as num?,
      ),
    );
  }
  for (final m in _l(d, 'agenda')) {
    a.agenda.add(
      Agenda(
        id: _s(m, 'id'),
        idAlumno: _s(m, 'idAlumno'),
        fecha: _s(m, 'fecha'),
        asignatura: _s(m, 'asignatura'),
        descripcion: _s(m, 'descripcion'),
        hecho: m['hecho'] as bool? ?? false,
        grupo: _s(m, 'grupo'),
      ),
    );
  }
  for (final m in _l(d, 'examenes')) {
    a.examenes.add(
      Examen(
        id: _s(m, 'id'),
        idAlumno: _s(m, 'idAlumno'),
        fecha: _s(m, 'fecha'),
        asignatura: _s(m, 'asignatura'),
        nota: _n(m, 'nota'),
        comentario: _s(m, 'comentario'),
        grupo: _s(m, 'grupo'),
      ),
    );
  }
  for (final m in _l(d, 'pagos')) {
    a.pagos.add(
      Pago(
        id: _s(m, 'id'),
        idAlumno: _s(m, 'idAlumno'),
        mes: _s(m, 'mes'),
        importe: _n(m, 'importe'),
        pagado: m['pagado'] as bool? ?? true,
        fechaPago: _s(m, 'fechaPago'),
        nota: _s(m, 'nota'),
      ),
    );
  }
  for (final m in _l(d, 'notasEval')) {
    a.notasEval.add(
      NotaEval(
        id: _s(m, 'id'),
        idAlumno: _s(m, 'idAlumno'),
        curso: m['curso'] as int,
        asignatura: _s(m, 'asignatura'),
        evaluacion: _s(m, 'evaluacion'),
        nota: _n(m, 'nota'),
        comentario: _s(m, 'comentario'),
      ),
    );
  }
  for (final e in (d['festivos'] as Map? ?? {}).entries) {
    a.festivos[e.key as String] = e.value as String;
  }
}
