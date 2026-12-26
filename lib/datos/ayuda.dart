// El texto de la Ayuda. Es la ÚNICA fuente: la pantalla Ayuda lo pinta y
// docs/FUNCIONAL.md se genera de aquí (test/ayuda_test.dart comprueba que
// coinciden; para rehacerlo: `ESCRIBIR=1 flutter test test/ayuda_test.dart`).
// Si cambia lo que hace la app, se cambia AQUÍ.
//
// Formato de cada línea: '- ' = viñeta; el resto, párrafo. **negrita**.

const ayuda = <(String, List<String>)>[
  ('📌 Lo básico', [
    'La app tiene **siete secciones** en la barra de abajo: Hoy, Mes, Horario, Alumnos, Exámenes, Pagos y Más.',
    '- **No hay botón de guardar** en el día a día: marcar, cobrar o poner una nota se guarda al momento.',
    '- Arriba, el **círculo** con tu inicial abre **Profesor y curso**: quién eres y qué curso estás viendo.',
    '- Las flechas **‹ ›** de arriba cambian de día, de mes o de curso según la pantalla.',
    '- Se entra con la **cuenta de Google**; solo pueden los correos de **Ajustes → Usuarios con acceso**. Los datos están **en la nube** (Firebase): todos veis lo mismo al momento, y sin conexión se sigue trabajando y se manda al volver.',
    '- **Ajustes → Traer mis datos de la hoja de Google**: en la hoja, Archivo → Descargar → Microsoft Excel, y elige ese fichero. **Sustituye todo** lo que hay.',
    '- **Ajustes → Exportar a Excel**: una copia de todo, con las mismas pestañas que la hoja, para guardarla en Drive o mandarla por correo.',
    '- **Traer**, **exportar** y cambiar los **usuarios con acceso** solo lo hace el **administrador** (👑 en la lista). Los demás usan la app para todo lo demás. Quién es administrador se pone en la consola de Firebase.',
    '- **Ajustes → Tema**: **Cuaderno** (el de siempre), **Lila** (rosa y morado), **Oficina** (sobrio, azul marino) o **Noche** (oscuro). Cambia al momento y cada móvil recuerda el suyo: no afecta a los demás.',
    '- **Versiones nuevas**: la app mira sola si hay una nueva al abrirla. Si la hay, avisa (y sale un puntito rojo en **Más**): **Actualizar ahora** la baja y Android pregunta si la instalas encima. Los datos no se tocan. La primera vez Android pide permiso para «instalar aplicaciones de esta fuente». También se busca a mano al final de **Ajustes**.',
  ]),
  ('📋 Hoy: pasar lista', [
    'Salen los alumnos que **te tocan ese día** según su horario, ordenados por hora de entrada.',
    '- **✓ Asiste** o **✕** (falta). Pulsar otra vez lo que ya está marcado lo deja **sin marcar**.',
    '- Al marcar «Asiste» aparece **¿Qué ha trabajado?** y las **horas** (tócalas para cambiarlas). Lo escrito se guarda con **Guardar**.',
    '- **＋ Alumno no previsto**: para quien viene un día que no le toca (cuenta como hora extra si paga mensualidad).',
    '- **Exámenes**: si tiene alguno apuntado de hoy en adelante, sale una línea con el siguiente («📝 Matemáticas · en 4 días · +1 más»; si hoy ha tenido alguno, delante «💬 hoy: 1»; si solo tiene el de hoy, «💬 Hoy: Lengua») del color de cuándo es: **rojo** esta semana, **amarillo** la que viene, **verde** más adelante. Tócala para ver todos (solo para mirar; la nota se pone en Exámenes o en la ficha).',
    '- Aviso de **clase movida** («↪ Clase movida al…» / «↪ Recupera la clase del…»).',
    '- Se puede pasar lista de **días pasados** («ayer se me olvidó»): con las flechas o tocando la fecha.',
    '- En **festivo** o fin de semana no sale nadie previsto.',
  ]),
  ('📅 Mes: el calendario y la asistencia', [
    'Cada día lleva **un puntito por alumno**: verde asiste, rojo falta, gris previsto, morado clase movida. 📝 = examen, 🎉 = festivo.',
    '- Los **previstos** (gris) solo salen **de hoy en adelante**: en días pasados se ve solo lo apuntado de verdad.',
    '- **Toca un día** y debajo sale su lista: abrirlo en Hoy, apuntar un examen a cualquier alumno o marcar festivo.',
    '- **Toca un alumno** del día: apuntar examen, **mover la clase a otro día**, abrir en Hoy o ver su ficha.',
    '- **Mover una clase no es una falta**: el día de origen queda «movido» y el de destino suma esas horas, que **no cuentan como extra**.',
    '- Los **fines de semana** están ocultos; el interruptor (debajo del calendario) los muestra y avisa si ese mes hay algo en sábado o domingo.',
    '- Pestaña **📊 Asistencia**: una fila por alumno del mes. **Clases** es el total del mes: las que ha asistido, las faltas y las **previstas** que quedan por su horario (sin los festivos marcados); en su ficha, solo cuentan las ya marcadas. Además, asistencias, faltas y horas extra. **📅** al final de la fila abre **su calendario del mes** con los puntitos de colores; **Cerrar** vuelve a la tabla.',
  ]),
  ('🧒 Alumnos y su ficha', [
    'La lista enseña **tus alumnos del curso**: activos primero, los de baja al final en gris. El buscador encuentra el nombre aunque escribas sin tildes.',
    '- **＋ Nuevo**: alumno nuevo, **traer del curso anterior** (todos marcados; desmarca a quien no sigue) o **alumno de otro profesor** (compartido).',
    '- **Ficha**, en tres pestañas: **📋 Ficha** (teléfono con **WhatsApp**, **Llamar** e **Informe**; horario, tócalo para cambiarlo; asistencia por mes con **horas extra**; últimas clases), **📝 Notas** (exámenes con gráfica y **notas del boletín**) y **💶 Pagos** (facturación del curso).',
    '- **✏️ Editar**: nombre, curso (de este año), teléfono, forma de pago y tarifas, observaciones y **Activo**. De baja no sale en Hoy ni en Pagos, pero su historial se conserva.',
    '- **Quitarme este alumno** (en Editar): deja de salir en tu lista; si es compartido, sigue con el otro profesor.',
    '- **Notas del boletín**: las que pone el colegio (1ª, 2ª, 3ª y Final por asignatura), distintas de los exámenes. Toca una casilla para ponerla, cambiarla o borrarla.',
  ]),
  ('📝 Exámenes', [
    'Es la **agenda**: lo que está apuntado y aún no tiene nota.',
    '- **＋ Apuntar** (eliges el alumno) o **👥 Para varios**: el mismo examen a varios a la vez, con buscador y filtro por curso.',
    '- Tres pestañas: **📅 Próximos**, por día (los de esta semana, resaltados); **✏️ Sin nota**, los que ya pasaron y les falta la nota (al ponerla pasan a la ficha del alumno); y **⭐ Notas**, las últimas puestas.',
    '- Al tocar uno: poner nota, **cambiar la fecha** (si es de grupo, ofrece cambiársela también a sus compañeros), **hecho sin nota** (entregas) o quitarlo.',
    '- Un examen también se puede apuntar directamente **con nota** desde la ficha.',
  ]),
  ('💶 Pagos y cómo se calcula la facturación', [
    '**Mensualidad fija**: la mensualidad + las **horas extra** × el precio de la hora extra.',
    '**Por horas**: las horas a las que ha venido × su precio por hora. Las faltas no cuentan.',
    '- **Hora extra** = lo que pasa de su horario de ese día. Un día suelto que no le tocaba cuenta entero; quedarse más rato cuenta la diferencia.',
    '- Las **clases movidas** no cuentan como extra (son horas recuperadas).',
    '- Las horas que le tocaban se **guardan al apuntar la clase**: si luego cambias el horario, los meses pasados no cambian.',
    '- Cuentan las clases con **todos sus profesores** (la facturación es del alumno).',
    '- **Por mes**: lo que hay que cobrar, lo cobrado y lo pendiente; **Cobrar** propone lo calculado, pero puedes poner otro importe, fecha y una nota («medio mes»).',
    '- **Todo el curso**: alumnos × meses. **Verde** pagado, **lima con borde rojo** pagado con un importe distinto, **rojo** pendiente. Toca una casilla para ver el detalle y cobrar.',
    '- Los de **baja** solo salen el mes que tuvieron clases o un pago.',
  ]),
  ('📨 Informes', [
    'Dos textos por alumno y mes, listos para mandar: **📚 para los padres** (asistencia, exámenes y trabajo de cada día) y **💶 de facturación** (desglose, si está pagado, días con sus horas y extras, faltas y clases cambiadas).',
    '- **📋 Copiar** o **💬 WhatsApp** (se abre con su teléfono y el texto escrito; revisas y envías).',
    '- Desde «Más → Informes» o con **📄 Informe** en la ficha del alumno.',
  ]),
  ('🗓️ Horario y 🎉 Festivos', [
    '**Horario** (en la barra de abajo): la semana entera de lunes a viernes en tramos de media hora, con tus alumnos activos desde su hora de entrada. **Con dos dedos** se amplía y se mueve. **🖨 Imprimir** hace un PDF apaisado para colgarlo o compartirlo.',
    '- Los que tienen días pero **no hora de entrada** salen en la fila «sin hora»: ponla en su ficha.',
    '**Festivos del curso** (en Más): los meses de septiembre a junio; toca un día para marcarlo (con su motivo) o quitarlo. También se pueden marcar desde el calendario Mes.',
    '- Los festivos **solo informan**: ese día no sale nadie previsto, pero se puede apuntar igual.',
  ]),
  ('🧑‍🏫 Profesores y cursos', [
    'Toca el **círculo con tu inicial**, arriba.',
    '- **¿Quién eres?**: cada profesor ve **sus** alumnos, su horario y apunta **sus** clases. Un alumno puede ser de dos profesores (compartido).',
    '- **👥 Todos**: junta a todos los profesores. Hoy, Mes, Alumnos y Horario enseñan las clases de todos (con el nombre del profesor), **solo para consultar**. En **Pagos sí se cobra**: sale la facturación de toda la academia de golpe, en la lista del mes y en la tabla del curso.',
    '- **Curso**: el curso va de **septiembre a agosto** (julio y agosto cierran el curso que termina). El **siguiente** se puede preparar antes de septiembre.',
    '- Los **cursos pasados son solo de consulta**: no se puede cambiar nada, salvo **cobrar** en Pagos.',
  ]),
];

/// La Ayuda en Markdown (para docs/FUNCIONAL.md).
String ayudaMarkdown() {
  final b = StringBuffer()
    ..writeln('# Cómo funciona la app del aula')
    ..writeln()
    ..writeln('> Este documento se genera solo desde `lib/datos/ayuda.dart`, que es también la')
    ..writeln('> pantalla **Más → Ayuda** de la app. No lo edites a mano: cambia ese fichero.')
    ..writeln();
  for (final (titulo, lineas) in ayuda) {
    b
      ..writeln('## $titulo')
      ..writeln();
    var enLista = false;
    for (final l in lineas) {
      final esVineta = l.startsWith('- ');
      if (!esVineta && enLista) b.writeln();
      b.writeln(l);
      if (!esVineta) b.writeln();
      enLista = esVineta;
    }
    if (enLista) b.writeln();
  }
  return b.toString();
}
