# Créditos y licencias

Recursos de terceros que usa el juego. Si la licencia pide atribución, hay que nombrarlos en la pantalla de créditos del juego (`scenes/ui/creditos.tscn`, después del título) y en `CREDITOS.txt` (en la raíz, va junto al ejecutable). Las dos listas tienen que coincidir con esta.

## Hechos por nosotros o libres sin condiciones

| Qué | De dónde | Licencia | Dónde está | ¿Créditos? |
|---|---|---|---|---|
| Captura de movimiento: caminar, trotar, agachado, parado (estilos "Neutral" y "Crouched") | **The 100STYLE Dataset - Ian Mason** (ianxmason.com/100style) | CC BY 4.0 | `tools/mocap/bvh/` (originales), `models/animaciones/` (convertidas) | **Sí**: "The 100STYLE Dataset - Ian Mason" (CC BY 4.0) |
| Modelos de Mateo, Valeria y Lucas: cuerpo, piel, ojos, pelo, ropa, calzado | MakeHuman (`makehuman_system_assets` + ropa de la comunidad), armados con MPFB en Blender | CC0 | `models/characters/protas/mateo/`, `.../valeria/`, `.../lucas/` | No (se agradece igual) |
| Llave del depósito | Hecha por nosotros (`tools/props/crear_llave.py`) | Propia | `models/props/llave_deposito.glb` | No |
| Cormorant Garamond, Source Sans 3 | Google Fonts | SIL OFL 1.1 | `ui/fuentes/` (con su licencia) | La licencia tiene que viajar con el juego |
| Permanent Marker | Google Fonts | Apache 2.0 | `ui/fuentes/` (con su licencia) | La licencia tiene que viajar con el juego |

## Modelos de Sketchfab (inventario del 2026-11-05)

Los `.glb` bajados de Sketchfab traen guardados dentro el autor, la licencia y el link (campo `asset.extras`). De ahí sale esta tabla.

**Cómo leer la columna "Uso".** Muchas escenas tienen las mallas copiadas adentro del `.tscn` (nodos `Sketchfab_Scene`) y no apuntan al `.glb`. Por eso "sin referencia" no quiere decir "no se usa". Antes de borrar uno, hay que confirmarlo abriendo la escena.

| Modelo (`models/…`) | Título original | Autor | Licencia | Uso | Veredicto |
|---|---|---|---|---|---|
| `accessories/linterna.glb` | [Horror game] Flashlight | Oskar "K1TT3N" Adamczyk | CC BY 4.0 | la linterna (embebida en `scenes/props/linterna.tscn`) | ✅ con crédito |
| `modelos organizados/accesorios/AAAjapanese_shop_.glb` | Japanese Shop 3 | Christian Camelo | CC BY 4.0 | patio_escuela | ✅ con crédito |
| `modelos organizados/accesorios/japanese_shop_2.glb` | Japanese Shop 2 | Christian Camelo | CC BY 4.0 | patio_escuela | ✅ con crédito |
| `modelos organizados/accesorios/low_poly_shop.glb` | Low Poly Shop | Samad.Ahmed | CC BY 4.0 | patio_escuela | ✅ con crédito |
| `modelos organizados/accesorios/edificios.glb` | Chicago buildings | 99.Miles | CC BY 4.0 | calle, patio_escuela | ✅ con crédito |
| `modelos organizados/accesorios/otra valla.glb` | Old soviet police fence | Mikhail Maksimov | CC BY 4.0 | patio_escuela | ✅ con crédito |
| `modelos organizados/accesorios/valla.glb` | Containment Fence | mateusaraujoon | CC BY 4.0 | calle, patio, interior | ✅ con crédito |
| `modelos organizados/accesorios/techo.glb` | abandoned office ceiling | Stepanaan | CC BY 4.0 | sin referencia | ✅ con crédito si se usa |
| `modelos organizados/accesorios/lampara/buena lampara/street_lampp.glb` | Street Lamp | Krayton Gaming | CC BY 4.0 | calle | ✅ con crédito |
| `modelos organizados/accesorios/lampara/otra lampara/lamp_post.glb` y `Escuela/poste de luz/lamp_post.glb` | Lamp Post | Rares Orza (skypro86) | CC BY 4.0 | sin referencia | ✅ con crédito si se usa |
| `modelos organizados/Escuela/otra Escuela/high_school.glb` | High School | SINNIK | CC BY 4.0 | calle | ✅ con crédito |
| `modelos organizados/Escuela/baños/baños toilet_2.glb` | Toilet 2 | Pasha | CC BY 4.0 | sin referencia (¿embebido?) | ✅ con crédito |
| `modelos organizados/Escuela/despenza ponele/despenza locker_room.glb` | Locker room | Pasha | CC BY 4.0 | sin referencia (¿embebido?) | ✅ con crédito |
| `modelos organizados/Escuela/sala del director/room_2.glb` | Room 2 | Pasha | CC BY 4.0 | oficina e interior (sala del director, embebida) | ✅ con crédito |
| `modelos organizados/estacion de tren/estacion de tren.glb` | Subway station | Pasha | CC BY 4.0 | estacion_de_tren (embebida) | ✅ con crédito |
| `modelos organizados/Escuela/entrada 10mb/…building_lobby_after_hours.glb` | Building Lobby after hours | jimbogies | CC BY 4.0 | sin referencia (¿embebido?) | ✅ con crédito |
| `modelos organizados/Escuela/puerta/door.glb` | Door | DJMaesen | CC BY 4.0 | sin referencia | ✅ con crédito si se usa |
| `modelos organizados/Escuela/puerta/otra puerta/door_metal_door_window.glb` | Door Metal door window | ahmagh2e | CC BY 4.0 | sin referencia | ✅ con crédito si se usa |
| `modelos organizados/Escuela/puerta/puerta para adentro/worn_steel_door.glb` | Worn Steel Door | Maycho | CC BY 4.0 | escuela_por_dentro | ✅ con crédito |
| `modelos organizados/Escuela/sala de clases/1/old_abandoned_classroom.glb` | Old abandoned classroom | Rixael | CC BY 4.0 | menú principal | ✅ con crédito |
| `modelos organizados/Escuela/sala de clases/3 de 50mb/abandoned_school.glb` | abandoned school | JxTan | CC BY 4.0 | sin referencia (¿embebido?) | ✅ con crédito |
| `modelos organizados/personas/people_at_restaurant_street.glb` | People at Restaurant Street | AGUNG.IHACKSTUFF | CC BY 4.0 | sin referencia | ✅ con crédito si se usa |
| `modelos organizados/via del tren/otra via del tren/metro.glb` | Metro | Elbolillo | CC BY 4.0 | tren (vagón y estación espejada) | ✅ con crédito |
| `modelos organizados/casa/casa.glb` | Apartment floor plan | Pasha | **Sketchfab Standard** | casa (embebida) | ⚠️ solo vale si se **compró**: buscar el recibo. Si no hay recibo, reemplazar |
| `modelos organizados/Escuela/sala de clases/2/abandoned_classroom.glb` | Abandoned classroom | Pasha | **Sketchfab Standard** | menú principal | ⚠️ igual que la casa |
| `modelos organizados/Escuela/patio/patiohaunted_house_scene.glb` | Haunted house scene | Katydid | **CC BY-NC 4.0** | **embebido en `patio_escuela.tscn`** (confirmado el 2026-11-14: usa sus texturas) | ❌ prohíbe uso comercial: si el juego se vende, sacarlo o reemplazarlo |

## Sin registro de origen (hay que averiguarlo)

| Qué | Dónde | Qué hacer |
|---|---|---|
| `nuevo muro/muro.glb` | `models/modelos organizados/accesorios/` | Exportado de Blender, sin datos. ¿Lo hicimos nosotros o viene de otro modelo? |
| Sonidos: `puerta.mp3`, `estacion de tren/*.mp3` (tren, frenado, ambiente) | `audio/sfx/` | No hay registro: buscar de dónde se bajaron (Freesound, Pixabay, etc.) y su licencia. Los generados por código (respiración, tren, viento, reja) son nuestros. |
| Texturas sueltas de los materiales | `materials/`, `textures/` | Revisar una por una. |

## Texto para los créditos del juego

> Captura de movimiento: The 100STYLE Dataset — Ian Mason (CC BY 4.0)
> Personajes hechos con MakeHuman (CC0)
> Modelos 3D (CC BY 4.0, sketchfab.com): Oskar "K1TT3N" Adamczyk, Christian Camelo, Samad.Ahmed, 99.Miles, Mikhail Maksimov, mateusaraujoon, Krayton Gaming, SINNIK, Pasha, Maycho, Rixael, Elbolillo… (completar con los que queden en la versión final, cada uno con el título del modelo)

CC BY pide nombrar autor, título, link a la licencia y avisar si se modificó. Lo más fácil es una pantalla de créditos con la lista completa y un `CREDITOS.txt` junto al ejecutable.

## Cambios del 2026-11-14

- **Borrados** (sin uso y con licencia mala o sin origen): `characters/maduro.glb` (CC BY-NC y una persona real), `modelos organizados/casa 13mb NO LO USO/` (Sketchfab Standard; la usaba solo la escena de prueba vieja `scenes/ui/preuva del jugador.tscn`, también borrada), el Lucas viejo (`amigo.glb`, sin origen registrado) y las pruebas `otro  purba pero en glb/` y `prueba de modelo 3d/`. Siguen en el historial de git.
- **Lucas** ahora es un modelo MPFB (CC0), como Mateo y Valeria. Recursos de MakeHuman agregados, todos CC0 del paquete `makehuman_system_assets`: `female_casualsuit01`, `male_casualsuit01`, `male_casualsuit03`, `shoes06`, `short04` y la piel `young_caucasian_male2`.
- **Sonidos nuevos, todos generados por el juego** (no hay archivos): pasos, ambiente de interior, piano, golpe de la caída.
