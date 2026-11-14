extends SkeletonModifier3D

# ============================================================
#  Engancha el cuerpo procedural al esqueleto.
#  Godot llama a esta función en cada frame, justo después de las
#  animaciones y antes de deformar la malla. Toda la lógica está
#  en cuerpo_procedural.gd; esto solo le pasa la llamada.
#  Lo crea cuerpo_procedural.gd por código (no hace falta ponerlo
#  a mano en ninguna escena).
# ============================================================

var cuerpo: Node   # el CuerpoProcedural dueño de este esqueleto

func _process_modification_with_delta(delta: float) -> void:
	if is_instance_valid(cuerpo):
		cuerpo.procesar(delta)
