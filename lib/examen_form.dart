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
        BotonGrande(
          texto: '📅 Cambiar la fecha (${fechaCorta(e.fecha)})',
          color: Colors.white,
          onTap: () {
            Navigator.pop(ctx);
            cambiarFecha(context, aula, id: e.id, idAlumno: e.idAlumno, grupo: e.grupo, fecha: e.fecha, titulo: e.asignatura);
          },
        ),
        const SizedBox(height: 10),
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

/// Cambiar la fecha de un examen. Si es de grupo, ofrece cambiársela también a
/// los compañeros que siguen en la misma fecha (todos marcados).
Future<void> cambiarFecha(
  BuildContext context,
  Aula aula, {
  required String id,
  required String idAlumno,
  required String grupo,
  required String fecha,
  required String titulo,
}) async {
  final d = await showDatePicker(
    context: context,
    initialDate: fechaDe(fecha),
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
    helpText: 'Nueva fecha del examen',
  );
  if (d == null || !context.mounted) return;
  final nueva = fechaTexto(d);
  if (nueva == fecha) return;
  final comp = aula.companeros(grupo, id, fecha);
  if (comp.isEmpty) {
    aula.cambiarFechaExamen(id, nueva);
    aviso(context, '📅 Fecha cambiada al ${fechaCorta(nueva)}');
    return;
  }
  final marcados = {for (final c in comp) c.id};
  await hoja<void>(
    context,
    titulo: '👥 ¿También a sus compañeros?',
    contenido: (c) => StatefulBuilder(
      builder: (c, setState) => ListView(
        shrinkWrap: true,
        children: [
          Text(
            '$titulo pasa al ${fechaCorta(nueva)}. Este examen lo tienen también estos alumnos: '
            'desmarca a quien no se le cambie.',
            style: const TextStyle(color: C.suave),
          ),
          for (final x in comp)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: marcados.contains(x.id),
              onChanged: (v) => setState(() => v == true ? marcados.add(x.id) : marcados.remove(x.id)),
              title: Text(aula.alumno(x.idAlumno)?.nombre ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(x.calificado ? 'nota ${notaTexto(x.nota!)}' : 'sin nota'),
            ),
          const SizedBox(height: 8),
          BotonGrande(
            texto: '📅 Cambiar fecha',
            onTap: () {
              aula.cambiarFechaExamen(id, nueva, tambien: marcados.toList());
              Navigator.pop(c);
              aviso(context, marcados.isEmpty
                  ? '📅 Fecha cambiada'
                  : '📅 Fecha cambiada a ${marcados.length + 1} alumnos');
            },
          ),
        ],
      ),
    ),
  );
}

/// Elegir un alumno activo del curso (para apuntarle algo).
Future<String?> elegirAlumno(BuildContext context, Aula aula, int curso, {String titulo = '¿De quién es el examen?'}) {
  final lista = aula.alumnosDelCurso(curso);
  return hoja<String>(
    context,
    titulo: titulo,
    contenido: (c) => ListView(
      shrinkWrap: true,
      children: [
        for (final a in lista)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Avatar(iniciales: a.iniciales, color: colorAlumno(aula, a.id), tam: 36),
            title: Text(a.nombre, style: const TextStyle(fontFamily: F.mano, fontWeight: FontWeight.w700, fontSize: 17)),
            subtitle: Text(aula.nivelDe(a.id, curso)),
            onTap: () => Navigator.pop(c, a.id),
          ),
      ],
    ),
  );
}

/// El mismo examen para varios alumnos (los de una misma clase): buscador
/// sin acentos y filtro por curso; ocultar al filtrar no desmarca.
Future<void> examenVarios(BuildContext context, Aula aula, {required String fecha}) => hoja<void>(
  context,
  titulo: '👥 Examen para varios',
  contenido: (c) => _FormVarios(aula: aula, fecha: fecha),
);

class _FormVarios extends StatefulWidget {
  const _FormVarios({required this.aula, required this.fecha});
  final Aula aula;
  final String fecha;

  @override
  State<_FormVarios> createState() => _FormVariosState();
}

class _FormVariosState extends State<_FormVarios> {
  late String fecha = widget.fecha;
  String? asignatura;
  String? nivel;
  final nueva = TextEditingController();
  final desc = TextEditingController();
  final buscar = TextEditingController();
  final marcados = <String>{};

  int get curso => cursoDe(fechaDe(fecha));

  @override
  void dispose() {
    nueva.dispose();
    desc.dispose();
    buscar.dispose();
    super.dispose();
  }

  void _guardar() {
    final asig = asignatura == '' ? nueva.text.trim() : (asignatura ?? '');
    if (asig.isEmpty) return aviso(context, 'Elige la asignatura');
    if (marcados.isEmpty) return aviso(context, 'Elige al menos un alumno');
    widget.aula.apuntarVarios(marcados.toList(), fecha: fecha, asignatura: asig, descripcion: desc.text);
    Navigator.pop(context);
    aviso(context, marcados.length == 1 ? '📝 Examen apuntado' : '📝 Examen apuntado a ${marcados.length} alumnos');
  }

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    final todos = aula.alumnosDelCurso(curso);
    final niveles = {for (final a in todos) aula.nivelDe(a.id, curso)}.where((n) => n.isNotEmpty).toList()..sort(comparaNiveles);
    final q = sinAcentos(buscar.text.trim());
    final visibles = todos
        .where((a) => sinAcentos(a.nombre).contains(q) && (nivel == null || aula.nivelDe(a.id, curso) == nivel))
        .toList();
    return ListView(
      shrinkWrap: true,
      children: [
        Row(
          children: [
            const Text('Fecha: ', style: TextStyle(fontWeight: FontWeight.w800, color: C.suave)),
            BotonChico(
              texto: '📅 ${nombreDia(fechaDe(fecha))} ${fechaCorta(fecha)}',
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: fechaDe(fecha),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (d != null) setState(() => fecha = fechaTexto(d));
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text('Asignatura', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: C.suave)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final a in aula.asignaturas)
              ChoiceChip(label: Text(a), selected: asignatura == a, onSelected: (_) => setState(() => asignatura = a)),
            ChoiceChip(label: const Text('＋ Otra'), selected: asignatura == '', onSelected: (_) => setState(() => asignatura = '')),
          ],
        ),
        const SizedBox(height: 10),
        if (asignatura == '') Campo(etiqueta: 'Asignatura nueva', controller: nueva),
        Campo(etiqueta: 'Descripción (opcional)', controller: desc, pista: 'Tema 4, entrega de redacción…'),
        const Text('Alumnos', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: C.suave)),
        const SizedBox(height: 6),
        TextField(
          controller: buscar,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: '🔍 Buscar por nombre',
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChip(label: const Text('Todos los cursos'), selected: nivel == null, onSelected: (_) => setState(() => nivel = null)),
            for (final n in niveles)
              ChoiceChip(label: Text(n), selected: nivel == n, onSelected: (_) => setState(() => nivel = n)),
          ],
        ),
        Row(
          children: [
            TextButton(
              onPressed: () => setState(() => marcados.addAll(visibles.map((a) => a.id))),
              child: const Text('Marcar los que se ven'),
            ),
            TextButton(onPressed: () => setState(marcados.clear), child: const Text('Desmarcar todos')),
          ],
        ),
        for (final a in visibles)
          CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            value: marcados.contains(a.id),
            onChanged: (v) => setState(() => v == true ? marcados.add(a.id) : marcados.remove(a.id)),
            title: Text(a.nombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            subtitle: Text(aula.nivelDe(a.id, curso)),
          ),
        const SizedBox(height: 6),
        Text(
          marcados.isEmpty
              ? 'Ningún alumno elegido'
              : marcados.length == 1
              ? '1 alumno elegido'
              : '${marcados.length} alumnos elegidos',
          style: const TextStyle(color: C.suave, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        BotonGrande(texto: '💾 Guardar', onTap: _guardar),
      ],
    );
  }
}

/// Nota del boletín: asignatura (si no viene dada), evaluación, nota y
/// comentario. Si ya había nota en esa casilla, la cambia (y se puede borrar).
Future<void> notaBoletin(
  BuildContext context,
  Aula aula, {
  required String idAlumno,
  required int curso,
  required String evaluacion,
  String? asignatura,
}) => hoja<void>(
  context,
  titulo: asignatura == null ? 'Nota del boletín' : '$asignatura · ${evaluaciones.firstWhere((e) => e.$1 == evaluacion).$2} evaluación',
  contenido: (c) => _FormBoletin(aula: aula, idAlumno: idAlumno, curso: curso, evaluacion: evaluacion, asignatura: asignatura),
);

class _FormBoletin extends StatefulWidget {
  const _FormBoletin({required this.aula, required this.idAlumno, required this.curso, required this.evaluacion, this.asignatura});
  final Aula aula;
  final String idAlumno, evaluacion;
  final int curso;
  final String? asignatura;

  @override
  State<_FormBoletin> createState() => _FormBoletinState();
}

class _FormBoletinState extends State<_FormBoletin> {
  late String? asignatura = widget.asignatura;
  late String ev = widget.evaluacion;
  final nueva = TextEditingController();
  late final previa = widget.asignatura == null
      ? null
      : widget.aula.notaEval(widget.idAlumno, widget.curso, widget.asignatura!, widget.evaluacion);
  late final nota = TextEditingController(text: previa == null ? '' : notaTexto(previa!.nota));
  late final comentario = TextEditingController(text: previa?.comentario ?? '');

  @override
  void dispose() {
    nueva.dispose();
    nota.dispose();
    comentario.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    final suyas = {
      for (final e in aula.examenesDe(widget.idAlumno)) e.asignatura,
      for (final n in aula.notasEvalDe(widget.idAlumno, widget.curso)) n.asignatura,
    };
    final todas = [...aula.asignaturas.where(suyas.contains), ...aula.asignaturas.where((a) => !suyas.contains(a))];
    return ListView(
      shrinkWrap: true,
      children: [
        if (widget.asignatura == null) ...[
          const Text('Asignatura', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: C.suave)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final a in todas)
                ChoiceChip(label: Text(a), selected: asignatura == a, onSelected: (_) => setState(() => asignatura = a)),
              ChoiceChip(label: const Text('＋ Otra'), selected: asignatura == '', onSelected: (_) => setState(() => asignatura = '')),
            ],
          ),
          const SizedBox(height: 8),
          if (asignatura == '') Campo(etiqueta: 'Asignatura nueva', controller: nueva),
          const Text('Evaluación', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: C.suave)),
          const SizedBox(height: 6),
          Opciones<String>(
            valores: {for (final (k, n) in evaluaciones) k: n},
            actual: ev,
            onCambio: (v) => setState(() => ev = v),
          ),
          const SizedBox(height: 10),
        ],
        Campo(
          etiqueta: 'Nota (0 a 10)',
          controller: nota,
          autofocus: widget.asignatura != null,
          teclado: const TextInputType.numberWithOptions(decimal: true),
        ),
        Campo(etiqueta: 'Comentario (opcional)', controller: comentario),
        Row(
          children: [
            if (previa != null) ...[
              Expanded(
                child: BotonGrande(
                  texto: '🗑 Borrar',
                  color: C.noFondo,
                  colorTexto: C.no,
                  onTap: () {
                    aula.borrarNotaEval(previa!.id);
                    Navigator.pop(context);
                  },
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: BotonGrande(
                texto: '💾 Guardar',
                onTap: () {
                  final asig = asignatura == '' ? nueva.text.trim() : (asignatura ?? '');
                  if (asig.isEmpty) return aviso(context, 'Elige la asignatura');
                  final n = leerNota(nota.text);
                  if (n == null) return aviso(context, 'La nota tiene que ir de 0 a 10');
                  final habia = aula.guardarNotaEval(widget.idAlumno, widget.curso, asig, ev, n, comentario: comentario.text);
                  Navigator.pop(context);
                  aviso(context, habia ? '✔ Nota cambiada' : '✔ Nota guardada');
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
