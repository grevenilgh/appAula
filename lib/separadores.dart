// Pestañas con forma de separador de cartulina (como los de archivador), para
// partir una pantalla larga en hojas: Exámenes, la ficha del alumno, Pagos,
// Informes. La elegida es más grande, de su color entero y se une a la hoja
// con una franja de ese color; las demás, más pequeñas y pálidas.

import 'package:flutter/material.dart';

import 'estilo.dart';

/// Solo para capturas (?pest=n en el navegador): la pestaña que sale abierta.
int? pestanaDeCaptura;

class Pestana {
  const Pestana(this.icono, this.texto, {this.cuenta});
  final String icono, texto;

  /// Un número pequeño al lado (p. ej. cuántos sin nota). Nada si es null o 0.
  final int? cuenta;
}

/// Las pestañas y, debajo, la hoja elegida.
class Separadores extends StatefulWidget {
  const Separadores({
    super.key,
    required this.pestanas,
    required this.hoja,
    this.inicial = 0,
    this.actual,
    this.onCambio,
  });
  final List<Pestana> pestanas;

  /// La hoja de la pestaña i (normalmente una lista con desplazamiento).
  final Widget Function(int i) hoja;
  final int inicial;

  /// Si la pantalla quiere llevar ella la pestaña elegida (p. ej. porque la
  /// cabecera cambia con ella): cuál es y qué hacer al tocar otra.
  final int? actual;
  final ValueChanged<int>? onCambio;

  @override
  State<Separadores> createState() => _SeparadoresState();
}

class _SeparadoresState extends State<Separadores> {
  late int _propia = (pestanaDeCaptura ?? widget.inicial).clamp(0, widget.pestanas.length - 1);

  int get actual => widget.actual ?? _propia;

  Color _color(int i) => C.separadores[i % C.separadores.length];

  void _elegir(int i) {
    if (widget.onCambio != null) {
      widget.onCambio!(i);
    } else {
      setState(() => _propia = i);
    }
  }

  Widget _cuenta(int? n, {required Color fondo, required Color texto}) => (n ?? 0) == 0
      ? const SizedBox.shrink()
      : Container(
          margin: const EdgeInsets.only(left: 5),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(9)),
          child: Text('$n', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: texto)),
        );

  /// En Lila: fichas rellenas, la elegida en morado y las demás en rosa.
  Widget _fichas() => Container(
    margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.amarillo, width: 3))),
    child: Row(
      children: [
        for (final (i, p) in widget.pestanas.indexed) ...[
          if (i > 0) const SizedBox(width: 7),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _elegir(i),
              child: Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == actual ? C.amarillo : const Color(0xFFF6E3EE),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      Text(
                        p.texto,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: i == actual ? C.sobre : const Color(0xFF8C3565),
                        ),
                      ),
                      _cuenta(
                        p.cuenta,
                        fondo: i == actual ? C.sobre : const Color(0xFF8C3565),
                        texto: i == actual ? C.amarillo : C.sobre,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  /// En Oficina y Noche: los nombres en fila, subrayado el elegido.
  Widget _sobrias() => Container(
    margin: const EdgeInsets.fromLTRB(14, 4, 14, 0),
    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.tinta, width: 1.5))),
    child: Row(
      children: [
        for (final (i, p) in widget.pestanas.indexed)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _elegir(i),
              child: Container(
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: i == actual ? C.azul : Colors.transparent, width: 3)),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      Text(
                        p.texto,
                        style: TextStyle(
                          fontWeight: i == actual ? FontWeight.w800 : FontWeight.w700,
                          fontSize: 14.5,
                          color: i == actual ? C.azul : C.suave,
                        ),
                      ),
                      _cuenta(p.cuenta, fondo: C.azulSuave, texto: C.azul),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (C.sobrio) {
      return Column(
        children: [
          C.vivo ? _fichas() : _sobrias(),
          Expanded(child: KeyedSubtree(key: ValueKey(actual), child: widget.hoja(actual))),
        ],
      );
    }
    final color = _color(actual);
    final n = widget.pestanas.length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
          child: SizedBox(
            height: 50,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, p) in widget.pestanas.indexed)
                  Expanded(
                    // La elegida, algo más ancha.
                    flex: i == actual ? 13 : 10,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _elegir(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        // La elegida, alta; las demás, bajas y algo escalonadas
                        // como los separadores de cartulina.
                        height: i == actual ? 50 : 30.0 + 2.5 * (n - i),
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i == actual ? _color(i) : _color(i).withValues(alpha: .25),
                          borderRadius: BorderRadius.vertical(top: Radius.circular(i == actual ? 11 : 8)),
                          border: Border.all(color: C.tinta, width: i == actual ? 2 : 1.2),
                          boxShadow: i == actual ? [BoxShadow(color: C.sombra, offset: Offset(2, -1))] : null,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${p.icono} ${p.texto}',
                                  style: TextStyle(
                                    fontWeight: i == actual ? FontWeight.w900 : FontWeight.w800,
                                    fontSize: i == actual ? 15.5 : 12.5,
                                    color: i == actual ? Colors.white : C.texto.withValues(alpha: .8),
                                  ),
                                ),
                                _cuenta(
                                  p.cuenta,
                                  fondo: i == actual ? Colors.white : _color(i),
                                  texto: i == actual ? _color(i) : Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        // La cartulina elegida asoma por encima de la hoja.
        Container(
          height: 7,
          decoration: BoxDecoration(
            color: color,
            border: Border.symmetric(horizontal: BorderSide(color: C.tinta, width: 1.5)),
          ),
        ),
        Expanded(child: KeyedSubtree(key: ValueKey(actual), child: widget.hoja(actual))),
      ],
    );
  }
}
