// El aviso de versión nueva (lib/actualizar.dart), sin internet.

import 'dart:convert';

import 'package:aula/actualizar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Lo que devuelve la API de GitHub para la última release.
Map<String, Object?> publicada(String tag, {bool apk = true}) => {
  'tag_name': tag,
  'assets': [
    if (apk)
      {
        'name': 'Aula.apk',
        'browser_download_url': 'https://example.com/$tag/Aula.apk',
        'size': 6,
      },
  ],
};

Updater con(Object? respuesta, {int actual = 50, int codigo = 200}) => Updater(
  client: MockClient((_) async => http.Response(jsonEncode(respuesta), codigo)),
  currentBuild: () async => actual,
  install: (_) async {},
);

void main() {
  test('lee la versión y el número de la etiqueta', () {
    final r = Release.fromGitHub(publicada('v0.1.0-57'))!;
    expect(r.name, '0.1.0');
    expect(r.build, 57);
    expect(r.apkUrl, 'https://example.com/v0.1.0-57/Aula.apk');
  });

  test('sin APK o con otra etiqueta no hay versión', () {
    expect(Release.fromGitHub(publicada('v0.1.0-57', apk: false)), isNull);
    expect(Release.fromGitHub(publicada('ultima')), isNull);
  });

  test('avisa solo si el número publicado es mayor', () async {
    final nueva = con(publicada('v0.1.0-57'));
    await nueva.check();
    expect(nueva.available?.build, 57);

    final igual = con(publicada('v0.1.0-50'));
    await igual.check();
    expect(igual.available, isNull);
    expect(igual.checkFailed, isFalse);
  });

  test('sin ninguna publicada (404) no es un fallo', () async {
    final u = con({'message': 'Not Found'}, codigo: 404);
    await u.check();
    expect(u.available, isNull);
    expect(u.checkFailed, isFalse);
  });

  test('si GitHub falla, se dice', () async {
    final u = con({}, codigo: 500);
    await u.check();
    expect(u.checkFailed, isTrue);
  });

  test('al volver a la app solo pregunta si hace rato', () async {
    var veces = 0;
    final u = Updater(
      client: MockClient((_) async {
        veces++;
        return http.Response('{}', 404);
      }),
      currentBuild: () async => 1,
    );
    await u.checkSiToca();
    await u.checkSiToca();
    expect(veces, 1);
    u.comprobada = DateTime.now().subtract(const Duration(hours: 4));
    await u.checkSiToca();
    expect(veces, 2);
  });

  test('si GitHub pide esperar (403), se dice y se reintenta antes', () async {
    final u = con({'message': 'rate limit'}, codigo: 403);
    await u.check();
    expect(u.checkFailed, isTrue);
    expect(u.ocupado, isTrue);
    expect(
      DateTime.now().difference(u.comprobada!).inMinutes,
      greaterThanOrEqualTo(119),
    );
  });
}
