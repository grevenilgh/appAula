// Pantalla Alumnos: mis alumnos del curso (activos primero), buscador sin
// acentos y «＋ Nuevo». Tocar uno abre su ficha.

import 'package:flutter/material.dart';

import 'alumno_form.dart';
import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'ficha_page.dart';
import 'piezas.dart';

class AlumnosPage extends StatefulWidget {
  const AlumnosPage({super.key, required this.aula, required this.hoy});
  final Aula aula;
  final DateTime hoy;

  @override
  State<AlumnosPage> createState() => _AlumnosPageState();
}

class _AlumnosPageState extends State<AlumnosPage> {
  final buscar = TextEditingController();

  int get curso => cursoDe(widget.hoy);

  @override
  void dispose() {
    buscar.dispose();
    super.dispose();
  }

  void _abrir(String id) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => FichaPage(aula: widget.aula, idAlumno: id, hoy: widget.hoy),
    ),
  );

  Future<void> _nuevo() async {
    final id = await editarAlumno(context, widget.aula, curso: curso);
    if (id != null && mounted) _abrir(id);
  }

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    return ListenableBuilder(
      listenable: aula,
      builder: (context, _) {
        final lista = aula.listaAlumnos(curso, buscar: buscar.text);
        final activos = lista.where((a) => aula.esActivo(a.id, curso)).length;
        return Column(
          children: [
            Cabecera(
              titulo: 'Alumnos',
              sub: 'curso $curso-${(curso + 1) % 100} · $activos activos',
              profesor: aula.profesor?.nombre ?? '',
            ),
            Expanded(
              child: Papel(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: buscar,
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(fontSize: 15),
                            decoration: InputDecoration(
                              hintText: '🔍 Buscar alumno…',
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              suffixIcon: buscar.text.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(Icons.close, size: 20),
                                      onPressed: () =>
                                          setState(buscar.clear),
                                    ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22),
                                borderSide: const BorderSide(
                                  color: C.tinta,
                                  width: 1.5,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22),
                                borderSide: const BorderSide(
                                  color: C.azul,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        BotonMarca(
                          texto: '＋ Nuevo',
                          color: C.tinta,
                          fondo: C.amarillo,
                          borde: C.tinta,
                          activo: false,
                          onTap: _nuevo,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (lista.isEmpty)
                      Pegatina(
                        cinta: C.cintas[0],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            buscar.text.isEmpty
                                ? 'Aún no hay alumnos este curso'
                                : 'Nadie se llama así',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: F.mano,
                              fontSize: 19,
                              color: C.suave,
                            ),
                          ),
                        ),
                      ),
                    for (final (i, a) in lista.indexed)
                      _FilaAlumno(
                        aula: aula,
                        alumno: a,
                        curso: curso,
                        indice: i,
                        onTap: () => _abrir(a.id),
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

class _FilaAlumno extends StatelessWidget {
  const _FilaAlumno({
    required this.aula,
    required this.alumno,
    required this.curso,
    required this.indice,
    required this.onTap,
  });
  final Aula aula;
  final Alumno alumno;
  final int curso, indice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activo = aula.esActivo(alumno.id, curso);
    final h = aula.horario(alumno.id, curso);
    final dias = diasSemana.where((d) => (h?.horas[d] ?? 0) > 0).join(' ');
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Opacity(
        opacity: activo ? 1 : .6,
        child: Pegatina(
          indice: indice,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              Avatar(
                iniciales: alumno.iniciales,
                color: colorAlumno(aula, alumno.id),
                tam: 40,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alumno.nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: F.mano,
                        fontWeight: FontWeight.w700,
                        fontSize: 17.5,
                        height: 1.15,
                      ),
                    ),
                    Text(
                      [
                        aula.nivelDe(alumno.id, curso),
                        if (dias.isNotEmpty) dias,
                      ].where((s) => s.isNotEmpty).join(' · '),
                      style: const TextStyle(fontSize: 12.5, color: C.suave),
                    ),
                  ],
                ),
              ),
              if (!activo)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: C.campo,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Baja',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: C.suave),
                  ),
                ),
              const SizedBox(width: 4),
              const Text('›', style: TextStyle(fontSize: 24, color: C.suave)),
            ],
          ),
        ),
      ),
    );
  }
}
