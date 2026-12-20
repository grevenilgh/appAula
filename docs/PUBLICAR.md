# Publicar versiones nuevas

Cada vez que se sube algo a `main` en GitHub, el robot de GitHub
(`.github/workflows/publicar.yml`):

1. pasa las pruebas (si alguna falla, no publica nada y se queda la versión anterior);
2. fabrica la app (`Aula.apk`) firmada con la clave del PC;
3. comprueba que la firma es la de siempre (con otra, los móviles no podrían actualizar ni
   entrar con Google);
4. la publica en <https://github.com/grevenilgh/appAula/releases>.

Los móviles la ven solos: al abrir la app (y al volver a ella si hace más de 3 horas) preguntan
a GitHub. Si hay una nueva, sale el aviso **«✨ Hay una versión nueva»** y un puntito rojo en
**Más**. **Actualizar ahora** la baja y Android pregunta si se instala encima. Los datos no se
tocan: están en Firebase.

## Lo que hay que hacer una sola vez: darle la clave a GitHub

GitHub necesita la clave con la que se firma la app (la misma que AppRol). Se guarda como
**secreto**: nadie puede leerla después, ni aunque el repositorio sea público.

1. En el PC, abre PowerShell y pega esto (copia la clave al portapapeles, no la enseña):

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\.android\debug.keystore")) | Set-Clipboard
   ```

2. Abre <https://github.com/grevenilgh/appAula/settings/secrets/actions>.
3. Pulsa **New repository secret**.
4. En **Name** escribe exactamente `ANDROID_KEYSTORE_BASE64`.
5. En **Secret** pega (Ctrl+V) lo que copiaste en el paso 1.
6. Pulsa **Add secret**.

Para que se publique la primera versión: en
<https://github.com/grevenilgh/appAula/actions/workflows/publicar.yml> pulsa **Run workflow** →
**Run workflow** (o simplemente espera al siguiente cambio).

**No pulses** nada más en Settings (ni «Danger Zone», ni cambiar la visibilidad).

## La primera vez en cada móvil

La versión que tenéis ahora se instaló desde el PC y es la número 1; las publicadas son de la
100 para arriba, así que en cuanto haya una publicada la app avisará. Al pulsar **Actualizar
ahora** por primera vez, Android dice que no se permiten instalaciones desde esta app: toca
**Ajustes**, activa **Permitir de esta fuente** y vuelve atrás. Ya no lo vuelve a pedir.

Si algún día la app no puede bajarla, se puede bajar a mano desde
<https://github.com/grevenilgh/appAula/releases/latest> (el fichero `Aula.apk`).

## Números de versión

- El que se ve (0.1.1, 0.1.2…) sube solo con cada publicación. Para pasar a 0.2 se cambia
  `version:` en `pubspec.yaml`.
- El que mira Android es commits + 100. **No bajar nunca ese 100.** Una app instalada a mano
  desde el PC debe llevar un número mayor que la última publicada
  (`flutter build apk --build-number N`), o Android no deja instalarla encima.
- Subir a `main` es publicar: los móviles avisarán en cuanto termine (unos 10 minutos).
