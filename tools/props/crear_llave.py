# ============================================================
#  LLAVE DEL DEPÓSITO — la arma en Blender y la exporta a .glb
#
#  Uso:
#    blender --background --python tools/props/crear_llave.py -- models/props/llave_deposito.glb
#
#  Una llave vieja de bronce (de esas de cerradura de puerta de
#  escuela: ojo redondo, caña y paletón con dientes), una argolla
#  de acero y una etiqueta de cartón con un hilo. Mide 7 cm.
#  Bordes con bisel (se ve real de cerca) y pocos polígonos.
#  El texto de la etiqueta lo pone Godot (Label3D).
#  Ejes de Blender: X a lo largo de la llave (el paletón en +X).
# ============================================================

import math
import os
import sys

import bpy
import bmesh

SALIDA = os.path.abspath(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else os.path.abspath("llave.glb")


def material(nombre, color, metalico, rugosidad):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metalico
    bsdf.inputs["Roughness"].default_value = rugosidad
    return m


def suavizar(objeto, bisel=0.0004, segmentos=2, angulo=40.0):
    if bisel > 0.0:
        mod = objeto.modifiers.new("Bisel", "BEVEL")
        mod.width = bisel
        mod.segments = segmentos
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(30.0)
    bpy.context.view_layer.objects.active = objeto
    objeto.select_set(True)
    bpy.ops.object.shade_auto_smooth(angle=math.radians(angulo))
    objeto.select_set(False)


def unir(objetos, nombre):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objetos:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objetos[0]
    for o in objetos:
        bpy.context.view_layer.objects.active = o
        for mod in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.context.view_layer.objects.active = objetos[0]
    bpy.ops.object.join()
    objetos[0].name = nombre
    return objetos[0]


for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)

bronce = material("Bronce", (0.62, 0.45, 0.2), 1.0, 0.38)
acero = material("Acero", (0.55, 0.55, 0.56), 1.0, 0.45)
carton = material("Carton", (0.78, 0.7, 0.55), 0.0, 0.9)
hilo = material("Hilo", (0.6, 0.55, 0.45), 0.0, 1.0)

# --- La llave (bronce) ---
partes = []
# ojo: un toro aplastado
bpy.ops.mesh.primitive_torus_add(major_radius=0.0105, minor_radius=0.0032, major_segments=24, minor_segments=8,
    location=(0.0, 0.0, 0.0), rotation=(math.pi / 2, 0.0, 0.0))
ojo = bpy.context.active_object
ojo.scale = (1.0, 1.0, 0.55)
partes.append(ojo)
# collar entre el ojo y la caña
bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.0042, depth=0.006, location=(0.0145, 0.0, 0.0),
    rotation=(0.0, math.pi / 2, 0.0))
partes.append(bpy.context.active_object)
# caña
bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.0027, depth=0.046, location=(0.039, 0.0, 0.0),
    rotation=(0.0, math.pi / 2, 0.0))
partes.append(bpy.context.active_object)
# punta redondeada
bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=6, radius=0.0027, location=(0.062, 0.0, 0.0))
partes.append(bpy.context.active_object)
# paletón con dientes: una placa con dos muescas
bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0555, 0.0, -0.0068))
paleton = bpy.context.active_object
paleton.scale = (0.012, 0.0026, 0.0095)
bpy.ops.object.transform_apply(scale=True)
for x, z, ancho, alto in [(0.0525, -0.0105, 0.0022, 0.004), (0.0585, -0.0095, 0.0018, 0.0062)]:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(x, 0.0, z))
    muesca = bpy.context.active_object
    muesca.scale = (ancho, 0.01, alto)
    mod = paleton.modifiers.new("Muesca", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.object = muesca
    bpy.context.view_layer.objects.active = paleton
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(muesca, do_unlink=True)
partes.append(paleton)
for p in partes:
    p.data.materials.append(bronce)
    suavizar(p, bisel=0.0003 if p is paleton else 0.0)
llave = unir(partes, "Llave")
llave.data.materials.clear()
llave.data.materials.append(bronce)
for poligono in llave.data.polygons:
    poligono.material_index = 0

# --- Argolla (acero): pasa por el agujero del ojo y lo rodea ---
bpy.ops.mesh.primitive_torus_add(major_radius=0.0125, minor_radius=0.0009, major_segments=28, minor_segments=6,
    location=(-0.0105, 0.0, 0.0), rotation=(math.radians(15.0), 0.0, 0.0))
argolla = bpy.context.active_object
argolla.data.materials.append(acero)
suavizar(argolla, bisel=0.0)

# --- Etiqueta de cartón colgando de la argolla con un hilo ---
bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.00035, depth=0.012, location=(-0.023, 0.0, -0.006))
cuerda = bpy.context.active_object
cuerda.data.materials.append(hilo)
bpy.ops.mesh.primitive_cube_add(size=1.0, location=(-0.023, 0.0, -0.033))
etiqueta = bpy.context.active_object
etiqueta.scale = (0.022, 0.0007, 0.042)
bpy.ops.object.transform_apply(scale=True)
bm = bmesh.new()
bm.from_mesh(etiqueta.data)
for v in bm.verts:
    if v.co.z > -0.017:
        v.co.x = -0.023 + (v.co.x + 0.023) * 0.6
bm.to_mesh(etiqueta.data)
bm.free()
etiqueta.data.materials.append(carton)
suavizar(etiqueta, bisel=0.00025)

total = 0
for o in bpy.data.objects:
    if o.type == "MESH":
        o.data.calc_loop_triangles()
        total += len(o.data.loop_triangles)
print("LLAVE: %d triángulos" % total)

os.makedirs(os.path.dirname(SALIDA), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=SALIDA, export_format="GLB", export_apply=True, export_yup=True,
    export_materials="EXPORT", export_animations=False)
print("LLAVE: exportada a", SALIDA)
