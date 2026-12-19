// Piezas de cobro, compartidas por Pagos (con cobro) y la ficha (solo
// consulta): el detalle de un mes facturado y el formulario de cobro.

import 'package:flutter/material.dart';

import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'piezas.dart';

/// 90 → "90 €", 12.5 → "12,50 €", 1240 → "1.240 €".
String euros(num n) {
  final r = (n * 100).round() / 100;
  final entero = r.truncate().abs();
  final miles = entero.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  final dec = ((r.abs() - entero) * 100).round();
  return '${r < 0 ? '-' : ''}$miles${dec == 0 ? '' : ',${dec.toString().padLeft(2, '0')}'} €';
}

String _h(num n) => horasTexto(n).replaceAll(' h', '');

/// "mensualidad 90 € + 2 h extra × 12 €" o "13,5 h × 14 €".
String desglose(FacturaMes f) => f.modo == 'hora'
    ? '${_h(f.horas)} h × ${euros(f.tarifaHora)}'
    : 'mensualidad ${euros(f.tarifaMes)}'
          '${f.horasExtra > 0 ? ' + ${_h(f.horasExtra)} h extra × ${euros(f.tarifaExtra)}' : ''}';

/// "diciembre 2026" de "2026-12".
String mesLargo(String mes) =>
    '${nombreMes(int.parse(mes.substring(5)))} ${mes.substring(0, 4)}';

/// Colores de cada estado: pagado verde, con ajuste lima con borde rojo,
/// pendiente rojo claro (los que eligió el usuario en la app web).
({Color fondo, Color borde, Color texto}) coloresEstado(String estado) =>
    switch (estado) {
      'pagado' => (fondo: const Color(0xFFE8F6EE), borde: const Color(0xFF9DD6B4), texto: C.si),
      'parcial' => (fondo: const Color(0xFFEDF6D2), borde: C.no, texto: const Color(0xFF4E6B12)),
      _ => (fondo: const Color(0xFFFDECEA), borde: const Color(0xFFF2B8B5), texto: C.no),
    };

/// El detalle de un mes: desglose, estado del cobro y días asistidos.
/// `conCobro`: con los botones de cobrar / quitar el cobro.
Future<void> detalleMes(
  BuildContext context,
  Aula aula,
  String idAlumno,
  String mes, {
  required bool conCobro,
  required String hoy,
}) => hoja<void>(
  context,
  titulo: '${aula.alumno(idAlumno)?.nombre ?? ''} · ${nombreMes(int.parse(mes.substring(5)))}',
  contenido: (c) => ListenableBuilder(
    listenable: aula,
    builder: (c, _) {
      final f = aula.calcularMes(idAlumno, mes);
      final variosProfes = f.porProfesor.keys.where((p) => p.isNotEmpty).length > 1;
      final col = coloresEstado(f.estado);
      return ListView(
        shrinkWrap: true,
        children: [
          Text(
            '${desglose(f)} = ${euros(f.importeCalc)}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: col.fondo,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: col.borde, width: 1.5),
            ),
            child: Text(
              f.pagado
                  ? '✓ Pagado ${euros(f.pago!.importe)} el ${fechaCorta(f.pago!.fechaPago)}'
                        '${f.estado == 'parcial' ? ' (calculado ${euros(f.importeCalc)})' : ''}'
                  : 'Pendiente de pago',
              style: TextStyle(color: col.texto, fontWeight: FontWeight.w800),
            ),
          ),
          if ((f.pago?.nota ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('📝 ${f.pago!.nota}', style: const TextStyle(color: C.suave)),
            ),
          if (variosProfes)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '🤝 Por profesor: ${f.porProfesor.entries.map((e) => '${e.key} ${_h(e.value.horas)} h'
                    '${e.value.extra > 0 ? ' (${_h(e.value.extra)} extra)' : ''}').join(' · ')}',
                style: const TextStyle(fontSize: 13, color: C.suave),
              ),
            ),
          const SizedBox(height: 10),
          if (f.detalle.isEmpty)
            const Text('Ningún día asistido este mes.', style: TextStyle(color: C.suave))
          else ...[
            const Row(
              children: [
                Expanded(flex: 3, child: Text('Día', style: _cab)),
                Expanded(flex: 2, child: Text('Horas', style: _cab)),
                Expanded(flex: 3, child: Text('Le tocaban', style: _cab)),
                Expanded(flex: 3, child: Text('', style: _cab)),
              ],
            ),
            const Divider(height: 10),
            for (final d in f.detalle)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        '${nombreDia(fechaDe(d.fecha)).substring(0, 3)} ${fechaCorta(d.fecha)}'
                        '${variosProfes && d.profesor.isNotEmpty ? '\n${d.profesor}' : ''}',
                        style: const TextStyle(fontSize: 13.5),
                      ),
                    ),
                    Expanded(flex: 2, child: Text('${_h(d.horas)} h')),
                    Expanded(
                      flex: 3,
                      child: Text(
                        '${_h(d.previstas)} h${d.recuperadas > 0 ? '\n+${_h(d.recuperadas)} recuperada' : ''}',
                        style: const TextStyle(fontSize: 13, color: C.suave),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: d.extra > 0
                          ? Text('+${_h(d.extra)} h extra',
                              style: const TextStyle(fontWeight: FontWeight.w800, color: C.avisoTexto))
                          : d.movida
                          ? const Text('clase movida', style: TextStyle(fontSize: 12.5, color: C.suave))
                          : const SizedBox(),
                    ),
                  ],
                ),
              ),
          ],
          if (conCobro) ...[
            const SizedBox(height: 14),
            if (f.pagado)
              BotonGrande(
                texto: '↩ Quitar el cobro',
                color: Colors.white,
                onTap: () async {
                  if (await confirmar(c, '¿Quitar el cobro de ${mesLargo(mes)}?', si: 'Quitar')) {
                    aula.quitarCobro(idAlumno, mes);
                  }
                },
              )
            else
              BotonGrande(
                texto: '💶 Cobrar',
                onTap: () => cobrar(c, aula, f, hoy: hoy),
              ),
          ],
        ],
      );
    },
  ),
);

const _cab = TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: C.suave);

/// Formulario de cobro: importe (por defecto lo calculado), fecha y nota.
Future<void> cobrar(
  BuildContext context,
  Aula aula,
  FacturaMes f, {
  required String hoy,
}) => hoja<void>(
  context,
  titulo: 'Cobro de ${f.alumno.nombre}',
  contenido: (c) => _FormCobro(aula: aula, f: f, hoy: hoy),
);

class _FormCobro extends StatefulWidget {
  const _FormCobro({required this.aula, required this.f, required this.hoy});
  final Aula aula;
  final FacturaMes f;
  final String hoy;

  @override
  State<_FormCobro> createState() => _FormCobroState();
}

class _FormCobroState extends State<_FormCobro> {
  late final importe = TextEditingController(
    text: euros(widget.f.importe).replaceAll(' €', '').replaceAll('.', ''),
  );
  late final nota = TextEditingController(text: widget.f.pago?.nota ?? '');
  late String fecha = widget.hoy;

  @override
  void dispose() {
    importe.dispose();
    nota.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.f;
    return ListView(
      shrinkWrap: true,
      children: [
        Text(
          '${mesLargo(f.mes)} · ${desglose(f)} = ${euros(f.importeCalc)}',
          style: const TextStyle(color: C.suave),
        ),
        const SizedBox(height: 10),
        Campo(
          etiqueta: 'Importe (€)',
          controller: importe,
          teclado: const TextInputType.numberWithOptions(decimal: true),
        ),
        Row(
          children: [
            const Text('Fecha del pago: ', style: TextStyle(fontWeight: FontWeight.w800, color: C.suave)),
            BotonChico(
              texto: '📅 ${fechaCorta(fecha)}',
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
        Campo(
          etiqueta: 'Observación (opcional)',
          controller: nota,
          pista: 'Solo media mensualidad, entró el día 15…',
        ),
        BotonGrande(
          texto: '💶 Marcar pagado',
          onTap: () {
            final n = num.tryParse(importe.text.trim().replaceAll(',', '.'));
            if (n == null || n < 0) {
              aviso(context, 'Revisa el importe');
              return;
            }
            widget.aula.cobrar(f.alumno.id, f.mes, importe: n, fecha: fecha, nota: nota.text);
            Navigator.pop(context);
            aviso(context, '✔ Cobro apuntado');
          },
        ),
      ],
    );
  }
}
