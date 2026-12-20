// Pantalla Pagos, con dos modos: POR MES (la lista de cobros del mes) y TODO
// EL CURSO (alumnos × meses, para ver de un vistazo quién debe qué). Tocar un
// alumno o una celda abre el detalle del mes, con cobrar / quitar el cobro.

import 'package:flutter/material.dart';

import 'cobro_form.dart';
import 'datos/aula.dart';
import 'datos/modelo.dart';
import 'estilo.dart';
import 'piezas.dart';
import 'separadores.dart';

class PagosPage extends StatefulWidget {
  const PagosPage({super.key, required this.aula, required this.hoy});
  final Aula aula;
  final DateTime hoy;

  @override
  State<PagosPage> createState() => _PagosPageState();
}

class _PagosPageState extends State<PagosPage> {
  bool porMes = true;
  late DateTime mes = DateTime(widget.hoy.year, widget.hoy.month);
  int get curso => widget.aula.curso;
  String? filtro; // alumno elegido en «Todo el curso»

  String get mesTexto => fechaTexto(mes).substring(0, 7);
  String get hoy => fechaTexto(widget.hoy);

  void _mover(int n) => setState(() {
    if (porMes) {
      mes = DateTime(mes.year, mes.month + n);
    } else {
      widget.aula.elegirCurso(curso + n);
      filtro = null;
    }
  });

  @override
  Widget build(BuildContext context) {
    final aula = widget.aula;
    return ListenableBuilder(
      listenable: aula,
      builder: (context, _) => Column(
        children: [
          Cabecera(
            titulo: 'Pagos',
            sub: porMes ? mesLargo(mesTexto) : 'curso $curso-${(curso + 1) % 100}',
            profesor: aula.profesor?.nombre ?? '',
            onAtras: () => _mover(-1),
            onAdelante: () => _mover(1),
          ),
          Expanded(
            child: Papel(
              child: Separadores(
                pestanas: const [Pestana('📅', 'Por mes'), Pestana('📊', 'Todo el curso')],
                actual: porMes ? 0 : 1,
                onCambio: (i) => setState(() => porMes = i == 0),
                hoja: (i) => ListView(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
                  children: [
                    if (aula.esTodos)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
                        child: Text(
                          '👥 Cobros de todos los profesores: aquí sí puedes cobrar.',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: C.azul),
                        ),
                      ),
                    if (i == 0) ..._porMes(context, aula) else ..._curso(context, aula),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────── Por mes ─────────────

  List<Widget> _porMes(BuildContext context, Aula aula) {
    final l = aula.facturasMes(mesTexto);
    final total = l.fold<num>(0, (t, f) => t + f.importeCalc);
    final cobrado = l.where((f) => f.pagado).fold<num>(0, (t, f) => t + f.importe);
    final pendiente = l.where((f) => !f.pagado).fold<num>(0, (t, f) => t + f.importeCalc);
    return [
      _Totales(total: total, cobrado: cobrado, pendiente: pendiente, textoTotal: 'a cobrar'),
      if (l.isEmpty)
        const Pegatina(
          child: Text('Nadie a quien cobrar este mes.', style: TextStyle(color: C.suave)),
        ),
      for (final (i, f) in l.indexed)
        _FilaCobro(
          aula: aula,
          f: f,
          indice: i,
          onTap: () => detalleMes(context, aula, f.alumno.id, f.mes, conCobro: true, hoy: hoy),
          onCobrar: () => cobrar(context, aula, f, hoy: hoy),
        ),
    ];
  }

  // ───────────── Todo el curso ─────────────

  List<Widget> _curso(BuildContext context, Aula aula) {
    final todas = aula.cursoPagos(curso);
    if (filtro != null && !todas.any((x) => x.alumno.id == filtro)) filtro = null;
    final filas = filtro == null ? todas : todas.where((x) => x.alumno.id == filtro).toList();
    final meses = {for (final x in filas) for (final f in x.meses) f.mes}.toList()..sort();
    num total = 0, cobrado = 0, pendiente = 0;
    for (final x in filas) {
      for (final f in x.meses) {
        total += f.importeCalc;
        if (f.pagado) {
          cobrado += f.importe;
        } else {
          pendiente += f.importeCalc;
        }
      }
    }
    return [
      _Totales(total: total, cobrado: cobrado, pendiente: pendiente, textoTotal: 'facturado'),
      DropdownButtonFormField<String?>(
        initialValue: filtro,
        isExpanded: true,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: C.tinta, width: 1.5),
          ),
        ),
        items: [
          const DropdownMenuItem(value: null, child: Text('— todos los alumnos —')),
          for (final x in todas) DropdownMenuItem(value: x.alumno.id, child: Text(x.alumno.nombre)),
        ],
        onChanged: (v) => setState(() => filtro = v),
      ),
      const SizedBox(height: 14),
      if (filas.isEmpty)
        const Pegatina(
          child: Text('Sin facturación en este curso.', style: TextStyle(color: C.suave)),
        )
      else
        Pegatina(
          cinta: C.cintas[1],
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
          child: _Tabla(
            aula: aula,
            filas: filas,
            meses: meses,
            onCelda: (f) => detalleMes(context, aula, f.alumno.id, f.mes, conCobro: true, hoy: hoy),
          ),
        ),
      const SizedBox(height: 4),
      const Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          _Leyenda('pagado', 'pagado'),
          _Leyenda('parcial', 'pagado con ajuste'),
          _Leyenda('pendiente', 'pendiente'),
        ],
      ),
      const SizedBox(height: 6),
      const Text('Toca una casilla para ver el detalle y cobrar.',
          style: TextStyle(fontSize: 12.5, color: C.suave)),
    ];
  }
}

class _Totales extends StatelessWidget {
  const _Totales({
    required this.total,
    required this.cobrado,
    required this.pendiente,
    required this.textoTotal,
  });
  final num total, cobrado, pendiente;
  final String textoTotal;

  @override
  Widget build(BuildContext context) {
    Widget dato(num n, String t, Color c) => Column(
      children: [
        Text(
          euros(n),
          style: TextStyle(fontFamily: F.mano, fontWeight: FontWeight.w700, fontSize: 21, color: c, height: 1.2),
        ),
        Text(t, style: const TextStyle(fontSize: 12, color: C.suave)),
      ],
    );
    final parte = total <= 0 ? 0.0 : (cobrado / total).clamp(0, 1).toDouble();
    return Pegatina(
      cinta: C.cintas[0],
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              dato(total, textoTotal, C.texto),
              dato(cobrado, 'cobrado', C.si),
              dato(pendiente, 'pendiente', C.no),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: double.infinity,
              height: 11,
              decoration: BoxDecoration(
                color: C.campo,
                border: Border.all(color: C.tinta, width: 1.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: parte,
                child: Container(color: C.si),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaCobro extends StatelessWidget {
  const _FilaCobro({
    required this.aula,
    required this.f,
    required this.indice,
    required this.onTap,
    required this.onCobrar,
  });
  final Aula aula;
  final FacturaMes f;
  final int indice;
  final VoidCallback onTap, onCobrar;

  @override
  Widget build(BuildContext context) {
    final col = coloresEstado(f.estado);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Pegatina(
        indice: indice,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: [
            Avatar(iniciales: f.alumno.iniciales, color: colorAlumno(aula, f.alumno.id), tam: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          f.alumno.nombre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: F.mano, fontWeight: FontWeight.w700, fontSize: 17, height: 1.15),
                        ),
                      ),
                      if (f.baja)
                        const Padding(
                          padding: EdgeInsets.only(left: 6),
                          child: Text('baja', style: TextStyle(fontSize: 11.5, color: C.suave, fontWeight: FontWeight.w800)),
                        ),
                    ],
                  ),
                  Text(desglose(f), style: const TextStyle(fontSize: 12, color: C.suave)),
                  if ((f.pago?.nota ?? '').isNotEmpty)
                    Text('📝 ${f.pago!.nota}', style: const TextStyle(fontSize: 12, color: C.suave)),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  euros(f.importe),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: f.estado == 'parcial' ? C.no : C.texto,
                  ),
                ),
                if (f.pagado)
                  Container(
                    margin: const EdgeInsets.only(top: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: col.fondo, borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      f.estado == 'parcial' ? '✓ con ajuste' : '✓ Pagado',
                      style: TextStyle(color: col.texto, fontWeight: FontWeight.w800, fontSize: 11.5),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: BotonMarca(
                      texto: 'Cobrar',
                      color: C.tinta,
                      fondo: C.amarillo,
                      borde: C.tinta,
                      activo: false,
                      onTap: onCobrar,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

const _mesesCortos = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

/// Tabla alumnos × meses: la columna de nombres fija y los meses se deslizan.
class _Tabla extends StatelessWidget {
  const _Tabla({
    required this.aula,
    required this.filas,
    required this.meses,
    required this.onCelda,
  });
  final Aula aula;
  final List<({Alumno alumno, List<FacturaMes> meses})> filas;
  final List<String> meses;
  final ValueChanged<FacturaMes> onCelda;

  static const _alto = 40.0;
  static const _ancho = 66.0;

  @override
  Widget build(BuildContext context) {
    final totMes = {for (final m in meses) m: 0 as num};
    final cobMes = {for (final m in meses) m: 0 as num};
    for (final x in filas) {
      for (final f in x.meses) {
        totMes[f.mes] = totMes[f.mes]! + f.importeCalc;
        if (f.pagado) cobMes[f.mes] = cobMes[f.mes]! + f.importe;
      }
    }
    num pendienteDe(List<FacturaMes> l) =>
        l.where((f) => !f.pagado).fold<num>(0, (t, f) => t + f.importeCalc);
    const cab = TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: C.suave);

    Widget celdaNombre(Widget child) =>
        SizedBox(height: _alto, child: Align(alignment: Alignment.centerLeft, child: child));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nombres
        SizedBox(
          width: 104,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              celdaNombre(const Text('Alumno', style: cab)),
              for (final x in filas)
                celdaNombre(
                  Text(
                    x.alumno.nombre.split(' ').first,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: F.mano,
                      fontWeight: FontWeight.w700,
                      fontSize: 15.5,
                      color: aula.esActivo(x.alumno.id, cursoDe(fechaDe('${x.meses.first.mes}-15')))
                          ? C.texto
                          : C.suave,
                    ),
                  ),
                ),
              SizedBox(
                height: _alto + 6,
                child: const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('cobrado\nde total', style: cab),
                ),
              ),
            ],
          ),
        ),
        // Meses (se deslizan) + pendiente
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (final m in meses)
                      SizedBox(
                        width: _ancho,
                        height: _alto,
                        child: Center(child: Text(_mesesCortos[int.parse(m.substring(5)) - 1], style: cab)),
                      ),
                    const SizedBox(width: 74, height: _alto, child: Center(child: Text('Debe', style: cab))),
                  ],
                ),
                for (final x in filas)
                  Row(
                    children: [
                      for (final m in meses)
                        SizedBox(
                          width: _ancho,
                          height: _alto,
                          child: Center(child: _celda(x.meses.where((f) => f.mes == m).firstOrNull)),
                        ),
                      SizedBox(
                        width: 74,
                        height: _alto,
                        child: Center(
                          child: Text(
                            euros(pendienteDe(x.meses)),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: pendienteDe(x.meses) > 0 ? C.no : C.si,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: C.tinta, width: 1.2)),
                  ),
                  child: Row(
                    children: [
                      for (final m in meses)
                        SizedBox(
                          width: _ancho,
                          height: _alto,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(euros(cobMes[m]!), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                              Text(euros(totMes[m]!), style: const TextStyle(fontSize: 10.5, color: C.suave)),
                            ],
                          ),
                        ),
                      SizedBox(
                        width: 74,
                        height: _alto,
                        child: Center(
                          child: Text(
                            euros(filas.fold<num>(0, (t, x) => t + pendienteDe(x.meses))),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: C.no),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _celda(FacturaMes? f) {
    if (f == null) return const Text('·', style: TextStyle(color: C.suave));
    final col = coloresEstado(f.estado);
    return GestureDetector(
      onTap: () => onCelda(f),
      child: Container(
        width: _ancho - 6,
        padding: const EdgeInsets.symmetric(vertical: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: col.fondo,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: col.borde, width: f.estado == 'parcial' ? 2 : 1.2),
        ),
        child: Text(
          euros(f.importe).replaceAll(' €', '€'),
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: col.texto),
        ),
      ),
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda(this.estado, this.texto);
  final String estado, texto;

  @override
  Widget build(BuildContext context) {
    final col = coloresEstado(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: col.fondo,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: col.borde, width: estado == 'parcial' ? 2 : 1.2),
      ),
      child: Text(texto, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: col.texto)),
    );
  }
}
