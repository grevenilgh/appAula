// Guardado en el propio móvil (mientras no hay Firebase): todos los datos en
// un fichero aula.json dentro de la app. Se escribe solo, poco después de
// cada cambio, y se lee al abrir. Si no hay fichero, se empieza con los datos
// de ejemplo. En el navegador no se guarda (es solo para mirar).

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'aula.dart';
import 'ejemplo.dart';
import 'guardar.dart';

/// El de la app (lo abre el arranque). null en las pruebas.
Fichero? ficheroAula;

class Fichero {
  Fichero._(this._archivo, this._aula);
  final File? _archivo;
  final Aula _aula;
  Timer? _espera;

  /// Abre el fichero y llena el aula con lo guardado (o con el ejemplo).
  static Future<Fichero> abrir(Aula aula, DateTime hoy) async {
    File? f;
    if (!kIsWeb) {
      try {
        f = File(
          '${(await getApplicationDocumentsDirectory()).path}/aula.json',
        );
      } catch (_) {}
    }
    var cargado = false;
    if (f != null && f.existsSync()) {
      cargado = cargarTexto(aula, await f.readAsString());
    }
    if (!cargado) cargarEjemplo(aula, hoy);
    aula.hoy = hoy;
    final fichero = Fichero._(f, aula);
    aula.addListener(fichero._programar);
    return fichero;
  }

  /// true si los datos se guardan (en el móvil sí; en el navegador no).
  bool get guarda => _archivo != null;

  void _programar() {
    if (_archivo == null) return;
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 400), () => guardar);
  }

  /// Escribe ya (primero en un fichero aparte y luego lo cambia de nombre,
  /// para no dejarlo a medias si el móvil se apaga justo entonces).
  Future<void> get guardar {
    final f = _archivo;
    if (f == null) return Future.value();
    _espera?.cancel();
    // De uno en uno: si ya se está escribiendo, este va detrás.
    return _cola = _cola
        .then((_) async {
          final tmp = File('${f.path}.tmp');
          await tmp.writeAsString(aulaATexto(_aula), flush: true);
          await tmp.rename(f.path);
        })
        .catchError((Object e) => debugPrint('No se pudo guardar: $e'));
  }

  Future<void> _cola = Future.value();

  /// Borra lo guardado y vuelve a los datos de ejemplo.
  Future<void> volverAlEjemplo(Aula aula) async {
    aula.vaciar();
    cargarEjemplo(aula, aula.hoy);
    aula.avisar();
    await guardar;
  }
}
