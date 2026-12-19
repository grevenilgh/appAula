// Festivos del curso: los 10 meses de septiembre a junio en pequeño. Tocar un
// día lo marca como festivo (pide el motivo) o lo quita. Flechas: otro curso.
// Debajo, la lista de los festivos del curso. Los festivos solo informan: en
// Hoy y en Mes no sale nadie previsto ese día; no bloquean nada.

import 'package:flutter/material.dart';

import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'piezas.dart';

/// Marca o quita el festivo de un día (pregunta el motivo o confirma).
Future<void> cambiarFestivo(BuildContext context, Aula aula, String fecha) async {
  final actual = aula.festivos[fecha];
  if (actual != null) {
    final quitar = await confirmar(
      context,
      '¿Quitar el festivo${actual.isEmpty ? '' : ' «$actual»'} del ${fechaCorta(fecha)}?',
      si: 'Quitar',
    );
    if (quitar) aula.ponerFestivo(fecha, null);
    return;
  }
  final motivo = TextEditingController();
  await hoja<void>(
    context,
    titulo: 'Festivo · ${nombreDia(fechaDe(fecha))} ${fechaCorta(fecha)}',
    contenido: (c) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Campo(etiqueta: 'Motivo (opcional)', controller: motivo, pista: 'Navidad, fiesta local…', autofocus: true),
        BotonGrande(
          texto: '🎉 Marcar festivo',
          onTap: () {
            aula.ponerFestivo(fecha, motivo.text.trim().isEmpty ? 'Festivo' : motivo.text);
            Navigator.pop(c);
          },
        ),
      ],
    ),
  );
  motivo.dispose();
}

class FestivosPage extends StatefulWidget {
  const FestivosPage({super.key, required this.aula, required this.hoy, this.onVolver});
  final Aula aula;
  final DateTime hoy;
  final VoidCallback? onVolver;

  @override
  State<FestivosPage> createState() => _FestivosPageState();
}

const _mesesCurso = [9, 10, 11, 12, 1, 2, 3, 4, 5, 6];

class _FestivosPageState extends State<FestivosPage> {
  int get curso => widget.aula.curso;

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    return ListenableBuilder(
      listenable: aula,
      builder: (context, _) {
        final delCurso = aula.festivos.entries.where((e) => cursoDe(fechaDe(e.key)) == curso).toList()
          ..sort((a, b) => a.key.compareTo(b.key));
        return Column(
          children: [
            Cabecera(
              titulo: 'Festivos',
              sub: 'curso $curso-${(curso + 1) % 100} · ${delCurso.length} días',
              profesor: aula.profesor?.nombre ?? '',
              onVolver: widget.onVolver,
              onAtras: () => aula.elegirCurso(curso - 1),
              onAdelante: () => aula.elegirCurso(curso + 1),
            ),
            Expanded(
              child: Papel(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
                      child: Text(
                        'Toca un día para marcarlo o quitarlo como festivo. Esos días no sale nadie previsto en Hoy ni en Mes.',
                        style: TextStyle(fontSize: 12.5, color: C.suave),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (context, c) {
                        final ancho = (c.maxWidth - 10) / 2;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final (i, m) in _mesesCurso.indexed)
                              SizedBox(
                                width: ancho,
                                child: _MiniMes(
                                  aula: aula,
                                  anio: m >= 9 ? curso : curso + 1,
                                  mes: m,
                                  hoy: fechaTexto(widget.hoy),
                                  indice: i,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const TituloSeccion('Festivos de este curso'),
                    Pegatina(
                      cinta: C.cintas[0],
                      child: delCurso.isEmpty
                          ? const Text('Ninguno todavía.', style: TextStyle(color: C.suave))
                          : Column(
                              children: [
                                for (final e in delCurso)
                                  InkWell(
                                    onTap: () => cambiarFestivo(context, aula, e.key),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 6),
                                      child: Row(
                                        children: [
                                          const Text('🎉 ', style: TextStyle(fontSize: 16)),
                                          SizedBox(
                                            width: 110,
                                            child: Text(
                                              '${nombreDia(fechaDe(e.key)).substring(0, 3)} ${fechaCorta(e.key)}',
                                              style: const TextStyle(fontWeight: FontWeight.w800),
                                            ),
                                          ),
                                          Expanded(child: Text(e.value, style: const TextStyle(color: C.suave))),
                                          const Text('✕', style: TextStyle(color: C.suave)),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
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

class _MiniMes extends StatelessWidget {
  const _MiniMes({required this.aula, required this.anio, required this.mes, required this.hoy, required this.indice});
  final Aula aula;
  final int anio, mes, indice;
  final String hoy;

  @override
  Widget build(BuildContext context) {
    final primero = DateTime(anio, mes, 1);
    final dias = DateTime(anio, mes + 1, 0).day;
    final celdas = <Widget>[
      for (final l in ['L', 'M', 'X', 'J', 'V', 'S', 'D'])
        Center(child: Text(l, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: C.suave))),
      for (var i = 1; i < primero.weekday; i++) const SizedBox(),
      for (var d = 1; d <= dias; d++)
        () {
          final f = fechaTexto(DateTime(anio, mes, d));
          final fest = aula.esFestivo(f);
          final finde = DateTime(anio, mes, d).weekday > 5;
          return GestureDetector(
            onTap: () => cambiarFestivo(context, aula, f),
            child: Container(
              margin: const EdgeInsets.all(1),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fest ? const Color(0xFFFFC94D) : (finde ? C.campo : Colors.transparent),
                borderRadius: BorderRadius.circular(5),
                border: f == hoy ? Border.all(color: C.azul, width: 1.5) : null,
              ),
              child: Text(
                '$d',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: fest ? FontWeight.w800 : FontWeight.w600,
                  color: finde && !fest ? C.suave : C.texto,
                ),
              ),
            ),
          );
        }(),
    ];
    return Pegatina(
      indice: indice,
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
      child: Column(
        children: [
          Text(
            '${nombreMes(mes)[0].toUpperCase()}${nombreMes(mes).substring(1)} $anio',
            style: const TextStyle(fontFamily: F.mano, fontWeight: FontWeight.w700, fontSize: 15, color: C.azul),
          ),
          const SizedBox(height: 4),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1,
            children: celdas,
          ),
        ],
      ),
    );
  }
}
