// Dibuja el icono de la app con la escuadra del logo (la de lib/piezas.dart)
// y lo guarda en assets/icono/. Luego: dart run flutter_launcher_icons.
//   flutter test tool/icono_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:aula/estilo.dart';
import 'package:aula/piezas.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _guardar(WidgetTester t, Widget w, String ruta) async {
  final clave = GlobalKey();
  await t.pumpWidget(Center(child: RepaintBoundary(key: clave, child: SizedBox.square(dimension: 1024, child: w))));
  await t.runAsync(() async {
    final b = clave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage();
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(ruta).writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('icono', (t) async {
    t.view.physicalSize = const Size(1024, 1024);
    t.view.devicePixelRatio = 1;
    // Icono completo (Android antiguo): fondo azul con degradado, como la cabecera.
    await _guardar(
      t,
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [C.azulClaro, C.azulOscuro],
          ),
        ),
        child: Center(child: Logo(tam: 640)),
      ),
      'assets/icono/icono.png',
    );
    // Primer plano del icono adaptable: solo la escuadra, dentro de la zona segura.
    await _guardar(t, const Center(child: Logo(tam: 560)), 'assets/icono/frente.png');
  });
}
