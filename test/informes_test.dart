import 'package:aula/datos/aula.dart';
import 'package:aula/datos/ejemplo.dart';
import 'package:aula/datos/informes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Aula nueva() {
    final a = Aula(idProfesor: '')..hoy = DateTime(2026, 12, 17);
    cargarEjemplo(a, DateTime(2026, 12, 17));
    a.sesiones.clear();
    a.pagos.clear();
    a.examenes.clear();
    return a;
  }

  test('informe para padres: asistencia, exámenes y trabajo', () {
    final a = nueva();
    a.marcar('2026-12-14', 'alm1', true);
    a.guardarDiario('2026-12-14', 'alm1', 'Fracciones', 1.5);
    a.marcar('2026-12-16', 'alm1', false);
    a.apuntarExamen(idAlumno: 'alm1', fecha: '2026-12-10', asignatura: 'Inglés', nota: 6.5);
    final t = informePadres(a, 'alm1', '2026-12');
    expect(t, startsWith('📚 INFORME DE LUCÍA MARTÍNEZ — diciembre de 2026'));
    expect(t, contains('🗓 Asistencia: 1 de 2 días (1 falta)'));
    expect(t, contains('  · jue 10 dic — Inglés: 6,5'));
    expect(t, contains('  · lun 14 dic: Fracciones'));
  });

  test('sin faltas lleva ✔', () {
    final a = nueva();
    a.marcar('2026-12-14', 'alm1', true);
    expect(informePadres(a, 'alm1', '2026-12'), contains('1 de 1 días ✔'));
  });

  test('facturación: mensualidad, extra, pagado con ajuste, faltas y movidas', () {
    final a = nueva();
    a.marcar('2026-12-14', 'alm1', true);
    a.guardarDiario('2026-12-16', 'alm1', '', 2.5); // 1 h extra
    a.marcar('2026-12-16', 'alm1', true);
    a.marcar('2026-12-17', 'alm1', false);
    a.moverClase('alm1', '2026-12-21', '2026-12-22');
    a.cobrar('alm1', '2026-12', importe: 95, fecha: '2026-12-18', nota: 'redondeo');
    final t = informeFacturacion(a, 'alm1', '2026-12')!;
    expect(t, contains('Mensualidad: 90 €'));
    expect(t, contains('Horas extra: 1 h × 12 € = 12 €'));
    expect(t, contains('(calculado: 102 €)'));
    expect(t, contains('TOTAL: 95 € — pagado el vie 18 dic ✔'));
    expect(t, contains('Observación: redondeo'));
    expect(t, contains('  · mié 16 dic — 2,5 h (1 h extra)'));
    expect(t, contains('✗ Faltas (1):\n  · jue 17 dic'));
    expect(t, contains('  · lun 21 dic → pasó al 22/12'));
  });

  test('facturación por horas y pendiente', () {
    final a = nueva();
    a.matricula('alm8', 2026)!
      ..modoPago = 'hora'
      ..tarifaHora = 14;
    a.marcar('2026-12-15', 'alm8', true); // martes, 2 h
    final t = informeFacturacion(a, 'alm8', '2026-12')!;
    expect(t, contains('Horas de clase: 2 h × 14 € = 28 €'));
    expect(t, contains('TOTAL: 28 € — pendiente de pago'));
  });

  test('de baja sin nada ese mes: no hay informe de facturación', () {
    final a = nueva();
    expect(informeFacturacion(a, 'alm9', '2026-12'), isNull);
  });

  test('enlace de WhatsApp: 34 delante y texto codificado', () {
    expect(enlaceWhatsApp('600 11 22 33', 'Hola y adiós').toString(),
        'https://wa.me/34600112233?text=Hola%20y%20adi%C3%B3s');
    expect(enlaceWhatsApp('', 'x').toString(), 'https://wa.me/?text=x');
  });
}
