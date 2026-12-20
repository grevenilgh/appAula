// La gráfica de los exámenes de un alumno (ficha → Notas): cómo va cada
// asignatura. Tres propuestas para elegir (?graf=0..2 en el navegador):
//  0 · Líneas: todas las asignaturas juntas, una línea de color cada una
//      (como la app web), con la raya del 5.
// El fondo va de rojo (0) a amarillo (5) y verde (10), muy suave (lo pidió el
// usuario).
//  1 · Por asignatura: una fila por asignatura con su minigráfica, la última
//      nota y si sube o baja.
//  2 · Elegir: botones con las asignaturas; la elegida, en grande con cada
//      nota y su fecha («Todas», como la 0).

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'datos/modelo.dart';
import 'estilo.dart';
import 'piezas.dart';
import 'separadores.dart' show coloresSeparador;

/// La propuesta elegida (ver arriba).
int estiloGrafica = 0;

/// Las notas de cada asignatura, por fecha; las asignaturas, por su primer examen.
Map<String, List<Examen>> _porAsignatura(List<Examen> notas) {
  final r = <String, List<Examen>>{};
  for (final e in [...notas]..sort((a, b) => a.fecha.compareTo(b.fecha))) {
    r.putIfAbsent(e.asignatura.trim(), () => []).add(e);
  }
  return r;
}

Color _colorAsig(int i) => coloresSeparador[i % coloresSeparador.length];

String _corta(String a) => a.length <= 10 ? a : '${a.substring(0, 9)}.';

class GraficaNotas extends StatelessWidget {
  const GraficaNotas({super.key, required this.notas});
  final List<Examen> notas;

  @override
  Widget build(BuildContext context) {
    final asig = _porAsignatura(notas);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: switch (estiloGrafica) {
        1 => _PorAsignatura(asig: asig),
        2 => _Elegir(asig: asig),
        _ => _Lineas(asig: asig),
      },
    );
  }
}

// ───── 0 · Líneas ─────

class _Lineas extends StatelessWidget {
  const _Lineas({required this.asig});
  final Map<String, List<Examen>> asig;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        height: 190,
        child: CustomPaint(painter: _Lienzo(series: _series(asig), etiquetas: _Etiquetas.ultima)),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          for (final (i, e) in asig.entries.indexed)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 14,
                  height: 4,
                  decoration: BoxDecoration(color: _colorAsig(i), borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(width: 5),
                Text(e.key, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: C.texto)),
              ],
            ),
        ],
      ),
    ],
  );
}

// ───── 1 · Por asignatura ─────

class _PorAsignatura extends StatelessWidget {
  const _PorAsignatura({required this.asig});
  final Map<String, List<Examen>> asig;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, e) in asig.entries.indexed) _fila(i, e.key, e.value),
    ],
  );

  Widget _fila(int i, String nombre, List<Examen> l) {
    final ultima = l.last.nota;
    final cambio = l.length > 1 ? ultima - l[l.length - 2].nota : null;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.renglon, width: 1.5))),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                Text('${l.length} ${l.length == 1 ? 'examen' : 'exámenes'}', style: const TextStyle(fontSize: 11.5, color: C.suave)),
              ],
            ),
          ),
          Expanded(
            child: SizedBox(
              height: 40,
              child: CustomPaint(
                painter: _Lienzo(
                  series: [(color: _colorAsig(i), notas: l)],
                  etiquetas: _Etiquetas.ninguna,
                  mini: true,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 44,
            child: cambio == null || cambio.abs() < .05
                ? const SizedBox.shrink()
                : Text(
                    '${cambio > 0 ? '▲' : '▼'}${notaTexto(cambio.abs())}',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: cambio > 0 ? C.si : C.no),
                  ),
          ),
          const SizedBox(width: 6),
          _Nota(ultima),
        ],
      ),
    );
  }
}

// ───── 2 · Elegir asignatura ─────

class _Elegir extends StatefulWidget {
  const _Elegir({required this.asig});
  final Map<String, List<Examen>> asig;

  @override
  State<_Elegir> createState() => _ElegirState();
}

class _ElegirState extends State<_Elegir> {
  String? elegida;

  @override
  Widget build(BuildContext context) {
    final asig = widget.asig;
    final nombres = asig.keys.toList();
    final sel = nombres.contains(elegida) ? elegida : null;
    final series = sel == null
        ? _series(asig)
        : [(color: _colorAsig(nombres.indexOf(sel)), notas: asig[sel]!)];
    Widget boton(String texto, Color color, bool on, VoidCallback alTocar) => GestureDetector(
      onTap: alTocar,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: on ? color : color.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: on ? C.tinta : color.withValues(alpha: .5), width: on ? 1.6 : 1.2),
        ),
        child: Text(
          texto,
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: on ? Colors.white : C.texto),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            boton('Todas', C.tinta, sel == null, () => setState(() => elegida = null)),
            for (final (i, n) in nombres.indexed)
              boton('${_corta(n)} · ${asig[n]!.length}', _colorAsig(i), sel == n, () => setState(() => elegida = n)),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 200,
          child: CustomPaint(
            painter: _Lienzo(series: series, etiquetas: sel == null ? _Etiquetas.ultima : _Etiquetas.todas, fechas: sel != null),
          ),
        ),
      ],
    );
  }
}

// ───── El dibujo ─────

typedef _Serie = ({Color color, List<Examen> notas});

List<_Serie> _series(Map<String, List<Examen>> asig) => [
  for (final (i, l) in asig.values.indexed) (color: _colorAsig(i), notas: l),
];

enum _Etiquetas { ninguna, ultima, todas }

const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

/// Notas de 0 a 10 a lo largo del tiempo: una línea por serie, puntos en cada
/// examen, la raya del 5 y, debajo de ella, un tono rojizo (suspenso).
class _Lienzo extends CustomPainter {
  _Lienzo({required this.series, required this.etiquetas, this.mini = false, this.fechas = false});
  final List<_Serie> series;
  final _Etiquetas etiquetas;
  final bool mini, fechas;

  @override
  void paint(Canvas canvas, Size size) {
    final todas = [for (final s in series) ...s.notas];
    if (todas.isEmpty) return;
    final dias = [for (final e in todas) fechaDe(e.fecha).millisecondsSinceEpoch / 864e5];
    var x0 = dias.reduce(min), x1 = dias.reduce(max);
    if (x1 - x0 < 1) {
      x0 -= 1;
      x1 += 1;
    }
    final izq = mini ? 4.0 : 22.0, der = mini ? 6.0 : 22.0;
    final arriba = mini ? 4.0 : 16.0, abajo = mini ? 4.0 : (fechas ? 30.0 : 20.0);
    final ancho = size.width - izq - der, alto = size.height - arriba - abajo;
    double px(Examen e) => izq + (fechaDe(e.fecha).millisecondsSinceEpoch / 864e5 - x0) / (x1 - x0) * ancho;
    // De 0 a 10; en las minigráficas, solo el tramo de sus notas (si no,
    // se ven planas): al menos 4 puntos de alto.
    var lo = 0.0, hi = 10.0;
    if (mini) {
      final ns = [for (final e in todas) e.nota.toDouble()];
      lo = max(0, ns.reduce(min) - 1.5);
      hi = min(10, ns.reduce(max) + 1.5);
      if (hi - lo < 4) {
        final medio = (hi + lo) / 2;
        lo = max(0, medio - 2);
        hi = min(10, lo + 4);
        lo = hi - 4;
      }
    }
    double py(num n) => arriba + (1 - (n.clamp(lo, hi) - lo) / (hi - lo)) * alto;

    // Fondo: un degradado suave de rojo (0) a amarillo (5) y verde (10),
    // la raya del 5 y, si no es mini, 0 y 10.
    double yv(num n) => arriba + (1 - (n - lo) / (hi - lo)) * alto;
    final suave = mini ? .30 : .22;
    canvas.drawRect(
      Rect.fromLTRB(izq, arriba, izq + ancho, arriba + alto),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, yv(10)),
          Offset(0, yv(0)),
          [
            C.si.withValues(alpha: suave),
            C.amarillo.withValues(alpha: suave),
            C.no.withValues(alpha: suave),
          ],
          [0, .5, 1],
        ),
    );
    final raya = Paint()
      ..color = C.tinta.withValues(alpha: .4)
      ..strokeWidth = 1.2;
    if (lo < 5 && 5 < hi) {
      for (var x = izq; x < izq + ancho; x += 7) {
        canvas.drawLine(Offset(x, py(5)), Offset(min(x + 4, izq + ancho), py(5)), raya);
      }
    }
    if (!mini) {
      final guia = Paint()
        ..color = C.renglon
        ..strokeWidth = 1;
      for (final n in [0, 10]) {
        canvas.drawLine(Offset(izq, py(n)), Offset(izq + ancho, py(n)), guia);
      }
      for (final n in [0, 5, 10]) {
        _texto(canvas, '$n', Offset(izq - 6, py(n)), 10.5, C.suave, alinear: 1);
      }
      if (!fechas) {
        // Los meses, abajo.
        var m = DateTime.fromMillisecondsSinceEpoch((x0 * 864e5).round());
        m = DateTime(m.year, m.month + (m.day > 1 ? 1 : 0));
        while (m.millisecondsSinceEpoch / 864e5 <= x1) {
          final x = izq + (m.millisecondsSinceEpoch / 864e5 - x0) / (x1 - x0) * ancho;
          _texto(canvas, _meses[m.month - 1], Offset(x, size.height - abajo + 12), 10.5, C.suave, alinear: .5);
          m = DateTime(m.year, m.month + 1);
        }
      }
    }

    for (final s in series) {
      final puntos = [for (final e in s.notas) Offset(px(e), py(e.nota))];
      if (puntos.length > 1) {
        final camino = Path()..moveTo(puntos.first.dx, puntos.first.dy);
        for (final p in puntos.skip(1)) {
          camino.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(
          camino,
          Paint()
            ..color = s.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = mini ? 2.2 : 3
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round,
        );
      }
      for (final (i, p) in puntos.indexed) {
        final r = mini ? 3.2 : 4.8;
        canvas.drawCircle(p, r, Paint()..color = Colors.white);
        canvas.drawCircle(
          p,
          r,
          Paint()
            ..color = s.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = mini ? 1.8 : 2.4,
        );
        final e = s.notas[i];
        final poner = etiquetas == _Etiquetas.todas || (etiquetas == _Etiquetas.ultima && i == puntos.length - 1);
        if (poner) {
          _texto(canvas, notaTexto(e.nota), p + const Offset(0, -13), 12, s.color, negrita: true, alinear: .5);
        }
        if (fechas) {
          final d = fechaDe(e.fecha);
          _texto(canvas, '${d.day} ${_meses[d.month - 1]}', Offset(p.dx, size.height - abajo + 14), 10.5, C.suave, alinear: .5);
        }
      }
    }
  }

  void _texto(Canvas c, String t, Offset o, double tam, Color color, {bool negrita = false, double alinear = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(fontFamily: F.mano, fontSize: tam, color: color, fontWeight: negrita ? FontWeight.w900 : FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(o.dx - tp.width * alinear, o.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(_Lienzo old) => true;
}

/// La nota en su cajita de color (igual que en la lista de exámenes).
class _Nota extends StatelessWidget {
  const _Nota(this.n);
  final num n;

  @override
  Widget build(BuildContext context) {
    final (fondo, color) = n >= 7
        ? (C.siFondo, C.si)
        : n >= 5
        ? (C.avisoFondo, C.avisoTexto)
        : (C.noFondo, C.no);
    return Container(
      width: 44,
      padding: const EdgeInsets.symmetric(vertical: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(9)),
      child: Text(notaTexto(n), style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 15)),
    );
  }
}
