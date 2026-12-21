# Validación de la versión 0.1
Fecha de verificación: 20 de diciembre de 2026.

## Resultados verificados
- Instalación de dependencias y lockfile: completado.
- TypeScript `npm run typecheck`: correcto.
- `npm run build`: correcto, Next.js 16.5.3.
- `npm test`: 4 pruebas aprobadas (fecha de 75 días inclusiva, zona local Bogotá, hábito activado tarde y descanso, y prueba integrada PostgreSQL de RLS con las cuatro identidades ficticias).
- Prueba integrada PostgreSQL: crea grupo, invita, acepta, verifica que datos ajenos no sean modificables, que diario y hábitos privados no sean visibles, verifica calendario compartido, prueba registro anterior a la activación, comprueba autorización y revocación de evidencia, y niega acceso/invitación revocada a un externo.
- Chromium en viewport móvil 390 × 844: interfaz real de producción generada por Next.js. Abrir demo, marcar hábito, seleccionar tema morado y modo oscuro, recargar y comprobar persistencia, consultar 75 casillas, verificar que no hay desbordamiento horizontal ni errores JS detectados. Capturas en preview.
- Chromium en escritorio 1440 × 1000: apertura de demo y dashboard.
- `npm audit --omit=dev`: cero vulnerabilidades reportadas por la base de datos de avisos de npm en el momento de la prueba. No constituye garantía futura ni auditoría de seguridad íntegra.

## Pendiente de verificar en una instancia real
El código se construyó sin credenciales de un proyecto DAY75. Las pruebas PostgreSQL se ejecutaron contra PGlite con estructuras mínimas de auth y storage, no contra servicios HTTP reales. No se creó un repositorio remoto ni se desplegó en Vercel. Configura los servicios siguiendo README y completa la lista de aceptación, incluida confirmación y recuperación por email, invitaciones desde cuentas reales, firma de imágenes vía Storage, permisos HTTP y PWA en dispositivos reales. No usar con datos sensibles hasta completar estas verificaciones.
