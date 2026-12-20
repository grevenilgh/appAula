// El estilo elegido por el usuario: «A+B, más toque» (maquetas en
// appAcademia/maquetas-apk, ?t=e). Cabecera azul de la escuadra del logo,
// amarillo de los carteles, títulos en Nunito (elegida el 2026-12-20; antes
// Kalam, a mano), papel con
// renglones y tarjetas como pegatinas con cinta adhesiva.
// Las pantallas no llevan colores a mano: los toman de aquí.

import 'package:flutter/material.dart';

abstract final class C {
  // La marca
  static const azul = Color(0xFF1F5FA8);
  static const azulClaro = Color(0xFF2A74C4);
  static const azulOscuro = Color(0xFF1A4F8F);
  static const amarillo = Color(0xFFF7C815);
  static const amarilloSuave = Color(0xFFFFF6D1);
  // Papel y tinta
  static const papel = Color(0xFFFBF9F1);
  static const renglon = Color(0xFFDFE9F5);
  static const tinta = Color(0xFF1F3B60); // bordes de pegatina
  static const texto = Color(0xFF1D2A3A);
  static const suave = Color(0xFF5B6B80);
  static const campo = Color(0xFFF3F6FA);
  static const campoBorde = Color(0xFF9FB3CC);
  // Estados
  static const si = Color(0xFF1E8F55);
  static const siFondo = Color(0xFFE6F5EC);
  static const siBorde = Color(0xFFA9DCBF);
  static const no = Color(0xFFCF3D3A);
  static const noFondo = Color(0xFFFDECEA);
  static const noBorde = Color(0xFFF2B8B5);
  static const avisoFondo = Color(0xFFFFF3CD);
  static const avisoTexto = Color(0xFF8A6200);
  static const sombra = Color(0x381F3B60);

  /// Colores de las cintas adhesivas, por turno.
  static const cintas = [
    Color(0xC0F7C815),
    Color(0x8C4D96FF),
    Color(0x9943C59E),
    Color(0xA6F78FB3),
  ];

  /// Color del círculo de cada alumno (por su posición en la lista).
  static const alumnos = [
    Color(0xFF2A74C4),
    Color(0xFFF0A500),
    Color(0xFF2E9E5B),
    Color(0xFF8E5CC2),
    Color(0xFFE05A5A),
    Color(0xFF17A2B8),
    Color(0xFFD4619C),
    Color(0xFF6C8A1F),
  ];
}

abstract final class F {
  // La letra de los títulos y nombres: Nunito, la misma del texto (la eligió
  // el usuario entre Kalam, Nunito, Baloo 2 y Poppins). Se puede probar otra
  // al construir con --dart-define=LETRA=… si está en pubspec.yaml.
  static const mano = String.fromEnvironment('LETRA', defaultValue: 'Nunito');
  static const texto = 'Nunito';
}

ThemeData temaApp() => ThemeData(
  fontFamily: F.texto,
  scaffoldBackgroundColor: C.papel,
  colorScheme: ColorScheme.fromSeed(
    seedColor: C.azul,
    primary: C.azul,
    surface: Colors.white,
  ),
  textSelectionTheme: const TextSelectionThemeData(cursorColor: C.azul),
);

/// El fondo de papel con renglones azules.
class Papel extends StatelessWidget {
  const Papel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Renglones(),
    child: child,
  );
}

class _Renglones extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = C.papel);
    final p = Paint()
      ..color = C.renglon
      ..strokeWidth = 1;
    for (double y = 27.5; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_Renglones old) => false;
}
