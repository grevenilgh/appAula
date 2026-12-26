// El selector de tema de Ajustes: una muestra pequeña de cada uno (con sus
// colores de verdad); al tocarla, la app cambia al momento.

import 'package:flutter/material.dart';

import 'estilo.dart';
import 'preferencias.dart';

class SelectorTema extends StatelessWidget {
  const SelectorTema({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, t) in TemaApp.values.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: _muestra(t)),
        ],
      ],
    ),
  );

  Widget _muestra(TemaApp t) {
    final elegido = t == temaElegido.value;
    return Semantics(
      button: true,
      selected: elegido,
      label: 'Tema ${t.nombre}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => elegirTema(t),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: elegido ? C.azul : C.campoBorde,
                  width: elegido ? 3 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: _Mini(paletas[t]!),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '${elegido ? '✓ ' : ''}${t.nombre}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: elegido ? C.azul : C.texto,
              ),
            ),
            Text(
              t.descripcion,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, height: 1.2, color: C.suave),
            ),
          ],
        ),
      ),
    );
  }
}

/// La app en pequeño con los colores de una paleta.
class _Mini extends StatelessWidget {
  const _Mini(this.p);
  final Paleta p;

  @override
  Widget build(BuildContext context) {
    Widget raya(double ancho, Color c, [double alto = 5]) => Container(
      width: ancho,
      height: alto,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(3),
      ),
    );
    Widget tarjeta(Color boton, Color circulo) => Container(
      margin: const EdgeInsets.fromLTRB(6, 0, 6, 5),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: p.carta,
        borderRadius: BorderRadius.circular(p.radio / 2),
        border: Border.all(color: p.tinta),
      ),
      child: Row(
        children: [
          Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(color: circulo, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: raya(26, p.texto, 4),
            ),
          ),
          raya(18, boton, 9),
        ],
      ),
    );
    return Container(
      height: 118,
      color: p.papel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 17,
            color: p.barra,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.centerLeft,
            child: raya(34, p.barraTexto, 4),
          ),
          if (p.sobrio)
            Padding(
              padding: const EdgeInsets.fromLTRB(7, 8, 7, 8),
              child: raya(44, p.texto, 7),
            )
          else
            Container(
              height: 17,
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(5, 3, 5, 3),
              padding: const EdgeInsets.only(left: 6),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: p.azul,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: p.tinta),
              ),
              child: raya(34, Colors.white, 6),
            ),
          tarjeta(p.si, p.sobrio ? p.avatar : p.alumnos[0]),
          tarjeta(p.amarillo, p.sobrio ? p.avatar : p.alumnos[1]),
        ],
      ),
    );
  }
}
