// Pasar los datos del aula a mapas (y a texto JSON) y volver a leerlos. Cada
// tipo de dato es una «tabla»: la misma que una pestaña de la hoja y que una
// colección de Firestore (lib/datos/nube.dart), con un documento por fila. El
// guardado en el móvil sin Firebase (lib/datos/fichero.dart) usa lo mismo.

import 'dart:convert';

import 'aula.dart';
import 'modelo.dart';

/// Una colección: cómo sacar sus filas del aula, pasarlas a mapa y al revés.
class Tabla<T> {
  Tabla(this.nombre, this._filas, this._aMapa, this._deMapa, this._ponerVarias, this._quitar);

  /// Las tablas normales: una lista del aula.
  factory Tabla.lista(
    String nombre,
    List<T> Function(Aula) lista,
    Map<String, Object?> Function(T) aMapa,
    T Function(Map<String, dynamic>) deMapa,
  ) {
    String id(T x) => aMapa(x)['id'] as String;
    return Tabla(
      nombre,
      lista,
      aMapa,
      deMapa,
      (a, nuevas) {
        // Dónde está cada fila, una sola vez para todas: buscarla de una en
        // una hacía que abrir la app tardara segundos (miles × miles).
        final l = lista(a);
        final sitio = {for (final (i, e) in l.indexed) id(e): i};
        for (final x in nuevas) {
          final i = sitio[id(x)];
          if (i != null) {
            l[i] = x;
          } else {
            sitio[id(x)] = l.length;
            l.add(x);
          }
        }
      },
      (a, idQuitar) => lista(a).removeWhere((e) => id(e) == idQuitar),
    );
  }

  final String nombre;
  final Iterable<T> Function(Aula) _filas;
  final Map<String, Object?> Function(T) _aMapa;
  final T Function(Map<String, dynamic>) _deMapa;
  final void Function(Aula, Iterable<T>) _ponerVarias;
  final void Function(Aula, String) _quitar;

  Iterable<T> lista(Aula a) => _filas(a);
  Map<String, Object?> aMapa(Object x) => _aMapa(x as T);

  /// Las filas de esta tabla como id → mapa.
  Map<String, Map<String, Object?>> filas(Aula a) => {
    for (final x in lista(a)) aMapa(x as Object)['id'] as String: aMapa(x),
  };

  /// Pone (o sustituye, por id) filas; siempre todas las que haya juntas.
  void ponerVarias(Aula a, Iterable<Map<String, dynamic>> filas) =>
      _ponerVarias(a, [for (final m in filas) _deMapa(m)]);

  void quitar(Aula a, String id) => _quitar(a, id);
}

String _s(Map<String, dynamic> m, String k) => (m[k] ?? '').toString();
num _n(Map<String, dynamic> m, String k) => (m[k] as num?) ?? 0;
int _i(Map<String, dynamic> m, String k) => (m[k] as num).toInt();

/// Los festivos son un mapa fecha → motivo; en la nube, una fila por fecha.
typedef Festivo = ({String id, String motivo});

/// Todas las tablas, en el orden de la hoja.
final List<Tabla<Object>> tablas = [
  Tabla<Profesor>.lista(
    'profesores',
    (a) => a.profesores,
    (p) => {'id': p.id, 'nombre': p.nombre},
    (m) => Profesor(id: _s(m, 'id'), nombre: _s(m, 'nombre')),
  ),
  Tabla<Alumno>.lista(
    'alumnos',
    (a) => a.alumnos,
    (x) => {'id': x.id, 'nombre': x.nombre, 'telefono': x.telefono, 'observaciones': x.observaciones},
    (m) => Alumno(
      id: _s(m, 'id'),
      nombre: _s(m, 'nombre'),
      telefono: _s(m, 'telefono'),
      observaciones: _s(m, 'observaciones'),
    ),
  ),
  Tabla<Matricula>.lista(
    'matriculas',
    (a) => a.matriculas,
    (x) => {
      'id': x.id,
      'idAlumno': x.idAlumno,
      'curso': x.curso,
      'nivel': x.nivel,
      'modoPago': x.modoPago,
      'tarifaMes': x.tarifaMes,
      'tarifaHora': x.tarifaHora,
      'tarifaHoraExtra': x.tarifaHoraExtra,
      'activo': x.activo,
    },
    (m) => Matricula(
      id: _s(m, 'id'),
      idAlumno: _s(m, 'idAlumno'),
      curso: _i(m, 'curso'),
      nivel: _s(m, 'nivel'),
      modoPago: _s(m, 'modoPago'),
      tarifaMes: _n(m, 'tarifaMes'),
      tarifaHora: _n(m, 'tarifaHora'),
      tarifaHoraExtra: _n(m, 'tarifaHoraExtra'),
      activo: m['activo'] as bool? ?? true,
    ),
  ),
  Tabla<Horario>.lista(
    'horarios',
    (a) => a.horarios,
    (x) => {
      'id': x.id,
      'idAlumno': x.idAlumno,
      'idProfesor': x.idProfesor,
      'curso': x.curso,
      'horas': x.horas,
      'entrada': x.entrada,
    },
    (m) => Horario(
      id: _s(m, 'id'),
      idAlumno: _s(m, 'idAlumno'),
      idProfesor: _s(m, 'idProfesor'),
      curso: _i(m, 'curso'),
      horas: {for (final e in (m['horas'] as Map? ?? {}).entries) e.key as String: e.value as num},
      entrada: {for (final e in (m['entrada'] as Map? ?? {}).entries) e.key as String: e.value as String},
    ),
  ),
  Tabla<Sesion>.lista(
    'sesiones',
    (a) => a.sesiones,
    (x) => {
      'id': x.id,
      'fecha': x.fecha,
      'idAlumno': x.idAlumno,
      'idProfesor': x.idProfesor,
      'asiste': x.asiste,
      'duracion': x.duracion,
      'diario': x.diario,
      'horasPrevistas': x.horasPrevistas,
      'horasMovidas': x.horasMovidas,
    },
    (m) => Sesion(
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
  ),
  Tabla<Agenda>.lista(
    'agenda',
    (a) => a.agenda,
    (x) => {
      'id': x.id,
      'idAlumno': x.idAlumno,
      'fecha': x.fecha,
      'asignatura': x.asignatura,
      'descripcion': x.descripcion,
      'hecho': x.hecho,
      'grupo': x.grupo,
    },
    (m) => Agenda(
      id: _s(m, 'id'),
      idAlumno: _s(m, 'idAlumno'),
      fecha: _s(m, 'fecha'),
      asignatura: _s(m, 'asignatura'),
      descripcion: _s(m, 'descripcion'),
      hecho: m['hecho'] as bool? ?? false,
      grupo: _s(m, 'grupo'),
    ),
  ),
  Tabla<Examen>.lista(
    'examenes',
    (a) => a.examenes,
    (x) => {
      'id': x.id,
      'idAlumno': x.idAlumno,
      'fecha': x.fecha,
      'asignatura': x.asignatura,
      'nota': x.nota,
      'comentario': x.comentario,
      'grupo': x.grupo,
    },
    (m) => Examen(
      id: _s(m, 'id'),
      idAlumno: _s(m, 'idAlumno'),
      fecha: _s(m, 'fecha'),
      asignatura: _s(m, 'asignatura'),
      nota: _n(m, 'nota'),
      comentario: _s(m, 'comentario'),
      grupo: _s(m, 'grupo'),
    ),
  ),
  Tabla<Pago>.lista(
    'pagos',
    (a) => a.pagos,
    (x) => {
      'id': x.id,
      'idAlumno': x.idAlumno,
      'mes': x.mes,
      'importe': x.importe,
      'pagado': x.pagado,
      'fechaPago': x.fechaPago,
      'nota': x.nota,
    },
    (m) => Pago(
      id: _s(m, 'id'),
      idAlumno: _s(m, 'idAlumno'),
      mes: _s(m, 'mes'),
      importe: _n(m, 'importe'),
      pagado: m['pagado'] as bool? ?? true,
      fechaPago: _s(m, 'fechaPago'),
      nota: _s(m, 'nota'),
    ),
  ),
  Tabla<NotaEval>.lista(
    'notasEval',
    (a) => a.notasEval,
    (x) => {
      'id': x.id,
      'idAlumno': x.idAlumno,
      'curso': x.curso,
      'asignatura': x.asignatura,
      'evaluacion': x.evaluacion,
      'nota': x.nota,
      'comentario': x.comentario,
    },
    (m) => NotaEval(
      id: _s(m, 'id'),
      idAlumno: _s(m, 'idAlumno'),
      curso: _i(m, 'curso'),
      asignatura: _s(m, 'asignatura'),
      evaluacion: _s(m, 'evaluacion'),
      nota: _n(m, 'nota'),
      comentario: _s(m, 'comentario'),
    ),
  ),
  Tabla<Festivo>(
    'festivos',
    (a) => [for (final e in a.festivos.entries) (id: e.key, motivo: e.value)],
    (f) => {'id': f.id, 'motivo': f.motivo},
    (m) => (id: _s(m, 'id'), motivo: _s(m, 'motivo')),
    (a, nuevas) {
      for (final f in nuevas) {
        a.festivos[f.id] = f.motivo;
      }
    },
    (a, id) => a.festivos.remove(id),
  ),
];

/// Texto estable de una fila (claves en orden, números enteros sin «.0»), para
/// saber si ha cambiado.
String firma(Map<String, Object?> m) => jsonEncode(_normal(m));

Object? _normal(Object? v) => switch (v) {
  Map() => {for (final k in (v.keys.map((k) => k.toString()).toList()..sort())) k: _normal(v[k])},
  List() => [for (final x in v) _normal(x)],
  double() when v == v.roundToDouble() && v.isFinite => v.toInt(),
  _ => v,
};

/// Versión del formato del fichero, por si cambia más adelante.
const versionDatos = 1;

Map<String, Object?> aulaAMapa(Aula a) => {
  'version': versionDatos,
  'idProfesor': a.idProfesor,
  'cursoElegido': a.cursoElegido,
  for (final t in tablas) t.nombre: [for (final x in t.lista(a)) t.aMapa(x)],
};

String aulaATexto(Aula a) => jsonEncode(aulaAMapa(a));

/// Vacía el aula y la llena con lo guardado. Devuelve false (y deja el aula
/// como estaba) si el texto no se entiende.
bool cargarTexto(Aula a, String texto) {
  final Map<String, dynamic> d;
  try {
    d = jsonDecode(texto) as Map<String, dynamic>;
    cargarMapa(Aula(idProfesor: ''), d); // prueba en una copia
  } catch (_) {
    return false;
  }
  a.vaciar();
  cargarMapa(a, d);
  return true;
}

void cargarMapa(Aula a, Map<String, dynamic> d) {
  a.idProfesor = (d['idProfesor'] ?? '').toString();
  a.cursoElegido = d['cursoElegido'] as int?;
  for (final t in tablas) {
    final filas = d[t.nombre];
    if (filas is Map) {
      // Formato antiguo de los festivos: fecha → motivo.
      t.ponerVarias(a, [
        for (final e in filas.entries) {'id': e.key, 'motivo': e.value},
      ]);
      continue;
    }
    t.ponerVarias(a, (filas as List? ?? const []).cast<Map<String, dynamic>>());
  }
}
