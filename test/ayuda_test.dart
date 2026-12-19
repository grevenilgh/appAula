import 'dart:io';

import 'package:aula/datos/ayuda.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // La Ayuda de la app y docs/FUNCIONAL.md tienen que decir lo mismo.
  // Para rehacer el documento: ESCRIBIR=1 flutter test test/ayuda_test.dart
  test('docs/FUNCIONAL.md coincide con la Ayuda de la app', () {
    final f = File('docs/FUNCIONAL.md');
    final esperado = ayudaMarkdown();
    if (Platform.environment['ESCRIBIR'] == '1') f.writeAsStringSync(esperado);
    expect(f.readAsStringSync().replaceAll('\r\n', '\n'), esperado);
  });
}
