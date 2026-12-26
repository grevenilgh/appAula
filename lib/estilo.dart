// Los temas de la app (Ajustes → Tema). «Cuaderno» es el estilo de siempre,
// «A+B, más toque» (docs/maquetas, ?t=e): cabecera azul de la escuadra del
// logo, amarillo de los carteles, papel con renglones y tarjetas como
// pegatinas. «Oficina» (azul marino y blanco) y «Noche» (oscuro) son los
// sobrios que eligió el usuario el 2026-12-26 (docs/maquetas/temas.html):
// tarjetas rectas y finas, iconos de línea en vez de emojis y el color solo
// para avisar. «Lila» (elegido el mismo día entre dos, docs/maquetas/lila.html)
// es sobrio en las formas pero vivo: cabecera en degradado, sombras y un color
// por alumno.
// Las pantallas no llevan colores a mano: los toman de C, que da los del
// tema elegido (por eso no pueden ir en `const`).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum TemaApp {
  cuaderno('Cuaderno', 'El de siempre, con color'),
  lila('Lila', 'Rosa y morado, con volumen'),
  oficina('Oficina', 'Sobrio, azul marino'),
  noche('Noche', 'Oscuro');

  const TemaApp(this.nombre, this.descripcion);
  final String nombre, descripcion;

  static TemaApp de(String? id) =>
      values.where((t) => t.name == id).firstOrNull ?? cuaderno;
}

/// El tema elegido. La app (main.dart) lo escucha y se repinta entera.
final temaElegido = ValueNotifier<TemaApp>(TemaApp.cuaderno);

/// Todos los colores de un tema.
class Paleta {
  const Paleta({
    required this.sobrio,
    this.vivo = false,
    required this.oscuro,
    required this.radio,
    required this.azul,
    required this.azulClaro,
    required this.azulOscuro,
    required this.azulSuave,
    required this.amarillo,
    required this.amarilloSuave,
    required this.sobreAmarillo,
    required this.papel,
    required this.carta,
    required this.renglon,
    required this.tinta,
    required this.elegido,
    required this.texto,
    required this.suave,
    required this.campo,
    required this.campoBorde,
    required this.sobre,
    required this.barra,
    required this.barraTexto,
    required this.barraSuave,
    required this.avatar,
    required this.avatarTexto,
    required this.si,
    required this.siFondo,
    required this.siBorde,
    required this.no,
    required this.noFondo,
    required this.noBorde,
    required this.ambar,
    required this.avisoFondo,
    required this.avisoTexto,
    required this.parcialFondo,
    required this.parcialTexto,
    required this.festivo,
    required this.festivoFuerte,
    required this.movida,
    required this.previsto,
    required this.sombra,
    required this.mensaje,
    required this.alumnos,
    required this.separadores,
  });

  /// Sin adornos: tarjetas rectas, iconos de línea, pestañas subrayadas.
  final bool sobrio;

  /// Sobrio, pero con volumen y colores (Lila): cabecera en bloque, sombras
  /// suaves, un color por alumno, pestañas y recuadros rellenos.
  final bool vivo;
  final bool oscuro;

  /// Lo redondas que son las tarjetas.
  final double radio;

  /// El color de la marca (letras, enlaces) y su degradado en la cabecera.
  final Color azul, azulClaro, azulOscuro, azulSuave;

  /// El de los botones principales, y la letra que va encima.
  final Color amarillo, amarilloSuave, sobreAmarillo;

  /// Fondo de la pantalla, de las tarjetas, líneas finas y bordes.
  final Color papel, carta, renglon, tinta, elegido;
  final Color texto, suave, campo, campoBorde;

  /// La letra encima de un relleno fuerte (azul, verde, rojo).
  final Color sobre;

  /// La barra de la app, arriba.
  final Color barra, barraTexto, barraSuave;

  /// El círculo de los alumnos en los temas sobrios (todos iguales).
  final Color avatar, avatarTexto;
  final Color si, siFondo, siBorde, no, noFondo, noBorde;
  final Color ambar, avisoFondo, avisoTexto, parcialFondo, parcialTexto;
  final Color festivo, festivoFuerte, movida, previsto;
  final Color sombra, mensaje;

  /// Un color por alumno (el horario; en Cuaderno, también su círculo).
  final List<Color> alumnos;
  final List<Color> separadores;
}

const paletas = <TemaApp, Paleta>{
  TemaApp.cuaderno: Paleta(
    sobrio: false,
    oscuro: false,
    radio: 12,
    azul: Color(0xFF1F5FA8),
    azulClaro: Color(0xFF2A74C4),
    azulOscuro: Color(0xFF1A4F8F),
    azulSuave: Color(0xFFE3EDF9),
    amarillo: Color(0xFFF7C815),
    amarilloSuave: Color(0xFFFFF6D1),
    sobreAmarillo: Color(0xFF1F3B60),
    papel: Color(0xFFFBF9F1),
    carta: Colors.white,
    renglon: Color(0xFFDFE9F5),
    tinta: Color(0xFF1F3B60), // bordes de pegatina
    elegido: Color(0xFF1F3B60),
    texto: Color(0xFF1D2A3A),
    suave: Color(0xFF5B6B80),
    campo: Color(0xFFF3F6FA),
    campoBorde: Color(0xFF9FB3CC),
    sobre: Colors.white,
    barra: Color(0xFFFFFDF7),
    barraTexto: Color(0xFF1F5FA8),
    barraSuave: Color(0xFF5B6B80),
    avatar: Color(0xFF2A74C4),
    avatarTexto: Colors.white,
    si: Color(0xFF1E8F55),
    siFondo: Color(0xFFE6F5EC),
    siBorde: Color(0xFFA9DCBF),
    no: Color(0xFFCF3D3A),
    noFondo: Color(0xFFFDECEA),
    noBorde: Color(0xFFF2B8B5),
    ambar: Color(0xFFB27800),
    avisoFondo: Color(0xFFFFF3CD),
    avisoTexto: Color(0xFF8A6200),
    parcialFondo: Color(0xFFEDF6D2),
    parcialTexto: Color(0xFF4E6B12),
    festivo: Color(0xFFFFE8B8),
    festivoFuerte: Color(0xFFFFC94D),
    movida: Color(0xFF8E5CC2),
    previsto: Color(0xFFAAB4C3),
    sombra: Color(0x381F3B60),
    mensaje: Color(0xFF1F3B60),
    alumnos: [
      Color(0xFF2A74C4),
      Color(0xFFF0A500),
      Color(0xFF2E9E5B),
      Color(0xFF8E5CC2),
      Color(0xFFE05A5A),
      Color(0xFF17A2B8),
      Color(0xFFD4619C),
      Color(0xFF6C8A1F),
    ],
    separadores: [
      Color(0xFF1F5FA8), // azul
      Color(0xFF2E9E5B), // verde
      Color(0xFFE8A400), // amarillo
      Color(0xFFD9534F), // rojo
      Color(0xFF7B55B8), // morado
    ],
  ),
  TemaApp.lila: Paleta(
    sobrio: true,
    vivo: true,
    oscuro: false,
    radio: 14,
    azul: Color(0xFF5B3A82),
    azulClaro: Color(0xFF5B3A82),
    azulOscuro: Color(0xFFB84C85),
    azulSuave: Color(0xFFEDE5F7),
    amarillo: Color(0xFF6A4597),
    amarilloSuave: Color(0xFFF0E7FA),
    sobreAmarillo: Colors.white,
    papel: Color(0xFFF7F4FB),
    carta: Colors.white,
    renglon: Color(0xFFEEE7F5),
    tinta: Color(0xFFE6DDF0),
    elegido: Color(0xFF6A4597),
    texto: Color(0xFF2C2338),
    suave: Color(0xFF6C6079),
    campo: Color(0xFFF5F1FA),
    campoBorde: Color(0xFFCDBFDD),
    sobre: Colors.white,
    barra: Colors.white,
    barraTexto: Color(0xFF5B3A82),
    barraSuave: Color(0xFF6C6079),
    avatar: Color(0xFFEDE5F7),
    avatarTexto: Color(0xFF5B3A82),
    si: Color(0xFF29735A),
    siFondo: Color(0xFFE3F2EC),
    siBorde: Color(0xFFB0D6C7),
    no: Color(0xFFB03A5E),
    noFondo: Color(0xFFFBE6ED),
    noBorde: Color(0xFFEDBBCB),
    ambar: Color(0xFF96600F),
    avisoFondo: Color(0xFFFBF0DB),
    avisoTexto: Color(0xFF80540D),
    parcialFondo: Color(0xFFF1F4DF),
    parcialTexto: Color(0xFF55641F),
    festivo: Color(0xFFFBE8CF),
    festivoFuerte: Color(0xFFF3CB8E),
    movida: Color(0xFF9466B8),
    previsto: Color(0xFFBBB2C6),
    sombra: Color(0x1F4B2E63),
    mensaje: Color(0xFF4A3159),
    alumnos: [
      Color(0xFF7C5CBF),
      Color(0xFFB27426),
      Color(0xFF38857C),
      Color(0xFFBF5089),
      Color(0xFF5076BD),
      Color(0xFF9E4E70),
      Color(0xFF63844A),
      Color(0xFF9460BA),
    ],
    separadores: [Color(0xFF6A4597)],
  ),
  TemaApp.oficina: Paleta(
    sobrio: true,
    oscuro: false,
    radio: 8,
    azul: Color(0xFF1D3557),
    azulClaro: Color(0xFF1D3557),
    azulOscuro: Color(0xFF1D3557),
    azulSuave: Color(0xFFE3E9F2),
    amarillo: Color(0xFF1D3557),
    amarilloSuave: Color(0xFFE3E9F2),
    sobreAmarillo: Colors.white,
    papel: Color(0xFFF3F5F8),
    carta: Colors.white,
    renglon: Color(0xFFE3E7ED),
    tinta: Color(0xFFDCE1E8),
    elegido: Color(0xFF1D3557),
    texto: Color(0xFF1B2738),
    suave: Color(0xFF5C6878),
    campo: Color(0xFFF1F4F8),
    campoBorde: Color(0xFFC3CBD6),
    sobre: Colors.white,
    barra: Color(0xFF1D3557),
    barraTexto: Colors.white,
    barraSuave: Color(0xFFC5CFDD),
    avatar: Color(0xFFE3E9F2),
    avatarTexto: Color(0xFF1D3557),
    si: Color(0xFF29734F),
    siFondo: Color(0xFFE5F1EB),
    siBorde: Color(0xFFB4D3C4),
    no: Color(0xFFB5413C),
    noFondo: Color(0xFFF8E9E8),
    noBorde: Color(0xFFE3BBB9),
    ambar: Color(0xFF9A6A0C),
    avisoFondo: Color(0xFFF8EFDB),
    avisoTexto: Color(0xFF7A5510),
    parcialFondo: Color(0xFFEFF2E0),
    parcialTexto: Color(0xFF54651F),
    festivo: Color(0xFFF3E6C8),
    festivoFuerte: Color(0xFFE9CE8E),
    movida: Color(0xFF76609B),
    previsto: Color(0xFFB3BBC7),
    sombra: Colors.transparent,
    mensaje: Color(0xFF1D3557),
    alumnos: [
      Color(0xFF4A6FA5),
      Color(0xFF9A7B3F),
      Color(0xFF4F8A6E),
      Color(0xFF7A6A9B),
      Color(0xFFA5655F),
      Color(0xFF4F8792),
      Color(0xFF96688A),
      Color(0xFF717F52),
    ],
    separadores: [Color(0xFF1D3557)],
  ),
  TemaApp.noche: Paleta(
    sobrio: true,
    oscuro: true,
    radio: 12,
    azul: Color(0xFFA3C3F0),
    azulClaro: Color(0xFFA3C3F0),
    azulOscuro: Color(0xFFA3C3F0),
    azulSuave: Color(0xFF26344A),
    amarillo: Color(0xFF8FB4E8),
    amarilloSuave: Color(0xFF26344A),
    sobreAmarillo: Color(0xFF14181F),
    papel: Color(0xFF14181F),
    carta: Color(0xFF1D232D),
    renglon: Color(0xFF2B3340),
    tinta: Color(0xFF303846),
    elegido: Color(0xFFA3C3F0),
    texto: Color(0xFFE9EDF3),
    suave: Color(0xFF9BA6B6),
    campo: Color(0xFF262E3A),
    campoBorde: Color(0xFF465163),
    sobre: Color(0xFF10151B),
    barra: Color(0xFF1A2029),
    barraTexto: Color(0xFFE9EDF3),
    barraSuave: Color(0xFF9BA6B6),
    avatar: Color(0xFF2C3747),
    avatarTexto: Color(0xFFBCD3F3),
    si: Color(0xFF5DB98C),
    siFondo: Color(0xFF1D3A2E),
    siBorde: Color(0xFF2F5E49),
    no: Color(0xFFE8877F),
    noFondo: Color(0xFF402525),
    noBorde: Color(0xFF6B3B39),
    ambar: Color(0xFFE2B45C),
    avisoFondo: Color(0xFF3B311C),
    avisoTexto: Color(0xFFE8C47C),
    parcialFondo: Color(0xFF333A20),
    parcialTexto: Color(0xFFC6D68C),
    festivo: Color(0xFF3F3520),
    festivoFuerte: Color(0xFF6E5722),
    movida: Color(0xFFB79BE0),
    previsto: Color(0xFF667285),
    sombra: Colors.transparent,
    mensaje: Color(0xFF364255),
    alumnos: [
      Color(0xFF7FA8E0),
      Color(0xFFD9B06A),
      Color(0xFF74C29B),
      Color(0xFFB59CDD),
      Color(0xFFE0928B),
      Color(0xFF74BFCC),
      Color(0xFFD594BE),
      Color(0xFFAFC07A),
    ],
    separadores: [Color(0xFFA3C3F0)],
  ),
};

abstract final class C {
  static Paleta get _p => paletas[temaElegido.value]!;

  static bool get sobrio => _p.sobrio;
  static bool get vivo => _p.vivo;
  static bool get oscuro => _p.oscuro;

  /// Sin color ni volumen: Oficina y Noche.
  static bool get plano => sobrio && !vivo;
  static double get radio => _p.radio;

  static Color get azul => _p.azul;
  static Color get azulClaro => _p.azulClaro;
  static Color get azulOscuro => _p.azulOscuro;
  static Color get azulSuave => _p.azulSuave;
  static Color get amarillo => _p.amarillo;
  static Color get amarilloSuave => _p.amarilloSuave;
  static Color get sobreAmarillo => _p.sobreAmarillo;
  static Color get papel => _p.papel;
  static Color get carta => _p.carta;
  static Color get renglon => _p.renglon;
  static Color get tinta => _p.tinta;
  static Color get elegido => _p.elegido;
  static Color get texto => _p.texto;
  static Color get suave => _p.suave;
  static Color get campo => _p.campo;
  static Color get campoBorde => _p.campoBorde;
  static Color get sobre => _p.sobre;
  static Color get barra => _p.barra;
  static Color get barraTexto => _p.barraTexto;
  static Color get barraSuave => _p.barraSuave;
  static Color get avatar => _p.avatar;
  static Color get avatarTexto => _p.avatarTexto;
  static Color get si => _p.si;
  static Color get siFondo => _p.siFondo;
  static Color get siBorde => _p.siBorde;
  static Color get no => _p.no;
  static Color get noFondo => _p.noFondo;
  static Color get noBorde => _p.noBorde;
  static Color get ambar => _p.ambar;
  static Color get avisoFondo => _p.avisoFondo;
  static Color get avisoTexto => _p.avisoTexto;
  static Color get parcialFondo => _p.parcialFondo;
  static Color get parcialTexto => _p.parcialTexto;
  static Color get festivo => _p.festivo;
  static Color get festivoFuerte => _p.festivoFuerte;
  static Color get movida => _p.movida;
  static Color get previsto => _p.previsto;
  static Color get sombra => _p.sombra;
  static Color get mensaje => _p.mensaje;
  static List<Color> get alumnos => _p.alumnos;
  static List<Color> get separadores => _p.separadores;
}

abstract final class F {
  // La letra de los títulos y nombres: Nunito, la misma del texto (la eligió
  // el usuario entre Kalam, Nunito, Baloo 2 y Poppins). Se puede probar otra
  // al construir con --dart-define=LETRA=… si está en pubspec.yaml.
  static const mano = String.fromEnvironment('LETRA', defaultValue: 'Nunito');
  static const texto = 'Nunito';

  /// Los emojis en un solo trazo, del color del texto (temas sobrios).
  static const iconos = 'NotoEmoji';
}

ThemeData temaApp() {
  final esquema = ColorScheme.fromSeed(
    seedColor: C.azul,
    primary: C.azul,
    surface: C.carta,
    brightness: C.oscuro ? Brightness.dark : Brightness.light,
  );
  return ThemeData(
    fontFamily: F.texto,
    // En los sobrios, los emojis de los textos salen como iconos de línea.
    fontFamilyFallback: C.sobrio ? const [F.iconos] : null,
    scaffoldBackgroundColor: C.papel,
    colorScheme: C.sobrio
        ? esquema.copyWith(
            onSurface: C.texto,
            onPrimary: C.sobre,
            secondaryContainer: C.azulSuave,
            onSecondaryContainer: C.azul,
            outline: C.campoBorde,
            outlineVariant: C.tinta,
          )
        : esquema,
    textSelectionTheme: TextSelectionThemeData(cursorColor: C.azul),
  );
}

/// Los iconos del móvil (hora, batería) sobre la barra de la app, y la barra
/// de gestos de abajo, del color de la barra de secciones.
SystemUiOverlayStyle barrasMovil({bool papel = false}) {
  final claro = papel ? !C.oscuro : C.barra.computeLuminance() > .5;
  return (claro ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
      .copyWith(
        systemNavigationBarColor: C.sobrio ? C.carta : C.barra,
        systemNavigationBarIconBrightness: C.oscuro
            ? Brightness.light
            : Brightness.dark,
      );
}

/// El fondo: papel con renglones azules en Cuaderno; liso en los sobrios.
class Papel extends StatelessWidget {
  const Papel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Renglones(C.papel, C.sobrio ? null : C.renglon),
    child: child,
  );
}

class _Renglones extends CustomPainter {
  _Renglones(this.fondo, this.linea);
  final Color fondo;
  final Color? linea;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = fondo);
    if (linea == null) return;
    final p = Paint()
      ..color = linea!
      ..strokeWidth = 1;
    for (double y = 27.5; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_Renglones old) =>
      old.fondo != fondo || old.linea != linea;
}
