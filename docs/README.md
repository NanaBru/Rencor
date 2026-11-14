# Docs de Rencor

Documentación viva del proyecto. Su objetivo es no perder contexto: qué es el juego, cómo está armado, qué falta y qué se cambió.

| Archivo | Qué contiene |
|---|---|
| [arquitectura.md](arquitectura.md) | Cómo funciona el proyecto en Godot: escenas, flujo, scripts, sistemas, input. |
| [narrativa.md](narrativa.md) | Resumen del guion por escena y estado de implementación de cada una. El guion completo sigue en [`../guion.md`](../guion.md). |
| [dialogos.md](dialogos.md) | Sistema de diálogos: formato de `dialogos/guion.json`, editor visual, doblaje y decisiones de diseño. |
| [estado-tecnico.md](estado-tecnico.md) | Migración a Godot 4.7, errores y warnings de consola, bugs conocidos y deuda técnica. |
| [pendientes.md](pendientes.md) | **Hoja de ruta**: lo que falta para cerrar la historia y darle vida al juego (diálogos vivos, modelos, ambientación, licencias). |
| [changelog.md](changelog.md) | Registro de cambios, con fecha. |
| [creditos.md](creditos.md) | Recursos de terceros (captura de movimiento, modelos, tipografías, sonidos) con autor y licencia, qué hay que acreditar y qué conviene reemplazar. |

## Reglas para mantener esto al día

1. **Cada cambio importante va al [changelog](changelog.md)**: fecha, qué se hizo y por qué.
2. **Si cambia cómo funciona algo** (una escena nueva, un sistema nuevo, un script que se mueve), se actualiza [arquitectura.md](arquitectura.md).
3. **Si se implementa una parte del guion**, se marca en la tabla de [narrativa.md](narrativa.md).
4. **Si aparece un error o se arregla uno**, se anota en [estado-tecnico.md](estado-tecnico.md).
5. Las decisiones de diseño (por qué algo es así) se anotan donde corresponda, con la fecha.

Estos docs están en español, igual que el código y el guion.
