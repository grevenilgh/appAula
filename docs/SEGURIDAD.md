# Seguridad: quién entra y quién administra

## Cómo está montado

- **Los datos** solo se pueden leer o cambiar con una cuenta de Google que esté en la lista
  de acceso. Lo hacen cumplir las reglas del servidor de Google (`firestore.rules`), no la
  app: aunque alguien copie la configuración, no ve nada.
- **El administrador** es el único que trae los datos de la hoja, exporta a Excel y cambia
  quién entra. Las otras cuentas usan la app para todo lo demás.
- **Las dos listas viven en Firebase**, no en el código (el repositorio es público):
  documento `config/acceso`, campo `correos` (los que entran; el administrador los cambia
  desde la app) y campo `admins` (los que administran; solo desde la consola). Las reglas las
  leen de ahí.

## Pasos, una sola vez

### 1. Ponerte como administrador (consola de Firebase)

1. Abre <https://console.firebase.google.com/project/aula-de-estudio-e0dae/firestore/databases/-default-/data>.
2. Pulsa la colección **config** y luego el documento **acceso**. Verás el campo `correos`.
3. Pulsa **＋ Añadir campo** y rellena:
   - Campo: `admins`
   - Tipo: **array**
   - En el elemento 0, tipo **string** y como valor **tu correo**, en minúsculas y escrito
     igual que en `correos`.
4. Pulsa **Añadir**.

Para añadir otro administrador más adelante: en `admins` pulsa **Añadir elemento**, y para
quitarlo, la papelera de su línea. **No borres el campo `correos`.** Desde la app no se puede
cambiar quién administra.

### 2. Poner las reglas nuevas (consola de Firebase)

1. Abre <https://console.firebase.google.com/project/aula-de-estudio-e0dae/firestore/rules>.
2. Borra todo el texto que hay y pega el de `firestore.rules` (te lo paso yo).
3. Pulsa **Publicar**.

Si algo no va, se vuelve atrás desde la pestaña **Reglas** → historial, a la izquierda.

### 3. Que solo tu cuenta administre Firebase (consola)

1. En la consola de Firebase: ⚙️ (arriba a la izquierda) → **Usuarios y permisos**.
2. Debe salir solo tu cuenta, como **Propietario**. Si hay alguna más, menú ⋮ → **Quitar
   miembro**.

Las otras 3 cuentas **no necesitan** estar ahí para usar la app.

### 4. Que la clave solo valga para vuestra app (consola de Google Cloud)

1. Abre <https://console.cloud.google.com/apis/credentials?project=aula-de-estudio-e0dae>.
2. En **Claves de API**, pulsa la que dice **Android key (auto created by Firebase)**.
3. En **Restricciones de aplicaciones**, elige **Apps para Android**.
4. Pulsa **Añadir**:
   - Nombre del paquete: `com.grevenil.aula`
   - Huella digital del certificado SHA-1:
     `31:48:A5:D9:7C:58:C0:96:31:C2:BC:B5:5D:9D:3C:30:48:0A:0E:9D`
5. Pulsa **Hecho** y luego **Guardar**. Tarda unos 5 minutos en aplicarse.

No cambies **Restricciones de API** ni toques otras claves. Si después de eso la app no entra,
vuelve aquí y pon **Ninguna** en Restricciones de aplicaciones.

## Lo que no se puede blindar del todo

- **Exportar**: las otras cuentas ven todos los datos en la app (lo necesitan para trabajar),
  así que no se les puede impedir del todo copiarlos. Quitarles el botón evita lo fácil.
- **Traer de la hoja**: por dentro son escrituras normales, iguales que apuntar una clase. El
  botón solo lo tiene el administrador, y así nadie lo pulsa sin querer.
- **Lo más importante** sigue siendo activar la **verificación en dos pasos** en las 4 cuentas
  de Google.
