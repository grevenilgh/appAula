// Mes → pestaña «Asistencia»: una tabla como la de la ficha (Clases, Asiste,
// Faltas, Extra) pero del mes elegido y con una fila por alumno de los que
// salen ese mes en el calendario. Aquí «Clases» es el total del mes: asiste
// + faltas + previstas (en la ficha, solo las marcadas; lo pidió así el
// usuario el 2026-12-25). Al final de cada fila, 📅 abre el
// calendario del mes de ese alumno con sus puntitos (asiste, falta,
// previsto, movida) y se cierra con «Cerrar».

import 'package:flutter/material.dart';

import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'mes_page.dart' show colorEstado, textoEstado;
import 'piezas.dart';

/// Los días del mes [mes] (cualquier día de ese mes).
List<DateTime> _diasDe(DateTime mes) => [
  for (var d = 1; d <= DateTime(mes.year, mes.month + 1, 0).day; d++)
    DateTime(mes.year, mes.month, d),
];

class AsistenciaMes extends StatelessWidget {
  const AsistenciaMes({
    super.key,
    required this.aula,
    required this.mes,
    required this.hoy,
  });
  final Aula aula;
  final DateTime mes;
  final String hoy;

  @override
  Widget build(BuildContext context) {
    final clave = fechaTexto(mes).substring(0, 7);
    final curso = cursoDe(mes);
    // Los alumnos que salen algún día del mes en el calendario.
    final previstas = aula.previstasMes(clave, hoy: hoy);
    final lista = [for (final id in previstas.keys) aula.alumno(id)!]
      ..sort((a, b) => comparaNombres(a.nombre, b.nombre));
    if (lista.isEmpty) {
      return const Pegatina(
        child: Text(
          'Nadie tiene clase este mes.',
          style: TextStyle(color: C.suave),
        ),
      );
    }
    const cab = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w800,
      color: C.suave,
    );
    return Pegatina(
      padding: const EdgeInsets.fromLTRB(12, 12, 6, 8),
      child: Column(
        children: [
          const Row(
            children: [
              Expanded(flex: 5, child: Text('Alumno', style: cab)),
              Expanded(
                flex: 2,
                child: Text('Clases', style: cab, textAlign: TextAlign.center),
              ),
              Expanded(
                flex: 2,
                child: Text('Asiste', style: cab, textAlign: TextAlign.center),
              ),
              Expanded(
                flex: 2,
                child: Text('Faltas', style: cab, textAlign: TextAlign.center),
              ),
              Expanded(
                flex: 2,
                child: Text('Extra', style: cab, textAlign: TextAlign.center),
              ),
              SizedBox(width: 40),
            ],
          ),
          const Divider(height: 12),
          for (final a in lista) _fila(context, a, clave, curso, previstas[a.id]!),
        ],
      ),
    );
  }

  Widget _fila(
    BuildContext context,
    Alumno a,
    String clave,
    int curso,
    int previstas,
  ) {
    final r =
        aula.resumenMensual(a.id, curso)[clave] ??
        (dias: 0, asiste: 0, faltas: 0, extra: 0);
    final m = aula.matricula(a.id, curso);
    // Horas extra: solo en mensualidad (por horas, cada hora vale igual).
    final conExtra = !(m?.modoPago == 'hora' || m?.modoPago == 'dia');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 3),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.renglon, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(
              a.nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text('${r.dias + previstas}', textAlign: TextAlign.center),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${r.asiste}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: C.si, fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: r.faltas == 0
                  ? const Text('0', style: TextStyle(color: C.suave))
                  : Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: C.noFondo,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${r.faltas}',
                        style: const TextStyle(
                          color: C.no,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              !conExtra ? '—' : (r.extra > 0 ? horasTexto(r.extra) : '0'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: conExtra && r.extra > 0 ? C.avisoTexto : C.suave,
                fontWeight: conExtra && r.extra > 0
                    ? FontWeight.w800
                    : FontWeight.w500,
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: IconButton(
              tooltip: 'Su calendario',
              visualDensity: VisualDensity.compact,
              onPressed: () => verCalendarioAlumno(context, aula, a, mes, hoy),
              icon: const Text('📅', style: TextStyle(fontSize: 19)),
            ),
          ),
        ],
      ),
    );
  }
}

/// El calendario del mes de un alumno: cada día con su puntito de color
/// (asiste, falta, previsto, movida) y 📝 si tiene examen. «Cerrar» vuelve a
/// la tabla.
Future<void> verCalendarioAlumno(
  BuildContext context,
  Aula aula,
  Alumno a,
  DateTime mes,
  String hoy,
) {
  final dias = _diasDe(mes);
  // Estado del alumno cada día (si ese día está en el calendario).
  final estado = <int, String>{};
  for (final d in dias) {
    for (final x in aula.diaCalendario(fechaTexto(d), hoy: hoy)) {
      if (x.alumno.id == a.id) estado[d.day] = x.estado;
    }
  }
  bool examen(DateTime d) {
    final f = fechaTexto(d);
    return aula.agenda.any((g) => g.idAlumno == a.id && g.fecha == f) ||
        aula.examenes.any((e) => e.idAlumno == a.id && e.fecha == f);
  }

  // Fines de semana solo si ese mes tuvo algo en alguno.
  final conFinde = dias.any((d) => d.weekday > 5 && estado.containsKey(d.day));
  final cols = conFinde ? 7 : 5;
  final visibles = [
    for (final d in dias)
      if (conFinde || d.weekday <= 5) d,
  ];
  final hueco = (visibles.first.weekday - 1).clamp(0, cols - 1);
  final celdas = <DateTime?>[for (var i = 0; i < hueco; i++) null, ...visibles];
  while (celdas.length % cols != 0) {
    celdas.add(null);
  }
  final nombre = nombreMes(mes.month);
  final cuenta = <String, int>{};
  for (final e in estado.values) {
    cuenta[e] = (cuenta[e] ?? 0) + 1;
  }

  Widget celda(DateTime? d) {
    if (d == null) return const SizedBox(height: 46);
    final e = estado[d.day];
    final f = fechaTexto(d);
    final festivo = aula.esFestivo(f);
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: festivo
            ? const Color(0xFFFFE8B8)
            : (d.weekday > 5 ? C.campo : Colors.white),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: f == hoy ? C.azul : C.renglon,
          width: f == hoy ? 2 : 1.2,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${d.day}${examen(d) ? ' 📝' : ''}${festivo ? ' 🎉' : ''}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: f == hoy ? C.azul : C.texto,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              color: e == null ? Colors.transparent : colorEstado(e),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  return hoja<void>(
    context,
    titulo:
        '📅 ${a.nombre.split(' ').first} · ${nombre[0].toUpperCase()}${nombre.substring(1)}',
    contenido: (c) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final l in ['L', 'M', 'X', 'J', 'V', 'S', 'D'].take(cols))
              Expanded(
                child: Center(
                  child: Text(
                    l,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: C.suave,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var i = 0; i < celdas.length; i += cols)
          Row(
            children: [
              for (final d in celdas.sublist(i, i + cols))
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: celda(d),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            for (final e in ['asiste', 'falta', 'previsto', 'movida'])
              if (cuenta.containsKey(e))
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: colorEstado(e),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${textoEstado(e)} ${cuenta[e]}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: C.texto,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
          ],
        ),
        const SizedBox(height: 12),
        BotonGrande(
          texto: '✕ Cerrar',
          color: Colors.white,
          onTap: () => Navigator.pop(c),
        ),
      ],
    ),
  );
}
