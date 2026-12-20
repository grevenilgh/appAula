// Pantalla Horario: la parrilla semanal (L–V × medias horas) calculada con
// los alumnos activos y su horario. Cada alumno sale desde su hora de entrada
// durante sus horas: el primer tramo normal y los siguientes atenuados; en
// cada tramo, cuántos hay. Columna de hoy resaltada y fila «sin hora».
// Tocar un nombre abre su ficha. 🖨 hace un PDF apaisado para imprimirlo o
// compartirlo (en la web: ventana aparte; aquí, el diálogo de Android).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'ficha_page.dart';
import 'piezas.dart';

const _nombresDia = {'L': 'Lunes', 'M': 'Martes', 'X': 'Miércoles', 'J': 'Jueves', 'V': 'Viernes'};

String _hora(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

/// Nombre corto para la parrilla: «Lucía M.».
String _corto(Alumno a) {
  final p = a.nombre.trim().split(RegExp(r'\s+'));
  return p.length > 1 ? '${p.first} ${p[1][0]}.' : p.first;
}

class HorarioPage extends StatelessWidget {
  const HorarioPage({super.key, required this.aula, required this.hoy, this.onVolver});
  final Aula aula;
  final DateTime hoy;
  final VoidCallback? onVolver;

  int get curso => aula.curso;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: aula,
      builder: (context, _) {
        final h = aula.horarioSemanal(curso);
        final vacio = h.desde == null && h.sinHora.values.every((l) => l.isEmpty);
        return Column(
          children: [
            Cabecera(
              titulo: 'Horario',
              sub: 'semana tipo · curso $curso-${(curso + 1) % 100}',
              profesor: aula.profesor?.nombre ?? '',
              onVolver: onVolver,
              accion: vacio
                  ? null
                  : Material(
                      color: Colors.white.withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => imprimirHorario(aula, curso),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          child: Text('🖨 Imprimir', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
            ),
            Expanded(
              child: Papel(
                child: vacio
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: Pegatina(
                          child: Text(
                            'Ningún alumno activo tiene horario. Ponlo en su ficha (días y hora de entrada).',
                            style: TextStyle(color: C.suave),
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          const Padding(
                            padding: EdgeInsets.fromLTRB(14, 8, 14, 0),
                            child: Text(
                              'Con dos dedos (o dos toques) amplía y muévete. Toca un nombre para abrir su ficha.',
                              style: TextStyle(fontSize: 12.5, color: C.suave),
                            ),
                          ),
                          Expanded(
                            child: _Lienzo(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (aula.esTodos) const TituloSeccion('👥 Todos los profesores'),
                            Pegatina(
                              recta: true,
                              padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
                              child: _Parrilla(aula: aula, h: h, hoy: hoy),
                            ),
                            // En «Todos», debajo, el de cada profesor por separado.
                            if (aula.esTodos)
                              for (final p in aula.profesores)
                                if (aula.horarioSemanal(curso, soloProfesor: p.id) case final hp
                                    when hp.desde != null || hp.sinHora.values.any((l) => l.isNotEmpty)) ...[
                                  TituloSeccion('🧑‍🏫 ${p.nombre}'),
                                  Pegatina(
                                    recta: true,
                                    padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
                                    child: _Parrilla(aula: aula, h: hp, hoy: hoy),
                                  ),
                                ],
                          ],
                        ),
                      ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Al abrir, la semana entera a la vista (encogida para caber de ancho y de
/// alto). Con dos dedos se amplía y se mueve como una foto; dos toques
/// amplían ahí mismo y otros dos vuelven a verla entera.
class _Lienzo extends StatefulWidget {
  const _Lienzo({required this.child});
  final Widget child;

  /// Ancho de la parrilla: horas + cinco días + márgenes de la pegatina.
  static const ancho = _Parrilla._anchoHora + 5 * _Parrilla._anchoDia + 44;

  @override
  State<_Lienzo> createState() => _LienzoState();
}

class _LienzoState extends State<_Lienzo> {
  final _t = TransformationController();
  final _contenido = GlobalKey();

  /// El hueco y lo que mide la parrilla, para encajarla.
  Size _hueco = Size.zero, _medida = Size.zero;
  double _entera = 1;
  Offset _toque = Offset.zero;

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  /// La semana entera, centrada. La escala va en los tres ejes, como la
  /// pone el propio InteractiveViewer (si no, cree que no está encogida).
  Matrix4 _encajada() {
    final s = _entera;
    final x = (_hueco.width - _medida.width * s) / 2;
    final y = (_hueco.height - _medida.height * s).clamp(0, double.infinity) / 2;
    return Matrix4.identity()
      ..translateByDouble(x, y.toDouble(), 0, 1)
      ..scaleByDouble(s, s, s, 1);
  }

  /// Tras pintar: si ha cambiado el hueco o la parrilla, se vuelve a encajar.
  void _medir(Size hueco) {
    final medida = _contenido.currentContext?.size;
    if (medida == null || medida.isEmpty) return;
    if (medida == _medida && hueco == _hueco) return;
    _hueco = hueco;
    _medida = medida;
    final s = [hueco.width / medida.width, hueco.height / medida.height].reduce((a, b) => a < b ? a : b);
    setState(() => _entera = s);
    _t.value = _encajada();
  }

  void _dosToques() {
    final ahora = _t.value.getMaxScaleOnAxis();
    if (ahora > _entera * 1.2) {
      _t.value = _encajada();
      return;
    }
    // Ampliar a lo que se lee bien (como a lo ancho, o algo más) donde se tocó.
    final s = (_hueco.width / _Lienzo.ancho * 1.6).clamp(_entera * 1.5, 3.0);
    final punto = _t.toScene(_toque);
    _t.value = Matrix4.identity()
      ..translateByDouble(_toque.dx - punto.dx * s, _toque.dy - punto.dy * s, 0, 1)
      ..scaleByDouble(s, s, s, 1);
  }

  /// Dónde y cuándo se apoyó el dedo, y el último toque corto.
  (Offset, Duration)? _abajo, _ultimo;

  void _alLevantar(PointerUpEvent e) {
    final abajo = _abajo;
    _abajo = null;
    // Solo toques: ni arrastrar ni dejar el dedo puesto.
    if (abajo == null || (e.localPosition - abajo.$1).distance > 12 || e.timeStamp - abajo.$2 > const Duration(milliseconds: 300)) {
      _ultimo = null;
      return;
    }
    final antes = _ultimo;
    if (antes != null && e.timeStamp - antes.$2 < const Duration(milliseconds: 400) && (e.localPosition - antes.$1).distance < 40) {
      _ultimo = null;
      _toque = e.localPosition;
      _dosToques();
    } else {
      _ultimo = (e.localPosition, e.timeStamp);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final hueco = c.biggest;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _medir(hueco);
      });
      // Los dos toques se cuentan a mano (Listener): así no compiten con
      // los dedos del zoom ni con tocar un nombre.
      return Listener(
        onPointerDown: (e) => _abajo = (e.localPosition, e.timeStamp),
        onPointerUp: _alLevantar,
        child: InteractiveViewer(
          transformationController: _t,
          constrained: false,
          minScale: _entera,
          maxScale: 3,
          // Lo justo para que, vista entera, pueda quedar centrada.
          boundaryMargin: _medida.isEmpty
              ? EdgeInsets.zero
              : EdgeInsets.symmetric(
                  horizontal: ((_hueco.width / _entera - _medida.width) / 2).clamp(0, double.infinity),
                  vertical: ((_hueco.height / _entera - _medida.height) / 2).clamp(0, double.infinity),
                ),
          child: SizedBox(
            key: _contenido,
            width: _Lienzo.ancho,
            child: Padding(padding: const EdgeInsets.fromLTRB(10, 10, 10, 10), child: widget.child),
          ),
        ),
      );
    },
  );
}

typedef _Horario = ({
  Map<String, List<({Alumno alumno, int ini, int fin, String profesor})>> eventos,
  Map<String, List<Alumno>> sinHora,
  int? desde,
  int? hasta,
});

class _Parrilla extends StatelessWidget {
  const _Parrilla({required this.aula, required this.h, required this.hoy});
  final Aula aula;
  final _Horario h;
  final DateTime hoy;

  static const _anchoDia = 104.0;
  static const _anchoHora = 46.0;

  @override
  Widget build(BuildContext context) {
    final letraHoy = diaDe(hoy);
    final tramos = <int>[
      if (h.desde != null)
        for (var t = h.desde!; t < h.hasta!; t += 30) t,
    ];
    final haySinHora = h.sinHora.values.any((l) => l.isNotEmpty);

    void abrir(Alumno a) => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => FichaPage(aula: aula, idAlumno: a.id, hoy: hoy)),
    );

    Widget chip(Alumno a, {bool sigue = false, String prof = ''}) {
      final c = colorAlumno(aula, a.id);
      return GestureDetector(
        onTap: () => abrir(a),
        child: Container(
          margin: const EdgeInsets.only(bottom: 3),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: c.withValues(alpha: sigue ? .10 : .22),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: c.withValues(alpha: sigue ? .3 : .8), width: 1.2),
          ),
          child: Text(
            prof.isEmpty ? _corto(a) : '${_corto(a)} ·${prof.length > 3 ? prof.substring(0, 3) : prof}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: C.texto.withValues(alpha: sigue ? .45 : 1),
            ),
          ),
        ),
      );
    }

    Widget celda(String d, Widget child, {bool ocupado = false}) => Container(
      width: _anchoDia,
      constraints: const BoxConstraints(minHeight: 34),
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 1),
      decoration: BoxDecoration(
        color: d == letraHoy ? C.amarilloSuave : (ocupado ? Colors.white : C.papel),
        border: const Border(
          left: BorderSide(color: C.renglon, width: 1),
          bottom: BorderSide(color: C.renglon, width: 1),
        ),
      ),
      child: child,
    );

    final filas = <Widget>[
      // Cabecera de días
      Row(
        children: [
          const SizedBox(width: _anchoHora),
          for (final d in diasSemana)
            Container(
              width: _anchoDia,
              padding: const EdgeInsets.symmetric(vertical: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: d == letraHoy ? C.amarillo : Colors.transparent,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              ),
              child: Text(
                '${_nombresDia[d]}${d == letraHoy ? ' •' : ''}',
                style: const TextStyle(fontFamily: F.mano, fontWeight: FontWeight.w700, fontSize: 15.5),
              ),
            ),
        ],
      ),
      for (final t in tramos)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: _anchoHora,
                child: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    _hora(t),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: t % 60 == 0 ? FontWeight.w800 : FontWeight.w500,
                      color: C.suave,
                    ),
                  ),
                ),
              ),
              for (final d in diasSemana)
                () {
                  final presentes = h.eventos[d]!.where((e) => e.ini < t + 30 && e.fin > t).toList();
                  return celda(
                    d,
                    ocupado: presentes.isNotEmpty,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (presentes.isNotEmpty)
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '${presentes.length}',
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: C.suave),
                            ),
                          ),
                        for (final e in presentes) chip(e.alumno, sigue: !(e.ini >= t && e.ini < t + 30), prof: e.profesor),
                      ],
                    ),
                  );
                }(),
            ],
          ),
        ),
      if (haySinHora)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(
                width: _anchoHora,
                child: Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Text('sin\nhora', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: C.no)),
                ),
              ),
              for (final d in diasSemana)
                celda(
                  d,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [for (final a in h.sinHora[d]!) chip(a)],
                  ),
                ),
            ],
          ),
        ),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: filas);
  }
}

/// Abre el diálogo de imprimir / compartir con el horario en PDF.
Future<void> imprimirHorario(Aula aula, int curso) async {
  final bytes = await pdfHorario(aula, curso);
  await Printing.layoutPdf(
    name: 'Horario $curso-${(curso + 1) % 100}',
    format: PdfPageFormat.a4.landscape,
    onLayout: (_) async => bytes,
  );
}

/// El horario en PDF apaisado (A4), con las letras de la app.
Future<Uint8List> pdfHorario(Aula aula, int curso) async {
  final h = aula.horarioSemanal(curso);
  final texto = pw.Font.ttf(await rootBundle.load('assets/fonts/Nunito-700.ttf'));
  final mano = pw.Font.ttf(await rootBundle.load('assets/fonts/Nunito-800.ttf'));
  PdfColor pdfColor(Color c, double alpha) => PdfColor(
    1 - alpha * (1 - c.r),
    1 - alpha * (1 - c.g),
    1 - alpha * (1 - c.b),
  );
  final tramos = <int>[
    if (h.desde != null)
      for (var t = h.desde!; t < h.hasta!; t += 30) t,
  ];
  final haySinHora = h.sinHora.values.any((l) => l.isNotEmpty);

  pw.Widget chip(Alumno a, bool sigue, [String prof = '']) {
    final c = colorAlumno(aula, a.id);
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 1.5),
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: pw.BoxDecoration(
        color: pdfColor(c, sigue ? .10 : .25),
        borderRadius: pw.BorderRadius.circular(3),
        border: pw.Border.all(color: pdfColor(c, sigue ? .3 : .8), width: .6),
      ),
      child: pw.Text(prof.isEmpty ? _corto(a) : '${_corto(a)} ·${prof.length > 3 ? prof.substring(0, 3) : prof}', style: pw.TextStyle(font: texto, fontSize: 7.5, color: sigue ? PdfColors.grey600 : PdfColors.black)),
    );
  }

  final doc = pw.Document(title: 'Horario');
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(22),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Horario · ${aula.profesor?.nombre ?? ''} · curso $curso-${(curso + 1) % 100}',
            style: pw.TextStyle(font: mano, fontSize: 16, color: PdfColor.fromInt(0xFF1F5FA8)),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400, width: .5),
            columnWidths: {0: const pw.FixedColumnWidth(36)},
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  pw.SizedBox(),
                  for (final d in diasSemana)
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(3),
                      child: pw.Text(_nombresDia[d]!, style: pw.TextStyle(font: texto, fontSize: 9), textAlign: pw.TextAlign.center),
                    ),
                ],
              ),
              for (final t in tramos)
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(2),
                      child: pw.Text(_hora(t), style: pw.TextStyle(font: texto, fontSize: 7.5)),
                    ),
                    for (final d in diasSemana)
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(2),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                          children: [
                            for (final e in h.eventos[d]!.where((e) => e.ini < t + 30 && e.fin > t))
                              chip(e.alumno, !(e.ini >= t && e.ini < t + 30), e.profesor),
                          ],
                        ),
                      ),
                  ],
                ),
              if (haySinHora)
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(2),
                      child: pw.Text('sin hora', style: pw.TextStyle(font: texto, fontSize: 7)),
                    ),
                    for (final d in diasSemana)
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(2),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                          children: [for (final a in h.sinHora[d]!) chip(a, false)],
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ],
      ),
    ),
  );
  return doc.save();
}
