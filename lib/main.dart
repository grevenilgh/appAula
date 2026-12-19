import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'datos/aula.dart';
import 'datos/ejemplo.dart';
import 'estilo.dart';
import 'inicio.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Las licencias de las letras (OFL), para «Acerca de → Licencias».
  LicenseRegistry.addLicense(() async* {
    for (final (fuente, fichero) in [('Kalam', 'kalam'), ('Nunito', 'nunito')]) {
      yield LicenseEntryWithLineBreaks(
        [fuente],
        await rootBundle.loadString('assets/fonts/OFL-$fichero.txt'),
      );
    }
  });

  // Solo en el navegador y para capturas: ?hoy=yyyy-MM-dd fija el día y
  // ?p=0..5 abre una sección.
  final q = kIsWeb ? Uri.base.queryParameters : const <String, String>{};
  final hoy = DateUtils.dateOnly(
    DateTime.tryParse(q['hoy'] ?? '') ?? DateTime.now(),
  );

  // De momento, datos de ejemplo en memoria. Luego: Firebase.
  final aula = Aula(idProfesor: '');
  cargarEjemplo(aula, hoy);

  runApp(
    AppAula(aula: aula, hoy: hoy, seccion: int.tryParse(q['p'] ?? '') ?? 0),
  );
}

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
        home: Inicio(aula: aula, hoy: hoy, seccion: seccion),
      ),
    );
  }
}
