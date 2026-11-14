# ============================================================
#  PERSONAJES — genera los modelos con MPFB (MakeHuman para Blender)
#
#  Uso (Blender 5.2 con la extensión MPFB y los paquetes de
#  MakeHuman instalados, ver docs/arquitectura.md#personajes-modelos):
#    blender --background --python tools/personajes/crear_personaje.py -- mateo models/characters/protas/mateo/mateo.glb
#    blender --background --python tools/personajes/crear_personaje.py -- valeria models/characters/protas/valeria/valeria.glb
#    blender --background --python tools/personajes/crear_personaje.py -- lucas models/characters/protas/lucas/lucas.glb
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
    # El jugador: unos 21 años, flaco, 1,84 m. Camisa oscura de jean y pantalón de jean gastado.
    "mateo": {
        "name": "Mateo",
        "phenotype": {
            "gender": 1.0,
            "age": 0.42,          # 0.1875 = 11 años, 0.5 = 25: unos 21
            "muscle": 0.42,
            "weight": 0.36,
            "proportions": 0.8,
            "height": 0.66,
            "cupsize": 0.5,
            "firmness": 0.5,
            "race": {"asian": 0.12, "caucasian": 0.7, "african": 0.18},
        },
        # Flaco y cansado: menos hombro, menos espalda (salía "espaldudo").
        "targets": {
            "measure-shoulder-dist-decr": 0.3,
            "torso-vshape-decr": 0.3,
            "torso-scale-depth-decr": 0.3,
            "torso-muscle-dorsi-decr": 0.6,
            "torso-muscle-pectoral-decr": 0.3,
            "l-upperarm-shoulder-muscle-decr": 0.5,
            "r-upperarm-shoulder-muscle-decr": 0.5,
            "neck-scale-horiz-decr": 0.15,
            "measure-waist-circ-decr": 0.2,
        },
        "eyes_mat": "brown",
        "eyebrows": "eyebrow006.mhclo",
        "eyelashes": "eyelashes02.mhclo",
        "hair": "short02.mhclo",
        "clothes": ["male_casualsuit01.mhclo", "shoes02.mhclo"],
        "tenir": {"male_casualsuit01": ((0.75, 0.75, 0.78), 0.35)},   # más apagado, gastado
        "skin_mhmat": "young_caucasian_male.mhmat",
        "alto": 1.84,
    },
    # Lucas: el amigo, misma edad que Mateo. Más bajo (1,78 m) y más ancho: de los tres es el
    # de cuerpo más pesado. Pelo corto oscuro, camisa rayada (lo que se ve en la oficina, cuando
    # el jugador es él sin saberlo), jean y zapatillas.
    "lucas": {
        "name": "Lucas",
        "phenotype": {
            "gender": 1.0,
            "age": 0.43,
            "muscle": 0.55,
            "weight": 0.58,
            "proportions": 0.7,
            "height": 0.585,
            "cupsize": 0.5,
            "firmness": 0.5,
            "race": {"asian": 0.08, "caucasian": 0.57, "african": 0.35},
        },
        "targets": {
            "measure-shoulder-dist-decr": 0.1,
            "torso-muscle-dorsi-decr": 0.3,
            "neck-scale-horiz-incr": 0.1,
        },
        "eyes_mat": "darkbrown",
        "eyebrows": "eyebrow001.mhclo",
        "eyelashes": "eyelashes01.mhclo",
        "hair": "short04.mhclo",
        "clothes": ["male_casualsuit03.mhclo", "shoes06.mhclo"],
        # camisa rayada bordó y negra algo apagada; zapatillas grises gastadas
        "tenir": {"male_casualsuit03": ((0.8, 0.78, 0.78), 0.3), "shoes06": ((0.55, 0.55, 0.57), 0.85),
                  "Lucas.body": ((0.9, 0.8, 0.72), 0.0),   # piel algo más morena
                  "short04": ((0.35, 0.3, 0.27), 0.3)},   # pelo casi negro
        "skin_mhmat": "young_caucasian_male2.mhmat",
        "alto": 1.78,
    },
    # Valeria: murió hace tres años, a los 18. Una cabeza más baja que Mateo (~1,61 m).
    # Pulóver rojo apagado, pantalón gris oscuro, botinetas, pelo largo oscuro.
    "valeria": {
        "name": "Valeria",
        "phenotype": {
            "gender": 0.0,
            "age": 0.36,          # unos 18
            "muscle": 0.3,        # poco músculo: sin hombros ni brazos marcados
            "weight": 0.45,
            "proportions": 0.9,   # proporciones "ideales" de MakeHuman: más cintura, menos caja
            "height": 0.64,
            "cupsize": 0.55,
            "firmness": 0.6,
            "race": {"asian": 0.1, "caucasian": 0.75, "african": 0.15},
        },
        # Silueta femenina: el cuerpo base de MakeHuman sale "espaldudo" (hombros
        # anchos y cuadrados, torso en caja, cadera angosta). Se corrige acá.
        "targets": {
            "measure-shoulder-dist-decr": 0.55,
            "torso-vshape-decr": 0.6,
            "torso-scale-horiz-decr": 0.25,
            "torso-muscle-dorsi-decr": 0.8,
            "torso-muscle-pectoral-decr": 0.6,
            "measure-waist-circ-decr": 0.6,
            "measure-hips-circ-incr": 0.15,
            "hip-scale-horiz-incr": 0.1,
            "buttocks-volume-incr": 0.15,
            "neck-scale-horiz-decr": 0.35,
            "measure-neck-circ-decr": 0.4,
            "l-upperarm-shoulder-muscle-decr": 0.8,
            "r-upperarm-shoulder-muscle-decr": 0.8,
            "l-upperarm-muscle-decr": 0.5,
            "r-upperarm-muscle-decr": 0.5,
            "l-lowerarm-muscle-decr": 0.4,
            "r-lowerarm-muscle-decr": 0.4,
            "measure-wrist-circ-decr": 0.5,
            "l-hand-scale-decr": 0.25,
            "r-hand-scale-decr": 0.25,
            "l-hand-fingers-diameter-decr": 0.5,
            "r-hand-fingers-diameter-decr": 0.5,
        },
        "eyes_mat": "brownlight",
        "eyebrows": "eyebrow010.mhclo",
        "eyelashes": "eyelashes04.mhclo",
        "hair": "long01.mhclo",
        "clothes": ["toigo_fisherman_sweater.mhclo", "female_casualsuit01.mhclo", "toigo_ankle_boots_female.mhclo"],
        "skin_mhmat": "young_caucasian_female.mhmat",
        "inflar": {"toigo_fisherman_sweater": 0.012},   # que el pulóver tape la cintura del pantalón
        # female_casualsuit01 es remera + jean en una sola malla: se usa solo el jean,
        # así que se borra todo lo que queda arriba de la cadera (lo tapa el pulóver).
        "recortar_arriba": {"female_casualsuit01": 0.98},
        # Teñido de texturas: (multiplicador RGB, cuánto se desatura de 0 a 1)
        "tenir": {
            "female_casualsuit01": ((0.62, 0.63, 0.66), 0.8),       # jean gris oscuro gastado
            "toigo_ankle_boots_female": ((0.22, 0.17, 0.14), 0.6),  # botinetas de cuero marrón oscuro
            "toigo_fisherman_sweater": ((0.85, 0.8, 0.8), 0.15),    # rojo más apagado
        },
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


def recortar_arriba(objeto, altura):
    """Borra los vértices de la malla que quedan por encima de `altura` (metros)."""
    import bmesh
    malla = bmesh.new()
    malla.from_mesh(objeto.data)
    sobran = [v for v in malla.verts if (objeto.matrix_world @ v.co).z > altura]
    bmesh.ops.delete(malla, geom=sobran, context="VERTS")
    malla.to_mesh(objeto.data)
    malla.free()
    print("PERSONAJE: recortados %d vértices de %s" % (len(sobran), objeto.name))


def tenir(objeto, multiplicador, desaturar):
    """Tiñe las texturas de color de la prenda (no las de normales ni brillo)."""
    import numpy
    for ranura in objeto.material_slots:
        if ranura.material is None or not ranura.material.use_nodes:
            continue
        for nodo in ranura.material.node_tree.nodes:
            imagen = getattr(nodo, "image", None)
            if imagen is None or imagen.get("tenida"):
                continue
            nombre = imagen.name.lower()
            if any(n in nombre for n in ("norm", "bump", "spec", "_ao", "rough")):
                continue
            pixeles = numpy.empty(len(imagen.pixels), dtype=numpy.float32)
            imagen.pixels.foreach_get(pixeles)
            rgba = pixeles.reshape(-1, 4)
            gris = rgba[:, :3] @ numpy.array([0.299, 0.587, 0.114], dtype=numpy.float32)
            rgb = rgba[:, :3] * (1.0 - desaturar) + gris[:, None] * desaturar
            rgba[:, :3] = numpy.clip(rgb * numpy.array(multiplicador, dtype=numpy.float32), 0.0, 1.0)
            imagen.pixels.foreach_set(rgba.ravel())
            imagen.pack()
            imagen["tenida"] = True
            print("PERSONAJE: teñida", imagen.name)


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
        "clothes": [] if os.environ.get("SIN_ROPA") else datos["clothes"],
        "clothes_material_type": "MAKESKIN",
        "skin_mhmat": datos["skin_mhmat"],
        "skin_material_type": "GAMEENGINE",
        "targets": [{"target": t, "value": v} for t, v in datos.get("targets", {}).items()],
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
    for parte, altura in datos.get("recortar_arriba", {}).items():
        for objeto in bpy.data.objects:
            if objeto.type == "MESH" and parte in objeto.name:
                recortar_arriba(objeto, altura)
    for parte, (multiplicador, desaturar) in datos.get("tenir", {}).items():
        for objeto in bpy.data.objects:
            if objeto.type == "MESH" and parte in objeto.name:
                tenir(objeto, multiplicador, desaturar)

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
