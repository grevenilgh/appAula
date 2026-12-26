// Sincronizar el aula con la base de datos en la nube (Firestore). Una
// colección por tabla (lib/datos/guardar.dart), un documento por fila con su ID.
//
// - Lo que llega de la nube (de este móvil o del otro) se pone en el aula.
// - Lo que cambia en el aula se compara con lo último que se sabe de la nube
//   y solo se escriben las filas cambiadas (y se borran las quitadas).
// - Sin conexión, Firestore guarda los cambios y los manda al volver.
//
// El almacén es una interfaz para poder probarlo sin Firestore (test/nube_test).

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'aula.dart';
import 'guardar.dart';

/// Un cambio que llega de la nube: fila puesta (mapa) o quitada (null).
typedef CambioNube = ({String id, Map<String, dynamic>? datos});

/// Una escritura: poner (datos) o borrar (null).
typedef Escritura = ({String tabla, String id, Map<String, Object?>? datos});

abstract class Almacen {
  /// Escucha una colección. `alCambiar` recibe los cambios (la primera vez,
  /// todo lo que hay). `alFallar` recibe el error (p. ej. sin permiso).
  StreamSubscription<void> escuchar(
    String tabla,
    void Function(List<CambioNube>) alCambiar,
    void Function(Object) alFallar,
  );

  /// Escribe un lote (Firestore admite hasta 500 por lote).
  Future<void> escribir(List<Escritura> lote);
}

class Nube {
  Nube(this.aula, this.almacen);
  final Aula aula;
  final Almacen almacen;

  /// Lo último que se sabe de la nube: tabla → id → firma.
  final _base = <String, Map<String, String>>{};
  final _subs = <StreamSubscription<void>>[];
  final _cargadas = <String>{};
  final _listo = Completer<void>();
  Timer? _espera;
  Future<void> _cola = Future.value();

  /// Se completa cuando ha llegado todo por primera vez (de la nube o de la
  /// copia del móvil, si no hay conexión). Falla si no hay permiso.
  Future<void> get listo => _listo.future;

  /// Último error al escuchar o escribir (null = todo bien).
  final error = ValueNotifier<Object?>(null);

  void empezar() {
    aula.vaciar();
    for (final t in tablas) {
      _base[t.nombre] = {};
      _subs.add(
        almacen.escuchar(t.nombre, (c) => _recibir(t, c), (e) {
          error.value = e;
          if (!_listo.isCompleted) _listo.completeError(e);
        }),
      );
    }
    aula.addListener(_programar);
  }

  Future<void> parar() async {
    aula.removeListener(_programar);
    _espera?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
  }

  void _recibir(Tabla<Object> t, List<CambioNube> cambios) {
    final base = _base[t.nombre]!;
    var algo = false;
    // Las puestas, todas juntas al final (cada una sale una vez por aviso).
    final puestas = <Map<String, dynamic>>[];
    for (final c in cambios) {
      final datos = c.datos;
      if (datos == null) {
        base.remove(c.id);
        t.quitar(aula, c.id);
        algo = true;
        continue;
      }
      final m = {...datos, 'id': c.id};
      final f = firma(m);
      if (base[c.id] == f) continue; // es lo nuestro de vuelta
      base[c.id] = f;
      puestas.add(m);
      algo = true;
    }
    if (puestas.isNotEmpty) t.ponerVarias(aula, puestas);
    final primera = _cargadas.add(t.nombre);
    if (primera && _cargadas.length == tablas.length && !_listo.isCompleted) {
      _listo.complete();
    }
    if (algo) aula.avisar();
  }

  void _programar() {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 300), () => subir());
  }

  /// Escribe ya lo que haya cambiado. Firestore lo apunta al momento en el
  /// móvil y lo manda cuando puede: normalmente no se espera a la nube
  /// (sin conexión no llegaría nunca). Con `esperar` (la importación) sí, y
  /// `alAvanzar` cuenta las filas que ya han llegado.
  Future<void> subir({bool esperar = false, void Function(int hechas, int total)? alAvanzar}) {
    _espera?.cancel();
    return _cola = _cola.then((_) async {
      final lote = <Escritura>[];
      for (final t in tablas) {
        final base = _base[t.nombre];
        if (base == null) continue;
        final ahora = t.filas(aula);
        for (final e in ahora.entries) {
          final f = firma(e.value);
          if (base[e.key] == f) continue;
          base[e.key] = f;
          lote.add((tabla: t.nombre, id: e.key, datos: Map.of(e.value)..remove('id')));
        }
        for (final id in base.keys.where((id) => !ahora.containsKey(id)).toList()) {
          base.remove(id);
          lote.add((tabla: t.nombre, id: id, datos: null));
        }
      }
      for (var i = 0; i < lote.length; i += 450) {
        final trozo = lote.sublist(i, i + 450 > lote.length ? lote.length : i + 450);
        final envio = almacen.escribir(trozo).then((_) => error.value = null);
        if (esperar) {
          await envio;
          alAvanzar?.call(i + trozo.length, lote.length);
        } else {
          unawaited(envio.catchError((Object e) {
            error.value = e;
          }));
        }
      }
    });
  }
}
