// En Hoy, en la tarjeta de cada alumno: si tiene exámenes apuntados de hoy
// en adelante, una pastilla bajo el nombre con el siguiente («📝 Matemáticas
// · en 4 días · +1 más») del color de cuándo es: rojo, esta semana;
// amarillo, la que viene; verde, más adelante (semanas de lunes a domingo).
// Si ha tenido uno HOY, se recuerda aparte, en azul, para preguntarle qué
// tal le ha ido. Al tocarla, la lista de sus
// exámenes, solo para mirar: la nota se pone en Exámenes o en la ficha.
// Lo eligió el usuario (2026-12-21) entre tres diseños.

import 'package:flutter/material.dart';

import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'piezas.dart';

/// Los exámenes sin nota del alumno de [desde] en adelante, por fecha.
List<Agenda> proximosExamenes(Aula aula, String idAlumno, String desde) =>
    [for (final g in aula.pendientesDe(idAlumno)) if (g.fecha.compareTo(desde) >= 0) g];

int _dias(String fecha, String desde) => fechaDe(fecha).difference(fechaDe(desde)).inDays;

/// Cuántas semanas (de lunes a domingo) hay de [desde] a [fecha]: 0 = esta.
int semanasHasta(String fecha, String desde) {
  DateTime lunes(String f) {
    final d = fechaDe(f);
    return DateTime(d.year, d.month, d.day - (d.weekday - 1));
  }

  return (lunes(fecha).difference(lunes(desde)).inDays / 7).round();
}

/// Color según la semana: esta, rojo; la que viene, amarillo; más
/// adelante, verde. (fuerte, fondo).
(Color, Color) colorCercania(String fecha, String desde) => switch (semanasHasta(fecha, desde)) {
  <= 0 => (C.no, C.noFondo),
  1 => (const Color(0xFFB27800), C.avisoFondo),
  _ => (C.si, C.siFondo),
};

String cuandoTexto(int dias) => switch (dias) {
  0 => 'hoy',
  1 => 'mañana',
  _ => 'en $dias días',
};

/// La lista de los exámenes del alumno de hoy en adelante, solo para mirar.
Future<void> verProximos(BuildContext context, Aula aula, Alumno a, String desde) {
  final l = proximosExamenes(aula, a.id, desde);
  return hoja<void>(
    context,
    titulo: '📝 Exámenes de ${a.nombre.split(' ').first}',
    contenido: (c) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final g in l)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.renglon, width: 1.5))),
            child: Row(
              children: [
                _ChipCuando(fecha: g.fecha, desde: desde),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(g.asignatura, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                      Text(
                        [
                          '${nombreDia(fechaDe(g.fecha))} ${fechaCorta(g.fecha)}',
                          if (g.descripcion.isNotEmpty) g.descripcion,
                          if (g.grupo.isNotEmpty) '👥 en grupo',
                        ].join(' · '),
                        style: const TextStyle(fontSize: 12.5, color: C.suave),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        const Text(
          'Para poner nota o cambiar algo, ve a Exámenes o a su ficha.',
          style: TextStyle(fontSize: 12, color: C.suave),
        ),
      ],
    ),
  );
}

class _ChipCuando extends StatelessWidget {
  const _ChipCuando({required this.fecha, required this.desde});
  final String fecha, desde;

  @override
  Widget build(BuildContext context) {
    final dias = _dias(fecha, desde);
    final (fuerte, fondo) = colorCercania(fecha, desde);
    return Container(
      width: 78,
      padding: const EdgeInsets.symmetric(vertical: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: dias == 0 ? C.azul : fondo,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: (dias == 0 ? C.azul : fuerte).withValues(alpha: .6), width: 1.4),
      ),
      child: Text(
        dias == 0 ? 'HOY' : cuandoTexto(dias),
        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: dias == 0 ? Colors.white : fuerte),
      ),
    );
  }
}

/// Diseño (para elegir, ?exh=0..1 en el navegador) cuando el alumno ha
/// tenido examen HOY: lo importante es el siguiente, pero el de hoy sirve
/// para preguntarle qué tal le ha ido.
///  0 · Dos líneas: una suave «💬 Hoy ha tenido Lengua: pregúntale qué
///      tal» y debajo la pastilla del siguiente.
///  1 · Una pastilla: la del siguiente, con «hoy: Lengua» delante.
int estiloExamenHoy = 0;

const _azulSuave = Color(0xFFE3EDF9);

/// La pastilla bajo el nombre: el siguiente examen (después de hoy) con su
/// asignatura y cuándo, «+N más» si hay más y, si hoy ha tenido alguno, el
/// recordatorio de preguntarle qué tal.
class PastillaExamen extends StatelessWidget {
  const PastillaExamen({super.key, required this.lista, required this.desde, required this.onTap});

  /// Sus exámenes de hoy en adelante.
  final List<Agenda> lista;
  final String desde;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final deHoy = [for (final g in lista) if (g.fecha == desde) g];
    final siguientes = [for (final g in lista) if (g.fecha != desde) g];
    final asigHoy = deHoy.map((g) => g.asignatura).toSet().join(' y ');
    final lineaHoy = deHoy.isEmpty ? null : _LineaHoy(asignaturas: asigHoy);
    final siguiente = siguientes.isEmpty
        ? null
        : _Siguiente(
            lista: siguientes,
            desde: desde,
            hoy: estiloExamenHoy == 1 && deHoy.isNotEmpty ? asigHoy : null,
          );
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lineaHoy != null && (estiloExamenHoy == 0 || siguiente == null)) lineaHoy,
          ?siguiente,
        ],
      ),
    );
  }
}

/// «💬 Hoy ha tenido examen de Lengua: pregúntale qué tal», en azul suave.
class _LineaHoy extends StatelessWidget {
  const _LineaHoy({required this.asignaturas});
  final String asignaturas;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: _azulSuave,
      borderRadius: BorderRadius.circular(10),
      border: const Border(left: BorderSide(color: C.azul, width: 4)),
    ),
    child: Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: '💬 Hoy ha tenido '),
          TextSpan(text: asignaturas, style: const TextStyle(fontWeight: FontWeight.w800)),
          const TextSpan(text: ': pregúntale qué tal', style: TextStyle(color: C.azul, fontWeight: FontWeight.w800)),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 13, color: C.texto),
    ),
  );
}

/// La pastilla del siguiente examen, del color de cuándo es. Con [hoy], lo
/// de hoy va delante en una etiqueta azul.
class _Siguiente extends StatelessWidget {
  const _Siguiente({required this.lista, required this.desde, this.hoy});
  final List<Agenda> lista;
  final String desde;
  final String? hoy;

  @override
  Widget build(BuildContext context) {
    final g = lista.first;
    final dias = _dias(g.fecha, desde);
    final (fuerte, fondo) = colorCercania(g.fecha, desde);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: fuerte, width: 4)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (hoy != null)
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Container(
                        margin: const EdgeInsets.only(right: 7),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: _azulSuave,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: C.azul, width: 1.2),
                        ),
                        child: Text(
                          '💬 hoy: $hoy',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: C.azul),
                        ),
                      ),
                    ),
                  const TextSpan(text: '📝 '),
                  TextSpan(text: g.asignatura, style: const TextStyle(fontWeight: FontWeight.w800)),
                  TextSpan(text: ' · ${cuandoTexto(dias)}', style: TextStyle(fontWeight: FontWeight.w900, color: fuerte)),
                  if (lista.length > 1)
                    TextSpan(text: '  +${lista.length - 1} más', style: const TextStyle(color: C.suave, fontWeight: FontWeight.w700)),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: C.texto),
            ),
          ),
          Text('›', style: TextStyle(fontSize: 18, color: fuerte, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
