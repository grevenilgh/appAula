// Sección «Más»: lo que no cabe en la barra de abajo (Informes,
// Festivos, Ayuda, Ajustes). Cada una se abre encima, con «‹ Volver».

import 'package:flutter/material.dart';

import 'actualizar_aviso.dart';
import 'datos/aula.dart';
import 'estilo.dart';
import 'ajustes_page.dart';
import 'ayuda_page.dart';
import 'festivos_page.dart';
import 'informes_page.dart';
import 'piezas.dart';

class MasPage extends StatelessWidget {
  const MasPage({super.key, required this.aula, required this.hoy});
  final Aula aula;
  final DateTime hoy;

  void _abrir(BuildContext context, Widget Function(VoidCallback volver) pagina) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (c) => PaginaEncima(child: pagina(() => Navigator.pop(c))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final opciones = [
      ('📨', 'Informes', 'Para los padres y de facturación, por WhatsApp',
          () => _abrir(context, (v) => InformesPage(aula: aula, hoy: hoy, onVolver: v))),
      ('🎉', 'Festivos del curso', 'Los días sin clase de todo el curso',
          () => _abrir(context, (v) => FestivosPage(aula: aula, hoy: hoy, onVolver: v))),
      ('❔', 'Ayuda', 'Qué hace cada pantalla y cómo se calcula lo que paga cada uno',
          () => _abrir(context, (v) => AyudaPage(onVolver: v))),
      ('⚙️', 'Ajustes', 'Tu nombre, los datos y quién puede entrar',
          () => _abrir(context, (v) => AjustesPage(aula: aula, onVolver: v))),
    ];
    return Column(
      children: [
        Cabecera(titulo: 'Más', sub: 'el resto de la app', profesor: aula.profesor?.nombre ?? ''),
        Expanded(
          child: Papel(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
              children: [
                for (final (i, (icono, titulo, sub, onTap)) in opciones.indexed)
                  GestureDetector(
                    onTap: onTap,
                    behavior: HitTestBehavior.opaque,
                    child: Opacity(
                      opacity: 1,
                      child: Pegatina(
                        indice: i,
                        cinta: i == 0 ? C.cintas[0] : null,
                        child: Row(
                          children: [
                            SizedBox(
                              width: 40,
                              child: Center(
                                child: i == opciones.length - 1
                                    ? PuntoRojo(child: Text(icono, style: const TextStyle(fontSize: 28)))
                                    : Text(icono, style: const TextStyle(fontSize: 28)),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    titulo,
                                    style: const TextStyle(fontFamily: F.mano, fontWeight: FontWeight.w700, fontSize: 19, height: 1.15),
                                  ),
                                  Text(
                                    sub,
                                    style: const TextStyle(fontSize: 12.5, color: C.suave),
                                  ),
                                ],
                              ),
                            ),
                            const Text('›', style: TextStyle(fontSize: 26, color: C.suave)),
                          ],
                        ),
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
}
