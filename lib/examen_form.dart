// Formularios de exámenes: apuntar uno (sin nota queda pendiente; con nota
// va directo a la ficha), poner nota a uno apuntado y cambiar fecha o nota.

import 'package:flutter/material.dart';

import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'piezas.dart';

/// Lee una nota de 0 a 10 ("6,5" vale). null si no es válida.
num? leerNota(String t) {
  final n = num.tryParse(t.trim().replaceAll(',', '.'));
  return (n == null || n < 0 || n > 10) ? null : n;
}

Future<void> apuntarExamen(
  BuildContext context,
  Aula aula, {
  required String idAlumno,
  required String fecha,
}) => hoja<void>(
  context,
  titulo: 'Apuntar examen',
  contenido: (c) => _FormExamen(aula: aula, idAlumno: idAlumno, fecha: fecha),
);

class _FormExamen extends StatefulWidget {
  const _FormExamen({required this.aula, required this.idAlumno, required this.fecha});
  final Aula aula;
  final String idAlumno, fecha;

  @override
  State<_FormExamen> createState() => _FormExamenState();
}

class _FormExamenState extends State<_FormExamen> {
  late String fecha = widget.fecha;
  String? asignatura;
  final nueva = TextEditingController();
  final desc = TextEditingController();
  final nota = TextEditingController();

  @override
  void dispose() {
    nueva.dispose();
    desc.dispose();
    nota.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final d = await showDatePicker(
      context: context,
      initialDate: fechaDe(fecha),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => fecha = fechaTexto(d));
  }

  void _guardar() {
    final asig = asignatura == '' ? nueva.text.trim() : (asignatura ?? '');
    if (asig.isEmpty) {
      aviso(context, 'Elige la asignatura');
      return;
    }
    num? n;
    if (nota.text.trim().isNotEmpty) {
      n = leerNota(nota.text);
      if (n == null) {
        aviso(context, 'La nota tiene que ir de 0 a 10');
        return;
      }
    }
    widget.aula.apuntarExamen(
      idAlumno: widget.idAlumno,
      fecha: fecha,
      asignatura: asig,
      descripcion: desc.text,
      nota: n,
    );
    Navigator.pop(context);
    aviso(context, n == null ? '📝 Examen apuntado' : '✔ Nota guardada');
  }

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    // Primero las asignaturas que ya tiene el alumno.
    final suyas = {
      for (final e in aula.examenesDe(widget.idAlumno)) e.asignatura,
      for (final g in aula.pendientesDe(widget.idAlumno)) g.asignatura,
    };
    final todas = [
      ...aula.asignaturas.where(suyas.contains),
      ...aula.asignaturas.where((a) => !suyas.contains(a)),
    ];
    return ListView(
      shrinkWrap: true,
      children: [
        Row(
          children: [
            const Text('Fecha: ', style: TextStyle(fontWeight: FontWeight.w800, color: C.suave)),
            BotonChico(
              texto: '📅 ${nombreDia(fechaDe(fecha))} ${fechaCorta(fecha)}',
              onTap: _elegirFecha,
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text('Asignatura', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: C.suave)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final a in todas)
              ChoiceChip(
                label: Text(a),
                selected: asignatura == a,
                onSelected: (_) => setState(() => asignatura = a),
              ),
            ChoiceChip(
              label: const Text('＋ Otra'),
              selected: asignatura == '',
              onSelected: (_) => setState(() => asignatura = ''),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (asignatura == '')
          Campo(etiqueta: 'Asignatura nueva', controller: nueva, autofocus: true),
        Campo(
          etiqueta: 'Descripción (opcional)',
          controller: desc,
          pista: 'Tema 4, fracciones…',
        ),
        Campo(
          etiqueta: 'Nota (opcional)',
          controller: nota,
          pista: 'Déjala vacía si aún no lo ha hecho',
          teclado: const TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: 4),
        BotonGrande(texto: '💾 Guardar', onTap: _guardar),
      ],
    );
  }
}

/// Pide la nota de un examen apuntado.
Future<void> ponerNota(BuildContext context, Aula aula, Agenda g) async {
  final c = TextEditingController();
  await hoja<void>(
    context,
    titulo: 'Nota de ${g.asignatura}',
    contenido: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${fechaCorta(g.fecha)}${g.descripcion.isEmpty ? '' : ' · ${g.descripcion}'}',
          style: const TextStyle(color: C.suave),
        ),
        const SizedBox(height: 10),
        Campo(
          etiqueta: 'Nota (0 a 10)',
          controller: c,
          autofocus: true,
          teclado: const TextInputType.numberWithOptions(decimal: true),
        ),
        BotonGrande(
          texto: '✔ Guardar nota',
          onTap: () {
            final n = leerNota(c.text);
            if (n == null) {
              aviso(ctx, 'La nota tiene que ir de 0 a 10');
              return;
            }
            aula.calificar(g.id, n);
            Navigator.pop(ctx);
          },
        ),
      ],
    ),
  );
  c.dispose();
}

/// Cambiar la nota (o borrar) un examen calificado.
Future<void> editarExamen(BuildContext context, Aula aula, Examen e) async {
  final c = TextEditingController(text: notaTexto(e.nota));
  await hoja<void>(
    context,
    titulo: '${e.asignatura} · ${fechaCorta(e.fecha)}',
    contenido: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Campo(
          etiqueta: 'Nota (0 a 10)',
          controller: c,
          teclado: const TextInputType.numberWithOptions(decimal: true),
        ),
        Row(
          children: [
            Expanded(
              child: BotonGrande(
                texto: '🗑 Borrar',
                color: C.noFondo,
                colorTexto: C.no,
                onTap: () async {
                  if (await confirmar(ctx, '¿Borrar este examen?', si: 'Borrar')) {
                    aula.borrarExamen(e.id);
                    if (ctx.mounted) Navigator.pop(ctx);
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BotonGrande(
                texto: '💾 Guardar',
                onTap: () {
                  final n = leerNota(c.text);
                  if (n == null) {
                    aviso(ctx, 'La nota tiene que ir de 0 a 10');
                    return;
                  }
                  aula.editarExamen(e.id, nota: n);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ],
    ),
  );
  c.dispose();
}
