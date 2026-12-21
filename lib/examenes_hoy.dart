// En Hoy, en la tarjeta de cada alumno: si tiene exámenes apuntados de hoy
// en adelante, un aviso con el color de cuándo es el primero (rojo: esta
// semana; amarillo: la que viene; verde: más adelante; semanas de lunes a
// domingo, lo pidió el usuario). Al tocarlo,
// la lista de sus próximos exámenes, solo para mirar. Tres diseños para
// elegir (?exh=0..2 en el navegador):
//  0 · Insignia: una cajita junto al curso y la hora con «📝 2d» (y
//      cuántos hay).
//  1 · Pastilla: una línea bajo el nombre, «📝 Matemáticas · mañana · +1».
//  2 · Avatar: un aro de color en el círculo del alumno y un globito con
//      cuántos exámenes tiene.

import 'package:flutter/material.dart';

import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'piezas.dart';

/// El diseño elegido (ver arriba).
int estiloExamenHoy = 0;

/// Los exámenes sin nota del alumno DESPUÉS de [desde], por fecha (los de
/// ese día, y los pasados sin nota, van aparte: [examenesParaNota]).
List<Agenda> proximosExamenes(Aula aula, String idAlumno, String desde) =>
    [for (final g in aula.pendientesDe(idAlumno)) if (g.fecha.compareTo(desde) > 0) g];

/// Los exámenes sin nota del alumno de [desde] o de antes: toca ponerles nota.
List<Agenda> examenesParaNota(Aula aula, String idAlumno, String desde) =>
    [for (final g in aula.pendientesDe(idAlumno)) if (g.fecha.compareTo(desde) <= 0) g];

/// La línea del examen de hoy (o de uno pasado sin nota) con su botón de
/// nota: sale siempre, sea cual sea el diseño de los próximos.
class LineaExamenHoy extends StatelessWidget {
  const LineaExamenHoy({super.key, required this.g, required this.desde, required this.onNota});
  final Agenda g;
  final String desde;
  final VoidCallback onNota;

  @override
  Widget build(BuildContext context) {
    final hoy = g.fecha == desde;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
      decoration: BoxDecoration(
        // Hoy, en azul (para no confundirlo con el amarillo de «la semana
        // que viene»); pasado sin nota, en rojo.
        color: hoy ? const Color(0xFFE3EDF9) : C.noFondo,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: hoy ? C.azul : C.noBorde, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: hoy ? '📝 Hoy: ' : '📝 Del ${fechaCorta(g.fecha)}, sin nota: ',
                    style: TextStyle(fontWeight: FontWeight.w900, color: hoy ? C.azul : C.no),
                  ),
                  TextSpan(text: g.asignatura, style: const TextStyle(fontWeight: FontWeight.w800)),
                  if (g.descripcion.isNotEmpty) TextSpan(text: ' · ${g.descripcion}', style: const TextStyle(color: C.suave)),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, color: C.texto),
            ),
          ),
          const SizedBox(width: 6),
          BotonChico(texto: '✎ Nota', onTap: onNota),
        ],
      ),
    );
  }
}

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

String _diasCorto(int dias) => switch (dias) {
  0 => 'hoy',
  1 => 'mañ.',
  _ => '${dias}d',
};

/// La lista de los próximos exámenes del alumno, solo para mirar.
Future<void> verProximos(BuildContext context, Aula aula, Alumno a, String desde) {
  final l = proximosExamenes(aula, a.id, desde);
  return hoja<void>(
    context,
    titulo: '📝 Próximos exámenes de ${a.nombre.split(' ').first}',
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
        color: fondo,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fuerte.withValues(alpha: .6), width: 1.4),
      ),
      child: Text(cuandoTexto(dias), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: fuerte)),
    );
  }
}

/// 0 · La cajita junto al nombre: «📝 2d» con el color del más cercano y,
/// si hay más de uno, cuántos en un globito.
class InsigniaExamen extends StatelessWidget {
  const InsigniaExamen({super.key, required this.lista, required this.desde, required this.onTap});
  final List<Agenda> lista;
  final String desde;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fecha = lista.first.fecha;
    final dias = _dias(fecha, desde);
    final (fuerte, fondo) = colorCercania(fecha, desde);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            margin: const EdgeInsets.only(left: 6, top: 2),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: fondo,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: fuerte, width: 1.5),
            ),
            child: Text(
              '📝 ${_diasCorto(dias)}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: fuerte),
            ),
          ),
          if (lista.length > 1)
            Positioned(
              right: -7,
              top: -7,
              child: Container(
                padding: const EdgeInsets.all(3.5),
                decoration: BoxDecoration(color: fuerte, shape: BoxShape.circle),
                child: Text(
                  '${lista.length}',
                  style: const TextStyle(fontSize: 10, height: 1, fontWeight: FontWeight.w900, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 1 · La pastilla bajo el nombre: el más cercano con su asignatura y
/// cuándo, y «+N» si hay más.
class PastillaExamen extends StatelessWidget {
  const PastillaExamen({super.key, required this.lista, required this.desde, required this.onTap});
  final List<Agenda> lista;
  final String desde;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = lista.first;
    final dias = _dias(g.fecha, desde);
    final (fuerte, fondo) = colorCercania(g.fecha, desde);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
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
      ),
    );
  }
}

/// 2 · El círculo del alumno con un aro del color del más cercano y un
/// globito con cuántos exámenes tiene.
class AvatarConExamen extends StatelessWidget {
  const AvatarConExamen({super.key, required this.avatar, required this.lista, required this.desde, required this.onTap});
  final Widget avatar;
  final List<Agenda> lista;
  final String desde;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (fuerte, _) = colorCercania(lista.first.fecha, desde);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: fuerte, width: 3)),
            child: avatar,
          ),
          Positioned(
            right: -6,
            bottom: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: fuerte,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Text(
                '📝${lista.length}',
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
