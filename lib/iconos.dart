// En los temas sobrios (Oficina, Noche), el emoji que abre un botón o una
// fila se cambia por su icono de línea. En Cuaderno, el emoji tal cual.

import 'package:flutter/material.dart';

import 'estilo.dart';

const _iconos = <String, IconData>{
  '✓': Icons.check,
  '✔': Icons.check,
  '✕': Icons.close,
  '＋': Icons.add,
  '✎': Icons.edit_outlined,
  '✏': Icons.edit_outlined,
  '⬇': Icons.download_outlined,
  '↩': Icons.undo,
  '☁': Icons.cloud_outlined,
  '⚙': Icons.settings_outlined,
  '❔': Icons.help_outline,
  '✨': Icons.auto_awesome_outlined,
  '🆕': Icons.person_add_outlined,
  '🎉': Icons.celebration_outlined,
  '👥': Icons.people_outline,
  '🧑': Icons.person_outline,
  '🧒': Icons.person_outline,
  '🤝': Icons.handshake_outlined,
  '💬': Icons.chat_outlined,
  '📞': Icons.call_outlined,
  '💶': Icons.payments_outlined,
  '💾': Icons.save_outlined,
  '📄': Icons.description_outlined,
  '📝': Icons.description_outlined,
  '📅': Icons.calendar_month_outlined,
  '🗓': Icons.schedule,
  '📊': Icons.bar_chart,
  '📋': Icons.assignment_outlined,
  '📌': Icons.push_pin_outlined,
  '📐': Icons.info_outline,
  '📖': Icons.menu_book_outlined,
  '📚': Icons.menu_book_outlined,
  '📤': Icons.file_upload_outlined,
  '📥': Icons.file_download_outlined,
  '📨': Icons.mail_outline,
  '🔄': Icons.refresh,
  '🔐': Icons.lock_outline,
  '🖨': Icons.print_outlined,
  '🗑': Icons.delete_outline,
  '🧪': Icons.science_outlined,
};

/// Un icono suelto (filas de Más, Ajustes…).
class Icono extends StatelessWidget {
  const Icono(this.emoji, {super.key, this.tam = 24, this.color});
  final String emoji;
  final double tam;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final i = C.sobrio ? _iconos[String.fromCharCode(emoji.runes.first)] : null;
    return i == null
        ? Text(emoji, style: TextStyle(fontSize: tam))
        : Icon(i, size: tam, color: color ?? C.azul);
  }
}

/// «📄 Informe»: en los sobrios, el icono de línea y el texto.
class TextoIcono extends StatelessWidget {
  const TextoIcono(this.texto, {super.key, this.style, this.maxLines});
  final String texto;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final i = C.sobrio && texto.isNotEmpty
        ? _iconos[String.fromCharCode(texto.runes.first)]
        : null;
    if (i == null) return Text(texto, style: style, maxLines: maxLines);
    // Lo que queda sin el emoji (que puede ser de varias piezas: 🧑‍🏫, ✏️).
    final resto = texto.characters.skip(1).string.trim();
    final icono = Icon(i, size: (style?.fontSize ?? 14) + 4, color: style?.color);
    if (resto.isEmpty) return icono;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icono,
        const SizedBox(width: 6),
        Flexible(child: Text(resto, style: style, maxLines: maxLines)),
      ],
    );
  }
}
