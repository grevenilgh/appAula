# Proyecto: AppAula

App de Android (Flutter) para gestionar el aula de estudio: pasar lista, diario de clases,
exámenes, horario, pagos e informes para padres. Es la versión de móvil de la app web
`C:\git\appAcademia` (Apps Script + Google Sheets, código en `aula-app/`), que sigue viva
mientras esta se termina.

## Contexto imprescindible

- El usuario es profesor de un aula de estudio (repaso con niños). **No es programador**: las
  explicaciones se le dan en español, claras y sin jerga.
- **Para decidir diseño quiere ver las opciones montadas y con captura**, no descritas.
- **La usan 2 personas con los MISMOS datos.** Decisión (2026-12-19): base de datos en
  **Firebase (Firestore) + inicio de sesión con Google**, no la hoja de Google. Motivo: la hoja
  solo era almacén (no la abre a mano), y Firestore da tiempo real, funciona sin conexión y
  resuelve los choques entre los dos. Además, en la app web los toques fallaban dentro del marco
  de Google; en nativo eso no pasa.
- **Firebase siempre gratis**: plan Spark, **sin tarjeta, nunca pasar a Blaze**. Servidor en
  **Europa**. Acceso: lista de correos permitidos en las reglas de seguridad y una pantalla
  «Usuarios con acceso» en Ajustes. Habrá un botón de exportar a Sheets/Excel y una copia en
  Drive como salida de emergencia. Al usuario le da algo de miedo la consola de Firebase: darle
  una guía paso a paso, con qué NO pulsar.
- **Son datos de menores.** El repositorio (<https://github.com/grevenilgh/appAula>) pasa a
  **público** (2026-12-19, lo decidió el usuario) para que el aviso de actualización lea las
  releases sin clave, igual que AppRol. Por eso: **nunca** datos reales en el repositorio (ni
  capturas con ellos, ni exportaciones, ni `datos-reales/`); los de ejemplo
  (`lib/datos/ejemplo.dart`) son inventados; los reales están en
  `appAcademia/aula-app/local/datos.json` (no copiarlos aquí). **Los correos con acceso no van
  en el código**: la lista de permitidos vive en Firestore, y las reglas la leen de ahí. La
  configuración de Firebase (`google-services.json`) sí puede ir: no es secreta, protegen las
  reglas.
- **Las reglas de la app web valen aquí** mientras no se diga otra cosa. Están en
  `appAcademia/aula-app/docs/ARQUITECTURA.md` y `DECISIONES.md` (curso de sept. a agosto, horas
  previstas selladas, horas extra, clases movidas, modo de pago mes/hora, lente de profesor…).
  **Leerlas antes de pasar cada pantalla.**
- **Modelo a seguir para la infraestructura**: `C:\git\AppRol` (Flutter, del mismo usuario):
  aviso de actualización (`lib/updater.dart`), publicación de la APK con GitHub Actions
  (`.github/workflows/publicar.yml`), firma con la clave de depuración del PC y login de Google
  (`docs/DRIVE.md`).

## Estilo elegido: «A+B, más toque»

Maquetas en `docs/maquetas/` (`maqueta.html?t=e`; capturas en `capturas/`; el original está en `appAcademia/maquetas-apk/`).
**Cabecera C** (elegida el 2026-12-20): arriba la barra de la app clara sobre el papel (logo,
«Aula de estudio», profesor·curso, círculo amarillo) y debajo, aparte, la cabecera azul de la
página (degradado, borde de tinta, escuadra de marca de agua). **Todo en Nunito** (el usuario
descartó la letra a mano Kalam, Baloo 2 y Poppins; capturas en `docs/capturas/opciones/`),
amarillo de los carteles, **fondo de papel con renglones**, tarjetas como **pegatinas** (borde de tinta, sombra
dura; rectas: el usuario quitó la inclinación el 2026-12-26) y sin cinta adhesiva (estaba en las dos primeras; el usuario la quitó el 2026-12-21 porque parecía un fallo), barra de abajo con el botón activo
como pegatina. Todo sale de `lib/estilo.dart` y `lib/piezas.dart`: las pantallas no llevan
colores a mano.
**Temas (2026-12-26):** ese estilo es el tema **Cuaderno** (el de por defecto). El usuario pidió
otros más profesionales y eligió **Oficina** (azul marino) y **Noche** (oscuro) entre cuatro
(`docs/maquetas/temas.html`; descartados Grafito y Salvia). Luego pidió uno rosa y lila «más
profesional pero no tan plano, con diferentes colores»: **Lila** (`docs/maquetas/lila.html`;
descartado Malva), que es `C.sobrio` en las formas y además `C.vivo` (cabecera en degradado,
sombras, un color por alumno). `C.plano` = Oficina y Noche. Se eligen en Ajustes → Tema y cada
móvil recuerda el suyo. `C.xxx` da el color del tema elegido: **no puede ir en `const`**, ni
guardarse en un `static final`. `C.sobrio` = sin adornos (tarjetas rectas, pestañas
subrayadas, avatares iguales). Colores por su papel: `C.carta` (tarjetas, no `Colors.white`),
`C.sobre` (letra sobre un relleno), `C.sobreAmarillo` (letra del botón principal). Al cambiar
algo, mirarlo en los cuatro (`?tema=lila|oficina|noche`). El logo es una aproximación dibujada; falta el logo real del aula.

## Plan acordado (por fases)

1. ~~Elegir estilo~~: hecho.
2. ~~Esqueleto~~: hecho (estilo, barra de seis secciones, **Hoy** funcionando con datos de ejemplo
   en memoria).
3. Pasar el resto de pantallas una a una. Hechas: **Hoy**, **Alumnos** (lista + ficha con
   contacto, horario, asistencia por mes con horas extra, exámenes, últimas clases y
   facturación; alta y edición) y **Pagos** (por mes y todo el curso, detalle, cobrar y quitar
   el cobro; el cálculo es `calcularMes` = `calcularMesAlumno` de la app web) y **Mes**
   (calendario con un puntito por alumno y día; al tocar un día, su lista debajo con apuntar
   examen, mover la clase, abrir en Hoy, ver ficha y marcar festivo. En la web eran chips con
   nombres: en el móvil no caben). Diferencias con la web, a propósito: en festivo no salen
   previstos en Mes (como en Hoy); al mover una clase a un día de clase aún sin apuntar, el
   destino suma también sus horas de horario (la web solo ponía las traídas). **Exámenes**
   (apuntar, para varios con código de grupo, próximos por día con los de esta semana
   resaltados, pasados sin nota, notas recientes; cambiar fecha ofreciendo cambiarla a los
   compañeros de grupo en la misma fecha, hecho sin nota, quitar), **Horario** (en «Más»:
   parrilla L–V × medias horas, se desliza a los lados en el móvil; 🖨 hace un PDF apaisado con
   el paquete `printing` → diálogo de imprimir/compartir de Android) y la sección **Más**
   (Horario + lo que falta, marcado «pronto») e **Informes** (para padres y de facturación,
   mismos textos que la web; Copiar y WhatsApp; desde «Más» o con «📄 Informe» en la ficha),
   **Festivos** (10 minimeses sept–jun, tocar = marcar con motivo o quitar; lista debajo) y
   **Ajustes** (tu nombre; datos de ejemplo; traer de la hoja, exportar y usuarios con acceso
   marcados «llega con Firebase»; Acerca de con versión y licencias OFL de las letras).
   También hechos: **notas del boletín** en la ficha (asignatura × 1ª/2ª/3ª/Final), **varios
   profesores** (círculo amarillo de la cabecera → «Profesor y curso»: quién eres = la lente;
   añadir profesor; ＋ Nuevo → alumno de otro profesor; «Quitarme este alumno» en Editar),
   **cambiar de curso** (los pasados son solo consulta salvo cobrar: `Aula.soloLectura` y
   `_bloqueado()` en cada método que escribe, con aviso `alBloquear`; al cambiar de curso, Hoy
   salta a su 1 de septiembre), **Traer del curso anterior** y **Ayuda**.
   Y la vista **«👥 Todos los profesores»** (`Aula.todos` = '*' en `idProfesor`): todo junto y
   solo consulta, **salvo Pagos, donde se cobra**. El usuario la usa para **ver toda la
   facturación de golpe**: tiene que ser EXACTAMENTE como en la web. Hoy y Mes salen por parejas
   alumno-profesor con el nombre del profesor; Horario, el conjunto y uno por profesor; la ficha,
   el horario con cada profesor.
   **Decidido (2026-12-19):** la misma app se publicará TAMBIÉN como web en Firebase Hosting
   (gratis, plan Spark) para quien use el PC. Una sola app, mismos datos.
4. ~~Firebase~~: hecho (2026-12-20). Proyecto `aula-de-estudio-e0dae`, plan Spark, Firestore en
   Madrid, Google como acceso, reglas = `firestore.rules`, 4 correos en `config/acceso`. Guía:
   `docs/FIREBASE.md`. **Solo Android de momento** (el usuario no quiere aún la web: no hay app
   web registrada; en el navegador la app sigue con datos de ejemplo para capturas).
5. **Importar los datos de la hoja de Google actual a Firestore** (imprescindible, lo recordó el
   usuario): cada pestaña → una colección, cada fila → un documento con las mismas columnas
   (los IDs se conservan, así las relaciones siguen valiendo). Y exportar a Sheets/Excel.
   **Estado (2026-12-20):** código hecho (Ajustes → «Traer mis datos de la hoja de Google»).
   El usuario baja la hoja como Excel → `node aula-app/local/excel-a-datos.js` (fuera del
   repo) → el JSON se pasa al móvil y se elige en Ajustes. Facturación comparada con la web
   (código de Index.html ejecutado en node con los datos reales; `test/facturas_real_test.dart`
   con `HOJA_REAL`/`WEB_REAL`, nunca datos en el repo): 733 filas, 0 importes distintos; solo
   cambian las horas de las duraciones-fecha recuperadas. Falta: exportar a Excel.
6. ~~Publicación automática~~: hecho (2026-12-20, copiado de AppRol). Cada push a `main` pasa
   los tests, fabrica `Aula.apk` firmada con la clave de depuración del PC (secreto
   `ANDROID_KEYSTORE_BASE64`, lo pone el usuario: `docs/PUBLICAR.md`), comprueba la huella
   SHA-256 `e451460b…b889` y crea la release `v<versión>-<commits+100>`. La app pregunta a
   GitHub al abrirse (y al volver si hace >3 h), avisa con una hoja y un puntito rojo en «Más»
   y la instala encima. **Subir a `main` es publicar**: los cambios van a la rama `pruebas`, se prueba una APK hecha en el PC (`--build-number` = commits + 100, la misma cuenta que el action) en el emulador o el móvil, y a `main` solo cuando el usuario dé el visto bueno (2026-12-20). Las instalaciones por adb deben llevar
   un `--build-number` mayor que la última release. Se instala por adb **solo cuando el
   usuario diga que está probando en el móvil**.

## Mapa de ficheros

| Fichero | Qué es |
|---|---|
| `lib/main.dart` | Arranque. En el navegador: `?hoy=yyyy-MM-dd` fija el día y `?p=0..5` abre una sección (para capturas) |
| `lib/estilo.dart` | Los temas (`TemaApp`, `Paleta`, `paletas`, `temaElegido`), colores del elegido (`C`), letras (`F`), `temaApp()`, `barrasMovil()` y el fondo (`Papel`) |
| `lib/preferencias.dart` | Lo que recuerda este móvil (`preferencias.json`): quién eres y el tema; `elegirTema()` |
| `lib/tema_page.dart` | `SelectorTema` (Ajustes): una muestra de cada tema |
| `lib/iconos.dart` | `Icono` y `TextoIcono`: en los sobrios, el emoji que abre un botón o fila → icono de línea |
| `tool/bajar-iconos.js` | Los demás emojis, en un trazo (Noto Emoji): volver a ejecutarlo si se usa un emoji nuevo (lo avisa `test/tema_test.dart`) |
| `lib/piezas.dart` | `Pegatina`, `TituloSeccion`, `Avatar`, `BotonMarca`, `Aviso`, `BordeDiscontinuo`, `Logo`, `Cabecera` (con `onVolver` y `accion`: `AccionCabecera`), `Campo`, `Opciones`, `BotonGrande`, `BotonChico`, `hoja()`, `aviso()`, `confirmar()`, `colorAlumno()`, `notaTexto()`, `fechaCorta()` |
| `lib/inicio.dart` | Barra de abajo (Hoy, Mes, Alumnos, Exámenes, Pagos, Más) y secciones «en construcción» |
| `lib/hoy_page.dart` | Pasar lista: resumen, Asiste/Falta, lo trabajado + horas, examen cercano, alumno no previsto |
| `lib/alumnos_page.dart` | Mis alumnos del curso (activos primero), buscador sin acentos, ＋ Nuevo |
| `lib/ficha_page.dart` | Ficha: contacto (WhatsApp con 34 delante si son 9 cifras, llamar), horario, asistencia por mes, exámenes con gráfica, últimas clases |
| `lib/alumno_form.dart` | Formularios: datos del alumno + matrícula del curso (nivel, forma de pago, tarifas, activo) y horario semanal |
| `lib/examen_form.dart` | Apuntar examen (sin nota = pendiente), poner nota, cambiar nota o borrar, `cambiarFecha()` (con compañeros de grupo), `elegirAlumno()`, `examenVarios()` |
| `lib/pagos_page.dart` | Pagos: por mes (lista de cobros) y todo el curso (alumnos × meses, filtro por alumno) |
| `lib/examenes_page.dart` | La agenda de exámenes (= vistaAgenda de la web) |
| `lib/horario_page.dart` | Parrilla semanal; `pdfHorario()` (PDF A4 apaisado con las letras de la app) e `imprimirHorario()` |
| `lib/informes_page.dart` | Informes: alumno + mes, para padres o facturación, Copiar y WhatsApp |
| `lib/datos/informes.dart` | Los textos de los informes (`informePadres`, `informeFacturacion`) y `enlaceWhatsApp()` |
| `lib/festivos_page.dart` | Festivos del curso; `cambiarFestivo()` (también lo usa Mes) |
| `lib/ajustes_page.dart` | Ajustes |
| `lib/ayuda_page.dart` + `lib/datos/ayuda.dart` | La Ayuda (texto único) y `ayudaMarkdown()` |
| `lib/mas_page.dart` | Sección «Más»: Horario, Informes, Festivos, Ayuda, Ajustes |
| `lib/mes_page.dart` | Calendario del mes, panel del día elegido, `moverClase()` (diálogo) |
| `lib/cobro_form.dart` | `detalleMes()` (días, horas, extra; con o sin cobro), `cobrar()`, `euros()`, `desglose()`, colores de estado (pagado verde, con ajuste lima con borde rojo, pendiente rojo: los eligió el usuario) |
| `lib/datos/modelo.dart` | Clases con **los mismos campos que las columnas de la hoja** (Alumno, Matricula, Horario, Sesion, Agenda, Examen…). Fechas como texto `yyyy-MM-dd` |
| `lib/datos/aula.dart` | Todos los datos en memoria y las reglas (`filasHoy`, `marcar`, `guardarDiario`…). Cuando haya Firebase, cada método guardará además en la nube |
| `lib/datos/guardar.dart` | Todos los datos a JSON y de vuelta (`aulaATexto`, `cargarTexto`), con los nombres de las columnas |
| `lib/datos/fichero.dart` | Mientras no hay Firebase: guarda los datos en `aula.json` del móvil (400 ms tras cada cambio y al salir) y los carga al abrir; sin fichero, el ejemplo. Ajustes → «Datos de prueba» vuelve al ejemplo. En el navegador no guarda |
| `test/carga_test.dart` | Que recibir 3.000 clases sea inmediato (antes, 8 s en el PC: se buscaba cada fila en toda la lista). Al abrir se espera a las 10 colecciones enteras |
| `lib/datos/nube.dart` | Sincronización con Firestore: una colección por tabla, un documento por fila (su ID); compara con lo último de la nube y escribe solo lo cambiado; lo que llega se pone en el aula. `Almacen` es interfaz (test con uno falso) |
| `lib/datos/firebase.dart` | Lo que toca Firebase: entrar con Google (google_sign_in 7 + firebase_auth), `FirestoreAlmacen`, lista de correos `config/acceso.correos` |
| `lib/datos/hoja.dart` | `cargarHoja()`: trae el JSON de la hoja (Excel pasado por `aula-app/local/excel-a-datos.js`) con las migraciones de la web: sesiones sin profesor → el primero; duraciones guardadas como fecha ('2026-05-01' = «1,5») → 1,5; matrículas/horarios de legado |
| `lib/arranque.dart` | En el móvil: entrar con Google → cargar de la nube → «¿Quién eres?» (lo recuerda `preferencias.dart`) → la app; «Esta cuenta no tiene acceso» si no está en la lista |
| `lib/nube_ajustes.dart` | Ajustes con Firebase: traer de la hoja (elegir fichero, resumen, sustituye todo), usuarios con acceso, cerrar sesión |
| `lib/datos/ejemplo.dart` | Datos inventados |
| `test/aula_test.dart` | Tests de las reglas |
| `tool/bajar-letras.js` | Baja Nunito (OFL) a `assets/fonts/` |
| `tool/icono_test.dart` | Dibuja el icono (`assets/icono/`); luego `dart run flutter_launcher_icons` |
| `lib/datos/excel.dart` | Leer el .xlsx de la hoja (igual que `excel-a-datos.js`) y escribir la copia «Exportar a Excel» con las pestañas de la web |
| `tool/pdf2png.ps1` | Pasa un PDF a PNG con el lector de Windows (para mirar los PDF que hace la app) |
| `tool/servir.js` | Sirve `build/web` en http://localhost:8771 |
| `tool/captura.js` | Captura a tamaño de móvil (412×915 ×2) con Chrome: `node tool/captura.js "p=4" salida.png` (también `ficha=alm1`, `pest=n`) |
| `lib/grafica_notas.dart` | Gráfica de la ficha → Notas: una fila por asignatura con minigráfica (nota en cada punto), ▲/▼ y la última nota; fondo rojo→amarillo→verde suave (eligió el usuario el 2026-12-20) |
| `lib/examenes_hoy.dart` | Hoy → en cada tarjeta, la pastilla con el siguiente examen (rojo esta semana, amarillo la que viene, verde después, semanas L–D) y delante «💬 hoy: N» si ha tenido alguno hoy; si solo tiene los de hoy, «💬 Hoy: Lengua» (uno) o «💬 Hoy: 2 exámenes» y `verProximos()` (lista solo para mirar). Sin poner nota desde Hoy (lo decidió el usuario el 2026-12-21) |
| `lib/asistencia_mes.dart` | Mes → pestaña Asistencia: tabla por alumno del mes (Clases = asiste + faltas + previstas, solo aquí, no en la ficha; Asiste, Faltas, Extra) y 📅 → `verCalendarioAlumno()` (su mes con puntitos, Cerrar). Lo pidió el usuario el 2026-12-21 |
| `lib/separadores.dart` | `Separadores`: pestañas tipo cartulina de archivador (la elegida grande y de color; eligió el usuario el 2026-12-20). En Exámenes, la ficha (Ficha/Notas/Pagos), Pagos e Informes |
| `lib/actualizar.dart` | `Updater` (= `updater.dart` de AppRol): última release de GitHub, bajar la APK, abrir el instalador (canal `aula/update` en `MainActivity.kt`); `actualizador` global |
| `lib/actualizar_aviso.dart` | `ofrecerActualizacion()` (la hoja), `EstadoActualizacion` (Ajustes), `PuntoRojo` (en «Más») |
| `.github/workflows/publicar.yml` + `docs/PUBLICAR.md` | La publicación automática y la guía del secreto |
| `docs/SEGURIDAD.md` | Administrador (`config/acceso.admins`, solo desde la consola: traer, exportar y cambiar `correos`), reglas, clave limitada a la app, quién entra en la consola |

## La Ayuda

El texto de la Ayuda vive SOLO en `lib/datos/ayuda.dart`. La pantalla lo pinta y
`docs/FUNCIONAL.md` se genera de ahí: `test/ayuda_test.dart` falla si no coinciden. **Si cambia
lo que hace la app, cambia `ayuda.dart`** y rehaz el documento con
`ESCRIBIR=1 flutter test test/ayuda_test.dart`.

## Cómo se prueba

- `flutter analyze` y `flutter test` (todos en verde).
- En el navegador: `flutter build web --release` y `node tool/servir.js` →
  http://localhost:8771/?hoy=2026-12-17 (`.claude/launch.json` tiene
  `appaula-web`). Probar con el tamaño de un móvil (412×915).
