// El arranque en el móvil: entrar con Google → cargar los datos de la nube →
// elegir quién eres (la primera vez) → la app. Si la cuenta no está en la
// lista de correos con acceso, se dice claramente y se ofrece cambiar de cuenta.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'datos/aula.dart';
import 'datos/firebase.dart';
import 'datos/nube.dart';
import 'estilo.dart';
import 'inicio.dart';
import 'piezas.dart';

/// La sincronización en marcha (Ajustes la usa para importar y para salir).
Nube? nubeAula;

class Arranque extends StatefulWidget {
  const Arranque({super.key, required this.aula, required this.hoy});
  final Aula aula;
  final DateTime hoy;

  @override
  State<Arranque> createState() => _ArranqueState();
}

enum _Fase { entrar, cargando, sinAcceso, fallo, elegir, listo }

class _ArranqueState extends State<Arranque> {
  late final StreamSubscription<User?> _sub;
  var _fase = _Fase.cargando;
  String? _uid, _fallo;
  var _empezado = false;

  @override
  void initState() {
    super.initState();
    _sub = FirebaseAuth.instance.authStateChanges().listen(_cambioDeCuenta);
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  Future<void> _cambioDeCuenta(User? u, {bool otraVez = false}) async {
    // authStateChanges repite el usuario a veces: solo cuenta si cambia.
    if (_empezado && !otraVez && u?.uid == _uid) return;
    _empezado = true;
    await nubeAula?.parar();
    nubeAula = null;
    widget.aula.removeListener(_guardarPreferencias);
    _uid = u?.uid;
    if (u == null) {
      widget.aula.vaciar();
      setState(() => _fase = _Fase.entrar);
      return;
    }
    setState(() => _fase = _Fase.cargando);
    final nube = nubeAula = Nube(widget.aula, FirestoreAlmacen())..empezar();
    try {
      await nube.listo;
    } catch (e) {
      if (!mounted || nubeAula != nube) return;
      await nube.parar();
      setState(() {
        _fase = esSinPermiso(e) ? _Fase.sinAcceso : _Fase.fallo;
        _fallo = '$e';
      });
      return;
    }
    if (!mounted || nubeAula != nube) return;
    vigilarAdministrador();
    // Quién eres: lo último elegido en este móvil, si sigue existiendo.
    final id = await _leerPreferencia();
    final a = widget.aula..hoy = widget.hoy;
    final vale = id == Aula.todos || a.profesores.any((p) => p.id == id);
    a.idProfesor = vale ? id! : '';
    a.addListener(_guardarPreferencias);
    setState(() => _fase = vale ? _Fase.listo : _Fase.elegir);
  }

  // ───── Preferencias de este móvil (quién eres) ─────

  static Future<File> get _fichero async => File(
    '${(await getApplicationDocumentsDirectory()).path}/preferencias.json',
  );

  Future<String?> _leerPreferencia() async {
    try {
      final f = await _fichero;
      if (!f.existsSync()) return null;
      return (jsonDecode(await f.readAsString()) as Map)['idProfesor']
          as String?;
    } catch (_) {
      return null;
    }
  }

  String? _guardado;
  Future<void> _guardarPreferencias() async {
    final id = widget.aula.idProfesor;
    if (id == _guardado || id.isEmpty) return;
    _guardado = id;
    await (await _fichero).writeAsString(jsonEncode({'idProfesor': id}));
  }

  @override
  Widget build(BuildContext context) => switch (_fase) {
    _Fase.listo => Inicio(aula: widget.aula, hoy: widget.hoy),
    _Fase.entrar => const _Entrar(),
    _Fase.cargando => const _Pantalla(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: C.azul),
          SizedBox(height: 16),
          Text('Cargando los datos…', style: TextStyle(color: C.suave)),
        ],
      ),
    ),
    _Fase.sinAcceso => _Pantalla(
      child: _Mensaje(
        titulo: 'Esta cuenta no tiene acceso',
        texto:
            '${FirebaseAuth.instance.currentUser?.email ?? 'Esta cuenta'} no está en la lista de '
            'correos que pueden usar la app. Pide que la añadan (Ajustes → Usuarios con acceso) '
            'o entra con otra cuenta.',
        boton: 'Entrar con otra cuenta',
        alPulsar: salir,
      ),
    ),
    _Fase.fallo => _Pantalla(
      child: _Mensaje(
        titulo: 'No se han podido cargar los datos',
        texto: 'Revisa la conexión y vuelve a intentarlo.\n\n($_fallo)',
        boton: 'Reintentar',
        alPulsar: () =>
            _cambioDeCuenta(FirebaseAuth.instance.currentUser, otraVez: true),
      ),
    ),
    _Fase.elegir => _Pantalla(
      child: _Elegir(
        aula: widget.aula,
        alElegir: (id) {
          widget.aula.elegirProfesor(id);
          setState(() => _fase = _Fase.listo);
        },
      ),
    ),
  };
}

/// Fondo de papel con el logo arriba, para las pantallas del arranque.
class _Pantalla extends StatelessWidget {
  const _Pantalla({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    // Sin cabecera azul: iconos oscuros arriba para que se vean sobre el papel.
    value: SystemUiOverlayStyle.dark,
    child: Scaffold(
      body: Papel(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Logo(tam: 84, color: C.azul),
                  const SizedBox(height: 10),
                  const Text(
                    'Aula de estudio',
                    style: TextStyle(
                      fontFamily: F.mano,
                      fontWeight: FontWeight.w700,
                      fontSize: 32,
                      color: C.azul,
                    ),
                  ),
                  const SizedBox(height: 28),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Mensaje extends StatelessWidget {
  const _Mensaje({
    required this.titulo,
    required this.texto,
    required this.boton,
    required this.alPulsar,
  });
  final String titulo, texto, boton;
  final VoidCallback alPulsar;

  @override
  Widget build(BuildContext context) => Pegatina(
    cinta: C.cintas[0],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontFamily: F.mano,
            fontWeight: FontWeight.w700,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 8),
        Text(texto, style: const TextStyle(color: C.suave)),
        const SizedBox(height: 16),
        BotonGrande(texto: boton, onTap: alPulsar),
      ],
    ),
  );
}

class _Entrar extends StatefulWidget {
  const _Entrar();
  @override
  State<_Entrar> createState() => _EntrarState();
}

class _EntrarState extends State<_Entrar> {
  var _entrando = false;
  String? _error;

  Future<void> _entrar() async {
    setState(() {
      _entrando = true;
      _error = null;
    });
    final e = await entrarConGoogle();
    if (mounted) {
      setState(() {
        _entrando = false;
        _error = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) => _Pantalla(
    child: Pegatina(
      cinta: C.cintas[0],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Entra con tu cuenta de Google. Solo pueden entrar los correos de la lista del aula.',
            style: TextStyle(color: C.suave),
          ),
          const SizedBox(height: 16),
          BotonGrande(
            texto: _entrando ? 'Entrando…' : 'Entrar con Google',
            onTap: _entrando ? null : _entrar,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(color: C.no, fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
    ),
  );
}

class _Elegir extends StatelessWidget {
  const _Elegir({required this.aula, required this.alElegir});
  final Aula aula;
  final void Function(String) alElegir;

  @override
  Widget build(BuildContext context) => Pegatina(
    cinta: C.cintas[0],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '¿Quién eres?',
          style: TextStyle(
            fontFamily: F.mano,
            fontWeight: FontWeight.w700,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Verás tus alumnos y apuntarás tus clases. Se puede cambiar cuando quieras en el círculo amarillo de arriba.',
          style: TextStyle(color: C.suave),
        ),
        const SizedBox(height: 14),
        for (final p in aula.profesores) ...[
          BotonGrande(
            texto: p.nombre,
            color: Colors.white,
            onTap: () => alElegir(p.id),
          ),
          const SizedBox(height: 10),
        ],
        if (aula.profesores.length > 1)
          BotonGrande(
            texto: '👥 Todos (solo consultar y cobrar)',
            color: Colors.white,
            onTap: () => alElegir(Aula.todos),
          ),
        if (aula.profesores.isEmpty)
          const Text(
            'Aún no hay datos. Entra en Más → Ajustes → «Traer mis datos de la hoja de Google».',
            style: TextStyle(color: C.suave),
          ),
        if (aula.profesores.isEmpty) ...[
          const SizedBox(height: 12),
          BotonGrande(texto: 'Seguir', onTap: () => alElegir('')),
        ],
      ],
    ),
  );
}
