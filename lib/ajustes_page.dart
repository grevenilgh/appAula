// Ajustes: el nombre del profesor, los datos (en la nube; en el navegador, de
// ejemplo), traer los de la hoja de Google, los usuarios con acceso y «Acerca
// de» (versión y licencias de las letras).

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'actualizar_aviso.dart';
import 'arranque.dart';
import 'datos/aula.dart';
import 'datos/firebase.dart';
import 'estilo.dart';
import 'datos/fichero.dart';
import 'nube_ajustes.dart';
import 'iconos.dart';
import 'piezas.dart';
import 'tema_page.dart';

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
    // Traer, exportar y quién entra: solo el administrador (en el navegador,
    // con datos de ejemplo, no hay nube y exportar se deja).
    final enNube = nubeAula != null;
    return ListenableBuilder(
      listenable: Listenable.merge([aula, administrador]),
      builder: (context, _) {
        final admin = !enNube || administrador.value;
        const soloAdmin = 'Solo lo hace el administrador.';
        return Column(
          children: [
            Cabecera(
              titulo: 'Ajustes',
              sub: 'tu nombre, el tema y los datos',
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
                    ),
                    const TituloSeccion('Tema'),
                    const SelectorTema(),
                    const TituloSeccion('Datos'),
                    if (nubeAula == null)
                      _Fila(
                        icono: '🧪',
                        titulo: 'Datos de prueba',
                        sub: (ficheroAula?.guarda ?? false)
                            ? 'Empezó con alumnos inventados. Lo que cambies se guarda en este móvil, solo aquí. '
                                  'Toca para borrarlo todo y volver a los datos de ejemplo.'
                            : 'En el navegador son datos de ejemplo y no se guarda nada al cerrar.',
                        onTap: (ficheroAula?.guarda ?? false)
                            ? () => _volverAlEjemplo(context)
                            : null,
                        indice: 1,
                      )
                    else
                      _Fila(
                        icono: '☁️',
                        titulo: 'En la nube',
                        sub:
                            'Los datos se guardan solos en Firebase y los dos móviles ven lo mismo. '
                            'Sin conexión se sigue trabajando y se manda al volver.\n'
                            'Cuenta: ${correoActual ?? '—'} · toca para cerrar la sesión.',
                        onTap: () => cerrarSesion(context),
                        indice: 1,
                      ),
                    _Fila(
                      icono: '📥',
                      titulo: 'Traer mis datos de la hoja de Google',
                      sub: !enNube
                          ? 'Solo en el móvil, con la nube'
                          : !admin
                          ? soloAdmin
                          : 'En la hoja: Archivo → Descargar → Microsoft Excel. Luego elige ese fichero aquí. '
                                'Sustituye todo lo que hay.',
                      onTap: enNube && admin
                          ? () => traerDeLaHoja(context, aula)
                          : null,
                      indice: 2,
                      pronto: !enNube || !admin,
                    ),
                    _Fila(
                      icono: '📤',
                      titulo: 'Exportar a Excel',
                      sub: admin
                          ? 'Una copia de todo, con las mismas pestañas que la hoja de Google. '
                                'Guárdala en Drive o mándala por correo.'
                          : soloAdmin,
                      onTap: admin ? () => exportarExcel(context, aula) : null,
                      indice: 3,
                      pronto: !admin,
                    ),
                    const TituloSeccion('Quién puede entrar'),
                    _Fila(
                      icono: '🔐',
                      titulo: 'Usuarios con acceso',
                      sub: admin
                          ? 'Los correos de Google que pueden usar la app con estos datos'
                          : 'Los correos de Google que pueden usar la app. Solo el administrador los cambia.',
                      onTap: enNube ? () => usuariosConAcceso(context) : null,
                      indice: 4,
                      pronto: !enNube,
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
                              'Letra: Nunito. Iconos: Noto Emoji (SIL Open Font License).',
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(4, 10, 4, 0),
                      child: EstadoActualizacion(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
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
    this.pronto = false,
  });
  final String icono, titulo, sub;
  final int indice;
  final VoidCallback? onTap;
  final bool pronto;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Opacity(
      opacity: pronto ? .55 : 1,
      child: Pegatina(
        indice: indice,
        child: Row(
          children: [
            SizedBox(
              width: 38,
              child: Center(
                child: Icono(icono),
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
                    style: TextStyle(fontSize: 12.5, color: C.suave),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Text('›', style: TextStyle(fontSize: 24, color: C.suave)),
          ],
        ),
      ),
    ),
  );
}
