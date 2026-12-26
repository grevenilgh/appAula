import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'datos/aula.dart';

import 'package:firebase_core/firebase_core.dart';

import 'actualizar.dart';
import 'arranque.dart';
import 'datos/fichero.dart';
import 'estilo.dart';
import 'ficha_page.dart';
import 'inicio.dart';
import 'piezas.dart';
import 'preferencias.dart';
import 'separadores.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Las licencias de las letras (OFL), para «Acerca de → Licencias».
  LicenseRegistry.addLicense(() async* {
    for (final (fuente, fichero) in [
      ('Nunito', 'nunito'),
      ('Noto Emoji', 'notoemoji'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        fuente,
      ], await rootBundle.loadString('assets/fonts/OFL-$fichero.txt'));
    }
  });

  // Solo en el navegador y para capturas: ?hoy=yyyy-MM-dd fija el día y
  // ?p=0..5 abre una sección.
  final q = kIsWeb ? Uri.base.queryParameters : const <String, String>{};
  final hoy = DateUtils.dateOnly(
    DateTime.tryParse(q['hoy'] ?? '') ?? DateTime.now(),
  );

  // El tema de este móvil; en el navegador, ?tema=oficina|noche.
  await cargarTema();
  if (kIsWeb) temaElegido.value = TemaApp.de(q['tema']);
  // ?pest=n: la pestaña que sale abierta (Separadores).
  pestanaDeCaptura = int.tryParse(q['pest'] ?? '');
  final aula = Aula(idProfesor: '')..hoy = hoy;
  final Widget inicio;
  if (kIsWeb) {
    // En el navegador (para mirar y hacer capturas): datos de ejemplo.
    ficheroAula = await Fichero.abrir(aula, hoy);
    // Para capturas: ?nueva=1 hace como si hubiera una versión nueva.
    if (q['nueva'] == '1') {
      actualizador.available = const Release(
        name: '0.1.1',
        build: 120,
        apkUrl: '',
        size: 66 << 20,
      );
    }
    // ?ficha=alm1 abre directamente la ficha de un alumno (capturas).
    inicio = q['ficha'] != null
        ? PaginaEncima(child: FichaPage(aula: aula, idAlumno: q['ficha']!, hoy: hoy))
        : Inicio(
            aula: aula,
            hoy: hoy,
            seccion: int.tryParse(q['p'] ?? '') ?? 0,
          );
  } else {
    // En el móvil: los datos de verdad, en Firebase (entrar con Google).
    await Firebase.initializeApp();
    // ¿Hay versión nueva en GitHub? Si la hay, Inicio lo avisa.
    actualizador.check();
    inicio = Arranque(aula: aula, hoy: hoy);
  }
  aula.alBloquear = () => mensajes.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          aula.esTodos
              ? '👥 Con «Todos» solo se consulta (y se cobra en Pagos). Elige tu nombre en el círculo de arriba.'
              : '🕰 Es un curso pasado: solo consulta. Cámbialo en el círculo de arriba.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );

  runApp(AppAula(aula: aula, inicio: inicio));
}

/// Para avisar desde fuera de las pantallas (p. ej. «solo consulta»).
final mensajes = GlobalKey<ScaffoldMessengerState>();

class AppAula extends StatefulWidget {
  const AppAula({super.key, required this.aula, required this.inicio});
  final Aula aula;
  final Widget inicio;

  @override
  State<AppAula> createState() => _AppAulaState();
}

class _AppAulaState extends State<AppAula> {
  @override
  void initState() {
    super.initState();
    temaElegido.addListener(_cambioDeTema);
  }

  @override
  void dispose() {
    temaElegido.removeListener(_cambioDeTema);
    super.dispose();
  }

  /// Repinta TODO, también lo que Flutter daría por igual (los `const`), sin
  /// perder dónde se estaba: los colores salen de C, no del contexto.
  void _cambioDeTema() {
    void todo(Element e) {
      e.markNeedsBuild();
      e.visitChildren(todo);
    }

    todo(context as Element);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // La hora arriba y la barra de gestos de abajo, según el tema.
      value: barrasMovil(),
      child: MaterialApp(
        title: 'Aula de estudio',
        debugShowCheckedModeBanner: false,
        theme: temaApp(),
        // Al momento: si no, las letras tardarían más que los colores.
        themeAnimationDuration: Duration.zero,
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        scaffoldMessengerKey: mensajes,
        builder: (context, child) =>
            AulaScope(aula: widget.aula, child: child!),
        home: widget.inicio,
      ),
    );
  }
}
