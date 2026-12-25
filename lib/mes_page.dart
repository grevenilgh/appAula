// Pantalla Mes: el calendario del mes con un puntito por alumno y día (verde
// asiste, rojo falta, gris previsto, morado movida) y 📝 si hay examen.
// Al tocar un día, debajo sale su lista con las acciones: apuntar examen,
// mover la clase, abrir el día en Hoy, ver la ficha y marcar festivo.
// En la app web cada día llevaba chips con nombres; en el móvil no caben.

import 'package:flutter/material.dart';

import 'asistencia_mes.dart';
import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'examen_form.dart';
import 'ficha_page.dart';
import 'festivos_page.dart';
import 'piezas.dart';
import 'separadores.dart';

class MesPage extends StatefulWidget {
  const MesPage({
    super.key,
    required this.aula,
    required this.hoy,
    required this.onAbrirDia,
  });
  final Aula aula;
  final DateTime hoy;
  final ValueChanged<DateTime> onAbrirDia;

  @override
  State<MesPage> createState() => _MesPageState();
}

/// Colores de cada estado en el calendario.
Color colorEstado(String estado) => switch (estado) {
  'asiste' => C.si,
  'falta' => C.no,
  'movida' => const Color(0xFF8E5CC2),
  _ => const Color(0xFFAAB4C3),
};

String textoEstado(String estado) => switch (estado) {
  'asiste' => 'asiste',
  'falta' => 'falta',
  'movida' => 'clase movida',
  _ => 'previsto',
};

class _MesPageState extends State<MesPage> {
  late DateTime mes = DateTime(widget.hoy.year, widget.hoy.month);
  late DateTime elegido = widget.hoy;
  bool verFinde = false;

  /// 0 = calendario, 1 = asistencia (la tabla por alumno).
  late int pestana = (pestanaDeCaptura ?? 0).clamp(0, 1);

  String get hoy => fechaTexto(widget.hoy);

  void _moverMes(int n) => setState(() {
    mes = DateTime(mes.year, mes.month + n);
    final esteMes =
        widget.hoy.year == mes.year && widget.hoy.month == mes.month;
    elegido = esteMes ? widget.hoy : _primerDiaVisible(mes);
  });

  DateTime _primerDiaVisible(DateTime m) {
    var d = DateTime(m.year, m.month, 1);
    while (!verFinde && d.weekday > 5) {
      d = d.add(const Duration(days: 1));
    }
    return d;
  }

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    return ListenableBuilder(
      listenable: aula,
      builder: (context, _) {
        final nombre = nombreMes(mes.month);
        return Column(
          children: [
            Cabecera(
              titulo: '${nombre[0].toUpperCase()}${nombre.substring(1)}',
              sub: pestana == 0
                  ? '${mes.year} · toca un día para ver su lista'
                  : '${mes.year} · asistencia de cada alumno',
              profesor: aula.profesor?.nombre ?? '',
              onAtras: () => _moverMes(-1),
              onAdelante: () => _moverMes(1),
            ),
            Expanded(
              child: Papel(
                child: Separadores(
                  pestanas: const [
                    Pestana('📅', 'Calendario'),
                    Pestana('📊', 'Asistencia'),
                  ],
                  actual: pestana,
                  onCambio: (i) => setState(() => pestana = i),
                  hoja: (i) => i == 1
                      ? ListView(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
                          children: [
                            AsistenciaMes(aula: aula, mes: mes, hoy: hoy),
                            const Text(
                              'Clases: asiste + faltas + las previstas que quedan. '
                              'Toca 📅 para ver su calendario del mes.',
                              style: TextStyle(fontSize: 12.5, color: C.suave),
                            ),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
                          children: [
                            Pegatina(
                              padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                              child: _Calendario(
                                aula: aula,
                                mes: mes,
                                hoy: hoy,
                                elegido: fechaTexto(elegido),
                                verFinde: verFinde,
                                onElegir: (d) => setState(() => elegido = d),
                              ),
                            ),
                            const _Leyenda(),
                            // Debajo, junto a la leyenda, para que las
                            // pestañas queden pegadas a la cabecera.
                            _barraFinde(aula),
                            _PanelDia(
                              aula: aula,
                              dia: elegido,
                              hoy: hoy,
                              onAbrirDia: widget.onAbrirDia,
                              fechaHoy: widget.hoy,
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _barraFinde(Aula aula) {
    // ¿Hay algo en sábado o domingo este mes? (para avisar si están ocultos)
    final prefijo = fechaTexto(mes).substring(0, 7);
    bool finde(String f) => fechaDe(f).weekday > 5;
    final hayFinde =
        aula.sesiones.any(
          (s) => s.fecha.startsWith(prefijo) && finde(s.fecha),
        ) ||
        aula.agenda.any((g) => g.fecha.startsWith(prefijo) && finde(g.fecha)) ||
        aula.examenes.any((e) => e.fecha.startsWith(prefijo) && finde(e.fecha));
    return Row(
      children: [
        Expanded(
          child: Text(
            !verFinde && hayFinde ? '⚠️ Hay actividad en fin de semana' : '',
            style: const TextStyle(
              fontSize: 12.5,
              color: C.avisoTexto,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const Text(
          'Fines de semana',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: C.suave,
          ),
        ),
        Switch(
          value: verFinde,
          activeThumbColor: C.azul,
          onChanged: (v) => setState(() {
            verFinde = v;
            if (!v && elegido.weekday > 5) elegido = _primerDiaVisible(mes);
          }),
        ),
      ],
    );
  }
}

class _Calendario extends StatelessWidget {
  const _Calendario({
    required this.aula,
    required this.mes,
    required this.hoy,
    required this.elegido,
    required this.verFinde,
    required this.onElegir,
  });
  final Aula aula;
  final DateTime mes;
  final String hoy, elegido;
  final bool verFinde;
  final ValueChanged<DateTime> onElegir;

  @override
  Widget build(BuildContext context) {
    final cols = verFinde ? 7 : 5;
    final cab = ['L', 'M', 'X', 'J', 'V', 'S', 'D'].take(cols);
    final primero = DateTime(mes.year, mes.month, 1);
    final diasMes = DateTime(mes.year, mes.month + 1, 0).day;
    // Huecos hasta el primer día (si el mes empieza en finde oculto, ninguno).
    final hueco = (primero.weekday - 1) >= cols ? 0 : primero.weekday - 1;
    final celdas = <Widget?>[for (var i = 0; i < hueco; i++) null];
    for (var d = 1; d <= diasMes; d++) {
      final f = DateTime(mes.year, mes.month, d);
      if (!verFinde && f.weekday > 5) continue;
      celdas.add(
        _Celda(
          aula: aula,
          fecha: f,
          hoy: hoy,
          elegido: fechaTexto(f) == elegido,
          onTap: () => onElegir(f),
        ),
      );
    }
    while (celdas.length % cols != 0) {
      celdas.add(null);
    }
    return Column(
      children: [
        Row(
          children: [
            for (final c in cab)
              Expanded(
                child: Center(
                  child: Text(
                    c,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: C.suave,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < celdas.length; i += cols)
          Row(
            children: [
              for (final c in celdas.sublist(i, i + cols))
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(2.5),
                    child: c ?? const SizedBox(height: 66),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Celda extends StatelessWidget {
  const _Celda({
    required this.aula,
    required this.fecha,
    required this.hoy,
    required this.elegido,
    required this.onTap,
  });
  final Aula aula;
  final DateTime fecha;
  final String hoy;
  final bool elegido;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final f = fechaTexto(fecha);
    final gente = aula.diaCalendario(f, hoy: hoy);
    final ex = aula.examenesDia(f);
    final nEx = ex.pendientes.length + ex.notas.length;
    final festivo = aula.esFestivo(f);
    final esHoy = f == hoy;
    final finde = fecha.weekday > 5;
    const maxPuntos = 8;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 66,
        padding: const EdgeInsets.fromLTRB(5, 3, 4, 3),
        decoration: BoxDecoration(
          color: elegido
              ? C.amarilloSuave
              : festivo
              ? const Color(0xFFFFE8B8)
              : finde
              ? C.campo
              : Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: elegido ? C.tinta : (esHoy ? C.azul : C.renglon),
            width: elegido || esHoy ? 2 : 1.2,
          ),
          boxShadow: elegido
              ? const [BoxShadow(color: C.sombra, offset: Offset(1.5, 2))]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '${fecha.day}',
                  style: TextStyle(
                    fontFamily: F.mano,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    height: 1.1,
                    color: esHoy ? C.azul : C.texto,
                  ),
                ),
                const Spacer(),
                if (festivo) const Text('🎉', style: TextStyle(fontSize: 11)),
                if (nEx > 0) const Text('📝', style: TextStyle(fontSize: 11)),
              ],
            ),
            const SizedBox(height: 3),
            Wrap(
              spacing: 3,
              runSpacing: 3,
              children: [
                for (final g in gente.take(maxPuntos))
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: colorEstado(g.estado),
                      shape: BoxShape.circle,
                      border: g.estado == 'movida'
                          ? Border.all(color: Colors.white, width: 1)
                          : null,
                    ),
                  ),
                if (gente.length > maxPuntos)
                  Text(
                    '+${gente.length - maxPuntos}',
                    style: const TextStyle(fontSize: 9.5, color: C.suave),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda();

  @override
  Widget build(BuildContext context) {
    Widget punto(String estado) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: colorEstado(estado),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          textoEstado(estado),
          style: const TextStyle(fontSize: 12, color: C.suave),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          punto('asiste'),
          punto('falta'),
          punto('previsto'),
          punto('movida'),
          const Text(
            '📝 examen  🎉 festivo',
            style: TextStyle(fontSize: 12, color: C.suave),
          ),
        ],
      ),
    );
  }
}

/// La lista del día elegido, con sus acciones.
class _PanelDia extends StatelessWidget {
  const _PanelDia({
    required this.aula,
    required this.dia,
    required this.hoy,
    required this.onAbrirDia,
    required this.fechaHoy,
  });
  final Aula aula;
  final DateTime dia, fechaHoy;
  final String hoy;
  final ValueChanged<DateTime> onAbrirDia;

  String get f => fechaTexto(dia);

  @override
  Widget build(BuildContext context) {
    final gente = aula.diaCalendario(f, hoy: hoy);
    final ex = aula.examenesDia(f);
    final festivo = aula.festivos[f];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloSeccion(
          '${nombreDia(dia)} ${dia.day} de ${nombreMes(dia.month)}',
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            BotonChico(texto: '📋 Abrir en Hoy', onTap: () => onAbrirDia(dia)),
            BotonChico(
              texto: '📝 Apuntar examen',
              onTap: () => _examenParaAlguien(context),
            ),
            BotonChico(
              texto: festivo == null
                  ? '🎉 Marcar festivo'
                  : '🎉 Quitar festivo',
              onTap: () => cambiarFestivo(context, aula, f),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (festivo != null)
          Pegatina(
            fondo: const Color(0xFFFFF1D6),
            child: Text(
              '🎉 Festivo${festivo.isEmpty ? '' : ': $festivo'}',
              style: const TextStyle(
                fontFamily: F.mano,
                fontWeight: FontWeight.w700,
                fontSize: 17,
              ),
            ),
          ),
        if (gente.isEmpty && ex.pendientes.isEmpty && ex.notas.isEmpty)
          Pegatina(
            child: Text(
              f.compareTo(hoy) < 0
                  ? 'Nada apuntado este día.'
                  : 'Nadie previsto este día.',
              style: const TextStyle(color: C.suave),
            ),
          ),
        if (gente.isNotEmpty)
          Pegatina(
            indice: 1,
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: Column(
              children: [
                for (final g in gente)
                  InkWell(
                    onTap: () => _menuAlumno(context, g),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Avatar(
                            iniciales: g.alumno.iniciales,
                            color: colorAlumno(aula, g.alumno.id),
                            tam: 34,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  g.alumno.nombre,
                                  style: const TextStyle(
                                    fontFamily: F.mano,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16.5,
                                    height: 1.15,
                                  ),
                                ),
                                if (g.entrada.isNotEmpty ||
                                    g.profesor.isNotEmpty ||
                                    (g.sesion?.diario ?? '').isNotEmpty)
                                  Text(
                                    [
                                      if (g.profesor.isNotEmpty)
                                        '🧑‍🏫 ${g.profesor}',
                                      if (g.entrada.isNotEmpty) g.entrada,
                                      if ((g.sesion?.diario ?? '').isNotEmpty)
                                        g.sesion!.diario,
                                    ].join(' · '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: C.suave,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: colorEstado(g.estado)
                                  .withValues(alpha: .15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              textoEstado(g.estado),
                              style: TextStyle(
                                color: colorEstado(g.estado),
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const Text(
                            '  ›',
                            style: TextStyle(color: C.suave, fontSize: 20),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (ex.pendientes.isNotEmpty || ex.notas.isNotEmpty)
          Pegatina(
            indice: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '📝 Exámenes',
                  style: TextStyle(
                    fontFamily: F.mano,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
                for (final g in ex.pendientes)
                  _FilaExamen(
                    texto:
                        '${aula.alumno(g.idAlumno)?.nombre.split(' ').first}: ${g.asignatura}',
                    sub: g.descripcion.isEmpty
                        ? 'sin nota'
                        : '${g.descripcion} · sin nota',
                    nota: null,
                    onTap: () => _menuPendiente(context, g),
                  ),
                for (final e in ex.notas)
                  _FilaExamen(
                    texto:
                        '${aula.alumno(e.idAlumno)?.nombre.split(' ').first}: ${e.asignatura}',
                    sub: e.comentario,
                    nota: e.nota,
                    onTap: () => editarExamen(context, aula, e),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _menuAlumno(BuildContext context, DiaAlumno g) => hoja<void>(
    context,
    titulo: '${g.alumno.nombre} · ${fechaCorta(f)}',
    contenido: (c) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BotonGrande(
          texto: '📝 Apuntar examen este día',
          color: Colors.white,
          onTap: () {
            Navigator.pop(c);
            apuntarExamen(context, aula, idAlumno: g.alumno.id, fecha: f);
          },
        ),
        const SizedBox(height: 10),
        BotonGrande(
          texto: '↪ Mover esta clase a otro día',
          color: Colors.white,
          onTap: () {
            Navigator.pop(c);
            moverClase(context, aula, idAlumno: g.alumno.id, fecha: f);
          },
        ),
        const SizedBox(height: 10),
        BotonGrande(
          texto: '📋 Abrir este día en Hoy',
          color: Colors.white,
          onTap: () {
            Navigator.pop(c);
            onAbrirDia(dia);
          },
        ),
        const SizedBox(height: 10),
        BotonGrande(
          texto: '🧒 Ver su ficha',
          onTap: () {
            Navigator.pop(c);
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    FichaPage(aula: aula, idAlumno: g.alumno.id, hoy: fechaHoy),
              ),
            );
          },
        ),
      ],
    ),
  );

  Future<void> _menuPendiente(BuildContext context, Agenda g) => hoja<void>(
    context,
    titulo: '${aula.alumno(g.idAlumno)?.nombre} · ${g.asignatura}',
    contenido: (c) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BotonGrande(
          texto: '✎ Poner nota',
          onTap: () {
            Navigator.pop(c);
            ponerNota(context, aula, g);
          },
        ),
        const SizedBox(height: 10),
        BotonGrande(
          texto: '🗑 Quitar este examen',
          color: C.noFondo,
          colorTexto: C.no,
          onTap: () async {
            if (await confirmar(
              c,
              '¿Quitar este examen apuntado?',
              si: 'Quitar',
            )) {
              aula.borrarAgenda(g.id);
              if (c.mounted) Navigator.pop(c);
            }
          },
        ),
      ],
    ),
  );

  /// Examen para cualquier alumno: primero se elige quién.
  Future<void> _examenParaAlguien(BuildContext context) async {
    final lista = aula.alumnosDelCurso(cursoDe(dia));
    final id = await hoja<String>(
      context,
      titulo: '¿De quién es el examen?',
      contenido: (c) => ListView(
        shrinkWrap: true,
        children: [
          for (final a in lista)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Avatar(
                iniciales: a.iniciales,
                color: colorAlumno(aula, a.id),
                tam: 36,
              ),
              title: Text(
                a.nombre,
                style: const TextStyle(
                  fontFamily: F.mano,
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
              subtitle: Text(aula.nivelDe(a.id, cursoDe(dia))),
              onTap: () => Navigator.pop(c, a.id),
            ),
        ],
      ),
    );
    if (id != null && context.mounted) {
      await apuntarExamen(context, aula, idAlumno: id, fecha: f);
    }
  }
}

class _FilaExamen extends StatelessWidget {
  const _FilaExamen({
    required this.texto,
    required this.sub,
    required this.nota,
    required this.onTap,
  });
  final String texto, sub;
  final num? nota;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texto,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                if (sub.isNotEmpty)
                  Text(
                    sub,
                    style: const TextStyle(fontSize: 12, color: C.suave),
                  ),
              ],
            ),
          ),
          if (nota != null)
            Container(
              width: 46,
              padding: const EdgeInsets.symmetric(vertical: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: nota! >= 5 ? C.siFondo : C.noFondo,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                notaTexto(nota!),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: nota! >= 5 ? C.si : C.no,
                ),
              ),
            )
          else
            const Text('✎', style: TextStyle(fontSize: 18, color: C.suave)),
        ],
      ),
    ),
  );
}

/// Mover la clase de un alumno a otro día (no cuenta como falta).
Future<void> moverClase(
  BuildContext context,
  Aula aula, {
  required String idAlumno,
  required String fecha,
}) async {
  final d = await showDatePicker(
    context: context,
    initialDate: fechaDe(fecha),
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
    helpText: '¿A qué día se mueve?',
  );
  if (d == null || !context.mounted) return;
  final destino = fechaTexto(d);
  if (destino == fecha) {
    aviso(context, 'Elige un día distinto');
    return;
  }
  aula.moverClase(idAlumno, fecha, destino);
  aviso(context, '↪ Clase movida al ${fechaCorta(destino)}');
}
