// El modelo de datos. Los nombres de los campos son LOS MISMOS que las columnas
// de la hoja de Google de la app web (aula-app/Code.gs, TABS), para poder
// importar sus datos tal cual. Las fechas son SIEMPRE texto 'yyyy-MM-dd'.

import 'dart:math';

/// Días de clase, en el orden de las columnas de la hoja.
const diasSemana = ['L', 'M', 'X', 'J', 'V'];

/// 'yyyy-MM-dd' de una fecha.
String fechaTexto(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_dos(d.month)}-${_dos(d.day)}';

DateTime fechaDe(String t) => DateTime.parse(t);

String _dos(int n) => n.toString().padLeft(2, '0');

/// 'L'..'V' de una fecha, o null si es sábado o domingo.
String? diaDe(DateTime d) =>
    d.weekday <= 5 ? diasSemana[d.weekday - 1] : null;

const _nombresDia = [
  'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo',
];
const _nombresMes = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto',
  'septiembre', 'octubre', 'noviembre', 'diciembre',
];
String nombreDia(DateTime d) => _nombresDia[d.weekday - 1];
String nombreMes(int mes) => _nombresMes[mes - 1];

/// Horas para mostrar: 1 → "1 h", 1.5 → "1,5 h".
String horasTexto(num h) {
  final t = h == h.roundToDouble() ? h.toInt().toString() : h.toString();
  return '${t.replaceAll('.', ',')} h';
}

/// Identificador nuevo. Nunca solo cifras: Sheets los volvería números.
String uid() {
  final r = Random();
  const letras = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return 'x${List.generate(9, (_) => letras[r.nextInt(letras.length)]).join()}';
}

class Profesor {
  Profesor({required this.id, required this.nombre});
  final String id;
  String nombre;
}

class Alumno {
  Alumno({
    required this.id,
    required this.nombre,
    this.telefono = '',
    this.observaciones = '',
  });
  final String id;
  String nombre;
  String telefono;
  String observaciones;

  /// Iniciales para el círculo: "Lucía Martínez" → "LM".
  String get iniciales {
    final p = nombre.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty);
    return p.take(2).map((s) => s[0].toUpperCase()).join();
  }
}

/// Estar en un curso = tener matrícula. El nivel ("2º ESO"), las tarifas y
/// el estar activo son del curso, porque cambian cada año.
class Matricula {
  Matricula({
    required this.id,
    required this.idAlumno,
    required this.curso,
    required this.nivel,
    this.modoPago = 'mes',
    this.tarifaMes = 0,
    this.tarifaHora = 0,
    this.tarifaHoraExtra = 0,
    this.activo = true,
  });
  final String id;
  final String idAlumno;
  final int curso;
  bool activo; // inactivo = baja: fuera de previstos y pagos, historial intacto
  String nivel;
  String modoPago; // 'mes' | 'hora'
  num tarifaMes;
  num tarifaHora;
  num tarifaHoraExtra;
}

/// Horario semanal de un alumno con un profesor en un curso: horas por día y
/// hora de entrada opcional ("16:00").
class Horario {
  Horario({
    required this.id,
    required this.idAlumno,
    required this.idProfesor,
    required this.curso,
    Map<String, num>? horas,
    Map<String, String>? entrada,
  }) : horas = horas ?? {},
       entrada = entrada ?? {};
  final String id;
  final String idAlumno;
  final String idProfesor;
  final int curso;
  final Map<String, num> horas; // 'L' → 1.5
  final Map<String, String> entrada; // 'L' → '16:00'
}

/// Un día de clase de un alumno. `asiste`: true = vino, false = faltó,
/// null = pendiente o solo anotación.
class Sesion {
  Sesion({
    required this.id,
    required this.fecha,
    required this.idAlumno,
    required this.idProfesor,
    this.asiste,
    this.duracion = 0,
    this.diario = '',
    this.horasPrevistas = 0,
    this.horasMovidas = 0,
  });
  final String id;
  final String fecha;
  final String idAlumno;
  final String idProfesor;
  bool? asiste;
  num duracion;
  String diario;
  /// Horas que le tocaban ese día según su horario: se SELLAN al crear la
  /// sesión. null = sesión antigua importada, anterior al sellado.
  num? horasPrevistas;

  /// Horas recuperadas de otro día (clase movida). null = antigua, de antes
  /// de existir este campo.
  num? horasMovidas;
}

/// Examen apuntado y aún sin nota (la AGENDA de la hoja).
class Agenda {
  Agenda({
    required this.id,
    required this.idAlumno,
    required this.fecha,
    required this.asignatura,
    this.descripcion = '',
    this.hecho = false,
    this.grupo = '',
  });
  final String id;
  final String idAlumno;
  String fecha;
  final String asignatura;
  final String descripcion;
  bool hecho; // calificado o archivado

  /// Código común de un examen apuntado a varios alumnos a la vez ('' = solo).
  final String grupo;
}

/// Examen con nota.
class Examen {
  Examen({
    required this.id,
    required this.idAlumno,
    required this.fecha,
    required this.asignatura,
    required this.nota,
    this.comentario = '',
    this.grupo = '',
  });
  final String id;
  final String idAlumno;
  String fecha;
  final String asignatura;
  num nota;
  final String comentario;
  final String grupo;
}

/// Un cobro: uno por alumno y mes ('yyyy-MM'). El importe puede diferir del
/// calculado (descuentos, medio mes…); `nota` lo explica.
class Pago {
  Pago({
    required this.id,
    required this.idAlumno,
    required this.mes,
    required this.importe,
    this.pagado = true,
    this.fechaPago = '',
    this.nota = '',
  });
  final String id;
  final String idAlumno;
  final String mes;
  num importe;
  bool pagado;
  String fechaPago;
  String nota;
}

/// Nota del BOLETÍN (la que pone el colegio), distinta de los exámenes.
/// `evaluacion`: '1', '2', '3' o 'F' (final). `curso` = año de inicio.
class NotaEval {
  NotaEval({
    required this.id,
    required this.idAlumno,
    required this.curso,
    required this.asignatura,
    required this.evaluacion,
    required this.nota,
    this.comentario = '',
  });
  final String id;
  final String idAlumno;
  final int curso;
  final String asignatura;
  final String evaluacion;
  num nota;
  String comentario;
}

/// Las evaluaciones del boletín: clave y nombre corto.
const evaluaciones = [('1', '1ª'), ('2', '2ª'), ('3', '3ª'), ('F', 'Final')];

/// La evaluación que se propone según el mes: sept–dic 1ª, ene–mar 2ª, el resto 3ª.
String evaluacionDe(DateTime d) => d.month >= 9 ? '1' : (d.month <= 3 ? '2' : '3');

/// Curso escolar = año en que empieza: de septiembre a agosto.
int cursoDe(DateTime d) => d.month >= 9 ? d.year : d.year - 1;
