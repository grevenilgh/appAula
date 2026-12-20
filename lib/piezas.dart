// Piezas comunes con el estilo puesto: tarjeta-pegatina con cinta, títulos
// de sección con subrayado de rotulador, círculo del alumno, botones, logo,
// cabecera azul, hoja desde abajo y aviso.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'datos/aula.dart';
import 'estilo.dart';

/// Tarjeta con borde de tinta y sombra dura, un poquito torcida. Con
/// `cinta` lleva un trozo de cinta adhesiva arriba.
class Pegatina extends StatelessWidget {
  const Pegatina({
    super.key,
    required this.child,
    this.indice = 0,
    this.cinta,
    this.padding = const EdgeInsets.fromLTRB(14, 12, 14, 12),
    this.fondo = Colors.white,
    this.recta = false,
  });
  final Widget child;

  /// Sin torcer (el horario: una cuadrícula torcida se ve rara).
  final bool recta;

  /// Posición en la lista: decide hacia dónde se tuerce.
  final int indice;
  final Color? cinta;
  final EdgeInsets padding;
  final Color fondo;

  @override
  Widget build(BuildContext context) {
    final tarjeta = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.tinta, width: 1.5),
        boxShadow: const [BoxShadow(color: C.sombra, offset: Offset(2, 3))],
      ),
      child: child,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: 12, top: cinta != null ? 8 : 0),
      child: Transform.rotate(
        angle: recta ? 0 : (indice.isEven ? -0.35 : 0.3) * pi / 180,
        child: cinta == null
            ? tarjeta
            : Stack(
                clipBehavior: Clip.none,
                children: [
                  tarjeta,
                  Positioned(
                    top: -9,
                    left: 0,
                    right: 0,
                    child: Center(child: Cinta(color: cinta!)),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Trozo de cinta adhesiva (washi) con los bordes picados.
class Cinta extends StatelessWidget {
  const Cinta({super.key, required this.color, this.ancho = 74});
  final Color color;
  final double ancho;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -3 * pi / 180,
    child: CustomPaint(size: Size(ancho, 18), painter: _Cinta(color)),
  );
}

class _Cinta extends CustomPainter {
  _Cinta(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = color);
    final p = Paint()..color = Colors.white.withValues(alpha: .7);
    for (double y = 1; y < s.height; y += 4) {
      canvas.drawRect(Rect.fromLTWH(0, y, 2, 2), p);
      canvas.drawRect(Rect.fromLTWH(s.width - 2, y, 2, 2), p);
    }
  }

  @override
  bool shouldRepaint(_Cinta old) => old.color != color;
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
        Text(
          texto,
          style: const TextStyle(
            fontFamily: F.mano,
            fontWeight: FontWeight.w700,
            fontSize: 21,
            height: 1.1,
            color: C.azul,
          ),
        ),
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
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 2.5),
      boxShadow: const [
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
        color: Colors.white,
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
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: activo ? color : fondo,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: activo ? color : borde, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x401F3B60), offset: Offset(1.5, 2)),
        ],
      ),
      // Centrado si le dan ancho; si no, del tamaño del texto (no a lo ancho).
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          texto,
          style: TextStyle(
            color: activo ? Colors.white : color,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ),
    ),
  );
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
      style: const TextStyle(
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
    this.color = C.campoBorde,
    this.radio = 10,
    this.fondo = C.campo,
  });
  final Widget child;
  final Color color;
  final double radio;
  final Color fondo;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _Discontinuo(color, radio, fondo), child: child);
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
      CustomPaint(size: Size.square(tam), painter: _Escuadra(color));
}

class _Escuadra extends CustomPainter {
  _Escuadra(this.color);
  final Color color;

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
        ..color = C.amarillo
        ..strokeWidth = 3 * k,
    );
  }

  @override
  bool shouldRepaint(_Escuadra old) => old.color != color;
}

/// La cabecera azul de todas las pantallas: logo, profesor, título y, si se
/// pasan, flechas para ir atrás y adelante.
/// Diseño de la cabecera. El usuario eligió el 2 (2026-12-20): barra de la
/// app clara sobre el papel y la cabecera azul de la página aparte, para que
/// se distingan. Los otros, por si se quiere volver a mirar (?cab= en el
/// navegador): 0 = todo en un bloque azul, 1 = barra oscura + pestaña de carpeta.
int estiloCabecera = 2;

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

  static const _degradado = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [C.azulClaro, C.azulOscuro],
  );

  /// La barra de la app: logo, «Aula de estudio», profesor y curso, y el
  /// círculo amarillo. `claro` = sobre fondo claro (letras oscuras).
  Widget _barraApp(BuildContext context, {bool claro = false}) {
    final aula = AulaScope.maybeOf(context);
    final nombre = aula?.profesor?.nombre ?? profesor;
    final linea = aula == null
        ? nombre
        : '$nombre · curso ${etiquetaCurso(aula.curso)}${aula.soloLectura ? ' · solo consulta' : ''}';
    final tinta = claro ? C.azul : Colors.white;
    return Row(
      children: [
        Logo(tam: claro ? 32 : 38, color: tinta),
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
                  fontSize: claro ? 19 : 22,
                  height: 1.05,
                  color: tinta,
                ),
              ),
              Text(
                linea,
                style: TextStyle(
                  fontFamily: F.mano,
                  fontSize: 13,
                  height: 1.1,
                  color: aula?.soloLectura ?? false
                      ? (claro ? C.avisoTexto : C.amarillo)
                      : (claro ? C.suave : const Color(0xDDFFFFFF)),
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
              color: C.amarillo,
              shape: BoxShape.circle,
              border: Border.all(
                color: claro ? C.tinta : Colors.white,
                width: 2,
              ),
            ),
            child: Text(
              nombre.isEmpty ? '?' : nombre[0].toUpperCase(),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: C.tinta,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// La parte de la página: «‹ Volver», título, subtítulo y botones.
  Widget _pagina({bool conTitulo = true, bool conVolver = true}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (conVolver && onVolver != null)
        GestureDetector(
          onTap: onVolver,
          behavior: HitTestBehavior.opaque,
          child: const Padding(
            padding: EdgeInsets.only(bottom: 2),
            child: Text(
              '‹ Volver',
              style: TextStyle(
                color: Color(0xE6FFFFFF),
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
                  if (conTitulo)
                    Text(
                      titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: F.mano,
                        fontWeight: FontWeight.w700,
                        fontSize: 30,
                        height: 1.15,
                        color: Colors.white,
                      ),
                    ),
                  Text(
                    sub,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xE6FFFFFF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ?accion,
          if (onAtras != null || onAdelante != null) ...[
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
    switch (estiloCabecera) {
      case 1:
        // Barra de la app oscura; la página, como una carpeta con su pestaña.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              color: const Color(0xFF14305A),
              padding: EdgeInsets.fromLTRB(16, arriba + 6, 16, 8),
              child: _barraApp(context),
            ),
            Container(
              color: C.papel,
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // La pestaña de la carpeta, con el título; «‹ Volver» al lado.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Container(
                          margin: const EdgeInsets.only(left: 12),
                          padding: const EdgeInsets.fromLTRB(18, 6, 22, 2),
                          decoration: const BoxDecoration(
                            color: C.azulClaro,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(14),
                            ),
                          ),
                          child: Text(
                            titulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: F.mano,
                              fontWeight: FontWeight.w700,
                              fontSize: 28,
                              height: 1.15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      if (onVolver != null)
                        GestureDetector(
                          onTap: onVolver,
                          behavior: HitTestBehavior.opaque,
                          child: const Padding(
                            padding: EdgeInsets.fromLTRB(14, 0, 16, 8),
                            child: Text(
                              '‹ Volver',
                              style: TextStyle(
                                color: C.azul,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Container(
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [C.azulClaro, C.azulOscuro],
                      ),
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(22),
                        bottomRight: Radius.circular(22),
                      ),
                    ),
                    child: Stack(
                      children: [
                        _marcaDeAgua(top: -60),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                          child: _pagina(conTitulo: false, conVolver: false),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      case 2:
        // Barra de la app clara sobre el papel; la página, un bloque azul aparte.
        // Iconos de arriba oscuros, para que se vean sobre lo claro.
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: Container(
            color: C.papel,
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.fromLTRB(16, arriba + 6, 16, 8),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFFDF7),
                    border: Border(
                      bottom: BorderSide(color: C.tinta, width: 2),
                    ),
                  ),
                  child: _barraApp(context, claro: true),
                ),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    gradient: _degradado,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: C.tinta, width: 2),
                    boxShadow: const [
                      BoxShadow(color: C.tinta, offset: Offset(2, 3)),
                    ],
                  ),
                  child: Stack(
                    children: [
                      _marcaDeAgua(top: -50),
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
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        gradient: _degradado,
      ),
      child: Stack(
        children: [
          _marcaDeAgua(),
          Padding(
            padding: EdgeInsets.fromLTRB(16, arriba + 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _barraApp(context),
                const SizedBox(height: 10),
                _pagina(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Flecha extends StatelessWidget {
  const _Flecha(this.texto, this.onTap);
  final String texto;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: .18),
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 40,
        height: 38,
        child: Center(
          child: Text(
            texto,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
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
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    side: BorderSide(color: C.tinta, width: 1.5),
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
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: C.tinta,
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
          style: const TextStyle(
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
          style: const TextStyle(fontSize: 15, color: C.texto),
          decoration: InputDecoration(
            hintText: pista,
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: C.tinta, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: C.campoBorde, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: C.azul, width: 2),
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
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: C.tinta, width: 1.5),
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
                  color: e.key == actual ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: e.key == actual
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
                    color: e.key == actual ? C.texto : C.suave,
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
    this.color = C.amarillo,
    this.colorTexto = C.tinta,
  });
  final String texto;
  final VoidCallback? onTap;
  final Color color, colorTexto;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
      decoration: BoxDecoration(
        color: onTap == null ? C.campo : color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: C.tinta, width: 2),
        boxShadow: const [BoxShadow(color: C.tinta, offset: Offset(2, 3))],
      ),
      // A lo ancho, pero con su altura (no se estira si le sobra sitio).
      child: Center(
        heightFactor: 1,
        child: Text(
          texto,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: onTap == null ? C.suave : colorTexto,
          ),
        ),
      ),
    ),
  );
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: C.tinta, width: 1.5),
      ),
      // Centrado si le dan ancho (Expanded); si no, del tamaño del texto.
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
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
              color: Colors.white,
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
        const Text(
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
                label: const Text('👥 Todos'),
                selected: aula.esTodos,
                onSelected: (_) => aula.elegirProfesor(Aula.todos),
              ),
            ActionChip(
              label: const Text('＋ Otro profesor'),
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
        const Text(
          'Cada profesor ve sus alumnos y apunta sus clases. Pagos e informes cuentan las de todos. '
          '«Todos» junta a todos los profesores: solo para consultar y para cobrar en Pagos.',
          style: TextStyle(fontSize: 12.5, color: C.suave),
        ),
        const SizedBox(height: 16),
        const Text(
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
        const Text(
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
