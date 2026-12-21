// En Hoy, en la tarjeta de cada alumno: si tiene exámenes apuntados de hoy
// en adelante, una pastilla bajo el nombre con el primero («📝 Matemáticas ·
// en 4 días · +1 más», o «📝 HOY: Lengua · Tema 4» si es ese día) del color
// de cuándo es: rojo, esta semana; amarillo, la que viene; verde, más
// adelante (semanas de lunes a domingo). Al tocarla, la lista de sus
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
        color: dias == 0 ? fuerte : fondo,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fuerte.withValues(alpha: .6), width: 1.4),
      ),
      child: Text(
        dias == 0 ? 'HOY' : cuandoTexto(dias),
        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: dias == 0 ? Colors.white : fuerte),
      ),
    );
  }
}

/// La pastilla bajo el nombre: el primer examen con su asignatura y cuándo
/// (si es hoy, «HOY» delante y con el tema), y «+N más» si hay más.
class PastillaExamen extends StatelessWidget {
  const PastillaExamen({super.key, required this.lista, required this.desde, required this.onTap});
  final List<Agenda> lista;
  final String desde;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = lista.first;
    final dias = _dias(g.fecha, desde);
    final hoy = dias == 0;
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
                    if (hoy) ...[
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(color: fuerte, borderRadius: BorderRadius.circular(5)),
                          child: const Text(
                            'HOY',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Colors.white),
                          ),
                        ),
                      ),
                      TextSpan(text: g.asignatura, style: const TextStyle(fontWeight: FontWeight.w800)),
                      if (g.descripcion.isNotEmpty) TextSpan(text: ' · ${g.descripcion}', style: const TextStyle(color: C.suave)),
                    ] else ...[
                      TextSpan(text: g.asignatura, style: const TextStyle(fontWeight: FontWeight.w800)),
                      TextSpan(text: ' · ${cuandoTexto(dias)}', style: TextStyle(fontWeight: FontWeight.w900, color: fuerte)),
                    ],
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
