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
import 'examenes_hoy.dart';
import 'ficha_page.dart';
import 'inicio.dart';
import 'piezas.dart';
import 'separadores.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Las licencias de las letras (OFL), para «Acerca de → Licencias».
  LicenseRegistry.addLicense(() async* {
    for (final (fuente, fichero) in [('Nunito', 'nunito')]) {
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

  // Para comparar diseños en el navegador: ?cab=0..2 (ver Cabecera).
  estiloCabecera = int.tryParse(q['cab'] ?? '') ?? estiloCabecera;
  // ?pest=n: la pestaña que sale abierta (Separadores).
  pestanaDeCaptura = int.tryParse(q['pest'] ?? '');
  // Y el aviso de próximos exámenes en Hoy: ?exh=0..2 (ver examenes_hoy.dart).
  estiloExamenHoy = int.tryParse(q['exh'] ?? '') ?? estiloExamenHoy;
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

class AppAula extends StatelessWidget {
  const AppAula({super.key, required this.aula, required this.inicio});
  final Aula aula;
  final Widget inicio;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Iconos claros sobre la cabecera azul; la barra de gestos de abajo,
      // del color de la barra de secciones.
      value: SystemUiOverlayStyle.light.copyWith(
        systemNavigationBarColor: const Color(0xFFFFFDF7),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: MaterialApp(
        title: 'Aula de estudio',
        debugShowCheckedModeBanner: false,
        theme: temaApp(),
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        scaffoldMessengerKey: mensajes,
        builder: (context, child) => AulaScope(aula: aula, child: child!),
        home: inicio,
      ),
    );
  }
}
