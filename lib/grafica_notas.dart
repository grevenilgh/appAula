// La gráfica de los exámenes de un alumno (ficha → Notas): una fila por
// asignatura con su minigráfica (cada nota escrita en su punto), si la última
// sube o baja respecto a la anterior y la última nota. El fondo va de rojo
// (0) a amarillo (5) y verde (10), muy suave, con la raya del 5. Lo eligió el
// usuario (2026-12-20) entre tres propuestas.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'datos/modelo.dart';
import 'estilo.dart';
import 'piezas.dart';

/// Las notas de cada asignatura, por fecha; las asignaturas, por su primer examen.
Map<String, List<Examen>> _porAsignatura(List<Examen> notas) {
  final r = <String, List<Examen>>{};
  for (final e in [...notas]..sort((a, b) => a.fecha.compareTo(b.fecha))) {
    r.putIfAbsent(e.asignatura.trim(), () => []).add(e);
  }
  return r;
}

/// En los sobrios, los tonos apagados de los alumnos.
List<Color> get _colores => C.sobrio ? C.alumnos : C.separadores;

Color _colorAsig(int i) => _colores[i % _colores.length];

class GraficaNotas extends StatelessWidget {
  const GraficaNotas({super.key, required this.notas});
  final List<Examen> notas;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      children: [
        for (final (i, e) in _porAsignatura(notas).entries.indexed) _fila(i, e.key, e.value),
      ],
    ),
  );

  Widget _fila(int i, String nombre, List<Examen> l) {
    final ultima = l.last.nota;
    final cambio = l.length > 1 ? ultima - l[l.length - 2].nota : null;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.renglon, width: 1.5))),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                Text('${l.length} ${l.length == 1 ? 'examen' : 'exámenes'}', style: TextStyle(fontSize: 11.5, color: C.suave)),
              ],
            ),
          ),
          Expanded(
            child: SizedBox(
              height: 58,
              child: CustomPaint(painter: _Lienzo(color: _colorAsig(i), notas: l)),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 40,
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

/// Las notas de una asignatura a lo largo del tiempo: la línea, un punto en
/// cada examen con su nota encima, la raya del 5 y el fondo de rojo a verde.
/// En alto solo el tramo de sus notas (al menos 4 puntos): si no, se ve plana.
class _Lienzo extends CustomPainter {
  _Lienzo({required this.color, required this.notas});
  final Color color;
  final List<Examen> notas;

  @override
  void paint(Canvas canvas, Size size) {
    if (notas.isEmpty) return;
    final dias = [for (final e in notas) fechaDe(e.fecha).millisecondsSinceEpoch / 864e5];
    var x0 = dias.reduce(min), x1 = dias.reduce(max);
    if (x1 - x0 < 1) {
      x0 -= 1;
      x1 += 1;
    }
    // Sitio a los lados y arriba para las notas escritas.
    const izq = 14.0, der = 14.0, arriba = 17.0, abajo = 4.0;
    final ancho = size.width - izq - der, alto = size.height - arriba - abajo;

    final ns = [for (final e in notas) e.nota.toDouble()];
    var lo = max(0.0, ns.reduce(min) - 1.5), hi = min(10.0, ns.reduce(max) + 1.5);
    if (hi - lo < 4) {
      hi = min(10.0, max(0.0, (hi + lo) / 2 - 2) + 4);
      lo = hi - 4;
    }
    double px(int i) => izq + (dias[i] - x0) / (x1 - x0) * ancho;
    double yv(num n) => arriba + (1 - (n - lo) / (hi - lo)) * alto;

    // Fondo: rojo (0) → amarillo (5) → verde (10), muy suave.
    canvas.drawRect(
      Rect.fromLTRB(0, arriba - 4, size.width, arriba + alto),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, yv(10)),
          Offset(0, yv(0)),
          [C.si.withValues(alpha: .30), (C.sobrio ? C.ambar : C.amarillo).withValues(alpha: .30), C.no.withValues(alpha: .30)],
          [0, .5, 1],
        ),
    );
    if (lo < 5 && 5 < hi) {
      final raya = Paint()
        ..color = (C.sobrio ? C.suave : C.tinta).withValues(alpha: .4)
        ..strokeWidth = 1.2;
      for (var x = 0.0; x < size.width; x += 7) {
        canvas.drawLine(Offset(x, yv(5)), Offset(min(x + 4, size.width), yv(5)), raya);
      }
    }

    final puntos = [for (final (i, e) in notas.indexed) Offset(px(i), yv(e.nota))];
    if (puntos.length > 1) {
      final camino = Path()..moveTo(puntos.first.dx, puntos.first.dy);
      for (final p in puntos.skip(1)) {
        camino.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        camino,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
    for (final (i, p) in puntos.indexed) {
      canvas.drawCircle(p, 3.6, Paint()..color = C.carta);
      canvas.drawCircle(
        p,
        3.6,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _texto(canvas, notaTexto(notas[i].nota), p + const Offset(0, -11.5));
    }
  }

  void _texto(Canvas c, String t, Offset o) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(fontFamily: F.mano, fontSize: 11.5, color: C.texto, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(o.dx - tp.width / 2, o.dy - tp.height / 2));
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
