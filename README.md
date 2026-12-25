# OD Note

Agenda de trabajos de estudio: notas con servicio (Tema Completo, Mezcla, Mezcla & Mastering, Mastering Estándar, Mastering por Stems, Beat / Instrumental, Grabación), pasos de Tema Completo, prioridad, fecha de entrega, foto de fondo y logo intercambiables.

- **App web:** `index.html` (GitHub Pages). Funciona en iPhone, iPad, Mac y Windows.
- **Datos:** Supabase (proyecto `od-note`). Cada usuario ve solo sus tareas.
- **App de iPhone/iPad con widget interactivo y avisos de entrega:** carpeta `ios/` (SwiftUI). Guía para instalarla: [`ios/GUIA.md`](ios/GUIA.md).

## Publicar la app web (una sola vez)
1. En este repositorio: **Settings → Pages**.
2. En *Build and deployment*, **Source: Deploy from a branch**.
3. Branch: **main**, carpeta **/ (root)** → **Save**.
4. En 1–2 minutos queda en `https://nachopeace77.github.io/od-note/`.

## Configurar el correo de confirmación (una sola vez)
En Supabase → **Authentication → URL Configuration**:
- **Site URL:** `https://nachopeace77.github.io/od-note/`
- **Redirect URLs:** agrega `https://nachopeace77.github.io/od-note/`

## Instalar en el iPhone o iPad
Abre la dirección en **Safari** → botón **Compartir** → **Agregar a inicio**.

## Copias de seguridad
Botón **Descargar copia** en la app: guarda todas tus tareas en un archivo `.json`.

## Seguridad
La clave que aparece en `index.html` es la clave **publicable** de Supabase: está hecha para ir en el código público. Las tablas tienen reglas (RLS) para que cada cuenta solo lea y escriba sus propios datos. Nunca subas aquí la clave `service_role` ni contraseñas.

La estructura de la base de datos está en `supabase/schema.sql`.
