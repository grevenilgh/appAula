// Lo que toca Firebase de verdad: entrar con Google, la base de datos
// (Firestore) como almacén de lib/datos/nube.dart y la lista de correos con
// acceso (documento config/acceso: «correos», los que entran, y «admins»,
// los administradores; lo leen las reglas de seguridad, firestore.rules).
// Solo en el móvil (Android).

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'nube.dart';

/// El cliente «web» del proyecto de Firebase (client_type 3 de
/// android/app/google-services.json). No es secreto: Google lo pide para
/// darnos la prueba de identidad que entiende Firebase.
const _clienteServidor =
    '480123996766-egmrf49ncjp015u3ji6t4u9sndob4m66.apps.googleusercontent.com';

Future<void>? _iniciado;

Future<void> _iniciar() => _iniciado ??= GoogleSignIn.instance.initialize(
  serverClientId: _clienteServidor,
);

/// Entrar con Google. Devuelve null si va bien, o un texto para la persona.
Future<String?> entrarConGoogle() async {
  try {
    await _iniciar();
    final cuenta = await GoogleSignIn.instance.authenticate();
    final token = cuenta.authentication.idToken;
    if (token == null) return 'Google no ha dado permiso. Prueba otra vez.';
    await FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: token),
    );
    return null;
  } on GoogleSignInException catch (e) {
    if (e.code == GoogleSignInExceptionCode.canceled) {
      return 'Has cancelado la entrada.';
    }
    return 'No se ha podido entrar con Google (${e.code.name}). ¿Hay conexión?';
  } on FirebaseAuthException catch (e) {
    return 'No se ha podido entrar (${e.code}).';
  }
}

Future<void> salir() async {
  await _vigilaAdmin?.cancel();
  _vigilaAdmin = null;
  administrador.value = false;
  await _iniciar();
  await GoogleSignIn.instance.signOut();
  await FirebaseAuth.instance.signOut();
}

/// ¿El error es «esta cuenta no tiene permiso»?
bool esSinPermiso(Object e) =>
    e is FirebaseException && e.code == 'permission-denied';

class FirestoreAlmacen implements Almacen {
  final _db = FirebaseFirestore.instance;

  @override
  StreamSubscription<void> escuchar(
    String tabla,
    void Function(List<CambioNube>) alCambiar,
    void Function(Object) alFallar,
  ) => _db
      .collection(tabla)
      .snapshots()
      .listen(
        (q) => alCambiar([
          for (final c in q.docChanges)
            (
              id: c.doc.id,
              datos: c.type == DocumentChangeType.removed ? null : c.doc.data(),
            ),
        ]),
        onError: alFallar,
      );

  @override
  Future<void> escribir(List<Escritura> lote) {
    final b = _db.batch();
    for (final e in lote) {
      final ref = _db.collection(e.tabla).doc(e.id);
      if (e.datos == null) {
        b.delete(ref);
      } else {
        b.set(ref, e.datos!);
      }
    }
    return b.commit();
  }
}

/// La lista de correos con acceso (Ajustes → Usuarios con acceso).
final _acceso = FirebaseFirestore.instance.collection('config').doc('acceso');

Stream<List<String>> correosConAcceso() => _acceso.snapshots().map(
  (d) => [
    for (final c in (d.data()?['correos'] as List? ?? const [])) c.toString(),
  ],
);

/// Cambia solo «correos» (los administradores se quedan como están). Las
/// reglas solo lo dejan a un administrador.
Future<void> ponerCorreos(List<String> correos) => _acceso.set({
  'correos': correos.map((c) => c.trim().toLowerCase()).toSet().toList(),
}, SetOptions(merge: true));

List<String> _lista(Object? l) => [
  for (final c in (l is List ? l : const [])) c.toString().toLowerCase(),
];

/// ¿Esta cuenta es administradora? Solo ella trae y exporta los datos y
/// cambia quién entra (Ajustes). La lista «admins» se pone a mano en la
/// consola de Firebase (docs/SEGURIDAD.md) y las reglas la hacen cumplir.
final administrador = ValueNotifier<bool>(false);

/// Los administradores, para marcarlos en «Usuarios con acceso».
Stream<List<String>> administradores() =>
    _acceso.snapshots().map((d) => _lista(d.data()?['admins']));

StreamSubscription<void>? _vigilaAdmin;

/// Sigue la lista de administradores mientras se usa la app.
void vigilarAdministrador() {
  _vigilaAdmin?.cancel();
  _vigilaAdmin = _acceso.snapshots().listen((d) {
    final yo = correoActual?.toLowerCase();
    final admins = d.data()?['admins'];
    administrador.value = yo != null && _lista(admins).contains(yo);
  }, onError: (_) => administrador.value = false);
}

String? get correoActual => FirebaseAuth.instance.currentUser?.email;
