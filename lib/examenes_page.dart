// Pantalla Exámenes (la AGENDA de la web): apuntar un examen o el mismo para
// varios alumnos, los próximos por fecha (los de esta semana resaltados), los
// ya pasados sin nota y las notas recientes. Tocar uno: poner nota, cambiar la
// fecha (también a sus compañeros de grupo), hecho sin nota o quitarlo.

import 'package:flutter/material.dart';

import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'examen_form.dart';
import 'piezas.dart';
import 'separadores.dart';

class ExamenesPage extends StatelessWidget {
  const ExamenesPage({super.key, required this.aula, required this.hoy});
  final Aula aula;
  final DateTime hoy;

  String get h => fechaTexto(hoy);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: aula,
      builder: (context, _) {
        final proximos = aula.agendaMia(h, futuros: true);
        final pasados = aula.agendaMia(h, futuros: false);
        final notas = aula.notasRecientes(h);
        // Los próximos, agrupados por día.
        final porDia = <String, List<Agenda>>{};
        for (final g in proximos) {
          porDia.putIfAbsent(g.fecha, () => []).add(g);
        }
        return Column(
          children: [
            Cabecera(
              titulo: 'Exámenes',
              sub: '${proximos.length} próximos'
                  '${pasados.isEmpty ? '' : ' · ${pasados.length} sin nota'}',
              profesor: aula.profesor?.nombre ?? '',
            ),
            Expanded(
              child: Papel(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: BotonGrande(
                              texto: '＋ Apuntar',
                              onTap: () async {
                                final id = await elegirAlumno(context, aula, aula.curso);
                                if (id != null && context.mounted) {
                                  await apuntarExamen(context, aula, idAlumno: id, fecha: h);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: BotonGrande(
                              texto: '👥 Para varios',
                              color: C.carta,
                              onTap: () => examenVarios(context, aula, fecha: h),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Separadores(
                        pestanas: [
                          Pestana('📅', 'Próximos', cuenta: proximos.length),
                          Pestana('✏️', 'Sin nota', cuenta: pasados.length),
                          const Pestana('⭐', 'Notas'),
                        ],
                        hoja: (i) => [
                          ListView(
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                            children: [
                              if (porDia.isEmpty)
                                Pegatina(
                                  child: Text('Nada pendiente 🎉', style: TextStyle(fontFamily: F.mano, fontSize: 18, color: C.suave)),
                                ),
                              for (final (i, e) in porDia.entries.indexed)
                                _Dia(aula: aula, fecha: e.key, lista: e.value, hoy: h, indice: i),
                            ],
                          ),
                          ListView(
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                            children: [
                              if (pasados.isEmpty)
                                Pegatina(
                                  child: Text('Todos tienen nota 🎉', style: TextStyle(fontFamily: F.mano, fontSize: 18, color: C.suave)),
                                )
                              else
                                Pegatina(
                                  fondo: C.sobrio ? null : const Color(0xFFFFF4F2),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        'Ya pasados. Al poner la nota, el examen pasa a la ficha del alumno.',
                                        style: TextStyle(fontSize: 12.5, color: C.suave),
                                      ),
                                      for (final g in pasados) _FilaAgenda(aula: aula, g: g, conFecha: true, hoy: h),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          ListView(
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                            children: [
                              if (notas.isEmpty)
                                Pegatina(
                                  child: Text('Aún no hay notas', style: TextStyle(fontFamily: F.mano, fontSize: 18, color: C.suave)),
                                )
                              else
                                Pegatina(
                                  child: Column(
                                    children: [
                                      for (final e in notas)
                                        InkWell(
                                          onTap: () => editarExamen(context, aula, e),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 6),
                                            child: Row(
                                              children: [
                                                Avatar(
                                                  iniciales: aula.alumno(e.idAlumno)?.iniciales ?? '?',
                                                  color: colorAlumno(aula, e.idAlumno),
                                                  tam: 32,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        '${aula.alumno(e.idAlumno)?.nombre ?? ''} · ${e.asignatura}',
                                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                                      ),
                                                      Text(
                                                        [fechaCorta(e.fecha), if (e.comentario.isNotEmpty) e.comentario].join(' · '),
                                                        style: TextStyle(fontSize: 12, color: C.suave),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                _Nota(e.nota),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ][i],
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

/// Un día con sus exámenes. Los de los próximos 7 días, resaltados.
class _Dia extends StatelessWidget {
  const _Dia({required this.aula, required this.fecha, required this.lista, required this.hoy, required this.indice});
  final Aula aula;
  final String fecha, hoy;
  final List<Agenda> lista;
  final int indice;

  @override
  Widget build(BuildContext context) {
    final dias = fechaDe(fecha).difference(fechaDe(hoy)).inDays;
    final cuando = switch (dias) {
      0 => 'Hoy',
      1 => 'Mañana',
      < 7 => 'Esta semana',
      _ => 'En $dias días',
    };
    final pronto = dias <= 7;
    final d = fechaDe(fecha);
    return Pegatina(
      indice: indice,
      fondo: pronto ? (C.sobrio ? C.carta : const Color(0xFFFFFBEA)) : C.carta,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '${nombreDia(d)} ${d.day} ${fechaCorta(fecha).split(' ').last}',
                style: TextStyle(fontFamily: F.mano, fontWeight: FontWeight.w700, fontSize: 18, color: C.azul),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: pronto ? (C.sobrio ? C.avisoFondo : C.amarillo) : C.campo,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(cuando, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: pronto ? (C.sobrio ? C.avisoTexto : C.sobreAmarillo) : (C.sobrio ? C.suave : C.tinta))),
              ),
            ],
          ),
          for (final g in lista) _FilaAgenda(aula: aula, g: g, conFecha: false, hoy: hoy),
        ],
      ),
    );
  }
}

class _FilaAgenda extends StatelessWidget {
  const _FilaAgenda({required this.aula, required this.g, required this.conFecha, required this.hoy});
  final Aula aula;
  final Agenda g;
  final bool conFecha;
  final String hoy;

  @override
  Widget build(BuildContext context) {
    final a = aula.alumno(g.idAlumno);
    return InkWell(
      onTap: () => _menu(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Avatar(iniciales: a?.iniciales ?? '?', color: colorAlumno(aula, g.idAlumno), tam: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${a?.nombre ?? ''}${g.grupo.isEmpty ? '' : ' 👥'}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                  Text(
                    [
                      if (conFecha) fechaCorta(g.fecha),
                      g.asignatura,
                      if (g.descripcion.isNotEmpty) g.descripcion,
                    ].join(' · '),
                    style: TextStyle(fontSize: 12.5, color: C.suave),
                  ),
                ],
              ),
            ),
            BotonChico(texto: '✎ Nota', onTap: () => ponerNota(context, aula, g)),
          ],
        ),
      ),
    );
  }

  Future<void> _menu(BuildContext context) => hoja<void>(
    context,
    titulo: '${aula.alumno(g.idAlumno)?.nombre} · ${g.asignatura}',
    contenido: (c) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${nombreDia(fechaDe(g.fecha))} ${fechaCorta(g.fecha)}${g.descripcion.isEmpty ? '' : ' · ${g.descripcion}'}'
          '${g.grupo.isEmpty ? '' : '\n👥 Examen de grupo'}',
          style: TextStyle(color: C.suave),
        ),
        const SizedBox(height: 12),
        BotonGrande(
          texto: '✎ Poner nota',
          onTap: () {
            Navigator.pop(c);
            ponerNota(context, aula, g);
          },
        ),
        const SizedBox(height: 10),
        BotonGrande(
          texto: '📅 Cambiar la fecha',
          color: C.carta,
          onTap: () {
            Navigator.pop(c);
            cambiarFecha(context, aula, id: g.id, idAlumno: g.idAlumno, grupo: g.grupo, fecha: g.fecha, titulo: g.asignatura);
          },
        ),
        const SizedBox(height: 10),
        BotonGrande(
          texto: '✓ Hecho sin nota (una entrega…)',
          color: C.carta,
          onTap: () {
            aula.archivarAgenda(g.id);
            Navigator.pop(c);
            aviso(context, '✓ Quitado de la agenda');
          },
        ),
        const SizedBox(height: 10),
        BotonGrande(
          texto: '🗑 Quitar',
          color: C.noFondo,
          colorTexto: C.no,
          onTap: () async {
            if (await confirmar(c, '¿Quitar este examen apuntado?', si: 'Quitar')) {
              aula.borrarAgenda(g.id);
              if (c.mounted) Navigator.pop(c);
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
      width: 46,
      padding: const EdgeInsets.symmetric(vertical: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(9)),
      child: Text(notaTexto(n), style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 15)),
    );
  }
}
