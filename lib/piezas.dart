// Piezas comunes con el estilo puesto: tarjeta-pegatina con cinta, títulos
// de sección con subrayado de rotulador, círculo del alumno, botones, logo,
// cabecera azul, hoja desde abajo y aviso.


import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'datos/aula.dart';
import 'estilo.dart';
import 'iconos.dart';

/// Tarjeta con borde de tinta y sombra dura. (Recta y sin cinta adhesiva: el
/// usuario quitó la cinta el 2026-12-21 y la inclinación el 2026-12-26.)
class Pegatina extends StatelessWidget {
  const Pegatina({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(14, 12, 14, 12),
    this.fondo,
  });
  final Widget child;
  final EdgeInsets padding;

  /// Si no se da, el de las tarjetas.
  final Color? fondo;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: C.sobrio ? 9 : 12),
      padding: padding,
      decoration: BoxDecoration(
        color: fondo ?? C.carta,
        borderRadius: BorderRadius.circular(C.radio),
        border: Border.all(color: C.tinta, width: C.sobrio ? 1 : 1.5),
        boxShadow: C.plano
            ? null
            : C.vivo
            ? [
                BoxShadow(
                  color: C.sombra,
                  offset: const Offset(0, 2),
                  blurRadius: 7,
                ),
              ]
            : [BoxShadow(color: C.sombra, offset: const Offset(2, 3))],
      ),
      child: child,
    );
  }
}

/// Título de sección a mano, con subrayado amarillo de rotulador.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextoIcono(
          texto,
          style: TextStyle(
            fontFamily: F.mano,
            fontWeight: FontWeight.w700,
            fontSize: C.sobrio ? 18 : 21,
            height: 1.1,
            color: C.sobrio ? C.texto : C.azul,
          ),
        ),
        if (!C.sobrio)
          Container(
            width: 74,
            height: 7,
            decoration: BoxDecoration(
              color: C.amarillo.withValues(alpha: .85),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    ),
  );
}

/// Círculo con las iniciales del alumno, borde blanco.
class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.iniciales,
    required this.color,
    this.tam = 42,
  });
  final String iniciales;
  final Color color;
  final double tam;

  @override
  Widget build(BuildContext context) => Container(
    width: tam,
    height: tam,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      // En Oficina y Noche, todos iguales: el color no dice nada.
      color: C.plano ? C.avatar : color,
      shape: BoxShape.circle,
      border: C.sobrio ? null : Border.all(color: Colors.white, width: 2.5),
      boxShadow: C.sobrio
          ? null
          : const [
              BoxShadow(
                color: Color(0x4D1F3B60),
                blurRadius: 5,
                offset: Offset(0, 2),
              ),
            ],
    ),
    child: Text(
      iniciales,
      style: TextStyle(
        color: C.plano ? C.avatarTexto : Colors.white,
        fontWeight: FontWeight.w800,
        fontSize: tam * .36,
      ),
    ),
  );
}

/// Botón redondo tipo pegatina. `activo` = relleno del color.
class BotonMarca extends StatelessWidget {
  const BotonMarca({
    super.key,
    required this.texto,
    required this.color,
    required this.fondo,
    required this.borde,
    required this.activo,
    required this.onTap,
  });
  final String texto;
  final Color color, fondo, borde;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Sobrio: relleno si está marcado o es el botón principal; si no, solo
    // el contorno en gris.
    final lleno = activo || fondo == C.amarillo;
    final relleno = activo
        ? color
        : (C.sobrio && !lleno ? C.carta : fondo);
    final linea = activo
        ? color
        : !C.sobrio
        ? borde
        : (lleno ? fondo : C.campoBorde);
    final letra = activo
        ? C.sobre
        : (C.sobrio && !lleno ? C.suave : color);
    return GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: relleno,
        borderRadius: BorderRadius.circular(C.sobrio ? C.radio : 20),
        border: Border.all(color: linea, width: C.sobrio ? 1 : 2),
        boxShadow: C.sobrio
            ? null
            : const [
                BoxShadow(color: Color(0x401F3B60), offset: Offset(1.5, 2)),
              ],
      ),
      // Centrado si le dan ancho; si no, del tamaño del texto (no a lo ancho).
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: TextoIcono(
          texto,
          style: TextStyle(
            color: letra,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ),
    ),
  );
  }
}

/// Etiqueta de aviso amarilla («📝 Examen de Inglés mañana»).
class Aviso extends StatelessWidget {
  const Aviso(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: C.avisoFondo,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      texto,
      style: TextStyle(
        color: C.avisoTexto,
        fontWeight: FontWeight.w700,
        fontSize: 12.5,
      ),
    ),
  );
}

/// Borde discontinuo (para los campos de escribir).
class BordeDiscontinuo extends StatelessWidget {
  const BordeDiscontinuo({
    super.key,
    required this.child,
    this.color,
    this.radio = 10,
    this.fondo,
  });
  final Widget child;
  final Color? color;
  final double radio;
  final Color? fondo;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(
        // En los sobrios, el campo es liso, sin borde.
        painter: _Discontinuo(
          color ?? (C.sobrio ? Colors.transparent : C.campoBorde),
          C.sobrio ? C.radio - 2 : radio,
          fondo ?? C.campo,
        ),
        child: child,
      );
}

class _Discontinuo extends CustomPainter {
  _Discontinuo(this.color, this.radio, this.fondo);
  final Color color, fondo;
  final double radio;

  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(
      (Offset.zero & s).deflate(.75),
      Radius.circular(radio),
    );
    canvas.drawRRect(r, Paint()..color = fondo);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in (Path()..addRRect(r)).computeMetrics()) {
      for (double d = 0; d < m.length; d += 8) {
        canvas.drawPath(m.extractPath(d, d + 4.5), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Discontinuo old) =>
      old.color != color || old.fondo != fondo;
}

/// La escuadra del logo del aula (aproximada: en la app de verdad irá el logo).
class Logo extends StatelessWidget {
  const Logo({super.key, this.tam = 38, this.color = Colors.white});
  final double tam;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(
        size: Size.square(tam),
        painter: _Escuadra(color, C.sobrio ? color : C.amarillo),
      );
}

class _Escuadra extends CustomPainter {
  _Escuadra(this.color, this.raya);
  final Color color, raya;

  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 100;
    final tri = Path()
      ..moveTo(8 * k, 78 * k)
      ..lineTo(74 * k, 8 * k)
      ..lineTo(74 * k, 78 * k)
      ..close()
      ..moveTo(44 * k, 66 * k)
      ..lineTo(64 * k, 66 * k)
      ..lineTo(64 * k, 44 * k)
      ..close();
    tri.fillType = PathFillType.evenOdd;
    canvas.drawPath(tri, Paint()..color = color);
    final linea = Paint()
      ..strokeCap = StrokeCap.round
      ..color = color
      ..strokeWidth = 8 * k;
    canvas.drawLine(Offset(74 * k, 78 * k), Offset(92 * k, 78 * k), linea);
    canvas.drawLine(
      Offset(20 * k, 90 * k),
      Offset(84 * k, 90 * k),
      linea
        ..color = raya
        ..strokeWidth = 3 * k,
    );
  }

  @override
  bool shouldRepaint(_Escuadra old) =>
      old.color != color || old.raya != raya;
}

/// La cabecera de todas las pantallas: la barra de la app (logo, profesor y
/// curso) y, aparte, la de la página: título y, si se pasan, flechas para ir
/// atrás y adelante. En Cuaderno, un bloque azul (la eligió el usuario el
/// 2026-12-20); en los temas sobrios, el título sobre el fondo.
class Cabecera extends StatelessWidget {
  const Cabecera({
    super.key,
    required this.titulo,
    required this.sub,
    required this.profesor,
    this.onAtras,
    this.onAdelante,
    this.onTitulo,
    this.onVolver,
    this.accion,
  });
  final String titulo, sub, profesor;
  final VoidCallback? onAtras, onAdelante, onTitulo;

  /// Si se da, sale «‹ Volver» encima del título.
  final VoidCallback? onVolver;

  /// Botón a la derecha del título (p. ej. «✏️ Editar»).
  final Widget? accion;

  static LinearGradient get _degradado => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [C.azulClaro, C.azulOscuro],
  );

  /// La barra de la app: logo, «Aula de estudio», profesor y curso, y el
  /// círculo amarillo.
  Widget _barraApp(BuildContext context) {
    final aula = AulaScope.maybeOf(context);
    final nombre = aula?.profesor?.nombre ?? profesor;
    final linea = aula == null
        ? nombre
        : '$nombre · curso ${etiquetaCurso(aula.curso)}${aula.soloLectura ? ' · solo consulta' : ''}';
    return Row(
      children: [
        Logo(tam: 32, color: C.barraTexto),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Aula de estudio',
                style: TextStyle(
                  fontFamily: F.mano,
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                  height: 1.05,
                  color: C.barraTexto,
                ),
              ),
              Text(
                linea,
                style: TextStyle(
                  fontFamily: F.mano,
                  fontSize: 13,
                  height: 1.1,
                  color: aula?.soloLectura ?? false
                      ? (C.sobrio ? C.barraTexto : C.avisoTexto)
                      : C.barraSuave,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: aula == null
              ? null
              : () => elegirProfesorYCurso(context, aula),
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: C.vivo
                  ? C.azulOscuro
                  : (C.sobrio ? C.barraTexto : C.amarillo),
              shape: BoxShape.circle,
              border: C.sobrio ? null : Border.all(color: C.tinta, width: 2),
            ),
            child: Text(
              nombre.isEmpty ? '?' : nombre[0].toUpperCase(),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: C.sobrio ? C.barra : C.sobreAmarillo,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// La parte de la página: «‹ Volver», título, subtítulo y botones.
  Widget _pagina() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (onVolver != null)
        GestureDetector(
          onTap: onVolver,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: EdgeInsets.only(bottom: 2),
            child: Text(
              '‹ Volver',
              style: TextStyle(
                color: C.plano ? C.azul : const Color(0xE6FFFFFF),
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onTitulo,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: F.mano,
                        fontWeight: FontWeight.w700,
                        fontSize: C.sobrio ? 26 : 30,
                        height: 1.15,
                        color: C.plano ? C.texto : Colors.white,
                      ),
                    ),
                  Text(
                    sub,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: C.plano ? C.suave : const Color(0xE6FFFFFF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ?accion,
          if (onAtras != null || onAdelante != null) ...[
            if (!C.sobrio)
              Transform.rotate(
                angle: .2,
                child: const Text('✏️', style: TextStyle(fontSize: 24)),
              ),
            const SizedBox(width: 8),
            _Flecha('‹', onAtras),
            const SizedBox(width: 6),
            _Flecha('›', onAdelante),
          ],
        ],
      ),
    ],
  );

  /// La escuadra grande de marca de agua.
  static Widget _marcaDeAgua({double top = -10}) => Positioned(
    right: -40,
    top: top,
    child: Opacity(
      opacity: .10,
      child: Transform.rotate(angle: .2, child: const Logo(tam: 190)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final arriba = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: barrasMovil(),
      child: Container(
        color: C.papel,
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(16, arriba + 6, 16, 8),
              decoration: BoxDecoration(
                color: C.barra,
                border: C.plano
                    ? null
                    : Border(
                        bottom: BorderSide(
                          color: C.tinta,
                          width: C.vivo ? 1 : 2,
                        ),
                      ),
              ),
              child: _barraApp(context),
            ),
            if (C.plano)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: _pagina(),
              )
            else
              Container(
                width: double.infinity,
                // En Lila, sitio debajo para la sombra.
                margin: EdgeInsets.fromLTRB(10, 10, 10, C.vivo ? 9 : 0),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: _degradado,
                  borderRadius: BorderRadius.circular(C.vivo ? 18 : 20),
                  border: C.vivo ? null : Border.all(color: C.tinta, width: 2),
                  boxShadow: [
                    if (C.vivo)
                      BoxShadow(
                        color: C.azul.withValues(alpha: .25),
                        offset: const Offset(0, 2),
                        blurRadius: 7,
                      )
                    else
                      BoxShadow(color: C.tinta, offset: const Offset(2, 3)),
                  ],
                ),
                child: Stack(
                  children: [
                    if (!C.vivo) _marcaDeAgua(top: -50),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                      child: _pagina(),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Botón a la derecha del título («✏️ Editar», «🖨 Imprimir»).
class AccionCabecera extends StatelessWidget {
  const AccionCabecera({super.key, required this.texto, required this.onTap});
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _EnCabecera(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: TextoIcono(
        texto,
        style: TextStyle(
          color: C.plano ? C.texto : Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}

/// El fondo de los botones de la cabecera.
class _EnCabecera extends StatelessWidget {
  const _EnCabecera({required this.onTap, required this.child});
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(C.sobrio ? C.radio : 10),
      side: C.plano ? BorderSide(color: C.tinta) : BorderSide.none,
    );
    return Material(
      color: C.plano ? C.carta : Colors.white.withValues(alpha: .18),
      shape: forma,
      child: InkWell(onTap: onTap, customBorder: forma, child: child),
    );
  }
}

class _Flecha extends StatelessWidget {
  const _Flecha(this.texto, this.onTap);
  final String texto;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _EnCabecera(
    onTap: onTap,
    child: SizedBox(
      width: 40,
      height: 38,
      child: Center(
        child: Text(
          texto,
          style: TextStyle(
            color: C.plano ? C.texto : Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1,
          ),
        ),
      ),
    ),
  );
}

/// Hoja que sube desde abajo, con título a mano.
Future<T?> hoja<T>(
  BuildContext context, {
  required String titulo,
  required Widget Function(BuildContext) contenido,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  backgroundColor: C.papel,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    side: BorderSide(color: C.tinta, width: C.sobrio ? 1 : 1.5),
  ),
  builder: (c) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .8),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          16 + MediaQuery.viewInsetsOf(c).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: C.campoBorde,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            TituloSeccion(titulo),
            Flexible(child: contenido(c)),
          ],
        ),
      ),
    ),
  ),
);

/// Aviso breve abajo.
void aviso(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          texto,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        backgroundColor: C.mensaje,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
}

/// Campo de texto con etiqueta y borde de tinta.
class Campo extends StatelessWidget {
  const Campo({
    super.key,
    required this.etiqueta,
    required this.controller,
    this.pista = '',
    this.teclado,
    this.lineas = 1,
    this.mayusculas = TextCapitalization.sentences,
    this.autofocus = false,
  });
  final String etiqueta, pista;
  final TextEditingController controller;
  final TextInputType? teclado;
  final int lineas;
  final TextCapitalization mayusculas;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
            color: C.suave,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: teclado,
          minLines: lineas,
          maxLines: lineas == 1 ? 1 : 8,
          autofocus: autofocus,
          textCapitalization: mayusculas,
          style: TextStyle(fontSize: 15, color: C.texto),
          decoration: InputDecoration(
            hintText: pista,
            isDense: true,
            filled: true,
            fillColor: C.carta,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: C.tinta, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: C.campoBorde, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: C.azul, width: 2),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Fila de opciones de las que se elige una (como pestañas).
class Opciones<T> extends StatelessWidget {
  const Opciones({
    super.key,
    required this.valores,
    required this.actual,
    required this.onCambio,
  });
  final Map<T, String> valores;
  final T actual;
  final ValueChanged<T> onCambio;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: C.campo,
      borderRadius: BorderRadius.circular(C.radio),
      border: Border.all(color: C.tinta, width: C.sobrio ? 1 : 1.5),
    ),
    child: Row(
      children: [
        for (final e in valores.entries)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onCambio(e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: e.key == actual
                      ? (C.sobrio ? C.azul : C.carta)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(C.sobrio ? C.radio - 2 : 9),
                  boxShadow: e.key == actual && !C.sobrio
                      ? const [
                          BoxShadow(color: Color(0x261F3B60), blurRadius: 4),
                        ]
                      : null,
                ),
                child: Text(
                  e.value,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: e.key == actual
                        ? (C.sobrio ? C.sobre : C.texto)
                        : C.suave,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Botón ancho de pegatina (amarillo por defecto).
class BotonGrande extends StatelessWidget {
  const BotonGrande({
    super.key,
    required this.texto,
    required this.onTap,
    this.color,
    this.colorTexto,
  });
  final String texto;
  final VoidCallback? onTap;

  /// Sin color es el principal (amarillo en Cuaderno).
  final Color? color, colorTexto;

  @override
  Widget build(BuildContext context) {
    final letra =
        colorTexto ??
        (color == null || !C.sobrio ? C.sobreAmarillo : C.texto);
    return GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
      decoration: BoxDecoration(
        color: onTap == null ? C.campo : (color ?? C.amarillo),
        borderRadius: BorderRadius.circular(C.sobrio ? C.radio : 24),
        border: C.sobrio
            ? Border.all(
                color: color == C.carta
                    ? C.campoBorde
                    : (color ?? C.amarillo),
              )
            : Border.all(color: C.tinta, width: 2),
        boxShadow: C.sobrio
            ? null
            : [BoxShadow(color: C.tinta, offset: const Offset(2, 3))],
      ),
      // A lo ancho, pero con su altura (no se estira si le sobra sitio).
      child: Center(
        heightFactor: 1,
        child: TextoIcono(
          texto,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: onTap == null ? C.suave : letra,
          ),
        ),
      ),
    ),
  );
  }
}

/// Botón pequeño de contorno (acciones dentro de tarjetas).
class BotonChico extends StatelessWidget {
  const BotonChico({super.key, required this.texto, required this.onTap});
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: C.carta,
        borderRadius: BorderRadius.circular(C.sobrio ? C.radio : 10),
        border: Border.all(
          color: C.sobrio ? C.campoBorde : C.tinta,
          width: C.sobrio ? 1 : 1.5,
        ),
      ),
      // Centrado si le dan ancho (Expanded); si no, del tamaño del texto.
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: TextoIcono(
            texto,
            maxLines: 1,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ),
      ),
    ),
  );
}

/// Pregunta sí/no con el estilo de la app. Devuelve true si se confirma.
Future<bool> confirmar(
  BuildContext context,
  String pregunta, {
  String si = 'Sí',
}) async =>
    await hoja<bool>(
      context,
      titulo: pregunta,
      contenido: (c) => Row(
        children: [
          Expanded(
            child: BotonGrande(
              texto: 'Cancelar',
              color: C.carta,
              onTap: () => Navigator.pop(c, false),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: BotonGrande(texto: si, onTap: () => Navigator.pop(c, true)),
          ),
        ],
      ),
    ) ??
    false;

/// Nota con un decimal y coma: 6.25 → "6,3", 7 → "7".
String notaTexto(num n) {
  final r = (n * 10).round() / 10;
  return (r == r.roundToDouble() ? r.toInt().toString() : r.toString())
      .replaceAll('.', ',');
}

/// Fecha corta: "2026-12-17" → "17 dic".
String fechaCorta(String f) {
  const m = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final d = DateTime.parse(f);
  return '${d.day} ${m[d.month - 1]}';
}

/// El color de cada alumno: por su posición en la lista de alumnos.
Color colorAlumno(Aula aula, String id) {
  final i = aula.alumnos.indexWhere((a) => a.id == id);
  return C.alumnos[(i < 0 ? 0 : i) % C.alumnos.length];
}

/// El aula al alcance de todas las pantallas (la cabecera lo usa para el
/// profesor y el curso).
class AulaScope extends InheritedNotifier<Aula> {
  const AulaScope({super.key, required Aula aula, required super.child})
    : super(notifier: aula);

  static Aula? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AulaScope>()?.notifier;
}

/// "2026-27".
String etiquetaCurso(int curso) =>
    '$curso-${((curso + 1) % 100).toString().padLeft(2, '0')}';

/// Quién eres (la lente de profesor) y qué curso se ve.
Future<void> elegirProfesorYCurso(
  BuildContext context,
  Aula aula,
) => hoja<void>(
  context,
  titulo: 'Profesor y curso',
  contenido: (c) => ListenableBuilder(
    listenable: aula,
    builder: (c, _) => ListView(
      shrinkWrap: true,
      children: [
        Text(
          '¿Quién eres?',
          style: TextStyle(fontWeight: FontWeight.w800, color: C.suave),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in aula.profesores)
              ChoiceChip(
                label: Text(p.nombre),
                selected: p.id == aula.idProfesor,
                onSelected: (_) => aula.elegirProfesor(p.id),
              ),
            if (aula.profesores.length > 1)
              ChoiceChip(
                label: const TextoIcono('👥 Todos'),
                selected: aula.esTodos,
                onSelected: (_) => aula.elegirProfesor(Aula.todos),
              ),
            ActionChip(
              label: const TextoIcono('＋ Otro profesor'),
              onPressed: () async {
                final t = TextEditingController();
                await hoja<void>(
                  c,
                  titulo: 'Nuevo profesor',
                  contenido: (c2) => Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Campo(
                        etiqueta: 'Nombre',
                        controller: t,
                        autofocus: true,
                        mayusculas: TextCapitalization.words,
                      ),
                      BotonGrande(
                        texto: '💾 Añadir',
                        onTap: () {
                          if (t.text.trim().isEmpty) return;
                          aula.nuevoProfesor(t.text);
                          Navigator.pop(c2);
                        },
                      ),
                    ],
                  ),
                );
                t.dispose();
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Cada profesor ve sus alumnos y apunta sus clases. Pagos e informes cuentan las de todos. '
          '«Todos» junta a todos los profesores: solo para consultar y para cobrar en Pagos.',
          style: TextStyle(fontSize: 12.5, color: C.suave),
        ),
        const SizedBox(height: 16),
        Text(
          'Curso',
          style: TextStyle(fontWeight: FontWeight.w800, color: C.suave),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final cu in aula.cursosDisponibles)
              ChoiceChip(
                label: Text(
                  '${etiquetaCurso(cu)}'
                  '${cu == aula.cursoActual
                      ? ' · actual'
                      : cu > aula.cursoActual
                      ? ' · preparar'
                      : ' · consulta'}',
                ),
                selected: cu == aula.curso,
                onSelected: (_) => aula.elegirCurso(cu),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Los cursos pasados son solo de consulta (salvo cobrar en Pagos). '
          'El siguiente se puede preparar antes de septiembre.',
          style: TextStyle(fontSize: 12.5, color: C.suave),
        ),
        const SizedBox(height: 14),
        BotonGrande(texto: 'Listo', onTap: () => Navigator.pop(c)),
      ],
    ),
  ),
);

/// Una página abierta encima, sin la barra de secciones (Ajustes, la ficha…).
/// El contenido se queda por encima de la barra de Android (atrás, inicio…)
/// en vez de quedar tapado por ella; debajo de esa barra, papel.
class PaginaEncima extends StatelessWidget {
  const PaginaEncima({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final abajo = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: C.papel,
      body: Column(
        children: [
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: child,
            ),
          ),
          SizedBox(height: abajo),
        ],
      ),
    );
  }
}
