// Leer y escribir Excel (.xlsx) sin paquetes de Excel (chocan con el del PDF):
// un .xlsx es un zip con hojas en XML.
//
// - leerExcel: el Excel que se descarga de la hoja de Google (Archivo →
//   Descargar → Microsoft Excel) → { PESTAÑA: [cabecera, fila…] }, igual que
//   `aula-app/local/excel-a-datos.js`: fechas → 'yyyy-MM-dd', horas → 'HH:mm'.
// - escribirExcel + aulaAPestanas: la copia de seguridad, con las MISMAS
//   pestañas y columnas que la hoja de la app web (se puede volver a traer).

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import 'aula.dart';
import 'modelo.dart';

/// ¿Parece un .xlsx? (un zip: empieza por «PK»).
bool esExcel(List<int> bytes) => bytes.length > 4 && bytes[0] == 0x50 && bytes[1] == 0x4B;

String _dos(int n) => n.toString().padLeft(2, '0');

/// Lee las pestañas de un .xlsx. La pestaña «Hoja 1» (la vacía de Google) se salta.
Map<String, List<List<Object>>> leerExcel(List<int> bytes) {
  final zip = ZipDecoder().decodeBytes(bytes);
  XmlDocument? xml(String ruta) {
    final f = zip.findFile(ruta);
    return f == null ? null : XmlDocument.parse(utf8.decode(f.content));
  }

  // Textos compartidos.
  final textos = <String>[
    for (final si in xml('xl/sharedStrings.xml')?.findAllElements('si') ?? const <XmlElement>[])
      si.findAllElements('t').map((t) => t.innerText).join(),
  ];

  // Estilos: qué celdas son fechas u horas.
  final estilos = xml('xl/styles.xml');
  final formatos = <int, String>{
    for (final f in estilos?.findAllElements('numFmt') ?? const <XmlElement>[])
      int.parse(f.getAttribute('numFmtId')!): f.getAttribute('formatCode') ?? '',
  };
  bool esFecha(int id) {
    if ((id >= 14 && id <= 22) || (id >= 45 && id <= 47)) return true;
    final c = (formatos[id] ?? '').replaceAll(RegExp(r'"[^"]*"|\[[^\]]*\]|\\.'), '').toLowerCase();
    return RegExp('[dmyhs]').hasMatch(c) && !c.contains('0.0');
  }

  final xfs = estilos?.findAllElements('cellXfs').firstOrNull?.findElements('xf').toList() ?? const <XmlElement>[];
  final fechaEnEstilo = [for (final x in xfs) esFecha(int.tryParse(x.getAttribute('numFmtId') ?? '') ?? 0)];

  // Hojas: nombre → fichero.
  final rels = {
    for (final r in xml('xl/_rels/workbook.xml.rels')?.findAllElements('Relationship') ?? const <XmlElement>[])
      r.getAttribute('Id'): r.getAttribute('Target')!,
  };
  final salida = <String, List<List<Object>>>{};
  for (final h in xml('xl/workbook.xml')!.findAllElements('sheet')) {
    final nombre = h.getAttribute('name')!;
    if (nombre == 'Hoja 1') continue;
    var destino = rels[h.getAttribute('r:id') ?? h.getAttribute('id', namespaceUri: '*')]!;
    destino = destino.startsWith('/') ? destino.substring(1) : 'xl/$destino';
    final hoja = xml(destino);
    if (hoja == null) continue;
    final filas = <List<Object>>[];
    for (final fila in hoja.findAllElements('row')) {
      final r = int.parse(fila.getAttribute('r')!) - 1;
      while (filas.length < r) {
        filas.add([]);
      }
      final valores = <Object>[];
      for (final c in fila.findElements('c')) {
        final col = _columna(c.getAttribute('r')!);
        while (valores.length < col) {
          valores.add('');
        }
        valores.add(_valor(c, textos, fechaEnEstilo));
      }
      filas.add(valores);
    }
    final ancho = filas.isEmpty ? 0 : filas.first.length;
    for (final f in filas) {
      while (f.length < ancho) {
        f.add('');
      }
    }
    while (filas.length > 1 && filas.last.every((v) => v == '')) {
      filas.removeLast();
    }
    salida[nombre] = filas;
  }
  return salida;
}

/// «AB12» → 27 (columna desde 0).
int _columna(String ref) {
  var n = 0;
  for (final c in ref.codeUnits) {
    if (c < 65 || c > 90) break;
    n = n * 26 + (c - 64);
  }
  return n - 1;
}

Object _valor(XmlElement c, List<String> textos, List<bool> fechaEnEstilo) {
  final tipo = c.getAttribute('t') ?? 'n';
  final v = c.getElement('v')?.innerText ?? '';
  switch (tipo) {
    case 's':
      return textos[int.parse(v)];
    case 'inlineStr':
      return c.findAllElements('t').map((t) => t.innerText).join();
    case 'str':
      return v;
    case 'b':
      return v == '1';
    case 'e':
      return '';
  }
  if (v.isEmpty) return '';
  final n = num.parse(v);
  final estilo = int.tryParse(c.getAttribute('s') ?? '') ?? 0;
  if (estilo < fechaEnEstilo.length && fechaEnEstilo[estilo]) {
    if (n < 1) {
      final min = (n * 24 * 60).round();
      return '${_dos(min ~/ 60)}:${_dos(min % 60)}';
    }
    final d = DateTime.utc(1899, 12, 30).add(Duration(days: n.floor()));
    return '${d.year}-${_dos(d.month)}-${_dos(d.day)}';
  }
  return n == n.truncate() ? n.toInt() : n;
}

// ───────────── Escribir ─────────────

/// Las pestañas y columnas de la hoja de la app web (Code.gs, TABS).
const columnasHoja = {
  'ALUMNOS': ['ID', 'Nombre', 'Curso', 'Telefono', 'ModoPago', 'TarifaMes', 'TarifaDia', 'L', 'M', 'X', 'J', 'V', 'Activo', 'FechaAlta', 'FechaBaja', 'Observaciones', 'HoraL', 'HoraM', 'HoraX', 'HoraJ', 'HoraV', 'TarifaHora', 'TarifaHoraExtra'],
  'PROFESORES': ['ID', 'Nombre'],
  'HORARIOS': ['ID', 'IDAlumno', 'IDProfesor', 'L', 'M', 'X', 'J', 'V', 'HoraL', 'HoraM', 'HoraX', 'HoraJ', 'HoraV', 'Curso'],
  'MATRICULAS': ['ID', 'IDAlumno', 'Curso', 'ModoPago', 'TarifaMes', 'TarifaHora', 'TarifaHoraExtra', 'Activo', 'Nivel'],
  'SESIONES': ['ID', 'Fecha', 'IDAlumno', 'Asiste', 'Duracion', 'Diario', 'IDProfesor', 'HorasPrevistas', 'HorasMovidas'],
  'EXAMENES': ['ID', 'IDAlumno', 'Fecha', 'Asignatura', 'Nota', 'Comentario', 'Grupo'],
  'AGENDA': ['ID', 'IDAlumno', 'Fecha', 'Asignatura', 'Descripcion', 'Hecho', 'Grupo'],
  'FESTIVOS': ['Fecha', 'Motivo'],
  'PAGOS': ['ID', 'IDAlumno', 'Mes', 'Importe', 'Pagado', 'FechaPago', 'Nota'],
  'NOTAS_EVAL': ['ID', 'IDAlumno', 'Curso', 'Asignatura', 'Evaluacion', 'Nota', 'Comentario'],
};

/// Todo el aula como las pestañas de la hoja (null = celda vacía).
Map<String, List<List<Object?>>> aulaAPestanas(Aula a) {
  List<List<Object?>> tabla(String n, Iterable<Map<String, Object?>> filas) => [
    columnasHoja[n]!,
    for (final f in filas) [for (final c in columnasHoja[n]!) f[c]],
  ];
  return {
    'ALUMNOS': tabla('ALUMNOS', [
      for (final x in a.alumnos) {'ID': x.id, 'Nombre': x.nombre, 'Telefono': x.telefono, 'Observaciones': x.observaciones},
    ]),
    'PROFESORES': tabla('PROFESORES', [
      for (final p in a.profesores) {'ID': p.id, 'Nombre': p.nombre},
    ]),
    'HORARIOS': tabla('HORARIOS', [
      for (final h in a.horarios)
        {
          'ID': h.id,
          'IDAlumno': h.idAlumno,
          'IDProfesor': h.idProfesor,
          'Curso': h.curso,
          for (final d in diasSemana) d: h.horas[d],
          for (final d in diasSemana) 'Hora$d': h.entrada[d],
        },
    ]),
    'MATRICULAS': tabla('MATRICULAS', [
      for (final m in a.matriculas)
        {
          'ID': m.id,
          'IDAlumno': m.idAlumno,
          'Curso': m.curso,
          'ModoPago': m.modoPago,
          'TarifaMes': m.tarifaMes,
          'TarifaHora': m.tarifaHora,
          'TarifaHoraExtra': m.tarifaHoraExtra,
          'Activo': m.activo,
          'Nivel': m.nivel,
        },
    ]),
    'SESIONES': tabla('SESIONES', [
      for (final s in a.sesiones)
        {
          'ID': s.id,
          'Fecha': s.fecha,
          'IDAlumno': s.idAlumno,
          'Asiste': s.asiste,
          'Duracion': s.duracion,
          'Diario': s.diario,
          'IDProfesor': s.idProfesor,
          'HorasPrevistas': s.horasPrevistas,
          'HorasMovidas': s.horasMovidas,
        },
    ]),
    'EXAMENES': tabla('EXAMENES', [
      for (final e in a.examenes)
        {'ID': e.id, 'IDAlumno': e.idAlumno, 'Fecha': e.fecha, 'Asignatura': e.asignatura, 'Nota': e.nota, 'Comentario': e.comentario, 'Grupo': e.grupo},
    ]),
    'AGENDA': tabla('AGENDA', [
      for (final g in a.agenda)
        {'ID': g.id, 'IDAlumno': g.idAlumno, 'Fecha': g.fecha, 'Asignatura': g.asignatura, 'Descripcion': g.descripcion, 'Hecho': g.hecho, 'Grupo': g.grupo},
    ]),
    'FESTIVOS': tabla('FESTIVOS', [
      for (final e in a.festivos.entries) {'Fecha': e.key, 'Motivo': e.value},
    ]),
    'PAGOS': tabla('PAGOS', [
      for (final p in a.pagos)
        {'ID': p.id, 'IDAlumno': p.idAlumno, 'Mes': p.mes, 'Importe': p.importe, 'Pagado': p.pagado, 'FechaPago': p.fechaPago, 'Nota': p.nota},
    ]),
    'NOTAS_EVAL': tabla('NOTAS_EVAL', [
      for (final n in a.notasEval)
        {'ID': n.id, 'IDAlumno': n.idAlumno, 'Curso': n.curso, 'Asignatura': n.asignatura, 'Evaluacion': n.evaluacion, 'Nota': n.nota, 'Comentario': n.comentario},
    ]),
  };
}

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll(RegExp('[\u0000-\u0008\u000B\u000C\u000E-\u001F]'), '');

String _ref(int col, int fila) {
  var c = col + 1, letras = '';
  while (c > 0) {
    final r = (c - 1) % 26;
    letras = String.fromCharCode(65 + r) + letras;
    c = (c - 1) ~/ 26;
  }
  return '$letras$fila';
}

/// Un .xlsx con esas pestañas. Textos como texto (las fechas 'yyyy-MM-dd'
/// también: así la hoja de Google no las cambia), números y sí/no.
Uint8List escribirExcel(Map<String, List<List<Object?>>> pestanas) {
  final z = Archive();
  void poner(String ruta, String texto) => z.add(ArchiveFile.bytes(ruta, utf8.encode(texto)));
  final nombres = pestanas.keys.toList();
  poner('[Content_Types].xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>${[for (var i = 0; i < nombres.length; i++) '<Override PartName="/xl/worksheets/sheet${i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'].join()}</Types>''');
  poner('_rels/.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>''');
  poner('xl/workbook.xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>${[for (var i = 0; i < nombres.length; i++) '<sheet name="${_esc(nombres[i])}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'].join()}</sheets></workbook>''');
  poner('xl/_rels/workbook.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">${[for (var i = 0; i < nombres.length; i++) '<Relationship Id="rId${i + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet${i + 1}.xml"/>'].join()}<Relationship Id="rId${nombres.length + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>''');
  poner('xl/styles.xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border/></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs></styleSheet>''');
  for (var i = 0; i < nombres.length; i++) {
    final b = StringBuffer('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>');
    final filas = pestanas[nombres[i]]!;
    for (var f = 0; f < filas.length; f++) {
      b.write('<row r="${f + 1}">');
      for (var c = 0; c < filas[f].length; c++) {
        final v = filas[f][c];
        final r = _ref(c, f + 1);
        final s = f == 0 ? ' s="1"' : '';
        if (v == null || v == '') continue;
        if (v is bool) {
          b.write('<c r="$r" t="b"$s><v>${v ? 1 : 0}</v></c>');
        } else if (v is num) {
          b.write('<c r="$r"$s><v>$v</v></c>');
        } else {
          b.write('<c r="$r" t="inlineStr"$s><is><t xml:space="preserve">${_esc(v.toString())}</t></is></c>');
        }
      }
      b.write('</row>');
    }
    b.write('</sheetData></worksheet>');
    poner('xl/worksheets/sheet${i + 1}.xml', b.toString());
  }
  return ZipEncoder().encodeBytes(z);
}
