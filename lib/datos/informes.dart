// Los dos informes de texto por alumno y mes, para mandar por WhatsApp:
// para los padres (asistencia, exámenes, trabajo) y de facturación (desglose,
// pago, días, faltas, clases cambiadas). = vistaInforme de la app web, con
// los mismos apartados y emojis. Cuentan las clases de TODOS los profesores.

import 'aula.dart';
import 'modelo.dart';

const _dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

/// "jue 17 dic".
String fechaInforme(String f) {
  final d = fechaDe(f);
  return '${_dias[d.weekday - 1]} ${d.day} ${_meses[d.month - 1]}';
}

/// "diciembre de 2026".
String mesInforme(String mes) => '${nombreMes(int.parse(mes.substring(5)))} de ${mes.substring(0, 4)}';

String _n(num n) {
  final r = (n * 100).round() / 100;
  return (r == r.roundToDouble() ? r.toInt().toString() : r.toString()).replaceAll('.', ',');
}

String _eur(num n) {
  final r = (n * 100).round() / 100;
  final entero = r.truncate().abs();
  final miles = entero.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  final dec = ((r.abs() - entero) * 100).round();
  return '${r < 0 ? '-' : ''}$miles${dec == 0 ? '' : ',${dec.toString().padLeft(2, '0')}'} €';
}

/// Informe para los padres.
String informePadres(Aula aula, String idAlumno, String mes) {
  final a = aula.alumno(idAlumno)!;
  final ses = aula.sesiones.where((s) => s.idAlumno == idAlumno && s.fecha.startsWith(mes)).toList()
    ..sort((x, y) => x.fecha.compareTo(y.fecha));
  final marcadas = ses.where((s) => s.asiste != null).toList();
  final asiste = marcadas.where((s) => s.asiste!).length;
  final faltas = marcadas.length - asiste;
  final exs = aula.examenes.where((e) => e.idAlumno == idAlumno && e.fecha.startsWith(mes)).toList()
    ..sort((x, y) => x.fecha.compareTo(y.fecha));
  final trabajo = ses.where((s) => s.diario.trim().isNotEmpty).toList();
  final profs = {for (final s in trabajo) aula.profesorDe(s.idProfesor)?.nombre ?? ''}..remove('');

  final b = StringBuffer('📚 INFORME DE ${a.nombre.toUpperCase()} — ${mesInforme(mes)}\n\n');
  b.write('🗓 Asistencia: $asiste de ${marcadas.length} días');
  b.write(faltas > 0 ? ' ($faltas falta${faltas > 1 ? 's' : ''})\n' : ' ✔\n');
  if (exs.isNotEmpty) {
    b.write('\n📝 Exámenes:\n');
    for (final e in exs) {
      b.write('  · ${fechaInforme(e.fecha)} — ${e.asignatura}: ${_n(e.nota)}\n');
    }
  }
  if (trabajo.isNotEmpty) {
    b.write('\n📖 Trabajo realizado:\n');
    for (final s in trabajo) {
      final p = aula.profesorDe(s.idProfesor)?.nombre ?? '';
      b.write('  · ${fechaInforme(s.fecha)}${profs.length > 1 && p.isNotEmpty ? ' ($p)' : ''}: ${s.diario.trim()}\n');
    }
  }
  return b.toString();
}

/// Informe de facturación del mes, o null si el alumno no tiene nada que
/// cobrar ese mes (ni clases ni pago, ni está activo conmigo).
String? informeFacturacion(Aula aula, String idAlumno, String mes) {
  final f = aula.facturasMes(mes).where((x) => x.alumno.id == idAlumno).firstOrNull;
  if (f == null) return null;
  final ses = aula.sesiones.where((s) => s.idAlumno == idAlumno && s.fecha.startsWith(mes)).toList()
    ..sort((x, y) => x.fecha.compareTo(y.fecha));
  final faltas = ses.where((s) => s.asiste == false).map((s) => s.fecha).toList();
  final movidas = [
    for (final s in ses)
      if (RegExp(r'\(Movida al (\d{2}/\d{2})\)').firstMatch(s.diario) case final m?)
        (fecha: s.fecha, destino: m.group(1)!),
  ];
  final profs = f.porProfesor.keys.where((p) => p.isNotEmpty).toList();

  final b = StringBuffer('💶 FACTURACIÓN DE ${f.alumno.nombre.toUpperCase()} — ${mesInforme(mes)}\n\n');
  if (f.modo == 'hora') {
    b.write('Horas de clase: ${_n(f.horas)} h × ${_eur(f.tarifaHora)} = ${_eur(f.importeCalc)}\n');
  } else {
    b.write('Mensualidad: ${_eur(f.tarifaMes)}\n');
    if (f.horasExtra > 0) {
      b.write('Horas extra: ${_n(f.horasExtra)} h × ${_eur(f.tarifaExtra)} = ${_eur(f.horasExtra * f.tarifaExtra)}\n');
    }
  }
  final imp = f.pago != null ? f.pago!.importe : f.importeCalc;
  if ((imp - f.importeCalc).abs() > 0.005) b.write('(calculado: ${_eur(f.importeCalc)})\n');
  b.write('TOTAL: ${_eur(imp)}');
  b.write(f.pagado ? ' — pagado el ${fechaInforme(f.pago!.fechaPago)} ✔\n' : ' — pendiente de pago\n');
  if ((f.pago?.nota ?? '').isNotEmpty) b.write('Observación: ${f.pago!.nota}\n');
  if (profs.length > 1) {
    b.write('\n🧑‍🏫 Por profesor:\n');
    for (final e in f.porProfesor.entries.where((e) => e.key.isNotEmpty)) {
      b.write('  · ${e.key}: ${_n(e.value.horas)} h${e.value.extra > 0 ? ' (${_n(e.value.extra)} extra)' : ''}\n');
    }
  }
  if (f.detalle.isNotEmpty) {
    b.write('\n🗓 Días de clase (${f.detalle.length}):\n');
    for (final d in f.detalle) {
      final matices = [
        if (d.recuperadas > 0) '${_n(d.recuperadas)} h recuperadas de otro día' else if (d.movida) 'clase cambiada de día',
        if (d.extra > 0) '${_n(d.extra)} h extra',
      ];
      b.write('  · ${fechaInforme(d.fecha)}${profs.length > 1 && d.profesor.isNotEmpty ? ' (${d.profesor})' : ''}'
          ' — ${_n(d.horas)} h${matices.isEmpty ? '' : ' (${matices.join('; ')})'}\n');
    }
  }
  if (faltas.isNotEmpty) {
    b.write('\n✗ Faltas (${faltas.length}):\n');
    for (final x in faltas) {
      b.write('  · ${fechaInforme(x)}\n');
    }
  }
  if (movidas.isNotEmpty) {
    b.write('\n↪ Clases cambiadas de día:\n');
    for (final m in movidas) {
      b.write('  · ${fechaInforme(m.fecha)} → pasó al ${m.destino}\n');
    }
  }
  return b.toString();
}

/// Enlace de WhatsApp con el texto: al número de la ficha (34 delante si son
/// 9 cifras) o, sin número, para elegir el contacto en WhatsApp.
Uri enlaceWhatsApp(String telefono, String texto) {
  var t = telefono.replaceAll(RegExp(r'\D'), '');
  if (t.length == 9) t = '34$t';
  return Uri.parse('https://wa.me/$t?text=${Uri.encodeComponent(texto)}');
}
