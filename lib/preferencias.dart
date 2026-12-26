// Lo que recuerda ESTE móvil (preferencias.json, no va a la nube): quién eres
// y el tema. En el navegador no se guarda nada.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'estilo.dart';

Future<File> get _fichero async =>
    File('${(await getApplicationDocumentsDirectory()).path}/preferencias.json');

Map<String, dynamic>? _datos;
Future<void> _cola = Future.value();

Future<Map<String, dynamic>> _leer() async {
  if (_datos != null) return _datos!;
  try {
    final f = await _fichero;
    if (f.existsSync()) {
      return _datos = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    }
  } catch (_) {}
  return _datos = {};
}

Future<String?> leerPreferencia(String clave) async {
  if (kIsWeb) return null;
  final v = (await _leer())[clave];
  return v is String ? v : null;
}

/// Guarda una sin tocar las demás; de una en una, para que no se pisen.
Future<void> guardarPreferencia(String clave, String valor) {
  if (kIsWeb) return Future.value();
  return _cola = _cola.then((_) async {
    final d = await _leer();
    if (d[clave] == valor) return;
    d[clave] = valor;
    await (await _fichero).writeAsString(jsonEncode(d));
  }).catchError((_) {});
}

/// El tema guardado, antes de pintar nada.
Future<void> cargarTema() async =>
    temaElegido.value = TemaApp.de(await leerPreferencia('tema'));

/// Cambia el tema al momento y lo recuerda.
void elegirTema(TemaApp t) {
  temaElegido.value = t;
  guardarPreferencia('tema', t.name);
}
