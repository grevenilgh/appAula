// Los temas: todas las pantallas se pintan con los tres, cambiar de tema
// repinta sin moverse de sitio, y los iconos de línea cubren los emojis.

import 'dart:io';

import 'package:aula/ajustes_page.dart';
import 'package:aula/datos/aula.dart';
import 'package:aula/datos/ejemplo.dart';
import 'package:aula/estilo.dart';
import 'package:aula/ficha_page.dart';
import 'package:aula/inicio.dart';
import 'package:aula/main.dart';
import 'package:aula/preferencias.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final hoy = DateTime(2026, 12, 17);

Aula nueva() {
  final a = Aula(idProfesor: '')..hoy = hoy;
  cargarEjemplo(a, hoy);
  return a;
}

double contraste(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
}

void main() {
  setUpAll(() async {
    // Con las letras de verdad: la de los tests es más ancha y se desborda.
    final l = FontLoader('Nunito');
    for (final p in [500, 700, 800]) {
      l.addFont(rootBundle.load('assets/fonts/Nunito-$p.ttf'));
    }
    await l.load();
  });
  tearDown(() => temaElegido.value = TemaApp.cuaderno);

  void movil(WidgetTester t) {
    t.view.physicalSize = const Size(412, 915);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  for (final tema in TemaApp.values) {
    testWidgets('${tema.nombre}: las siete secciones y la ficha', (t) async {
      movil(t);
      temaElegido.value = tema;
      for (var s = 0; s < 7; s++) {
        final a = nueva();
        await t.pumpWidget(AppAula(key: ValueKey(s), aula: a, inicio: Inicio(aula: a, hoy: hoy, seccion: s)));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: 'sección $s');
      }
      final a = nueva();
      await t.pumpWidget(AppAula(key: const ValueKey('f'), aula: a, inicio: FichaPage(aula: a, idAlumno: 'alm1', hoy: hoy)));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('elegir tema en Ajustes repinta todo sin salir de Ajustes', (t) async {
    movil(t);
    final a = nueva();
    await t.pumpWidget(AppAula(aula: a, inicio: Scaffold(body: AjustesPage(aula: a))));
    await t.pumpAndSettle();
    Color titulo() => t.widget<Text>(find.text('Datos')).style!.color!;
    expect(titulo(), paletas[TemaApp.cuaderno]!.azul);
    await t.tap(find.text('Noche'));
    await t.pumpAndSettle();
    expect(temaElegido.value, TemaApp.noche);
    // «Datos» es un const: aun así cambia.
    expect(titulo(), paletas[TemaApp.noche]!.texto);
    expect(find.text('Ajustes'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('un tema guardado que no existe es Cuaderno', () {
    expect(TemaApp.de('fucsia'), TemaApp.cuaderno);
    expect(TemaApp.de(null), TemaApp.cuaderno);
    elegirTema(TemaApp.oficina);
    expect(C.sobrio, isTrue);
  });

  test('en los temas nuevos la letra se lee bien (contraste 4,5)', () {
    for (final t in [TemaApp.lila, TemaApp.oficina, TemaApp.noche]) {
      final p = paletas[t]!;
      for (final (n, letra, fondo) in [
        ('texto', p.texto, p.carta),
        ('texto en fondo', p.texto, p.papel),
        ('suave', p.suave, p.carta),
        ('suave en fondo', p.suave, p.papel),
        ('suave en campo', p.suave, p.campo),
        ('azul', p.azul, p.carta),
        ('azul suave', p.azul, p.azulSuave),
        ('botón', p.sobreAmarillo, p.amarillo),
        ('barra', p.barraTexto, p.barra),
        ('curso', p.barraSuave, p.barra),
        ('sí', p.si, p.siFondo),
        ('no', p.no, p.noFondo),
        ('sobre sí', p.sobre, p.si),
        ('sobre no', p.sobre, p.no),
        ('aviso', p.avisoTexto, p.avisoFondo),
        ('parcial', p.parcialTexto, p.parcialFondo),
        ('avatar', p.avatarTexto, p.avatar),
        ('festivo', p.texto, p.festivoFuerte),
        ('mensaje', Colors.white, p.mensaje),
        if (p.vivo) ('cabecera', Colors.white, p.azulOscuro),
      ]) {
        expect(contraste(letra, fondo), greaterThanOrEqualTo(4.5), reason: '${t.nombre}: $n');
      }
    }
  });

  test('hay icono de línea para cada emoji de la app (node tool/bajar-iconos.js)', () {
    final hay = File('assets/fonts/NotoEmoji.txt').readAsStringSync().trim().runes.toSet();
    final faltan = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      for (final l in f.readAsLinesSync()) {
        if (l.trimLeft().startsWith('//')) continue;
        for (final r in l.runes) {
          if (r >= 0x1F300 && !hay.contains(r)) faltan.add('${String.fromCharCode(r)} ${f.path}');
        }
      }
    }
    expect(faltan, isEmpty);
  });
}
