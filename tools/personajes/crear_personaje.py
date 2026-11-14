# ============================================================
#  PERSONAJES — genera los modelos con MPFB (MakeHuman para Blender)
#
#  Uso (Blender 5.2 con la extensión MPFB y los paquetes de
#  MakeHuman instalados, ver docs/arquitectura.md#personajes-modelos):
#    blender --background --python tools/personajes/crear_personaje.py -- mateo models/characters/protas/mateo/mateo.glb
#    blender --background --python tools/personajes/crear_personaje.py -- valeria models/characters/protas/valeria/valeria.glb
#
#  Cada personaje lleva el esqueleto "mixamo" de MPFB (huesos
#  mixamorig:*, con dedos: el formato que esperan el cuerpo con
#  captura de movimiento y los diálogos) y se exporta a .glb sin
#  formas (shape keys) ni geometría de ayuda. Todos los recursos de
#  MakeHuman usados son CC0.
#
#  Después de regenerar un modelo hay que volver a correr
#  tools/mocap/importar_mocap.gd (las animaciones son por esqueleto).
# ============================================================

import os
import sys

import bpy

from bl_ext.blender_org.mpfb.services.humanservice import HumanService
from bl_ext.blender_org.mpfb.services.exportservice import ExportService

PERSONAJES = {
    # El jugador: unos 21 años, delgado, 1,84 m. Campera oscura, camisa a cuadros, jean.
    "mateo": {
        "name": "Mateo",
        "phenotype": {
            "gender": 1.0,
            "age": 0.42,          # 0.1875 = 11 años, 0.5 = 25: unos 21
            "muscle": 0.52,
            "weight": 0.42,
            "proportions": 0.6,
            "height": 0.66,
            "cupsize": 0.5,
            "firmness": 0.5,
            "race": {"asian": 0.12, "caucasian": 0.7, "african": 0.18},
        },
        "eyes_mat": "brown",
        "eyebrows": "eyebrow006.mhclo",
        "eyelashes": "eyelashes02.mhclo",
        "hair": "short02.mhclo",
        "clothes": ["male_casualsuit05.mhclo", "shoes02.mhclo"],
        "skin_mhmat": "young_caucasian_male.mhmat",
        "alto": 1.84,
    },
    # Valeria: murió hace tres años, a los 18. Una cabeza más baja que Mateo (~1,61 m).
    # Pulóver rojo apagado, pantalón gris oscuro, botinetas, pelo largo oscuro.
    "valeria": {
        "name": "Valeria",
        "phenotype": {
            "gender": 0.0,
            "age": 0.36,          # unos 18
            "muscle": 0.45,
            "weight": 0.42,
            "proportions": 0.62,
            "height": 0.64,
            "cupsize": 0.45,
            "firmness": 0.55,
            "race": {"asian": 0.1, "caucasian": 0.75, "african": 0.15},
        },
        "eyes_mat": "brownlight",
        "eyebrows": "eyebrow010.mhclo",
        "eyelashes": "eyelashes04.mhclo",
        "hair": "long01.mhclo",
        "clothes": ["toigo_fisherman_sweater.mhclo", "toigo_wool_pants.mhclo", "toigo_ankle_boots_female.mhclo"],
        "skin_mhmat": "young_caucasian_female.mhmat",
        "inflar": {"toigo_fisherman_sweater": 0.007},   # que el pulóver tape la cintura del pantalón
        "alto": 1.61,
    },
}


def vaciar_escena():
    for objeto in list(bpy.data.objects):
        bpy.data.objects.remove(objeto, do_unlink=True)


def hornear_formas(objeto):
    """Aplica la mezcla actual de shape keys y las borra (el .glb no las necesita)."""
    if objeto.type != "MESH" or objeto.data.shape_keys is None:
        return
    objeto.shape_key_add(name="horneado", from_mix=True)
    for clave in list(objeto.data.shape_keys.key_blocks):
        if clave.name != "horneado":
            objeto.shape_key_remove(clave)
    objeto.shape_key_remove(objeto.data.shape_keys.key_blocks["horneado"])


def info_de(datos):
    return {
        "name": datos["name"],
        "phenotype": datos["phenotype"],
        "rig": "mixamo",
        "eyes": "high-poly.mhclo",
        "eyes_material_type": "MAKESKIN",
        "eyebrows": datos["eyebrows"],
        "eyelashes": datos["eyelashes"],
        "hair": datos["hair"],
        "teeth": "",
        "tongue": "",
        "proxy": "",
        "clothes": datos["clothes"],
        "clothes_material_type": "MAKESKIN",
        "skin_mhmat": datos["skin_mhmat"],
        "skin_material_type": "GAMEENGINE",
        "targets": [],
    }


def crear(nombre, salida):
    datos = PERSONAJES[nombre]
    vaciar_escena()
    ajustes = HumanService.get_default_deserialization_settings()
    ajustes["subdiv_levels"] = 0
    ajustes["material_instances"] = "NEVER"
    cuerpo = HumanService.deserialize_from_dict(info_de(datos), ajustes)

    # Saca la geometría de ayuda y lo que tapa la ropa, y hornea las formas
    bpy.ops.object.select_all(action="DESELECT")
    ExportService.bake_modifiers_remove_helpers(cuerpo, bake_masks=True, bake_subdiv=False, remove_helpers=True)
    for objeto in bpy.data.objects:
        hornear_formas(objeto)
    # Prendas que quedan muy pegadas a la de abajo: se inflan unos milímetros
    for parte, metros in datos.get("inflar", {}).items():
        for objeto in bpy.data.objects:
            if objeto.type == "MESH" and parte in objeto.name:
                for v in objeto.data.vertices:
                    v.co += v.normal * metros

    alto = max((v.co.z for v in cuerpo.data.vertices), default=0.0)
    print("PERSONAJE %s: alto %.3f m (buscado %.2f)" % (nombre, alto, datos["alto"]))
    for objeto in bpy.data.objects:
        if objeto.type == "MESH":
            print("PERSONAJE: malla", objeto.name, len(objeto.data.vertices), "vértices")

    os.makedirs(os.path.dirname(salida), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=salida,
        export_format="GLB",
        export_apply=True,
        export_skins=True,
        export_morph=False,
        export_animations=False,
        export_yup=True,
        export_materials="EXPORT",
    )
    print("PERSONAJE: exportado a", salida)


argumentos = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if len(argumentos) < 2 or argumentos[0] not in PERSONAJES:
    print("Uso: blender --background --python crear_personaje.py -- <%s> <salida.glb>" % "|".join(PERSONAJES))
else:
    crear(argumentos[0], os.path.abspath(argumentos[1]))
