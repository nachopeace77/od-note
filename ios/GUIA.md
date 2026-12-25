# Unity Note para iPhone y iPad — guía paso a paso

Esta guía es para alguien que nunca ha usado Xcode. Sigue los pasos en orden. Tómalo con calma: la primera vez tarda unos 30–45 minutos, y después instalar de nuevo tarda un minuto.

**La base de datos no cambia.** La app usa las mismas tablas, el mismo inicio de sesión y las mismas fotos que la web. Lo que hagas en una aparece en la otra.

---

## Qué necesitas

- Tu **Mac** con **Xcode** (gratis en la App Store del Mac). Hace falta Xcode 16 o más nuevo.
- Tu **iPhone o iPad** con iOS/iPadOS 17 o más nuevo.
- El **cable** para conectar el iPhone al Mac (solo la primera vez es obligatorio).
- Tu **Apple ID** (la misma cuenta de iCloud sirve). No hace falta pagar.

---

## Paso 1 — Instalar Xcode

1. Abre la **App Store** del Mac y busca **Xcode**.
2. Pulsa **Obtener / Instalar**. Pesa mucho (unos 10 GB o más); puede tardar un buen rato.
3. Ábrelo una vez. Si te pregunta por componentes adicionales, marca **iOS** y pulsa **Download & Install**. Espera a que termine.

## Paso 2 — Descargar el proyecto

El código está en tu repositorio, en la rama **ios-app** (carpeta `ios/`).

**Opción fácil (sin Terminal):**
1. Abre `https://github.com/nachopeace77/od-note/tree/ios-app` en el navegador.
2. Pulsa el botón verde **Code** → **Download ZIP**.
3. Abre el ZIP descargado (se crea la carpeta `od-note-ios-app`). Muévela a **Documentos**.

**Opción con Terminal** (si ya usas git):
```
cd ~/Documents
git clone -b ios-app https://github.com/nachopeace77/od-note.git
```

> Cuando unas (merge) la rama `ios-app` con `main` en GitHub, la carpeta `ios/` quedará también en `main`. La web no se ve afectada: GitHub Pages solo usa `index.html`.

## Paso 3 — Abrir el proyecto en Xcode

1. En Finder, entra en la carpeta del proyecto → carpeta **ios**.
2. Haz doble clic en **ODNote.xcodeproj**. Se abre Xcode.
3. Abajo a la izquierda o arriba verás "**Resolving Package Graph**" / "**Fetching supabase-swift**". Espera a que termine (1–5 minutos la primera vez). Xcode está descargando la librería de Supabase.

Si sale un aviso pidiendo **confiar** en un paquete o habilitar *macros*, pulsa **Trust & Enable**.

## Paso 4 — Poner tu Apple ID en Xcode

1. Menú **Xcode → Settings…** (o **Preferences…**) → pestaña **Accounts**.
2. Pulsa **+** abajo a la izquierda → **Apple ID** → escribe tu correo y contraseña de Apple.
3. Aparecerá tu nombre con el equipo **"(Personal Team)"**. Cierra la ventana.

## Paso 5 — Elegir tu equipo de firma (2 veces)

1. En la columna izquierda de Xcode, haz clic en el icono azul **ODNote** (arriba del todo).
2. En el centro, en **TARGETS**, elige **ODNote**.
3. Pestaña **Signing & Capabilities**.
4. Deja marcado **Automatically manage signing**.
5. En **Team**, elige **Tu Nombre (Personal Team)**.
6. Ahora en **TARGETS** elige **ODNoteWidget** y repite: **Team → Tu Nombre (Personal Team)**.

En las dos pantallas verás una sección **App Groups** con `group.com.nachopeace77.odnote`. Ese "grupo" es la carpeta que comparten la app y el widget (así el widget sabe quién eres y puede marcar tareas).
- Si el grupo aparece en **rojo** o sin marcar: marca su casilla y pulsa el botón de **recargar** (flechas en círculo) debajo de la lista.

### Si sale un error como "Failed to register bundle identifier" o "is not available"

Significa que el nombre interno de la app ya lo usa otra persona. Se cambia en **un solo lugar**:
1. Clic en el icono azul **ODNote** → esta vez elige **PROJECT → ODNote** (no TARGETS).
2. Pestaña **Build Settings**, arriba elige **All**.
3. En el buscador escribe `BASE_BUNDLE_ID`.
4. Doble clic en el valor `com.nachopeace77.odnote` y cámbialo por algo tuyo, por ejemplo `com.odstudio.odnote2026` (solo letras minúsculas, números y puntos).
5. Vuelve a **Signing & Capabilities** de cada target; el error debería desaparecer. El App Group cambia solo.

## Paso 6 — Preparar el iPhone (solo la primera vez)

1. Conecta el iPhone al Mac con el cable. Desbloquéalo.
2. Si el iPhone pregunta **"¿Confiar en esta computadora?"** → **Confiar** e ingresa tu código.
3. **Activa el Modo de desarrollador** en el iPhone:
   - Primero, en Xcode, arriba en el centro, haz clic donde dice el nombre de un dispositivo y elige **tu iPhone** (aparece en la lista "iOS Device"). Esto hace que el iPhone muestre la opción.
   - En el iPhone: **Ajustes → Privacidad y seguridad → Modo de desarrollador** (está al final) → activar → **Reiniciar**. Al encender, confirma **Activar**.

## Paso 7 — Instalar

1. En Xcode, arriba en el centro, asegúrate de que el esquema dice **ODNote** y el dispositivo es **tu iPhone**.
2. Pulsa el botón **▶ (Run)** arriba a la izquierda, o **Cmd + R**.
3. La primera compilación tarda varios minutos (compila Supabase). Mira la barra de arriba.
4. Si en el iPhone aparece **"Desarrollador no confiable"**:
   - iPhone: **Ajustes → General → VPN y gestión de dispositivos** → toca tu Apple ID → **Confiar**.
   - Vuelve a pulsar **▶** en Xcode.

Cuando termine, la app **Unity Note** se abre sola en el iPhone.

## Paso 8 — Usar la app

1. Entra con tu **correo y contraseña** de siempre (los mismos de la web).
2. Cuando pregunte por **notificaciones**, pulsa **Permitir** (son los avisos de entrega).
3. Todo funciona como en la web:
   - Escribe una nota arriba, elige servicio, prioridad y fecha, y pulsa **+**.
   - Toca el **cuadrito** para marcarla hecha.
   - Toca el **texto** o el servicio para **editar** (texto, servicio, pasos de Tema Completo, prioridad, entrega, hecha, eliminar).
   - En **Tema Completo** puedes tocar los pasos Beat / Grabación / Mezcla / Mastering directamente.
   - La **✕** borra la nota. También puedes mantener pulsada una nota para ver opciones.
   - Desliza hacia abajo para **recargar**.
   - El botón de **ajustes** (arriba a la derecha) tiene: cambiar/quitar **foto de fondo**, cambiar/quitar **logo**, **oscurecer**, **hora de los avisos**, **descargar copia**, **salir**.

## Paso 9 — Poner el widget

1. En la pantalla de inicio del iPhone, mantén pulsado un espacio vacío hasta que los iconos tiemblen.
2. Toca **Editar** (arriba a la izquierda) → **Agregar widget**.
3. Busca **Unity Note**.
4. Elige el tamaño **mediano** (3 notas) o **grande** (7 notas) → **Agregar widget** → **OK**.

Toca el **cuadrito** de una nota en el widget y se marca hecha **sin abrir la app**. Toca cualquier otro lugar del widget para abrir la app.

### Cuándo se actualiza el widget

- **Al instante**: cuando marcas algo desde el widget o cambias algo en la app.
- **Con lo que agregues desde la web**: el widget vuelve a consultar Supabase cada ~15–30 minutos (iOS decide el momento exacto para ahorrar batería), y además cuando abres la app. Si quieres verlo ya, abre la app un segundo.
- A medianoche se actualiza solo para que "hoy" y "mañana" cambien.

## Avisos de entrega

Para cada nota pendiente con fecha, la app programa en el iPhone:
- el día anterior: **"Mañana debes entregar …"**
- el mismo día: **"Hoy debes entregar …"**
- el día siguiente, si sigue sin hacerse: **"Atrasada: debías entregar ayer …"**

Por defecto a las **9:00**; la hora se cambia en ajustes. Son avisos **locales** (los programa el propio iPhone), así que funcionan sin servidor y con la cuenta gratuita. Se recalculan cada vez que abres la app o cambias algo; si agregas una nota desde la web, su aviso se programa la próxima vez que la app se actualice (al abrirla, o cuando iOS la despierta en segundo plano unas cuantas veces al día).

## iPad

Igual que el iPhone: conecta el iPad, elígelo arriba en Xcode como dispositivo y pulsa **▶**. La pantalla se adapta al tamaño del iPad.

---

## Con la cuenta gratuita (lo que debes saber)

- **La app caduca a los 7 días.** Al pasar una semana deja de abrir. No pierdes nada (tus notas están en Supabase): conecta el iPhone, abre el proyecto en Xcode y pulsa **▶** otra vez. Tarda menos de un minuto.
- Puedes tener como máximo **3 apps** tuyas instaladas a la vez por dispositivo con la cuenta gratuita.
- Apple limita cuántos identificadores nuevos registras por semana (unos 10). La app y el widget cuentan como 2. No cambies `BASE_BUNDLE_ID` muchas veces seguidas.
- Después de la primera vez, puedes instalar **sin cable** si están en la misma red Wi-Fi: en Xcode, menú **Window → Devices and Simulators** → tu iPhone → marca **Connect via network**.

## Si pagas los 99 USD al año (Apple Developer Program)

- La app dura **1 año** en vez de 7 días.
- Puedes usar **TestFlight** para instalarla en tu iPhone, tu iPad y los de otras personas sin cable ni Xcode, y actualizarla desde la app TestFlight.
- Puedes publicarla en la **App Store** si algún día quieres.
- Se habilitan las **notificaciones push** (las que manda un servidor). Con ellas se podría hacer que el widget y los avisos se actualicen **al instante** cuando agregas algo desde la web. Eso sí requeriría añadir cosas en Supabase (una función que envíe el aviso y una tabla con el "token" de cada iPhone); te lo explicaría antes de tocar la base de datos.
- Más dispositivos y sin el límite de 3 apps.

El código no cambia: solo eliges tu equipo de pago en **Team** en vez de "Personal Team".

---

## Problemas comunes

| Mensaje o síntoma | Qué hacer |
|---|---|
| "Signing for ODNote requires a development team" | Paso 5: elige tu Team en **los dos** targets. |
| "Failed to register bundle identifier" | Paso 5: cambia `BASE_BUNDLE_ID`. |
| "Developer Mode disabled" | Paso 6: activa el Modo de desarrollador y reinicia. |
| "Untrusted Developer" en el iPhone | Paso 7, punto 4. |
| "Could not launch… unable to install" tras 7 días | La firma caducó: pulsa **▶** de nuevo. |
| Error al descargar paquetes ("Package resolution failed") | Menú **File → Packages → Reset Package Caches** y espera. Revisa la conexión a internet. |
| El widget dice "Abre Unity Note e inicia sesión" | Abre la app e inicia sesión. Si ya lo hiciste, revisa que el **App Group** esté marcado en los dos targets (paso 5). |
| El widget no muestra la foto o el logo | Abre la app una vez para que descargue las imágenes. Los logos en formato **SVG** no se pueden mostrar en iOS: sube el logo en **PNG**. |
| No llegan avisos | iPhone: **Ajustes → Unity Note → Notificaciones** activadas; y en la app, ajustes → **Avisos de entrega** activado. |
| Error de compilación en rojo | Copia el texto del error (clic derecho → Copy) y pásamelo. |

## Seguridad

- La clave que está en el código (`AppConfig.swift`) es la **publicable** de Supabase, la misma de la web. Está hecha para ser pública: las reglas RLS hacen que cada cuenta solo vea lo suyo.
- **Nunca** pongas la clave `service_role` en el código ni en el repositorio.
- La sesión se guarda en la carpeta privada que comparten la app y el widget (solo accesible para apps firmadas por tu cuenta). "Salir" la borra de ese dispositivo sin cerrar tu sesión en la web.

## Cómo está organizado el código

```
ios/
  ODNote.xcodeproj      ← el proyecto (doble clic para abrir)
  ODNote/               ← la app: pantallas, inicio de sesión, ajustes
  ODNoteWidget/         ← el widget de la pantalla de inicio
  Shared/               ← lo que usan los dos: Supabase, modelos, colores,
                           avisos, acción "marcar hecha" del widget
  Config/               ← Info.plist y permisos (App Group)
```
