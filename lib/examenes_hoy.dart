// En Hoy, en la tarjeta de cada alumno: si tiene exámenes apuntados de hoy
// en adelante, una pastilla bajo el nombre con el siguiente («📝 Matemáticas
// · en 4 días · +1 más») del color de cuándo es: rojo, esta semana;
// amarillo, la que viene; verde, más adelante (semanas de lunes a domingo).
// Si ha tenido alguno HOY, delante va una etiqueta azul con cuántos («💬 hoy:
// 2»; el detalle, al tocar). Si solo tiene exámenes hoy, una línea azul: con
// uno, cuál; con varios, cuántos. Al tocarla, la lista de sus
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
  1 => (C.ambar, C.avisoFondo),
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
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.renglon, width: 1.5))),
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
                        style: TextStyle(fontSize: 12.5, color: C.suave),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Text(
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
        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: dias == 0 ? C.sobre : fuerte),
      ),
    );
  }
}

/// En Oficina y Noche la línea va sin fondo: un punto de color y el texto.
BoxDecoration? _caja(Color fuerte, Color fondo) => C.vivo
    ? BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(9))
    : C.sobrio
    ? null
    : BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: fuerte, width: 4)),
      );

EdgeInsets get _margenCaja => EdgeInsets.symmetric(horizontal: C.plano ? 0 : 9, vertical: C.plano ? 3 : 5);

InlineSpan _marca(String emoji, Color fuerte) => C.sobrio
    ? WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Container(
          width: 9,
          height: 9,
          margin: const EdgeInsets.only(right: 7),
          decoration: BoxDecoration(color: fuerte, shape: BoxShape.circle),
        ),
      )
    : TextSpan(text: emoji);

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
    // Lo de hoy, solo cuántos (el detalle, al tocar: lo pidió el usuario).
    final siguiente = siguientes.isEmpty
        ? null
        : _Siguiente(lista: siguientes, desde: desde, hoy: deHoy.isEmpty ? null : deHoy.length);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (siguiente != null) siguiente else _LineaHoy(deHoy: deHoy),
        ],
      ),
    );
  }
}

/// Solo exámenes hoy y ninguno después, en azul suave y con la flechita de
/// que se puede tocar. Si es uno, cuál («💬 Hoy: Lengua · Tema 4»); si son
/// varios, cuántos («💬 Hoy: 2 exámenes»; el detalle, al tocar).
class _LineaHoy extends StatelessWidget {
  const _LineaHoy({required this.deHoy});
  final List<Agenda> deHoy;

  @override
  Widget build(BuildContext context) {
    final uno = deHoy.length == 1 ? deHoy.first : null;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: _margenCaja,
      decoration: _caja(C.azul, C.azulSuave),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (C.sobrio) _marca('', C.azul),
                  TextSpan(text: C.sobrio ? 'Hoy: ' : '💬 Hoy: ', style: TextStyle(fontWeight: FontWeight.w900, color: C.azul)),
                  if (uno != null) ...[
                    TextSpan(text: uno.asignatura, style: const TextStyle(fontWeight: FontWeight.w800)),
                    if (uno.descripcion.isNotEmpty) TextSpan(text: ' · ${uno.descripcion}', style: TextStyle(color: C.suave)),
                  ] else
                    TextSpan(text: '${deHoy.length} exámenes', style: const TextStyle(fontWeight: FontWeight.w800)),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: C.texto),
            ),
          ),
          Text('›', style: TextStyle(fontSize: 18, color: C.azul, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

/// La pastilla del siguiente examen, del color de cuándo es. Con [hoy],
/// cuántos ha tenido hoy, delante en una etiqueta azul («💬 hoy: 2»).
class _Siguiente extends StatelessWidget {
  const _Siguiente({required this.lista, required this.desde, this.hoy});
  final List<Agenda> lista;
  final String desde;
  final int? hoy;

  @override
  Widget build(BuildContext context) {
    final g = lista.first;
    final dias = _dias(g.fecha, desde);
    final (fuerte, fondo) = colorCercania(g.fecha, desde);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: _margenCaja,
      decoration: _caja(fuerte, fondo),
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
                          color: C.azulSuave,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: C.azul, width: 1.2),
                        ),
                        child: Text(
                          C.sobrio ? 'hoy: $hoy' : '💬 hoy: $hoy',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: C.azul),
                        ),
                      ),
                    ),
                  _marca('📝 ', fuerte),
                  TextSpan(text: g.asignatura, style: const TextStyle(fontWeight: FontWeight.w800)),
                  TextSpan(text: ' · ${cuandoTexto(dias)}', style: TextStyle(fontWeight: FontWeight.w900, color: fuerte)),
                  if (lista.length > 1)
                    TextSpan(text: '  +${lista.length - 1} más', style: TextStyle(color: C.suave, fontWeight: FontWeight.w700)),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: C.texto),
            ),
          ),
          Text('›', style: TextStyle(fontSize: 18, color: C.sobrio ? C.suave : fuerte, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
