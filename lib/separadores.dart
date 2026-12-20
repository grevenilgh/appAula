// Pestañas con forma de separador de archivador, para partir una pantalla
// larga (Exámenes, la ficha del alumno) en hojas. Tres diseños para elegir
// (?sep=0..2 en el navegador):
//  0 · Carpeta: pestañas de carpeta; la elegida, blanca y pegada a la hoja.
//  1 · Cartulinas: separadores de colores; la elegida sube y se ve entera.
//  2 · Índice: separadores al borde derecho, como un archivador por el canto.

import 'package:flutter/material.dart';

import 'estilo.dart';

/// El diseño elegido (ver arriba).
int estiloSeparador = 0;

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
    required this.hojas,
    this.inicial = 0,
  });
  final List<Pestana> pestanas;

  /// Una por pestaña (normalmente una lista con desplazamiento).
  final List<Widget> hojas;
  final int inicial;

  @override
  State<Separadores> createState() => _SeparadoresState();
}

class _SeparadoresState extends State<Separadores> {
  late int actual = (pestanaDeCaptura ?? widget.inicial).clamp(0, widget.pestanas.length - 1);

  Color _color(int i) => coloresSeparador[i % coloresSeparador.length];

  void _elegir(int i) => setState(() => actual = i);

  @override
  Widget build(BuildContext context) {
    final hoja = KeyedSubtree(key: ValueKey(actual), child: widget.hojas[actual]);
    return switch (estiloSeparador) {
      1 => _cartulinas(hoja),
      2 => _indice(hoja),
      _ => _carpeta(hoja),
    };
  }

  Widget _cuenta(int? n, {required Color fondo, required Color texto}) => (n ?? 0) == 0
      ? const SizedBox.shrink()
      : Container(
          margin: const EdgeInsets.only(left: 5),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(9)),
          child: Text('$n', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: texto)),
        );

  // ───── 0 · Carpeta ─────

  Widget _carpeta(Widget hoja) {
    final color = _color(actual);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
          child: SizedBox(
            height: 44,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, p) in widget.pestanas.indexed)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _elegir(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        height: i == actual ? 44 : 36,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i == actual ? Colors.white : C.campo,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                          border: Border(
                            top: BorderSide(color: i == actual ? color : C.campoBorde, width: i == actual ? 4 : 1.5),
                            left: BorderSide(color: i == actual ? C.tinta : C.campoBorde, width: 1.5),
                            right: BorderSide(color: i == actual ? C.tinta : C.campoBorde, width: 1.5),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('${p.icono} ${p.texto}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: i == actual ? C.texto : C.suave,
                                  )),
                              _cuenta(p.cuenta, fondo: i == actual ? color : C.campoBorde, texto: Colors.white),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        // El borde de la hoja: la pestaña elegida no lo tiene (está pegada).
        Container(height: 1.5, color: C.tinta),
        Expanded(child: hoja),
      ],
    );
  }

  // ───── 1 · Cartulinas ─────

  Widget _cartulinas(Widget hoja) {
    final color = _color(actual);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
          child: SizedBox(
            height: 46,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, p) in widget.pestanas.indexed)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _elegir(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        // Escalonadas, como los separadores de cartulina.
                        height: i == actual ? 46 : 32.0 + 4 * (widget.pestanas.length - i),
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i == actual ? _color(i) : _color(i).withValues(alpha: .28),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                          border: Border.all(color: C.tinta, width: i == actual ? 1.8 : 1.2),
                          boxShadow: i == actual
                              ? const [BoxShadow(color: C.sombra, offset: Offset(2, -1))]
                              : null,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('${p.icono} ${p.texto}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                      color: i == actual ? Colors.white : C.texto,
                                    )),
                                _cuenta(p.cuenta,
                                    fondo: i == actual ? Colors.white : _color(i),
                                    texto: i == actual ? _color(i) : Colors.white),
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
        // La cartulina elegida asoma por arriba de la hoja.
        Container(
          height: 7,
          decoration: BoxDecoration(
            color: color,
            border: const Border.symmetric(horizontal: BorderSide(color: C.tinta, width: 1.5)),
          ),
        ),
        Expanded(child: hoja),
      ],
    );
  }

  // ───── 2 · Índice al borde ─────

  Widget _indice(Widget hoja) {
    final color = _color(actual);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(right: BorderSide(color: color, width: 5)),
            ),
            child: hoja,
          ),
        ),
        SizedBox(
          width: 42,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              for (final (i, p) in widget.pestanas.indexed)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _elegir(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    margin: EdgeInsets.only(bottom: 6, left: i == actual ? 0 : 6),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: i == actual ? _color(i) : _color(i).withValues(alpha: .25),
                      borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
                      border: Border.all(color: C.tinta, width: i == actual ? 1.8 : 1.2),
                    ),
                    child: Column(
                      children: [
                        Text(p.icono, style: const TextStyle(fontSize: 17)),
                        const SizedBox(height: 6),
                        RotatedBox(
                          quarterTurns: 1,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(p.texto,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13.5,
                                    color: i == actual ? Colors.white : C.texto,
                                  )),
                              _cuenta(p.cuenta,
                                  fondo: i == actual ? Colors.white : _color(i),
                                  texto: i == actual ? _color(i) : Colors.white),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
