import 'package:aula/datos/aula.dart';
import 'package:aula/datos/ejemplo.dart';
import 'package:aula/horario_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el horario sale en PDF', () async {
    final a = Aula(idProfesor: '');
    cargarEjemplo(a, DateTime(2026, 12, 17));
    final bytes = await pdfHorario(a, 2026);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(5000));
  });
}
