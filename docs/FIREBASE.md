# Montar Firebase paso a paso

Firebase es el «almacén en la nube» donde vivirán los datos del aula. Así los dos
veréis lo mismo al momento, y la app funcionará también sin conexión. Esta guía
es para hacerla **una sola vez**, con calma: unos 20 minutos.

> **Tranquilidad:** todo es **gratis** (plan **Spark**). En ningún paso se pide una
> tarjeta. Si en algún momento ves una pantalla que pide tarjeta o datos de pago,
> **para y cierra esa ventana**: te has ido por donde no era.
>
> Los nombres de los botones pueden cambiar un poco de un día para otro (Google
> retoca la consola). Si algo no coincide, haz una captura y me la pasas.

---

## 🚫 Lo que NO hay que pulsar nunca

| No pulses | Por qué |
|---|---|
| **Actualizar**, **Upgrade**, **Modificar plan**, **Blaze** | Es el plan de pago. Nos quedamos siempre en **Spark** (gratis). |
| Cualquier cosa que pida **cuenta de facturación** o **tarjeta** | No hace falta para nada. |
| **Functions**, **Storage**, **Extensions**, **App Check**, **Crashlytics** | No los usamos (y varios piden el plan de pago). |
| **Iniciar en modo de prueba** (en la base de datos) | Dejaría los datos abiertos a cualquiera. Elegimos **modo de producción**. |
| **Eliminar proyecto** (en Configuración) | Borra todo. |
| Activar **Google Analytics** o **Gemini en Firebase** | No los necesitamos; mejor desactivados. |

Abajo a la izquierda de la consola siempre pone el plan: debe decir **Spark** (sin coste).

---

## Paso 1 · Crear el proyecto

1. En el ordenador, abre **<https://console.firebase.google.com>** y entra con **tu
   cuenta de Google** (la que será la dueña de todo).
2. Pulsa **Crear un proyecto** (o «Comenzar con un proyecto de Firebase»).
3. Nombre: **Aula de estudio** → acepta las condiciones → **Continuar**.
4. Si pregunta por **Gemini en Firebase**: déjalo **desactivado** → **Continuar**.
5. **Google Analytics**: **desactívalo** → **Crear proyecto**.
6. Espera a que termine y pulsa **Continuar**. Ya estás dentro del proyecto.

## Paso 2 · Activar el inicio de sesión con Google

1. En el menú de la izquierda: **Compilación** (o «Build») → **Authentication**.
2. Pulsa **Comenzar**.
3. En la lista de proveedores, elige **Google**.
4. Activa el interruptor **Habilitar**.
5. En **Correo electrónico de asistencia** elige tu correo.
6. **Guardar**.

## Paso 3 · Crear la base de datos (Firestore)

1. Menú izquierdo: **Compilación** → **Firestore Database** → **Crear base de datos**.
2. Si pregunta la **edición**, elige **Standard**.
3. **ID de la base de datos**: déjalo como está, `(default)`.
4. **Ubicación**: elige **`europe-southwest1 (Madrid)`**.
   ⚠️ Esto **no se puede cambiar después**: asegúrate de que pone Madrid (o, si no
   aparece, cualquiera que empiece por `europe-` o `eur3`).
5. **Reglas de seguridad**: elige **Iniciar en modo de producción** (NO «modo de prueba»).
6. **Crear**.

## Paso 4 · Apuntar quién puede entrar

Solo podrán usar la app las cuentas de Google de esta lista. La lista vive aquí,
en la base de datos, no en el código (el código es público).

1. En **Firestore Database**, pestaña **Datos**, pulsa **+ Iniciar colección**.
2. **ID de la colección**: `config` → **Siguiente**.
3. **ID del documento**: `acceso` (escríbelo tú, no pulses «ID automático»).
4. En el campo:
   - **Campo**: `correos`
   - **Tipo**: **array**
   - Dentro, añade **un valor por cada persona** (tipo **string**): tu correo de
     Gmail y el de tu compañero/a, **todo en minúsculas**.
5. **Guardar**.

Más adelante podrás añadir o quitar personas desde la app (Ajustes → Usuarios con acceso).

## Paso 5 · Poner las reglas de seguridad

1. En **Firestore Database**, pestaña **Reglas**.
2. Borra todo lo que hay en el recuadro y pega esto:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function permitido() {
      return request.auth != null
        && request.auth.token.email_verified == true
        && request.auth.token.email.lower()
           in get(/databases/$(database)/documents/config/acceso).data.correos;
    }

    match /{documento=**} {
      allow read, write: if permitido();
    }
  }
}
```

3. **Publicar**.

Esto quiere decir: «solo leen y escriben las cuentas de Google que están en la lista».

## Paso 6 · Dar de alta la app del móvil (Android)

1. Arriba a la izquierda, junto a **Descripción general del proyecto**, pulsa la
   **rueda ⚙️ → Configuración del proyecto**.
2. Baja hasta **Tus apps** y pulsa el icono de **Android**.
3. Rellena:
   - **Nombre del paquete de Android**: `com.grevenil.aula`  (exactamente así)
   - **Sobrenombre de la app**: `Aula móvil`
   - **Certificado de firma SHA-1**:
     `31:48:A5:D9:7C:58:C0:96:31:C2:BC:B5:5D:9D:3C:30:48:0A:0E:9D`
     (es la «firma» de tu ordenador; sin ella, el botón de entrar con Google no funciona en el móvil)
4. **Registrar app**.
5. Pulsa **Descargar google-services.json**. Se guarda en tu carpeta **Descargas**.
6. Lo demás que te enseña (añadir el SDK, etc.) **lo hago yo**: pulsa **Siguiente**
   hasta el final y **Ir a la consola**.

## Paso 7 · Dar de alta la versión web (para el PC)

1. Otra vez en **Configuración del proyecto → Tus apps**, pulsa **Agregar app** →
   el icono **`</>`** (Web).
2. **Sobrenombre**: `Aula web`.
3. La casilla de **Firebase Hosting**: déjala **sin marcar** (la publico yo después).
4. **Registrar app**.
5. Te enseña un trozo de texto con `const firebaseConfig = { ... }`. **Cópialo
   entero y pégamelo en el chat.** (No es secreto: solo dice a qué proyecto conectarse;
   lo que protege los datos son las reglas del paso 5.)
6. **Ir a la consola**.

---

## ✅ Cuando acabes, mándame

1. El fichero **`google-services.json`** de Descargas: dime que ya está y lo cojo yo
   (no hace falta que lo abras).
2. El texto **`firebaseConfig`** del paso 7, pegado en el chat.
3. Confírmame que en la lista del paso 4 están los **dos correos**.

Con eso yo:

- conecto la app a Firebase (entrar con Google, guardar en la nube, funcionar sin conexión);
- **paso tus datos reales** de la hoja de Google a la base de datos. Los cojo de tu
  copia del ordenador y los subo directamente: **nunca pasan por GitHub**;
- compruebo que las cuentas y los cobros salen igual que en la app actual;
- te instalo en el móvil la versión con los datos de verdad.

La app actual (la de la hoja de Google) **sigue funcionando igual** mientras tanto:
no se toca nada de ella.
