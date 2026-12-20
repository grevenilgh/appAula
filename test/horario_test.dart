// El horario: al abrir cabe entero y con dos toques se amplía.

import 'package:aula/datos/aula.dart';
import 'package:aula/datos/ejemplo.dart';
import 'package:aula/horario_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cabe entero y dos toques amplían y vuelven', (tester) async {
    tester.view.physicalSize = const Size(412, 915) * 2.6;
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final hoy = DateTime(2026, 12, 17);
    final aula = Aula(idProfesor: '')..hoy = hoy;
    cargarEjemplo(aula, hoy);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: HorarioPage(aula: aula, hoy: hoy))));
    await tester.pumpAndSettle();

    final visor = find.byType(InteractiveViewer);
    double escala() => tester.widget<InteractiveViewer>(visor).transformationController!.value.getMaxScaleOnAxis();
    final entera = escala();
    // Cabe entero: la parrilla escalada no se sale del hueco.
    final hueco = tester.getSize(visor);
    final parrilla = tester.getSize(find.byWidgetPredicate((w) => w is SizedBox && w.key is GlobalKey));
    expect(parrilla.width * entera, lessThanOrEqualTo(hueco.width + .5));
    expect(parrilla.height * entera, lessThanOrEqualTo(hueco.height + .5));

    // En la columna de las horas: ahí no hay nombres que abran una ficha.
    final punto = tester.getTopLeft(visor) + const Offset(22, 300);
    await tester.tapAt(punto);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(punto);
    await tester.pumpAndSettle();
    expect(escala(), greaterThan(entera * 1.3));

    await tester.tapAt(punto);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(punto);
    await tester.pumpAndSettle();
    expect(escala(), closeTo(entera, .001));
  });
}
