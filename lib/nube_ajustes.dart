// Lo de Ajustes que va con Firebase: traer los datos de la hoja de Google y
// la lista de usuarios con acceso.

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'arranque.dart';
import 'datos/aula.dart';
import 'datos/firebase.dart';
import 'datos/excel.dart';
import 'datos/hoja.dart';
import 'estilo.dart';
import 'piezas.dart';

/// Traer los datos de la app web: el Excel que se baja de la hoja de Google
/// (o el .json de aula-app/local/excel-a-datos.js). SUSTITUYE todo lo que hay
/// en la nube.
Future<void> traerDeLaHoja(BuildContext context, Aula aula) async {
  final nube = nubeAula;
  if (nube == null) return;
  final elegidos = await FilePicker.pickFiles();
  if (elegidos.isEmpty || !context.mounted) return;
  final bytes = await elegidos.single.readAsBytes();
  if (!context.mounted) return;

  final Map<String, dynamic> d;
  final prueba = Aula(idProfesor: '');
  final ResumenHoja r;
  try {
    // El Excel bajado de la hoja (Archivo → Descargar → Microsoft Excel) o
    // el mismo pasado a .json en el ordenador.
    d = esExcel(bytes)
        ? leerExcel(bytes)
        : jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    if (d['ALUMNOS'] is! List) {
      throw const FormatException('sin pestaña ALUMNOS');
    }
    r = cargarHoja(prueba, d, hoy: aula.hoy);
  } catch (e) {
    aviso(context, '⚠️ Ese fichero no son los datos de la hoja ($e)');
    return;
  }

  final si = await hoja<bool>(
    context,
    titulo: '¿Traer estos datos?',
    contenido: (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final e in r.cuentas.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              children: [
                Expanded(child: Text(e.key)),
                Text(
                  '${e.value}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        for (final a in r.avisos)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '· $a',
              style: const TextStyle(fontSize: 12.5, color: C.suave),
            ),
          ),
        const SizedBox(height: 8),
        const Text(
          '⚠️ Esto SUSTITUYE todo lo que hay ahora en la app, también en el otro móvil.',
          style: TextStyle(color: C.no, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: BotonGrande(
                texto: 'Cancelar',
                color: Colors.white,
                onTap: () => Navigator.pop(c, false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BotonGrande(
                texto: 'Sí, traerlos',
                onTap: () => Navigator.pop(c, true),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  if (si != true || !context.mounted) return;

  final yo = aula.idProfesor;
  cargarHoja(aula, d, hoy: aula.hoy);
  if (yo != Aula.todos && !aula.profesores.any((p) => p.id == yo)) {
    aula.idProfesor = aula.profesores.isEmpty ? '' : aula.profesores.first.id;
  }
  aula.avisar();

  final progreso = ValueNotifier<double>(0);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (c) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Subiendo a la nube…'),
        content: ValueListenableBuilder(
          valueListenable: progreso,
          builder: (_, v, _) =>
              LinearProgressIndicator(value: v, color: C.azul),
        ),
      ),
    ),
  );
  Object? fallo;
  try {
    await nube.subir(
      esperar: true,
      alAvanzar: (h, t) => progreso.value = t == 0 ? 1 : h / t,
    );
  } catch (e) {
    fallo = e;
  }
  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pop();
  aviso(
    context,
    fallo == null
        ? '✅ Datos traídos: ${aula.alumnos.length} alumnos y ${aula.sesiones.length} clases'
        : '⚠️ No se ha podido subir todo ($fallo). Se reintentará solo al tener conexión.',
  );
}

/// La lista de correos de Google que pueden entrar.
Future<void> usuariosConAcceso(BuildContext context) async {
  final nuevo = TextEditingController();
  await hoja<void>(
    context,
    titulo: 'Usuarios con acceso',
    contenido: (c) => StreamBuilder<List<String>>(
      stream: correosConAcceso(),
      builder: (c, snap) => StreamBuilder<List<String>>(
        stream: administradores(),
        builder: (c, snapAdmins) {
          final lista = snap.data;
          final admins = snapAdmins.data ?? const <String>[];
          // Solo el administrador cambia la lista; los demás la ven.
          final puede = administrador.value;
          if (lista == null) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Las cuentas de Google que pueden usar la app con estos datos. Todas pueden ver y apuntar todo; '
                'traer y exportar los datos y cambiar esta lista, solo el administrador (👑).'
                '${puede ? '' : '\n\nPara añadir o quitar a alguien, pídeselo al administrador.'}',
                style: const TextStyle(color: C.suave, fontSize: 13),
              ),
              const SizedBox(height: 10),
              for (final correo in lista)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        (admins.contains(correo) ? '👑 ' : '') +
                            correo +
                            (correo == correoActual?.toLowerCase()
                                ? '  (tú)'
                                : ''),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (puede &&
                        correo != correoActual?.toLowerCase() &&
                        !admins.contains(correo))
                      IconButton(
                        tooltip: 'Quitar',
                        icon: const Icon(Icons.close, color: C.no),
                        onPressed: () async {
                          if (await confirmar(
                            c,
                            '¿Quitar el acceso a $correo?',
                            si: 'Sí, quitar',
                          )) {
                            await ponerCorreos([...lista]..remove(correo));
                          }
                        },
                      ),
                  ],
                ),
              if (puede) ...[
                const SizedBox(height: 10),
                Campo(
                  etiqueta: 'Añadir un correo de Gmail',
                  controller: nuevo,
                  teclado: TextInputType.emailAddress,
                ),
                BotonGrande(
                  texto: '＋ Añadir',
                  onTap: () async {
                    final t = nuevo.text.trim().toLowerCase();
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
                      aviso(c, 'Escribe un correo completo (algo@gmail.com)');
                      return;
                    }
                    await ponerCorreos([...lista, t]);
                    nuevo.clear();
                  },
                ),
              ],
            ],
          );
        },
      ),
    ),
  );
  nuevo.dispose();
}

/// Cerrar sesión (para entrar con otra cuenta).
Future<void> cerrarSesion(BuildContext context) async {
  if (!await confirmar(
    context,
    '¿Cerrar la sesión de ${correoActual ?? 'esta cuenta'}?',
    si: 'Sí, cerrar',
  )) {
    return;
  }
  if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  await salir();
}

/// Copia de seguridad: todo en un Excel con las mismas pestañas y columnas
/// que la hoja de Google, para guardarlo en Drive, mandarlo por correo… Se
/// puede volver a traer con «Traer mis datos».
Future<void> exportarExcel(BuildContext context, Aula aula) async {
  final hoy = DateTime.now();
  final nombre =
      'Aula-${hoy.year}-${hoy.month.toString().padLeft(2, '0')}-${hoy.day.toString().padLeft(2, '0')}.xlsx';
  final bytes = escribirExcel(aulaAPestanas(aula));
  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(
          bytes,
          name: nombre,
          mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ),
      ],
      fileNameOverrides: [nombre],
      subject: 'Copia del aula $nombre',
    ),
  );
}
