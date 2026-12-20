// La sincronización con la nube, con un almacén de mentira en memoria que
// hace de Firestore y avisa a todos los que escuchan (como dos móviles).

import 'dart:async';

import 'package:aula/datos/aula.dart';
import 'package:aula/datos/ejemplo.dart';
import 'package:aula/datos/nube.dart';
import 'package:flutter_test/flutter_test.dart';

class AlmacenFalso implements Almacen {
  final datos = <String, Map<String, Map<String, dynamic>>>{};
  final _oyentes = <String, List<void Function(List<CambioNube>)>>{};
  var escrituras = 0;

  @override
  StreamSubscription<void> escuchar(String tabla, void Function(List<CambioNube>) alCambiar, void Function(Object) alFallar) {
    _oyentes.putIfAbsent(tabla, () => []).add(alCambiar);
    final todo = [for (final e in (datos[tabla] ?? {}).entries) (id: e.key, datos: e.value)];
    scheduleMicrotask(() => alCambiar(todo));
    return const Stream<void>.empty().listen(null);
  }

  @override
  Future<void> escribir(List<Escritura> lote) async {
    escrituras += lote.length;
    final porTabla = <String, List<CambioNube>>{};
    for (final e in lote) {
      final t = datos.putIfAbsent(e.tabla, () => {});
      if (e.datos == null) {
        t.remove(e.id);
      } else {
        t[e.id] = Map<String, dynamic>.of(e.datos!);
      }
      porTabla.putIfAbsent(e.tabla, () => []).add((id: e.id, datos: e.datos == null ? null : Map<String, dynamic>.of(e.datos!)));
    }
    for (final e in porTabla.entries) {
      for (final o in _oyentes[e.key] ?? const []) {
        o(e.value);
      }
    }
  }
}

void main() {
  final hoy = DateTime(2026, 12, 17);

  Future<Nube> conectar(AlmacenFalso al) async {
    final a = Aula(idProfesor: 'pana')..hoy = hoy;
    final n = Nube(a, al)..empezar();
    await n.listo;
    return n;
  }

  test('lo de un móvil llega al otro, y solo se escribe lo cambiado', () async {
    final al = AlmacenFalso();
    final uno = await conectar(al);
    // Subir los datos de ejemplo (como una importación).
    cargarEjemplo(uno.aula, hoy);
    await uno.subir(esperar: true);
    final total = al.escrituras;
    expect(total, greaterThan(100));

    final otro = await conectar(al);
    await pumpEventQueue();
    expect(otro.aula.alumnos.length, uno.aula.alumnos.length);
    expect(otro.aula.sesiones.length, uno.aula.sesiones.length);
    expect(otro.aula.festivos, uno.aula.festivos);

    // Un cambio en el primero: una sola escritura, y el otro lo ve.
    uno.aula.marcar('2026-12-17', 'alm1', false);
    await uno.subir(esperar: true);
    expect(al.escrituras, total + 1);
    expect(otro.aula.sesion('2026-12-17', 'alm1')?.asiste, isFalse);
    // Y lo que llega no se vuelve a escribir (no hay eco).
    await otro.subir(esperar: true);
    expect(al.escrituras, total + 1);

    // Borrar un festivo en el otro: desaparece en el primero.
    otro.aula.ponerFestivo('2026-12-08', null);
    await otro.subir(esperar: true);
    expect(uno.aula.esFestivo('2026-12-08'), isFalse);
  });
}
