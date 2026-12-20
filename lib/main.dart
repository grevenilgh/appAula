import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'datos/aula.dart';
import 'datos/fichero.dart';
import 'estilo.dart';
import 'inicio.dart';
import 'piezas.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Las licencias de las letras (OFL), para «Acerca de → Licencias».
  LicenseRegistry.addLicense(() async* {
    for (final (fuente, fichero) in [
      ('Kalam', 'kalam'),
      ('Nunito', 'nunito'),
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

  // De momento, los datos viven en un fichero del móvil (al principio, los
  // de ejemplo). Luego: Firebase.
  final aula = Aula(idProfesor: '')..hoy = hoy;
  final fichero = ficheroAula = await Fichero.abrir(aula, hoy);
  // Al salir de la app (o pasar a otra), se guarda en el momento.
  AppLifecycleListener(
    onPause: () => fichero.guardar,
    onHide: () => fichero.guardar,
  );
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

  runApp(
    AppAula(aula: aula, hoy: hoy, seccion: int.tryParse(q['p'] ?? '') ?? 0),
  );
}

/// Para avisar desde fuera de las pantallas (p. ej. «solo consulta»).
final mensajes = GlobalKey<ScaffoldMessengerState>();

class AppAula extends StatelessWidget {
  const AppAula({
    super.key,
    required this.aula,
    required this.hoy,
    this.seccion = 0,
  });
  final Aula aula;
  final DateTime hoy;
  final int seccion;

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
        home: Inicio(aula: aula, hoy: hoy, seccion: seccion),
      ),
    );
  }
}
