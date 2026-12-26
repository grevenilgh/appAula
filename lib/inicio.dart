// La pantalla principal: la sección elegida y la barra de abajo con las seis
// secciones (Hoy, Mes, Alumnos, Exámenes, Pagos, Más).

import 'dart:math';

import 'package:flutter/material.dart';

import 'actualizar.dart';
import 'actualizar_aviso.dart';
import 'alumnos_page.dart';
import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'examenes_page.dart';
import 'estilo.dart';
import 'horario_page.dart';
import 'hoy_page.dart';
import 'mas_page.dart';
import 'mes_page.dart';
import 'pagos_page.dart';
import 'piezas.dart';

class Inicio extends StatefulWidget {
  const Inicio({
    super.key,
    required this.aula,
    required this.hoy,
    this.seccion = 0,
  });
  final Aula aula;
  final DateTime hoy;
  final int seccion;

  @override
  State<Inicio> createState() => _InicioState();
}

const _secciones = [
  ('📋', 'Hoy'),
  ('📅', 'Mes'),
  ('🗓️', 'Horario'),
  ('🧒', 'Alumnos'),
  ('📝', 'Exámenes'),
  ('💶', 'Pagos'),
  ('☰', 'Más'),
];

class _InicioState extends State<Inicio> {
  late int actual = widget.seccion.clamp(0, _secciones.length - 1);

  /// El día de Hoy, compartido con Mes («Abrir este día en Hoy»).
  late final dia = ValueNotifier<DateTime>(widget.hoy);

  /// Al cambiar de curso, Hoy salta a un día de ese curso: hoy si es el
  /// actual; si no, su 1 de septiembre (como la app web).
  late int _curso = widget.aula.curso;

  void _alCambiarAula() {
    final c = widget.aula.curso;
    if (c == _curso) return;
    _curso = c;
    dia.value = cursoDe(widget.hoy) == c ? widget.hoy : DateTime(c, 9, 1);
  }

  /// Al volver a la app, si hace rato, se pregunta otra vez por versiones
  /// nuevas: en el aula puede quedarse abierta días.
  AppLifecycleListener? _vida;

  /// El aviso de versión nueva sale una vez por versión, no a cada vuelta.
  int _avisada = 0;

  void _alHaberVersion() {
    final r = actualizador.available;
    if (r == null || r.build == _avisada || !mounted) return;
    _avisada = r.build;
    ofrecerActualizacion(context);
  }

  @override
  void initState() {
    super.initState();
    widget.aula.addListener(_alCambiarAula);
    if (Updater.supported) {
      actualizador.addListener(_alHaberVersion);
      WidgetsBinding.instance.addPostFrameCallback((_) => _alHaberVersion());
      _vida = AppLifecycleListener(onResume: actualizador.checkSiToca);
    }
  }

  @override
  void dispose() {
    _vida?.dispose();
    actualizador.removeListener(_alHaberVersion);
    widget.aula.removeListener(_alCambiarAula);
    dia.dispose();
    super.dispose();
  }

  void _abrirEnHoy(DateTime d) => setState(() {
    dia.value = d;
    actual = 0;
  });

  @override
  Widget build(BuildContext context) {
    // El botón «atrás» de Android: desde otra sección vuelve a Hoy; solo
    // sale de la app si ya estás en Hoy.
    return PopScope(
      canPop: actual == 0,
      onPopInvokedWithResult: (hecho, _) {
        if (!hecho && actual != 0) setState(() => actual = 0);
      },
      child: Scaffold(
        body: ListenableBuilder(
          listenable: actualizador,
          builder: (context, pantallas) {
            // Con versión nueva, un cartel amarillo fijo arriba en todas las
            // secciones hasta que se instale.
            if (actualizador.available == null) return pantallas!;
            return Column(
              children: [
                const CartelVersion(),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: pantallas!,
                  ),
                ),
              ],
            );
          },
          child: IndexedStack(
            index: actual,
            children: [
              for (final (i, (icono, nombre)) in _secciones.indexed)
                switch (i) {
                  0 => HoyPage(aula: widget.aula, hoy: widget.hoy, dia: dia),
                  1 => MesPage(
                    aula: widget.aula,
                    hoy: widget.hoy,
                    onAbrirDia: _abrirEnHoy,
                  ),
                  2 => HorarioPage(aula: widget.aula, hoy: widget.hoy),
                  3 => AlumnosPage(aula: widget.aula, hoy: widget.hoy),
                  4 => ExamenesPage(aula: widget.aula, hoy: widget.hoy),
                  5 => PagosPage(aula: widget.aula, hoy: widget.hoy),
                  6 => MasPage(aula: widget.aula, hoy: widget.hoy),
                  _ => _Pronto(aula: widget.aula, icono: icono, nombre: nombre),
                },
            ],
          ),
        ),
        bottomNavigationBar: _Barra(
          actual: actual,
          onTap: (i) => setState(() => actual = i),
        ),
      ),
    );
  }
}

/// Los iconos de la barra en los temas sobrios (en Cuaderno, emojis).
const _iconosSobrios = [
  Icons.assignment_turned_in_outlined,
  Icons.calendar_month_outlined,
  Icons.schedule_outlined,
  Icons.people_outline,
  Icons.description_outlined,
  Icons.payments_outlined,
  Icons.menu,
];

class _Barra extends StatelessWidget {
  const _Barra({required this.actual, required this.onTap});
  final int actual;
  final ValueChanged<int> onTap;

  Widget _icono(int i, String emoji) => C.sobrio
      ? Icon(_iconosSobrios[i], size: 24, color: i == actual ? C.azul : C.suave)
      : Text(emoji, style: const TextStyle(fontSize: 19));

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: C.sobrio ? C.carta : C.barra,
        border: Border(top: BorderSide(color: C.tinta, width: C.sobrio ? 1 : 2)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              for (final (i, (icono, nombre)) in _secciones.indexed)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 50,
                          height: 30,
                          alignment: Alignment.center,
                          transform: i == actual && !C.sobrio
                              ? (Matrix4.identity()..rotateZ(-3 * pi / 180))
                              : Matrix4.identity(),
                          transformAlignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: i == actual && !C.sobrio
                                ? const Color(0xFFDBE8F7)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: i == actual && !C.sobrio ? C.tinta : Colors.transparent,
                              width: 1.5,
                            ),
                            boxShadow: i == actual && !C.sobrio
                                ? const [
                                    BoxShadow(
                                      color: Color(0x401F3B60),
                                      offset: Offset(1.5, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: i == _secciones.length - 1
                              // «Más» lleva el puntito si hay versión nueva.
                              ? PuntoRojo(
                                  child: _icono(i, icono),
                                )
                              : _icono(i, icono),
                        ),
                        const SizedBox(height: 3),
                        // Siete secciones: si el nombre no cabe, encoge un poco.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            nombre,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: i == actual ? C.azul : C.suave,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sección aún sin hacer.
class _Pronto extends StatelessWidget {
  const _Pronto({
    required this.aula,
    required this.icono,
    required this.nombre,
  });
  final Aula aula;
  final String icono, nombre;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Cabecera(
        titulo: nombre,
        sub: 'en construcción',
        profesor: aula.profesor?.nombre ?? '',
      ),
      Expanded(
        child: Papel(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Pegatina(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      Text(icono, style: const TextStyle(fontSize: 40)),
                      const SizedBox(height: 8),
                      Text(
                        'Esta pantalla llega pronto',
                        style: TextStyle(
                          fontFamily: F.mano,
                          fontSize: 21,
                          color: C.suave,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
