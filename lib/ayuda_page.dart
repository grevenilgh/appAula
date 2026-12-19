// Pantalla Ayuda: la guía de uso, en apartados plegables. El texto vive en
// lib/datos/ayuda.dart (y de ahí sale también docs/FUNCIONAL.md).

import 'package:flutter/material.dart';

import 'datos/ayuda.dart';
import 'estilo.dart';
import 'piezas.dart';

class AyudaPage extends StatelessWidget {
  const AyudaPage({super.key, this.onVolver});
  final VoidCallback? onVolver;

  /// Texto con **negritas**.
  static Widget _texto(String t, {double tam = 14}) {
    final partes = t.split('**');
    return Text.rich(
      TextSpan(
        style: TextStyle(fontSize: tam, height: 1.4, color: C.texto),
        children: [
          for (final (i, p) in partes.indexed)
            TextSpan(text: p, style: i.isOdd ? const TextStyle(fontWeight: FontWeight.w800) : null),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Cabecera(titulo: 'Ayuda', sub: 'qué hace cada pantalla', profesor: '', onVolver: onVolver),
      Expanded(
        child: Papel(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Text(
                  'Toca cada apartado para abrirlo. Lo del dinero está en «Pagos y cómo se calcula la facturación».',
                  style: TextStyle(fontSize: 12.5, color: C.suave),
                ),
              ),
              for (final (i, (titulo, lineas)) in ayuda.indexed)
                Pegatina(
                  indice: i,
                  cinta: i == 0 ? C.cintas[0] : null,
                  padding: const EdgeInsets.fromLTRB(6, 2, 6, 2),
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      initiallyExpanded: i == 0,
                      tilePadding: const EdgeInsets.symmetric(horizontal: 8),
                      childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      title: Text(
                        titulo,
                        style: const TextStyle(fontFamily: F.mano, fontWeight: FontWeight.w700, fontSize: 18, color: C.azul),
                      ),
                      children: [
                        for (final l in lineas)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: l.startsWith('- ')
                                ? Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.only(top: 1, right: 6),
                                        child: Text('•', style: TextStyle(fontSize: 15, color: C.azul, fontWeight: FontWeight.w800)),
                                      ),
                                      Expanded(child: _texto(l.substring(2), tam: 13.5)),
                                    ],
                                  )
                                : _texto(l),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}
