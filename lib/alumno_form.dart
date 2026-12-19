// Formularios del alumno: sus datos (con la matrícula del curso: nivel,
// tarifas, activo) y su horario semanal conmigo.

import 'package:flutter/material.dart';

import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'piezas.dart';

/// Alta (idAlumno == null) o edición. Devuelve el id guardado, o null.
Future<String?> editarAlumno(
  BuildContext context,
  Aula aula, {
  required int curso,
  String? idAlumno,
}) => hoja<String>(
  context,
  titulo: idAlumno == null ? 'Alumno nuevo' : 'Datos del alumno',
  contenido: (c) =>
      _FormAlumno(aula: aula, curso: curso, idAlumno: idAlumno),
);

class _FormAlumno extends StatefulWidget {
  const _FormAlumno({required this.aula, required this.curso, this.idAlumno});
  final Aula aula;
  final int curso;
  final String? idAlumno;

  @override
  State<_FormAlumno> createState() => _FormAlumnoState();
}

String _num(num n) => n == 0
    ? ''
    : (n == n.roundToDouble() ? n.toInt().toString() : n.toString())
          .replaceAll('.', ',');

num _leer(TextEditingController c) =>
    num.tryParse(c.text.trim().replaceAll(',', '.')) ?? 0;

class _FormAlumnoState extends State<_FormAlumno> {
  late final Alumno? a = widget.idAlumno == null
      ? null
      : widget.aula.alumno(widget.idAlumno!);
  late final Matricula? m = widget.idAlumno == null
      ? null
      : widget.aula.matricula(widget.idAlumno!, widget.curso);

  late final nombre = TextEditingController(text: a?.nombre ?? '');
  late final nivel = TextEditingController(text: m?.nivel ?? '');
  late final telefono = TextEditingController(text: a?.telefono ?? '');
  late final obs = TextEditingController(text: a?.observaciones ?? '');
  late final tMes = TextEditingController(text: _num(m?.tarifaMes ?? 0));
  late final tExtra = TextEditingController(text: _num(m?.tarifaHoraExtra ?? 0));
  late final tHora = TextEditingController(text: _num(m?.tarifaHora ?? 0));
  late String modo = (m?.modoPago == 'hora' || m?.modoPago == 'dia') ? 'hora' : 'mes';
  late bool activo = m?.activo ?? true;

  @override
  void dispose() {
    for (final c in [nombre, nivel, telefono, obs, tMes, tExtra, tHora]) {
      c.dispose();
    }
    super.dispose();
  }

  void _guardar() {
    if (nombre.text.trim().isEmpty) {
      aviso(context, 'Falta el nombre');
      return;
    }
    final id = widget.aula.guardarAlumno(
      id: widget.idAlumno,
      curso: widget.curso,
      nombre: nombre.text,
      nivel: nivel.text,
      telefono: telefono.text,
      observaciones: obs.text,
      activo: activo,
      modoPago: modo,
      tarifaMes: _leer(tMes),
      tarifaHora: _leer(tHora),
      tarifaHoraExtra: _leer(tExtra),
    );
    Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      children: [
        Campo(
          etiqueta: 'Nombre y apellidos',
          controller: nombre,
          mayusculas: TextCapitalization.words,
          autofocus: widget.idAlumno == null,
        ),
        Row(
          children: [
            Expanded(
              child: Campo(
                etiqueta: 'Curso (de este año)',
                controller: nivel,
                pista: '2º ESO',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Campo(
                etiqueta: 'Teléfono de los padres',
                controller: telefono,
                teclado: TextInputType.phone,
              ),
            ),
          ],
        ),
        const Text(
          'Forma de pago',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: C.suave),
        ),
        const SizedBox(height: 4),
        Opciones<String>(
          valores: const {'mes': 'Mensualidad fija', 'hora': 'Por horas'},
          actual: modo,
          onCambio: (v) => setState(() => modo = v),
        ),
        const SizedBox(height: 10),
        if (modo == 'mes')
          Row(
            children: [
              Expanded(
                child: Campo(
                  etiqueta: 'Mensualidad (€)',
                  controller: tMes,
                  teclado: const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Campo(
                  etiqueta: '€ por hora extra',
                  controller: tExtra,
                  teclado: const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
            ],
          )
        else
          Campo(
            etiqueta: '€ por hora',
            controller: tHora,
            teclado: const TextInputType.numberWithOptions(decimal: true),
          ),
        Text(
          modo == 'mes'
              ? 'Paga lo mismo cada mes; las horas fuera de su horario se cobran aparte.'
              : 'Paga cada hora a la que asiste.',
          style: const TextStyle(fontSize: 12.5, color: C.suave),
        ),
        const SizedBox(height: 10),
        Campo(etiqueta: 'Observaciones', controller: obs, lineas: 2),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: activo,
          activeThumbColor: C.si,
          onChanged: (v) => setState(() => activo = v),
          title: const Text('Activo', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: const Text(
            'De baja no sale en Hoy ni en Pagos; su historial se conserva.',
            style: TextStyle(fontSize: 12.5),
          ),
        ),
        const SizedBox(height: 8),
        BotonGrande(texto: '💾 Guardar', onTap: _guardar),
        if (widget.idAlumno != null && widget.aula.esMio(widget.idAlumno!, widget.curso)) ...[
          const SizedBox(height: 10),
          BotonGrande(
            texto: 'Quitarme este alumno',
            color: Colors.white,
            onTap: () async {
              final otros = widget.aula
                  .profesoresDe(widget.idAlumno!, widget.curso)
                  .where((p) => p.id != widget.aula.idProfesor)
                  .map((p) => p.nombre)
                  .join(', ');
              final si = await confirmar(
                context,
                otros.isEmpty
                    ? '¿Quitarte este alumno? Dejará de salir en tu lista; su historial se queda.'
                    : '¿Quitarte este alumno? Seguirá con $otros; su historial se queda.',
                si: 'Quitarme',
              );
              if (!si || !context.mounted) return;
              widget.aula.quitarmeAlumno(widget.idAlumno!, widget.curso);
              Navigator.pop(context);
            },
          ),
        ],
      ],
    );
  }
}

/// Mi horario con el alumno: horas por día y hora de entrada opcional.
Future<void> editarHorario(
  BuildContext context,
  Aula aula, {
  required String idAlumno,
  required int curso,
}) => hoja<void>(
  context,
  titulo: 'Horario semanal',
  contenido: (c) => _FormHorario(aula: aula, idAlumno: idAlumno, curso: curso),
);

class _FormHorario extends StatefulWidget {
  const _FormHorario({required this.aula, required this.idAlumno, required this.curso});
  final Aula aula;
  final String idAlumno;
  final int curso;

  @override
  State<_FormHorario> createState() => _FormHorarioState();
}

const _opcionesHoras = <num>[0, 1, 1.5, 2, 2.5, 3, 3.5, 4];

class _FormHorarioState extends State<_FormHorario> {
  late final h = widget.aula.horario(widget.idAlumno, widget.curso);
  late final horas = <String, num>{for (final d in diasSemana) d: h?.horas[d] ?? 0};
  late final entrada = <String, String>{for (final d in diasSemana) d: h?.entrada[d] ?? ''};

  Future<void> _elegirEntrada(String d) async {
    final actual = entrada[d]!;
    final t = await showTimePicker(
      context: context,
      initialTime: actual.isEmpty
          ? const TimeOfDay(hour: 16, minute: 0)
          : TimeOfDay(
              hour: int.parse(actual.split(':')[0]),
              minute: int.parse(actual.split(':')[1]),
            ),
    );
    if (t != null) {
      setState(() => entrada[d] =
          '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
    }
  }

  @override
  Widget build(BuildContext context) {
    const nombres = {'L': 'Lunes', 'M': 'Martes', 'X': 'Miércoles', 'J': 'Jueves', 'V': 'Viernes'};
    return ListView(
      shrinkWrap: true,
      children: [
        for (final d in diasSemana)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 86,
                  child: Text(
                    nombres[d]!,
                    style: const TextStyle(fontFamily: F.mano, fontWeight: FontWeight.w700, fontSize: 17),
                  ),
                ),
                Expanded(
                  child: DropdownButtonFormField<num>(
                    initialValue: _opcionesHoras.contains(horas[d]) ? horas[d] : 0,
                    isDense: true,
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: [
                      for (final o in _opcionesHoras)
                        DropdownMenuItem(
                          value: o,
                          child: Text(o == 0 ? '— no viene' : horasTexto(o)),
                        ),
                    ],
                    onChanged: (v) => setState(() => horas[d] = v ?? 0),
                  ),
                ),
                const SizedBox(width: 8),
                Opacity(
                  opacity: horas[d]! > 0 ? 1 : .35,
                  child: BotonChico(
                    texto: entrada[d]!.isEmpty ? '🕓 hora' : '🕓 ${entrada[d]}',
                    onTap: () {
                      if (horas[d]! > 0) _elegirEntrada(d);
                    },
                  ),
                ),
              ],
            ),
          ),
        const Text(
          'La hora de entrada es opcional: sirve para ordenar la lista de Hoy.',
          style: TextStyle(fontSize: 12.5, color: C.suave),
        ),
        const SizedBox(height: 12),
        BotonGrande(
          texto: '💾 Guardar horario',
          onTap: () {
            widget.aula.guardarHorario(widget.idAlumno, widget.curso, horas, entrada);
            Navigator.pop(context);
          },
        ),
      ],
    );
  }
}
