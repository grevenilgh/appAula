// Ajustes. De momento: el nombre del profesor, el estado de los datos (aún de
// ejemplo, en el móvil), los usuarios con acceso y la copia (llegan con
// Firebase) y «Acerca de» (versión y licencias de las letras).

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'datos/aula.dart';
import 'estilo.dart';
import 'datos/fichero.dart';
import 'piezas.dart';

class AjustesPage extends StatelessWidget {
  const AjustesPage({super.key, required this.aula, this.onVolver});
  final Aula aula;
  final VoidCallback? onVolver;

  Future<void> _cambiarNombre(BuildContext context) async {
    final c = TextEditingController(text: aula.profesor?.nombre ?? '');
    await hoja<void>(
      context,
      titulo: 'Tu nombre',
      contenido: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Campo(
            etiqueta: 'Como sale arriba y en los informes',
            controller: c,
            autofocus: true,
            mayusculas: TextCapitalization.words,
          ),
          BotonGrande(
            texto: '💾 Guardar',
            onTap: () {
              aula.renombrarProfesor(c.text);
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
    c.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: aula,
      builder: (context, _) => Column(
        children: [
          Cabecera(
            titulo: 'Ajustes',
            sub: 'tu nombre, los datos y quién entra',
            profesor: aula.profesor?.nombre ?? '',
            onVolver: onVolver,
          ),
          Expanded(
            child: Papel(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
                children: [
                  const TituloSeccion('Profesor'),
                  _Fila(
                    icono: '🧑‍🏫',
                    titulo: aula.profesor?.nombre ?? '—',
                    sub: 'Toca para cambiar tu nombre',
                    onTap: () => _cambiarNombre(context),
                    indice: 0,
                    cinta: C.cintas[0],
                  ),
                  const TituloSeccion('Datos'),
                  _Fila(
                    icono: '🧪',
                    titulo: 'Datos de prueba',
                    sub: (ficheroAula?.guarda ?? false)
                        ? 'Empezó con alumnos inventados. Lo que cambies se guarda en este móvil, solo aquí. '
                              'Toca para borrarlo todo y volver a los datos de ejemplo.'
                        : 'En el navegador no se guarda nada al cerrar. '
                              'Cuando conectemos Firebase, los datos serán los vuestros y se compartirán.',
                    onTap: (ficheroAula?.guarda ?? false)
                        ? () => _volverAlEjemplo(context)
                        : null,
                    indice: 1,
                  ),
                  const _Fila(
                    icono: '📥',
                    titulo: 'Traer mis datos de la hoja de Google',
                    sub: 'Pasa todo lo de la app actual a la nueva · llega con Firebase',
                    indice: 2,
                    pronto: true,
                  ),
                  const _Fila(
                    icono: '📤',
                    titulo: 'Exportar a Excel / Google Sheets',
                    sub: 'Una copia de todo en una hoja de cálculo · llega con Firebase',
                    indice: 3,
                    pronto: true,
                  ),
                  const TituloSeccion('Quién puede entrar'),
                  const _Fila(
                    icono: '🔐',
                    titulo: 'Usuarios con acceso',
                    sub: 'Los correos de Google que pueden usar la app con estos datos · llega con Firebase',
                    indice: 4,
                    pronto: true,
                  ),
                  const TituloSeccion('Acerca de'),
                  FutureBuilder<PackageInfo>(
                    future: PackageInfo.fromPlatform(),
                    builder: (context, v) => _Fila(
                      icono: '📐',
                      titulo: 'Aula de estudio',
                      sub:
                          'Versión ${v.data?.version ?? '…'}'
                          '${(v.data?.buildNumber ?? '').isEmpty ? '' : ' (${v.data!.buildNumber})'}'
                          ' · Toca para ver las licencias',
                      indice: 5,
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: 'Aula de estudio',
                        applicationVersion: v.data?.version,
                        applicationLegalese:
                            'Letras: Kalam y Nunito (SIL Open Font License).',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _volverAlEjemplo(BuildContext context) async {
  final aula = AulaScope.maybeOf(context)!;
  if (!await confirmar(
    context,
    '¿Borrar todo lo que has apuntado en este móvil y volver a los datos de ejemplo? No se puede deshacer.',
    si: 'Sí, borrar',
  )) {
    return;
  }
  await ficheroAula?.volverAlEjemplo(aula);
  if (context.mounted) aviso(context, '🧪 Vuelta a los datos de ejemplo');
}

class _Fila extends StatelessWidget {
  const _Fila({
    required this.icono,
    required this.titulo,
    required this.sub,
    required this.indice,
    this.onTap,
    this.cinta,
    this.pronto = false,
  });
  final String icono, titulo, sub;
  final int indice;
  final VoidCallback? onTap;
  final Color? cinta;
  final bool pronto;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Opacity(
      opacity: pronto ? .55 : 1,
      child: Pegatina(
        indice: indice,
        cinta: cinta,
        child: Row(
          children: [
            SizedBox(
              width: 38,
              child: Center(
                child: Text(icono, style: const TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontFamily: F.mano,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    sub,
                    style: const TextStyle(fontSize: 12.5, color: C.suave),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Text('›', style: TextStyle(fontSize: 24, color: C.suave)),
          ],
        ),
      ),
    ),
  );
}
