// Lo que se ve de las actualizaciones: el aviso al abrir la app cuando hay
// una versión nueva, el puntito rojo en «Más» y la fila de Ajustes.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'actualizar.dart';
import 'estilo.dart';
import 'iconos.dart';
import 'piezas.dart';

String _megas(int bytes) =>
    bytes <= 0 ? '' : ' (${(bytes / 1024 / 1024).round()} MB)';

/// La hoja «Hay una versión nueva»: bajarla e instalarla, o luego.
Future<void> ofrecerActualizacion(BuildContext context) => hoja<void>(
  context,
  titulo: '✨ Hay una versión nueva',
  contenido: (ctx) => ListenableBuilder(
    listenable: actualizador,
    builder: (ctx, _) {
      final u = actualizador;
      final r = u.available;
      if (r == null) return const SizedBox.shrink();
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'La ${r.name} está lista${_megas(r.size)}. Se baja y Android te '
            'pregunta si la instalas encima. Los datos no se tocan: están en '
            'la nube.\n\nLa primera vez Android pide permiso para «instalar '
            'aplicaciones de esta fuente»: actívalo y vuelve atrás.',
            style: const TextStyle(fontSize: 14.5, height: 1.35),
          ),
          const SizedBox(height: 14),
          ..._estado(u, cerrar: () => Navigator.pop(ctx)),
        ],
      );
    },
  ),
);

List<Widget> _estado(Updater u, {VoidCallback? cerrar}) => switch (u.step) {
  UpdateStep.downloading => [
    LinearProgressIndicator(
      value: u.progress,
      minHeight: 10,
      color: C.azul,
      backgroundColor: C.papel,
      borderRadius: BorderRadius.circular(6),
    ),
    const SizedBox(height: 6),
    Text(
      u.progress == null
          ? 'Bajando…'
          : 'Bajando… ${(u.progress! * 100).floor()} %',
      textAlign: TextAlign.center,
      style: TextStyle(color: C.suave),
    ),
  ],
  UpdateStep.installing => [
    Text(
      'Abriendo el instalador…',
      textAlign: TextAlign.center,
      style: TextStyle(color: C.suave),
    ),
  ],
  UpdateStep.failed || UpdateStep.idle => [
    if (u.step == UpdateStep.failed)
      Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text(
          'No se pudo bajar. ¿Hay conexión? Prueba otra vez.',
          textAlign: TextAlign.center,
          style: TextStyle(color: C.no),
        ),
      ),
    BotonGrande(texto: '⬇️ Actualizar ahora', onTap: u.install),
    if (cerrar != null)
      BotonGrande(texto: 'Luego', color: C.carta, onTap: cerrar),
  ],
};

/// En Ajustes: qué versión hay y el botón que toque.
class EstadoActualizacion extends StatelessWidget {
  const EstadoActualizacion({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: actualizador,
    builder: (context, _) {
      final u = actualizador;
      if (!Updater.supported) {
        return Text(
          'Las actualizaciones automáticas son del móvil.',
          style: TextStyle(fontSize: 12.5, color: C.suave),
        );
      }
      final r = u.available;
      if (r != null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '✨ Hay una versión nueva: ${r.name}${_megas(r.size)}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ..._estado(u),
          ],
        );
      }
      return Row(
        children: [
          Expanded(
            child: Text(
              u.checking
                  ? 'Buscando versiones nuevas…'
                  : u.ocupado
                  ? 'GitHub pide esperar un rato. Se mirará solo más tarde.'
                  : u.checkFailed
                  ? 'No se pudo comprobar. ¿Hay conexión?'
                  : 'Tienes la última versión.',
              style: TextStyle(fontSize: 12.5, color: C.suave),
            ),
          ),
          BotonChico(texto: '🔄 Buscar', onTap: u.check),
        ],
      );
    },
  );
}

/// El puntito rojo que parpadea sobre un botón cuando hay versión nueva.
class PuntoRojo extends StatefulWidget {
  const PuntoRojo({super.key, required this.child});
  final Widget child;

  @override
  State<PuntoRojo> createState() => _PuntoRojoState();
}

class _PuntoRojoState extends State<PuntoRojo>
    with SingleTickerProviderStateMixin {
  late final _parpadeo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    lowerBound: .25,
  );

  @override
  void dispose() {
    _parpadeo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: actualizador,
    builder: (context, child) {
      final hay = actualizador.available != null;
      if (hay && !_parpadeo.isAnimating) {
        _parpadeo.repeat(reverse: true);
      } else if (!hay && _parpadeo.isAnimating) {
        _parpadeo.stop();
      }
      if (!hay) return child!;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          child!,
          Positioned(
            top: -3,
            right: -3,
            child: IgnorePointer(
              child: FadeTransition(
                opacity: _parpadeo,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5484D),
                    shape: BoxShape.circle,
                    border: Border.all(color: C.tinta, width: 1.5),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
    child: widget.child,
  );
}

/// El cartel amarillo de arriba, en todas las secciones, mientras haya una
/// versión nueva sin instalar. Al tocarlo, la hoja para instalarla.
class CartelVersion extends StatelessWidget {
  const CartelVersion({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: barrasMovil(papel: true),
    child: Material(
    // En los sobrios, ocre: del azul de la barra no se distinguiría.
    color: C.sobrio ? C.festivoFuerte : C.amarillo,
    child: InkWell(
      onTap: () => ofrecerActualizacion(context),
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: C.sobrio ? C.festivoFuerte : C.tinta, width: 2)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
            child: Row(
              children: [
                Icono('✨', tam: 20, color: C.texto),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Hay una versión nueva de la app',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: C.sobrio ? C.texto : C.sobreAmarillo,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: C.carta,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: C.tinta, width: 1.5),
                  ),
                  child: TextoIcono(
                    '⬇️ Actualizar',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: C.texto,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  ),
  );
}
