// Que abrir la app no tarde más cuantas más clases hay: con los datos de
// varios cursos, recibirlo todo de la nube tiene que ser casi inmediato.

import 'dart:async';

import 'package:aula/datos/aula.dart';
import 'package:aula/datos/nube.dart';
import 'package:flutter_test/flutter_test.dart';

/// Un almacén con [n] clases que las entrega todas de golpe.
class _Muchas implements Almacen {
  _Muchas(this.n);
  final int n;

  @override
  StreamSubscription<void> escuchar(String tabla, void Function(List<CambioNube>) alCambiar, void Function(Object) alFallar) {
    scheduleMicrotask(
      () => alCambiar([
        if (tabla == 'sesiones')
          for (var i = 0; i < n; i++)
            (
              id: 's$i',
              datos: {
                'fecha': '2026-${(1 + i % 12).toString().padLeft(2, '0')}-${(1 + i % 28).toString().padLeft(2, '0')}',
                'idAlumno': 'alm${i % 40}',
                'idProfesor': 'p1',
                'asiste': true,
                'diario': 'Fichas de repaso $i',
                'duracion': 1.5,
                'horasPrevistas': 1.5,
              },
            ),
      ]),
    );
    return const Stream<void>.empty().listen(null);
  }

  @override
  Future<void> escribir(List<Escritura> lote) async => fail('al cargar no se escribe nada: $lote');
}

void main() {
  test('cargar 3.000 clases es rápido', () async {
    final a = Aula(idProfesor: 'p1')..hoy = DateTime(2026, 12, 17);
    final reloj = Stopwatch()..start();
    final n = Nube(a, _Muchas(3000))..empezar();
    await n.listo;
    reloj.stop();
    // ignore: avoid_print
    print('3.000 clases en ${reloj.elapsedMilliseconds} ms');
    expect(a.sesiones.length, 3000);
    expect(a.sesiones.last.diario, 'Fichas de repaso 2999');
    // Holgado: en el PC son unas decenas de ms; antes eran varios segundos.
    expect(reloj.elapsedMilliseconds, lessThan(1000));
    await n.parar();
  });
}
