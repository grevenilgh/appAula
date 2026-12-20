// La ficha del alumno: contacto, horario conmigo, asistencia por mes,
// exámenes (pendientes, gráfica y notas) y últimas clases. La facturación
// llegará con la pantalla Pagos.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'alumno_form.dart';
import 'cobro_form.dart';
import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'examen_form.dart';
import 'informes_page.dart';
import 'piezas.dart';
import 'separadores.dart';

class FichaPage extends StatelessWidget {
  const FichaPage({
    super.key,
    required this.aula,
    required this.idAlumno,
    required this.hoy,
  });
  final Aula aula;
  final String idAlumno;
  final DateTime hoy;

  int get curso => aula.curso;

  @override
  Widget build(BuildContext context) {
    return PaginaEncima(
      child: ListenableBuilder(
        listenable: aula,
        builder: (context, _) {
          final a = aula.alumno(idAlumno);
          if (a == null) return const SizedBox();
          final m = aula.matricula(idAlumno, curso);
          final activo = m?.activo ?? false;
          return Column(
            children: [
              Cabecera(
                titulo: a.nombre,
                sub: [
                  if ((m?.nivel ?? '').isNotEmpty) m!.nivel,
                  activo ? 'activo' : 'de baja',
                ].join(' · '),
                profesor: aula.profesor?.nombre ?? '',
                onVolver: () => Navigator.pop(context),
                accion: _Editar(
                  onTap: () => editarAlumno(context, aula, curso: curso, idAlumno: idAlumno),
                ),
              ),
              Expanded(
                child: Papel(
                  child: Separadores(
                    pestanas: const [
                      Pestana('📋', 'Ficha'),
                      Pestana('📝', 'Notas'),
                      Pestana('💶', 'Pagos'),
                    ],
                    hoja: (i) => [
                      ListView(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                        children: [
                          _Contacto(
                            alumno: a,
                            matricula: m,
                            color: colorAlumno(aula, idAlumno),
                            onInforme: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (c) => PaginaEncima(
                                  child: InformesPage(aula: aula, hoy: hoy, idAlumno: idAlumno, onVolver: () => Navigator.pop(c)),
                                ),
                              ),
                            ),
                          ),
                          const TituloSeccion('Horario'),
                          _Horario(aula: aula, idAlumno: idAlumno, curso: curso),
                          const TituloSeccion('Asistencia por mes'),
                          _Asistencia(aula: aula, idAlumno: idAlumno, curso: curso),
                          const TituloSeccion('Últimas clases'),
                          _Sesiones(aula: aula, idAlumno: idAlumno),
                        ],
                      ),
                      ListView(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                        children: [
                          const TituloSeccion('Exámenes'),
                          _Examenes(aula: aula, idAlumno: idAlumno, hoy: fechaTexto(hoy)),
                          const TituloSeccion('Notas de evaluación'),
                          _NotasEval(aula: aula, idAlumno: idAlumno, curso: curso, hoy: hoy),
                        ],
                      ),
                      ListView(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                        children: [
                          const TituloSeccion('Facturación'),
                          _Facturacion(aula: aula, idAlumno: idAlumno, curso: curso, hoy: fechaTexto(hoy)),
                        ],
                      ),
                    ][i],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Editar extends StatelessWidget {
  const _Editar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: .18),
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Text(
          '✏️ Editar',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
    ),
  );
}

String _euros(num n) =>
    '${(n == n.roundToDouble() ? n.toInt().toString() : n.toStringAsFixed(2)).replaceAll('.', ',')} €';

class _Contacto extends StatelessWidget {
  const _Contacto({required this.alumno, required this.matricula, required this.color, required this.onInforme});
  final Alumno alumno;
  final Matricula? matricula;
  final Color color;
  final VoidCallback onInforme;

  /// Teléfono para WhatsApp: con 34 delante si son 9 cifras.
  String get _tel {
    final t = alumno.telefono.replaceAll(RegExp(r'\D'), '');
    return t.length == 9 ? '34$t' : t;
  }

  Future<void> _abrir(BuildContext context, Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && context.mounted) {
      aviso(context, 'No se ha podido abrir');
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = matricula;
    final tarifa = m == null
        ? ''
        : (m.modoPago == 'hora' || m.modoPago == 'dia')
        ? '${_euros(m.tarifaHora)} por hora'
        : 'Mensualidad ${_euros(m.tarifaMes)}'
              '${m.tarifaHoraExtra > 0 ? ' · extra ${_euros(m.tarifaHoraExtra)}/h' : ''}';
    final hayTel = alumno.telefono.trim().isNotEmpty;
    return Pegatina(
      cinta: C.cintas[0],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(
                iniciales: alumno.iniciales,
                color: color,
                tam: 52,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hayTel ? '📞 ${alumno.telefono}' : 'Sin teléfono',
                      style: const TextStyle(fontSize: 14, color: C.texto),
                    ),
                    if (tarifa.isNotEmpty)
                      Text(tarifa, style: const TextStyle(fontSize: 13, color: C.suave)),
                  ],
                ),
              ),
            ],
          ),
          if (alumno.observaciones.isNotEmpty) ...[
            const SizedBox(height: 10),
            BordeDiscontinuo(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Text('🗒 ${alumno.observaciones}', style: const TextStyle(fontSize: 13.5)),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              if (hayTel) ...[
                Expanded(
                  child: BotonChico(
                    texto: '💬 WhatsApp',
                    onTap: () => _abrir(context, Uri.parse('https://wa.me/$_tel')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: BotonChico(
                    texto: '📞 Llamar',
                    onTap: () => _abrir(context, Uri(scheme: 'tel', path: alumno.telefono.trim())),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(child: BotonChico(texto: '📄 Informe', onTap: onInforme)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Horario extends StatelessWidget {
  const _Horario({required this.aula, required this.idAlumno, required this.curso});
  final Aula aula;
  final String idAlumno;
  final int curso;

  @override
  Widget build(BuildContext context) {
    // En «Todos»: el horario con cada profesor, solo para mirar.
    if (aula.esTodos) {
      final filas = [
        for (final p in aula.profesoresDe(idAlumno, curso)) (p, aula.horarioDe(idAlumno, p.id, curso)!),
      ];
      return Pegatina(
        indice: 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (filas.isEmpty) const Text('Sin profesores asignados.', style: TextStyle(color: C.suave)),
            for (final (p, h) in filas) ...[
              Text('🧑‍🏫 ${p.nombre}', style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final d in diasSemana) ...[
                    Expanded(child: _Dia(d: d, horas: h.horas[d] ?? 0, entrada: h.entrada[d] ?? '')),
                    if (d != 'V') const SizedBox(width: 6),
                  ],
                ],
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      );
    }
    final h = aula.horario(idAlumno, curso);
    return GestureDetector(
      onTap: () => editarHorario(context, aula, idAlumno: idAlumno, curso: curso),
      behavior: HitTestBehavior.opaque,
      child: Pegatina(
        indice: 1,
        child: Column(
          children: [
            Row(
              children: [
                for (final d in diasSemana) ...[
                  Expanded(child: _Dia(d: d, horas: h?.horas[d] ?? 0, entrada: h?.entrada[d] ?? '')),
                  if (d != 'V') const SizedBox(width: 6),
                ],
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Toca para cambiar el horario',
              style: TextStyle(fontSize: 12, color: C.suave),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dia extends StatelessWidget {
  const _Dia({required this.d, required this.horas, required this.entrada});
  final String d, entrada;
  final num horas;

  @override
  Widget build(BuildContext context) {
    final viene = horas > 0;
    final caja = Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: viene ? C.amarilloSuave : C.campo,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: viene ? C.amarillo : C.campo, width: 1.5),
      ),
      child: Column(
        children: [
          Text(d, style: const TextStyle(fontSize: 12, color: C.suave, fontWeight: FontWeight.w700)),
          Text(
            viene ? horasTexto(horas).replaceAll(' ', '') : '–',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          Text(viene ? entrada : ' ', style: const TextStyle(fontSize: 11.5, color: C.suave)),
        ],
      ),
    );
    return viene ? caja : Opacity(opacity: .5, child: caja);
  }
}

class _Asistencia extends StatelessWidget {
  const _Asistencia({required this.aula, required this.idAlumno, required this.curso});
  final Aula aula;
  final String idAlumno;
  final int curso;

  @override
  Widget build(BuildContext context) {
    final r = aula.resumenMensual(idAlumno, curso);
    final m = aula.matricula(idAlumno, curso);
    // Horas extra: solo en mensualidad (por horas, cada hora vale igual).
    final conExtra = !(m?.modoPago == 'hora' || m?.modoPago == 'dia');
    if (r.isEmpty) {
      return const Pegatina(
        child: Text('Aún no hay clases este curso.', style: TextStyle(color: C.suave)),
      );
    }
    TextStyle cab = const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: C.suave);
    return Pegatina(
      indice: 2,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(flex: 3, child: Text('Mes', style: cab)),
              Expanded(flex: 2, child: Text('Clases', style: cab, textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('Asiste', style: cab, textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('Faltas', style: cab, textAlign: TextAlign.center)),
              if (conExtra) Expanded(flex: 2, child: Text('Extra', style: cab, textAlign: TextAlign.center)),
            ],
          ),
          const Divider(height: 12),
          for (final e in r.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      nombreMes(int.parse(e.key.substring(5))),
                      style: const TextStyle(fontFamily: F.mano, fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ),
                  Expanded(flex: 2, child: Text('${e.value.dias}', textAlign: TextAlign.center)),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${e.value.asiste}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: C.si, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Center(
                      child: e.value.faltas == 0
                          ? const Text('0', style: TextStyle(color: C.suave))
                          : Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                              decoration: BoxDecoration(
                                color: C.noFondo,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${e.value.faltas}',
                                style: const TextStyle(color: C.no, fontWeight: FontWeight.w800),
                              ),
                            ),
                    ),
                  ),
                  if (conExtra)
                    Expanded(
                      flex: 2,
                      child: Text(
                        e.value.extra > 0 ? horasTexto(e.value.extra) : '0',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: e.value.extra > 0 ? C.avisoTexto : C.suave,
                          fontWeight: e.value.extra > 0 ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Examenes extends StatelessWidget {
  const _Examenes({required this.aula, required this.idAlumno, required this.hoy});
  final Aula aula;
  final String idAlumno, hoy;

  @override
  Widget build(BuildContext context) {
    final pendientes = aula.pendientesDe(idAlumno);
    final notas = aula.examenesDe(idAlumno);
    return Pegatina(
      indice: 3,
      cinta: C.cintas[2],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pendientes.isNotEmpty) ...[
            const Text(
              'Apuntados, sin nota:',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: C.suave),
            ),
            for (final g in pendientes)
              _FilaPendiente(aula: aula, g: g, pasado: g.fecha.compareTo(hoy) < 0),
            const SizedBox(height: 8),
          ],
          if (notas.length > 1) _Grafica(notas: notas),
          if (notas.isEmpty && pendientes.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Sin exámenes todavía.', style: TextStyle(color: C.suave)),
            ),
          for (final e in notas.reversed)
            InkWell(
              onTap: () => editarExamen(context, aula, e),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: C.renglon, width: 1.5)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.asignatura, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          Text(
                            [fechaCorta(e.fecha), if (e.comentario.isNotEmpty) e.comentario].join(' · '),
                            style: const TextStyle(fontSize: 12.5, color: C.suave),
                          ),
                        ],
                      ),
                    ),
                    _Nota(e.nota),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),
          BotonGrande(
            texto: '＋ Apuntar examen',
            onTap: () => apuntarExamen(context, aula, idAlumno: idAlumno, fecha: hoy),
          ),
        ],
      ),
    );
  }
}

class _FilaPendiente extends StatelessWidget {
  const _FilaPendiente({required this.aula, required this.g, required this.pasado});
  final Aula aula;
  final Agenda g;
  final bool pasado;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(g.asignatura, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              Text(
                [fechaCorta(g.fecha), if (g.descripcion.isNotEmpty) g.descripcion].join(' · '),
                style: const TextStyle(fontSize: 12.5, color: C.suave),
              ),
              if (pasado)
                const Text(
                  'ya pasó: falta la nota',
                  style: TextStyle(fontSize: 12, color: C.no, fontWeight: FontWeight.w800),
                ),
            ],
          ),
        ),
        BotonChico(texto: '✎ Nota', onTap: () => ponerNota(context, aula, g)),
        const SizedBox(width: 6),
        BotonChico(
          texto: '🗑',
          onTap: () async {
            if (await confirmar(context, '¿Quitar este examen apuntado?', si: 'Quitar')) {
              aula.borrarAgenda(g.id);
            }
          },
        ),
      ],
    ),
  );
}

class _Nota extends StatelessWidget {
  const _Nota(this.n);
  final num n;

  @override
  Widget build(BuildContext context) {
    final (fondo, color) = n >= 7
        ? (C.siFondo, C.si)
        : n >= 5
        ? (C.avisoFondo, C.avisoTexto)
        : (C.noFondo, C.no);
    return Container(
      width: 50,
      padding: const EdgeInsets.symmetric(vertical: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(10)),
      child: Text(
        notaTexto(n),
        style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 16),
      ),
    );
  }
}

/// Barras con las últimas notas (como mucho 8), de la más antigua a la última.
class _Grafica extends StatelessWidget {
  const _Grafica({required this.notas});
  final List<Examen> notas;

  @override
  Widget build(BuildContext context) {
    final ultimas = notas.sublist(max(0, notas.length - 8));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        height: 120,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final e in ultimas)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(notaTexto(e.nota), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Container(
                        height: 70 * (e.nota / 10).clamp(.04, 1),
                        decoration: BoxDecoration(
                          color: e.nota >= 5 ? C.amarillo : C.noBorde,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                          border: Border.all(color: C.tinta, width: 1.2),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        e.asignatura.length > 5 ? e.asignatura.substring(0, 4) : e.asignatura,
                        maxLines: 1,
                        style: const TextStyle(fontSize: 10.5, color: C.suave),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Sesiones extends StatelessWidget {
  const _Sesiones({required this.aula, required this.idAlumno});
  final Aula aula;
  final String idAlumno;

  @override
  Widget build(BuildContext context) {
    final l = aula.sesionesDe(idAlumno).take(12).toList();
    return Pegatina(
      indice: 4,
      child: l.isEmpty
          ? const Text('Sin clases todavía.', style: TextStyle(color: C.suave))
          : Column(
              children: [
                for (final s in l)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: C.renglon, width: 1.5)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 64,
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: s.asiste == true
                                ? C.siFondo
                                : s.asiste == false
                                ? C.noFondo
                                : C.campo,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            fechaCorta(s.fecha),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: s.asiste == true
                                  ? C.si
                                  : s.asiste == false
                                  ? C.no
                                  : C.suave,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.asiste == false
                                ? 'Faltó'
                                : s.diario.isEmpty
                                ? '—'
                                : '${s.diario} · ${horasTexto(s.duracion)}',
                            style: const TextStyle(fontSize: 13.5),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

/// La facturación del curso: una casilla por mes (verde pagado, lima con
/// ajuste, rojo pendiente). Solo consulta: se cobra desde Pagos.
class _Facturacion extends StatelessWidget {
  const _Facturacion({required this.aula, required this.idAlumno, required this.curso, required this.hoy});
  final Aula aula;
  final String idAlumno, hoy;
  final int curso;

  @override
  Widget build(BuildContext context) {
    final l = aula.facturacionAlumno(idAlumno, curso);
    if (l.isEmpty) {
      return const Pegatina(
        child: Text('Nada facturado este curso.', style: TextStyle(color: C.suave)),
      );
    }
    final total = l.fold<num>(0, (t, f) => t + f.importeCalc);
    final pagado = l.where((f) => f.pagado).fold<num>(0, (t, f) => t + f.importe);
    final pendiente = l.where((f) => !f.pagado).fold<num>(0, (t, f) => t + f.importeCalc);
    const meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    return Pegatina(
      indice: 5,
      cinta: C.cintas[3],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 13.5),
              children: [
                const TextSpan(text: 'Facturado '),
                TextSpan(text: euros(total), style: const TextStyle(fontWeight: FontWeight.w800)),
                const TextSpan(text: ' · Pagado '),
                TextSpan(text: euros(pagado), style: const TextStyle(fontWeight: FontWeight.w800, color: C.si)),
                if (pendiente > 0) ...[
                  const TextSpan(text: ' · Debe '),
                  TextSpan(text: euros(pendiente), style: const TextStyle(fontWeight: FontWeight.w800, color: C.no)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final f in l)
                GestureDetector(
                  onTap: () => detalleMes(context, aula, idAlumno, f.mes, conCobro: false, hoy: hoy),
                  child: Builder(
                    builder: (_) {
                      final col = coloresEstado(f.estado);
                      return Container(
                        width: 70,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: col.fondo,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: col.borde, width: f.estado == 'parcial' ? 2 : 1.5),
                        ),
                        child: Column(
                          children: [
                            Text(
                              meses[int.parse(f.mes.substring(5)) - 1],
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: col.texto),
                            ),
                            Text(
                              euros(f.importe),
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: col.texto),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Toca un mes para ver el detalle. Se cobra desde Pagos.',
              style: TextStyle(fontSize: 12, color: C.suave)),
        ],
      ),
    );
  }
}

/// Las notas del boletín: asignatura × 1ª, 2ª, 3ª y Final. Tocar una casilla
/// la pone, cambia o borra.
class _NotasEval extends StatelessWidget {
  const _NotasEval({required this.aula, required this.idAlumno, required this.curso, required this.hoy});
  final Aula aula;
  final String idAlumno;
  final int curso;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final notas = aula.notasEvalDe(idAlumno, curso);
    final asigs = <String, String>{};
    for (final n in notas) {
      asigs.putIfAbsent(n.asignatura.trim().toLowerCase(), () => n.asignatura.trim());
    }
    final filas = asigs.values.toList()..sort(comparaNombres);
    const cab = TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: C.suave);
    return Pegatina(
      indice: 4,
      cinta: C.cintas[1],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (filas.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Sin notas del boletín este curso.', style: TextStyle(color: C.suave)),
            )
          else ...[
            Row(
              children: [
                const Expanded(flex: 4, child: Text('Asignatura', style: cab)),
                for (final (_, nombre) in evaluaciones)
                  Expanded(flex: 2, child: Text(nombre, style: cab, textAlign: TextAlign.center)),
              ],
            ),
            const Divider(height: 12),
            for (final asig in filas)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(asig, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    ),
                    for (final (ev, _) in evaluaciones)
                      Expanded(
                        flex: 2,
                        child: Center(
                          child: GestureDetector(
                            onTap: () => notaBoletin(context, aula, idAlumno: idAlumno, curso: curso, asignatura: asig, evaluacion: ev),
                            child: () {
                              final n = aula.notaEval(idAlumno, curso, asig, ev);
                              return Container(
                                width: 44,
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: n == null ? C.campo : (n.nota >= 5 ? C.siFondo : C.noFondo),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  n == null ? '—' : notaTexto(n.nota),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: n == null ? C.suave : (n.nota >= 5 ? C.si : C.no),
                                  ),
                                ),
                              );
                            }(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            const Text('Toca una casilla para poner, cambiar o borrar esa nota.', style: TextStyle(fontSize: 12, color: C.suave)),
          ],
          const SizedBox(height: 10),
          BotonGrande(
            texto: '＋ Nota del boletín',
            color: Colors.white,
            onTap: () => notaBoletin(context, aula, idAlumno: idAlumno, curso: curso, evaluacion: evaluacionDe(hoy)),
          ),
        ],
      ),
    );
  }
}
