# Rencor

**Rencor** es un videojuego de terror/aventura desarrollado en **Godot Engine 4**. El proyecto sumerge al jugador en una atmósfera tensa, comenzando en una casa misteriosa y expandiéndose a través de diversas locaciones como estaciones de tren y escuelas abandonadas.

## Caracteristicas Principales

- **Sistema de Interaccion**: Mecanicas para interactuar con objetos del entorno (puertas, notas, etc.).
- **Gestion de Inventario (Linterna)**: El jugador puede recoger y utilizar una linterna para explorar zonas oscuras.
- **Cinematicas de Inicio**: Secuencia de despertar totalmente animada mediante codigo (Tweens).
- **Atmosfera Inmersiva**: Uso de iluminacion dinamica, sonido 3D y transiciones de pantalla (fades).
- **Optimizacion**: Incluye un contador de FPS integrado para pruebas de rendimiento.

## Requisitos Tecnicos

- **Motor**: Godot Engine 4.x (compatible con Forward+ o Mobile).
- **Git LFS**: Este repositorio utiliza **Git Large File Storage (LFS)** para manejar assets pesados (modelos 3D, videos y audio). Asegurate de tenerlo instalado antes de clonar.

## Estructura del Proyecto

- `scenes/`: Contiene las escenas de niveles (`levels/`), personajes (`characters/`) e interfaz (`ui/`).
- `scripts/`: Logica de juego organizada por categorias (jugador, interaccion, UI).
- `models/`: Modelos 3D (formato GLB/FBX) de los entornos y personajes.
- `textures/`: Texturas y materiales del juego.
- `audio/`: Efectos de sonido (SFX) y musica.

## Instalacion y Configuracion

1. **Clonar el repositorio**:
   ```bash
   git clone https://github.com/NanaBru/Rencor.git
   ```
2. **Instalar Git LFS** (si no lo tienes):
   [Descargar aqui](https://git-lfs.github.com/) e iniciar con `git lfs install`.
3. **Abrir en Godot**:
   Importa el archivo `project.godot` en el Godot Editor.

## Controles (Provisionales)

- **WASD**: Movimiento.
- **Mouse**: Mirar.
- **E**: Interactuar con objetos / Abrir puertas.
- **F**: Encender/Apagar linterna (si se ha recogido).
- **ESC / P**: Pausa.

---
Desarrollado por NanaBru.
