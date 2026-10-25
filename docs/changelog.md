# Changelog

Formato: la fecha y, debajo, qué cambió y por qué. Lo más nuevo va arriba.

## 2026-10-25

- **Diálogos**: se creó `dialogos/guion.json` con todo el guion pasado a conversaciones con nodos (líneas, opciones y eventos), IDs fijos para el doblaje, ES y EN (EN vacío por ahora). También se creó el editor visual `tools/editor_dialogos/index.html`: árbol, edición, conexiones, vista de guion, revisión y estado del doblaje. Ver [dialogos.md](dialogos.md).
- **Decisiones de diseño de diálogos**: no se pueden saltar, opciones sin tiempo límite salvo algunas puntuales, cámara "pesada" mientras hablan, animación por línea y por opción, doblaje ES + EN.

## 2026-10-24

- **Lucas en la casa** ahora reproduce `Waiting_Idle` en loop. Lo hace `scripts/levels/casa.gd`, con `animar_lucas(nombre)`, que activa el loop por código porque el `.glb` trae las animaciones sin loop. Es provisorio, para ver cómo se mueve.

- **Flujo completo**: el menú (Jugar) arranca en la oficina, y la `PuertaSalida` de la oficina lleva a la casa. Orden: oficina → casa → estación → escuela por fuera → escuela por dentro (final). El equipo ya colocó la oficina (`Sala del del director`) en `oficina.tscn`.
- **Personaje en `casa.tscn`**: es el nodo `amigo`, una instancia de `models/characters/protas/amigo con animaciones y textura/amigo.glb`.

- **Escena nueva `scenes/levels/oficina.tscn`** (escena 0 del guion). Tiene al jugador, una luz de luna, un ambiente oscuro con niebla normal y un `PisoTemporal` para que el jugador no se caiga. Falta copiar la oficina desde `escuela_por_dentro` y borrar el piso temporal.
- **Pantalla de carga** (`scripts/ui/cargador_escenas.gd`, autoload `Cargador`): fondo negro, "Cargando..." y una barra roja fina. La escena se carga en segundo plano. Todos los cambios de escena (puertas, menús, menú debug) pasan ahora por `Cargador.cambiar_escena(ruta)`.

- **Warnings de animación de la estación**: se quitaron de la animación del andén 102 pistas que apuntaban a 4 NPCs ya borrados. La estación carga sin ningún warning. Ver [estado-tecnico.md](estado-tecnico.md).

- **Menú debug temporal** (`scripts/debug/menu_debug.gd`, autoload `DebugMenu`): se abre con F1 en cualquier escena. Lista automáticamente los niveles de `scenes/levels/`, tiene un botón al menú principal, otro para recargar la escena y un check para tener la linterna. Solo existe en builds de debug. **Hay que sacarlo antes de la versión final.**
- **Niebla y SSIL**: se quitaron `volumetric_fog_enabled` (estación y patio) y `ssil_enabled` (casa), que no funcionan en GL Compatibility. La niebla normal (`fog_enabled`) ya estaba activa en los 4 niveles, así que lo que se ve no cambia. Decisión: **seguir en GL Compatibility**, porque Forward+ pide demasiada GPU.
- **UIDs**: los 4 niveles ya se habían re-guardado en el editor con los UIDs nuevos. Se corrigieron con un script los 11 UIDs viejos que quedaban en `scenes/ui/preuva del jugador.tscn`.
- **Git**: se instaló Git 2.56 y Git LFS en esta PC. Commit de respaldo con el estado de la migración.

- **Migración a Godot 4.7.2**: el proyecto se abrió y se guardó en 4.7 (antes estaba en 4.5). Los warnings que aparecieron están en [estado-tecnico.md](estado-tecnico.md).
- **Se creó `docs/`** con arquitectura, narrativa, estado técnico y este changelog, para no perder contexto entre sesiones.
