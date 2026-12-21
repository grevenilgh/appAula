// Pantalla Hoy: pasar lista del día. Asiste / Falta en cada alumno (pulsar
// lo que ya está marcado lo deja pendiente), lo trabajado con sus horas y
// avisos de exámenes cercanos. Flechas para cambiar de día.

import 'package:flutter/material.dart';

import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'examen_form.dart';
import 'examenes_hoy.dart';
import 'piezas.dart';

class HoyPage extends StatefulWidget {
  const HoyPage({super.key, required this.aula, required this.hoy, required this.dia});
  final Aula aula;
  final DateTime hoy;

  /// El día que se está viendo (compartido: el calendario Mes lo cambia).
  final ValueNotifier<DateTime> dia;

  @override
  State<HoyPage> createState() => _HoyPageState();
}

class _HoyPageState extends State<HoyPage> {
  DateTime get dia => widget.dia.value;
  set dia(DateTime d) => widget.dia.value = d;

  String get fecha => fechaTexto(dia);

  void _mover(int dias) {
    FocusScope.of(context).unfocus();
    dia = dia.add(Duration(days: dias));
  }

  Future<void> _elegirDia() async {
    final d = await showDatePicker(
      context: context,
      initialDate: dia,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es'),
    );
    if (d != null) dia = d;
  }

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    return ListenableBuilder(
      listenable: Listenable.merge([aula, widget.dia]),
      builder: (context, _) {
        final filas = aula.filasHoy(fecha);
        final asisten = filas.where((f) => f.sesion?.asiste == true).length;
        final faltan = filas.where((f) => f.sesion?.asiste == false).length;
        final previstos = filas.where((f) => f.previstas > 0).length;
        final esHoy = fecha == fechaTexto(widget.hoy);
        final festivo = aula.esFestivo(fecha);
        return Column(
          children: [
            Cabecera(
              titulo: '${nombreDia(dia)} ${dia.day}',
              sub:
                  '${nombreMes(dia.month)}${esHoy ? ' · hoy' : ''} · '
                  '${festivo ? 'festivo' : '$previstos previstos'}',
              profesor: aula.profesor?.nombre ?? '',
              onAtras: () => _mover(-1),
              onAdelante: () => _mover(1),
              onTitulo: _elegirDia,
            ),
            Expanded(
              child: Papel(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    _Resumen(
                      previstos: filas.length,
                      asisten: asisten,
                      faltan: faltan,
                      sinMarcar: filas.length - asisten - faltan,
                    ),
                    const SizedBox(height: 14),
                    if (filas.isEmpty)
                      Pegatina(
                        cinta: C.cintas[0],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: Text(
                            festivo
                                ? '🎉 Festivo: no hay clase'
                                : dia.weekday > 5
                                ? '😴 Fin de semana: nadie previsto'
                                : 'Nadie previsto este día',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: F.mano,
                              fontSize: 20,
                              color: C.suave,
                            ),
                          ),
                        ),
                      ),
                    for (final (i, f) in filas.indexed)
                      TarjetaHoy(
                        key: ValueKey('$fecha/${f.alumno.id}/${f.idProfesor}'),
                        aula: aula,
                        fecha: fecha,
                        fila: f,
                        indice: i,
                      ),
                    _BotonNoPrevisto(
                      onTap: () => _elegirNoPrevisto(context, filas),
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

  Future<void> _elegirNoPrevisto(BuildContext context, List<FilaHoy> filas) {
    final ya = filas.map((f) => f.alumno.id).toSet();
    final otros =
        widget.aula
              .alumnosDelCurso(cursoDe(dia))
              .where((a) => !ya.contains(a.id))
              .toList()
          ..sort((a, b) => a.nombre.compareTo(b.nombre));
    return hoja<void>(
      context,
      titulo: 'Alumno no previsto',
      contenido: (c) => otros.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Ya están todos en la lista de hoy.'),
            )
          : ListView(
              shrinkWrap: true,
              children: [
                for (final a in otros)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Avatar(
                      iniciales: a.iniciales,
                      color: colorAlumno(widget.aula, a.id),
                      tam: 38,
                    ),
                    title: Text(
                      a.nombre,
                      style: const TextStyle(
                        fontFamily: F.mano,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    subtitle: Text(widget.aula.nivelDe(a.id, cursoDe(dia))),
                    onTap: () {
                      widget.aula.anadirNoPrevisto(fecha, a.id);
                      Navigator.pop(c);
                      aviso(context, '${a.nombre}: apuntado que asiste');
                    },
                  ),
              ],
            ),
    );
  }
}


class _Resumen extends StatelessWidget {
  const _Resumen({
    required this.previstos,
    required this.asisten,
    required this.faltan,
    required this.sinMarcar,
  });
  final int previstos, asisten, faltan, sinMarcar;

  @override
  Widget build(BuildContext context) {
    Widget caja(int n, String t, Color color, double giro) => Expanded(
      child: Transform.rotate(
        angle: giro * 3.1416 / 180,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: C.tinta, width: 1.5),
            boxShadow: const [
              BoxShadow(color: Color(0x331F3B60), offset: Offset(1.5, 2)),
            ],
          ),
          child: Column(
            children: [
              Text(
                '$n',
                style: TextStyle(
                  fontFamily: F.mano,
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                  height: 1.2,
                  color: color,
                ),
              ),
              Text(t, style: const TextStyle(fontSize: 11.5, color: C.suave)),
            ],
          ),
        ),
      ),
    );
    return Row(
      children: [
        caja(previstos, 'en lista', C.texto, -1),
        caja(asisten, 'asisten', C.si, 1.2),
        caja(faltan, 'faltan', C.no, -1),
        caja(sinMarcar, 'sin marcar', C.texto, .8),
      ],
    );
  }
}

/// La tarjeta de un alumno en Hoy.
class TarjetaHoy extends StatefulWidget {
  const TarjetaHoy({
    super.key,
    required this.aula,
    required this.fecha,
    required this.fila,
    required this.indice,
  });
  final Aula aula;
  final String fecha;
  final FilaHoy fila;
  final int indice;

  @override
  State<TarjetaHoy> createState() => _TarjetaHoyState();
}

class _TarjetaHoyState extends State<TarjetaHoy> {
  late final diario = TextEditingController(
    text: widget.fila.sesion?.diario ?? '',
  );
  bool cambiado = false;

  @override
  void dispose() {
    diario.dispose();
    super.dispose();
  }

  num get horas {
    final s = widget.fila.sesion;
    if (s != null && s.duracion > 0) return s.duracion;
    return widget.fila.previstas > 0 ? widget.fila.previstas : 1;
  }

  void _guardar([num? nuevasHoras]) {
    widget.aula.guardarDiario(
      widget.fecha,
      widget.fila.alumno.id,
      diario.text,
      nuevasHoras ?? horas,
    );
    setState(() => cambiado = false);
    FocusScope.of(context).unfocus();
  }

  Future<void> _elegirHoras() async {
    const opciones = [0.5, 1, 1.5, 2, 2.5, 3, 3.5, 4];
    final h = await hoja<num>(
      context,
      titulo: 'Horas de clase',
      contenido: (c) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final o in {...opciones, horas})
            ChoiceChip(
              label: Text(horasTexto(o)),
              selected: o == horas,
              onSelected: (_) => Navigator.pop(c, o),
            ),
        ],
      ),
    );
    if (h != null) _guardar(h);
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.fila;
    final a = f.alumno;
    final asiste = f.sesion?.asiste;
    final curso = cursoDe(fechaDe(widget.fecha));
    final meta = [
      widget.aula.nivelDe(a.id, curso),
      if (f.entrada.isNotEmpty) f.entrada,
      if (f.previstas == 0) 'no previsto',
      if (f.profesor.isNotEmpty) '🧑‍🏫 ${f.profesor}',
    ].where((s) => s.isNotEmpty).join(' · ');
    // Sus exámenes de hoy en adelante: un aviso del color de lo cerca que
    // está el primero; al tocarlo, la lista (solo para mirar).
    final proximos = proximosExamenes(widget.aula, a.id, widget.fecha);
    // El de hoy (y los pasados sin nota), aparte y con su botón de nota.
    final paraNota = examenesParaNota(widget.aula, a.id, widget.fecha);
    void verlos() => verProximos(context, widget.aula, a, widget.fecha);
    final avatar = Avatar(iniciales: a.iniciales, color: colorAlumno(widget.aula, a.id));
    final diarioTxt = f.sesion?.diario ?? '';
    final movidaAl = RegExp(r'\(Movida al (\d\d/\d\d)\)').firstMatch(diarioTxt)?.group(1);
    final movidaDel = RegExp(r'\(Clase movida del (\d\d/\d\d)\)').firstMatch(diarioTxt)?.group(1);
    return Pegatina(
      indice: widget.indice,
      cinta: widget.indice < 2 ? C.cintas[widget.indice] : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (estiloExamenHoy == 2 && proximos.isNotEmpty)
                AvatarConExamen(avatar: avatar, lista: proximos, desde: widget.fecha, onTap: verlos)
              else
                avatar,
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            a.nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: F.mano,
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                              height: 1.15,
                              color: C.texto,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, color: C.suave),
                          ),
                        ),
                        if (estiloExamenHoy == 0 && proximos.isNotEmpty)
                          InsigniaExamen(lista: proximos, desde: widget.fecha, onTap: verlos),
                      ],
                    ),
                  ],
                ),
              ),
              BotonMarca(
                texto: '✓ Asiste',
                color: C.si,
                fondo: C.siFondo,
                borde: C.siBorde,
                activo: asiste == true,
                onTap: () =>
                    widget.aula.marcar(widget.fecha, a.id, true),
              ),
              const SizedBox(width: 6),
              BotonMarca(
                texto: '✕',
                color: C.no,
                fondo: C.noFondo,
                borde: C.noBorde,
                activo: asiste == false,
                onTap: () =>
                    widget.aula.marcar(widget.fecha, a.id, false),
              ),
            ],
          ),
          for (final g in paraNota)
            LineaExamenHoy(g: g, desde: widget.fecha, onNota: () => ponerNota(context, widget.aula, g)),
          if (estiloExamenHoy == 1 && proximos.isNotEmpty)
            PastillaExamen(lista: proximos, desde: widget.fecha, onTap: verlos),
          if (asiste == true) ...[
            const SizedBox(height: 10),
            BordeDiscontinuo(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 2, 6, 2),
                child: Row(
                  children: [
                    const Text('✍️', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: TextField(
                        controller: diario,
                        minLines: 1,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(fontSize: 14, color: C.texto),
                        decoration: const InputDecoration(
                          hintText: '¿Qué ha trabajado?',
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                        ),
                        onChanged: (_) {
                          if (!cambiado) setState(() => cambiado = true);
                        },
                      ),
                    ),
                    GestureDetector(
                      onTap: _elegirHoras,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: C.amarillo,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          horasTexto(horas),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: C.tinta,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (cambiado)
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: BotonMarca(
                    texto: 'Guardar',
                    color: C.azul,
                    fondo: Colors.white,
                    borde: C.azul,
                    activo: true,
                    onTap: _guardar,
                  ),
                ),
              ),
          ],
          if (movidaAl != null) Aviso('↪ Clase movida al $movidaAl'),
          if (movidaDel != null) Aviso('↪ Recupera la clase del $movidaDel'),
        ],
      ),
    );
  }
}

class _BotonNoPrevisto extends StatelessWidget {
  const _BotonNoPrevisto({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: C.amarillo,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: C.tinta, width: 2),
          boxShadow: const [BoxShadow(color: C.tinta, offset: Offset(2, 3))],
        ),
        child: const Text(
          '＋ Alumno no previsto',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: C.tinta,
          ),
        ),
      ),
    ),
  );
}
