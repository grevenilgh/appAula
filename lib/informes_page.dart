// Pantalla Informes: un alumno y un mes, y uno de los dos informes de texto
// (para los padres o de facturación) con Copiar y WhatsApp. Se abre desde
// «Más» o desde la ficha del alumno (ya con él elegido).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'datos/aula.dart';
import 'datos/informes.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'examen_form.dart';
import 'piezas.dart';
import 'separadores.dart';

class InformesPage extends StatefulWidget {
  const InformesPage({
    super.key,
    required this.aula,
    required this.hoy,
    this.idAlumno,
    this.onVolver,
  });
  final Aula aula;
  final DateTime hoy;
  final String? idAlumno;
  final VoidCallback? onVolver;

  @override
  State<InformesPage> createState() => _InformesPageState();
}

class _InformesPageState extends State<InformesPage> {
  late String? idAlumno = widget.idAlumno;
  late DateTime mes = DateTime(widget.hoy.year, widget.hoy.month);
  bool padres = true;

  String get mesTexto => fechaTexto(mes).substring(0, 7);

  Future<void> _elegir() async {
    final id = await elegirAlumno(context, widget.aula, cursoDe(mes), titulo: '¿De quién es el informe?');
    if (id != null) setState(() => idAlumno = id);
  }

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    return ListenableBuilder(
      listenable: aula,
      builder: (context, _) {
        final a = idAlumno == null ? null : aula.alumno(idAlumno!);
        final texto = a == null
            ? null
            : padres
            ? informePadres(aula, a.id, mesTexto)
            : informeFacturacion(aula, a.id, mesTexto);
        return Column(
          children: [
            Cabecera(
              titulo: 'Informes',
              sub: mesInforme(mesTexto),
              profesor: aula.profesor?.nombre ?? '',
              onVolver: widget.onVolver,
              onAtras: () => setState(() => mes = DateTime(mes.year, mes.month - 1)),
              onAdelante: () => setState(() => mes = DateTime(mes.year, mes.month + 1)),
            ),
            Expanded(
              child: Papel(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                      child: GestureDetector(
                      onTap: _elegir,
                      behavior: HitTestBehavior.opaque,
                      child: Pegatina(
                        cinta: C.cintas[0],
                        child: Row(
                          children: [
                            if (a != null)
                              Avatar(iniciales: a.iniciales, color: colorAlumno(aula, a.id), tam: 40)
                            else
                              const Text('🧒', style: TextStyle(fontSize: 30)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                a?.nombre ?? 'Elige el alumno',
                                style: TextStyle(
                                  fontFamily: F.mano,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 19,
                                  color: a == null ? C.suave : C.texto,
                                ),
                              ),
                            ),
                            Text(a == null ? '›' : 'cambiar ›', style: const TextStyle(color: C.suave, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                    ),
                    Expanded(
                      child: Separadores(
                        pestanas: const [Pestana('📚', 'Para los padres'), Pestana('💶', 'Facturación')],
                        actual: padres ? 0 : 1,
                        onCambio: (i) => setState(() => padres = i == 0),
                        hoja: (_) => ListView(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                          children: [
                    if (a == null)
                      const Pegatina(
                        child: Text(
                          'Elige un alumno y un mes (con las flechas de arriba) y aquí sale el texto, listo para mandarlo.',
                          style: TextStyle(color: C.suave),
                        ),
                      )
                    else if (texto == null)
                      const Pegatina(
                        child: Text('Este alumno no tiene clases ni pagos ese mes.', style: TextStyle(color: C.suave)),
                      )
                    else ...[
                      Pegatina(
                        indice: 1,
                        child: SelectableText(texto, style: const TextStyle(fontSize: 14, height: 1.45, color: C.texto)),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: BotonGrande(
                              texto: '📋 Copiar',
                              color: Colors.white,
                              onTap: () async {
                                await Clipboard.setData(ClipboardData(text: texto));
                                if (context.mounted) aviso(context, '✔ Copiado');
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: BotonGrande(
                              texto: '💬 WhatsApp',
                              color: const Color(0xFF25D366),
                              colorTexto: Colors.white,
                              onTap: () async {
                                final ok = await launchUrl(
                                  enlaceWhatsApp(a.telefono, texto),
                                  mode: LaunchMode.externalApplication,
                                );
                                if (!ok && context.mounted) aviso(context, 'No se ha podido abrir WhatsApp');
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        a.telefono.trim().isEmpty
                            ? 'Sin teléfono en la ficha: WhatsApp te dejará elegir a quién mandarlo.'
                            : 'Se abre WhatsApp con el ${a.telefono} y el texto escrito; revisa y envía.',
                        style: const TextStyle(fontSize: 12.5, color: C.suave),
                      ),
                    ],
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
      },
    );
  }
}
