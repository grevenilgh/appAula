// Pestañas con forma de separador de cartulina (como los de archivador), para
// partir una pantalla larga en hojas: Exámenes, la ficha del alumno, Pagos,
// Informes. La elegida es más grande, de su color entero y se une a la hoja
// con una franja de ese color; las demás, más pequeñas y pálidas.

import 'package:flutter/material.dart';

import 'estilo.dart';

/// Solo para capturas (?pest=n en el navegador): la pestaña que sale abierta.
int? pestanaDeCaptura;

/// Los colores de las cartulinas, en orden.
const coloresSeparador = [
  Color(0xFF1F5FA8), // azul
  Color(0xFF2E9E5B), // verde
  Color(0xFFE8A400), // amarillo
  Color(0xFFD9534F), // rojo
  Color(0xFF7B55B8), // morado
];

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

  Color _color(int i) => coloresSeparador[i % coloresSeparador.length];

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

  @override
  Widget build(BuildContext context) {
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
                          boxShadow: i == actual ? const [BoxShadow(color: C.sombra, offset: Offset(2, -1))] : null,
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
            border: const Border.symmetric(horizontal: BorderSide(color: C.tinta, width: 1.5)),
          ),
        ),
        Expanded(child: KeyedSubtree(key: ValueKey(actual), child: widget.hoja(actual))),
      ],
    );
  }
}
