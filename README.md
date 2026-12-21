# DAY75 — Tu proceso, tu ritmo

Versión inicial funcional de una PWA de hábitos de 75 días. Proyecto independiente, no afiliado a 75 Hard. Está concebida para registrar objetivos voluntarios y adaptados, no prescribir alimentación, hidratación ni ejercicio. Una adaptación o descanso no provoca reinicios.

## Qué incluye

- Aplicación Next.js App Router / TypeScript, Tailwind y Lucide. Diseño responsive, modo claro y oscuro, siete paletas persistentes (salvia original, amarillo, morado, rosado, azul, verde y terracota).
- Supabase Auth: correo, contraseña, verificación y recuperación mediante correo; Google si se configura. Sesión persistente en el navegador.
- Perfil con fotografía y preferencias, reto individual, elección de días y objetivos, hábitos personalizados, estados, calendario, estadísticas, archivo de retos y diario opcional privado con ánimo y registros corporales voluntarios (sin comparaciones).
- Grupos privados, participantes independientes, invitaciones UUID que vencen en 7 días y pueden revocarse, roles de administrador/miembro, expulsión y salida, permiso individual de progreso por grupo y por hábito.
- Matriz diaria grupal y calendario colectivo, publicaciones voluntarias, comentarios, reacciones, empujoncitos con silencio y límite de 24 horas por destinatario, y notificaciones internas. Refresco periódico del grupo (12 s), no Realtime obligatorio.
- Evidencias opcionales privadas, compresión JPEG en navegador (máximo 1280 px, 2 MB), metadatos EXIF eliminados por recodificación, autorización por grupo y URLs firmadas durante 60 segundos. Al revocar, los enlaces ya obtenidos vencen como máximo en ese plazo. Evita compartir fotografías personales que no desees que otros puedan conservar.
- Manifest, iconos instalables, fallback de conexión y cola local de checklist por cuenta. No se cachean respuestas privadas por el service worker.
- Demostración local con información ficticia: permite probar perfil, tema, checklist, calendario y diario sin Supabase. Grupos reales y fotos requieren configuración. No uses datos sensibles en la demostración: quedan en el navegador.

**Alcance y límites de esta primera versión:** autenticación y APIs están implementadas pero deben probarse con tu instancia de Supabase antes de compartirla. No hay un servidor externo dedicado: el frontend usa Supabase con clave publicable y las políticas RLS constituyen el control real de acceso. No hay notificaciones push, modo completamente offline tras cerrar la aplicación, edición avanzada de roles, selector de color arbitrario, ni fotos corporales obligatorias. No se presupone una cuenta o servicio de pago. La política de privacidad incluida es básica; antes de abrir el producto al público, complétala con datos de contacto, jurisdicción y plazos de retención del operador. No utilizar como servicio sanitario.

## 1. Prueba local rápida (sin crear cuentas)

1. Descarga e instala Node.js LTS desde https://nodejs.org/ (versión 22 o superior recomendada).
2. Descomprime el ZIP, abre su carpeta DAY75 y abre una terminal allí. En Windows puedes usar PowerShell/Terminal.
3. Ejecuta:

```bash
npm ci
npm run dev
```

4. Visita http://localhost:3000. Pulsa **Explorar demostración local**. Esto no crea una cuenta real ni comunica tu información a un servidor.
5. Cambia colores desde Perfil → Apariencia y personalización. Los cambios de demo se guardan en ese navegador.

Velocidad de instalación dependiente de Internet. El archivo package-lock.json fija las versiones exactas de las dependencias.

## 2. Crea tu base de datos gratuita

1. Accede a https://supabase.com/dashboard, crea una cuenta y una organización personal si no tienes.
2. Selecciona **New project / Nuevo proyecto**. Escribe DAY75, elige una región cercana y genera una contraseña fuerte de base de datos con el gestor de contraseñas. Confirma que tu organización está en Free. Nunca compartas esa contraseña.
3. Espera a que el proyecto aparezca activo.
4. Ve a **SQL Editor → New query**. Abre `supabase/migrations/202612200001_initial.sql` en un editor de texto, copia todo y ejecuta una sola vez en un proyecto nuevo vacío. Está en una transacción. Si falla, no repitas partes al azar: revisa el error primero.
5. Comprueba en **Table Editor**: profiles, challenges, habits, daily_logs, mood_logs, groups, group_members, group_invites, sharing_preferences, evidence, evidence_shares, posts, comments, reactions y notifications.
6. Verifica que RLS está encendido en todas las tablas. No añadas políticas tipo "todos pueden leer".
7. En **Storage** debe aparecer el buckets privados evidence e identity-images, con sus políticas de acceso. No lo conviertas en público.
8. En configuraciones de **Data API**, confirma que el esquema public está expuesto y **private no**. La migración concede únicamente permisos necesarios a authenticated. No agregues private a esquemas expuestos.
9. Consulta **Security Advisor** y corrige cualquier advertencia antes de producción. Las funciones privilegiadas están aisladas en private; las llamadas públicas delegan en funciones estrechas con controles de identidad y membresía.

## 3. Configura Supabase Auth y correo

1. En Authentication → Providers → Email activa Email/Password y conserva activada la confirmación del email.
2. Authentication → URL Configuration: añade `http://localhost:3000` a Redirect URLs para la prueba. Cuando Vercel te dé la URL definitiva, cambia Site URL por esa URL y añade la misma URL exacta a Redirect URLs. Evita comodines amplios en producción.
3. El correo SMTP predeterminado solo sirve para pruebas limitadas: Supabase restringe los destinatarios a correos autorizados del equipo. Para invitar a amigos necesitas SMTP propio. Documentación: https://supabase.com/docs/guides/auth/auth-smtp
4. Puedes elegir un proveedor transaccional con cuota gratuita vigente (por ejemplo, Brevo o un equivalente). Revisa las condiciones actuales, crea un remitente verificado y consigue los datos SMTP (host, puerto, usuario y contraseña). En Supabase Authentication → SMTP Settings introduce esos datos y activa custom SMTP. No pegues la contraseña SMTP en GitHub.
5. Verifica primero un registro con correo real, la confirmación y el flujo de recuperación. Si usas otro dispositivo para abrir un enlace PKCE puede no existir el verificador original: realiza las pruebas desde el navegador donde iniciaste el flujo. Para flujos multidevice, configura y prueba plantillas de token hash con callback server-side antes de producción.
6. Google (opcional): en Google Cloud crea un OAuth Client Web, configura el dominio y la pantalla de consentimiento. Copia la callback URL que muestra Supabase Authentication → Providers → Google a Authorized Redirect URIs de Google. Introduce client ID y secret en Supabase (no en el frontend), activa Google y la variable NEXT_PUBLIC_GOOGLE_AUTH=true. En modo de prueba de Google incluye tus usuarios de prueba.
7. Configura límites de autenticación según tu proveedor SMTP; la app no envía emails de recordatorio por su cuenta.

Documentación oficial: https://supabase.com/docs/guides/auth/quickstarts/nextjs · https://supabase.com/docs/guides/auth/social-login/auth-google

## 4. Conecta el proyecto local

Desde Supabase → Connect / Project settings copia la URL del proyecto y la **publishable key**. No copies una secret key ni service_role. Crea un archivo llamado `.env.local` en la carpeta del código usando `.env.example` como guía:

```env
NEXT_PUBLIC_SUPABASE_URL=https://TU-REFERENCIA.supabase.co
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
NEXT_PUBLIC_GOOGLE_AUTH=false
```

Si tu proyecto todavía utiliza claves legacy, la anon pública puede colocarse en la segunda variable; nunca service_role. Reinicia npm run dev y entra a http://localhost:3000. Registra una cuenta. Verifica correo y crea tu reto.

## 5. GitHub: crea y sube tu repositorio

1. Crea una cuenta en https://github.com si no tienes.
2. En GitHub selecciona New repository → DAY75 → Private. No agregues README inicial, porque ya está incluido.
3. Instala Git desde https://git-scm.com/ si no lo tienes. Desde la carpeta DAY75 ejecuta:

```bash
git init
git add .
git status
git commit -m "DAY75: versión inicial"
git branch -M main
git remote add origin https://github.com/TU-USUARIO/DAY75.git
git push -u origin main
```

Antes de git commit, verifica que .env.local no aparezca en git status (la configuración .gitignore la excluye). GitHub puede solicitar autorización mediante el navegador o GitHub Desktop. Alternativa gráfica: crea repositorio vacío, añade carpeta de proyecto con GitHub Desktop y publícala privada.

## 6. Vercel: despliegue gratuito

1. En https://vercel.com entra con tu cuenta GitHub.
2. Selecciona el plan **Hobby** (gratuito para proyectos personales no comerciales). No actives Pro ni servicios con cargo. Si el uso deja de ser personal/no comercial, revisa condiciones.
3. Add New → Project → importa tu repositorio DAY75. Autoriza solo ese repositorio.
4. Framework Next.js, Root Directory en la carpeta que contiene package.json. Build Command automático (npm run build).
5. Agrega en Environment Variables las tres variables de la sección anterior. Usa las públicas del cliente, nunca secretos administrativos.
6. Pulsa Deploy. Si la compilación falla, consulta Build Logs. La compilación local debe funcionar con npm ci && npm run build.
7. Copia la URL *.vercel.app que aparezca. Configúrala en Supabase Auth Site URL y Redirect URLs.
8. Registra una cuenta real en esa URL y verifica los diez escenarios de aceptación de la siguiente sección. Solo después comparte con tus amigos.
9. Para instalar como PWA, abre desde Safari iOS → Compartir → Añadir a pantalla de inicio; desde Android Chrome → menú → Instalar aplicación (según versión del navegador).

Documentación: https://vercel.com/docs/frameworks/full-stack/nextjs · https://vercel.com/docs/plans/hobby

## 7. Pruebas

```bash
npm ci
npm run typecheck
npm test
npm run build
```

Las pruebas automatizadas de fechas y de políticas PostgreSQL se ejecutan en memoria con PGlite. Se usan cuatro identidades ficticias (Migue, María Paula, Manuela, ajeno), estructuras mínimas auth/storage para simular auth.uid y RLS y la migración real. Esto comprueba SQL y políticas, pero **no sustituye** pruebas de Supabase GoTrue, Storage HTTP y la interfaz móvil.

### Aceptación real antes de compartir

- Registra Migue, María Paula y Manuela por separado, en tres sesiones de navegador distintas, confirma los emails y verifica recuperación.
- Migue crea un grupo, genera enlace y las otras dos personas se unen. Revoca un enlace y prueba con una cuarta persona.
- Cada usuario registra hábitos; activa compartir progreso en uno de los grupos y los hábitos concretos. Comprueba que el feed y matriz se actualizan al recargar o tras 12 s.
- Con María Paula autenticada, intenta editar un registro de Migue desde la API REST autenticada: debe dar cero filas o error. Nunca pruebes con la clave service_role porque ignora RLS.
- Verifica que no aparezca el diario, los hábitos privados ni las fotos privadas. Intenta solicitar una URL firmada con el usuario ajeno al grupo y con María Paula antes de compartir.
- Comparte una evidencia voluntariamente y verifica que el grupo la vea. Revoca y comprueba que no se emitan más URLs; enlaces anteriores duran hasta 60 s.
- Crea un hábito con fecha posterior; no debe salir antes de su activación. Verifica zona horaria y cambio de día.
- Cierra sesión y vuelve a entrar: cambios persistentes.
- En iOS/Android comprueba navegación, teclado, carga y error. Desconecta con la app abierta y usa checklist, reconecta y reintenta cola.
- Verifica tema y modo en otro dispositivo con la misma cuenta, y que las otras cuentas mantengan sus propios colores.
- Verifica los horarios de silencio y límite de empujoncitos. Elimina una cuenta de prueba antes de usar datos personales.

## 8. Plan gratuito y privacidad

A fecha de preparación de la documentación, Supabase Free incluye 500 MB de base de datos, 1 GB de almacenamiento de archivos, 5 GB de egress, 50.000 MAU y hasta dos proyectos activos; puede pausar un proyecto inactivo tras una semana. Las cuotas pueden cambiar: https://supabase.com/pricing. Vercel Hobby es gratuito para uso personal/no comercial; límites en https://vercel.com/docs/plans/hobby. El SMTP externo tiene sus propias cuotas.

Ejemplo de capacidad: 3 personas × 75 días × 1 imagen diaria × 250 KB ≈ 56 MB. Imágenes grandes o muchas evidencias consumen más. Haz limpieza voluntaria; no abras buckets públicos. Supabase Free no incluye copias de seguridad automáticas de pago; planifica exportaciones seguras periódicas.

Revocar una imagen impide nuevas URLs autorizadas; no puede borrar copias ya descargadas. Si dejas de pertenecer a un grupo, desaparece tu membresía y tus autorizaciones. Solo el propietario puede cambiar el reto y diario. La eliminación de cuenta borra primeros los objetos privados mediante Storage API y luego llama a una operación autenticada de eliminación; la app cierra la sesión local. No almacenes contraseñas, tokens de SMTP o claves administrativas en el repositorio.

## Estructura

```
app/                   App Router, pantalla principal, estilos, manifest
components/Day75.tsx   interfaz y flujos principales
lib/                   cliente Supabase, calendario y tokens de tema
public/                iconos y service worker
supabase/migrations/    esquema relacional, RLS, funciones, Storage
tests/                 pruebas de fecha y autorización SQL
.env.example            configuración de ejemplo (sin secretos)
package-lock.json       versiones exactas
```

## Fuentes técnicas verificadas

- Next.js: https://nextjs.org/docs/app/getting-started/installation
- Supabase Auth: https://supabase.com/docs/guides/auth/quickstarts/nextjs
- Supabase RLS: https://supabase.com/docs/guides/database/postgres/row-level-security
- Supabase Storage: https://supabase.com/docs/guides/storage/security/access-control
- Supabase SMTP: https://supabase.com/docs/guides/auth/auth-smtp
- Supabase precios: https://supabase.com/pricing
- Vercel: https://vercel.com/docs/frameworks/full-stack/nextjs
