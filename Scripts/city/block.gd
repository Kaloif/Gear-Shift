extends Node3D
class_name CityBlock
## Coloca un edificio o un árbol en cada punto de aparición de la manzana.

@export var building_scenes: Array[PackedScene] = []
@export var tree_scene: PackedScene

@onready var slots_root: Node3D = $BuildingSlots
@onready var objects_root: Node3D = $Objects


func generate(block_seed: int) -> void:
	# Generador aleatorio independiente para esta manzana.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = block_seed

	# Limpiar objetos anteriores.
	for child: Node in objects_root.get_children():
		child.queue_free()

	if building_scenes.is_empty():
		push_warning("CityBlock: no hay edificios configurados en building_scenes.")
		return

	# Recorrer los cuatro puntos de aparición.
	for slot: Node in slots_root.get_children():
		var marker: Node3D = slot as Node3D
		if marker == null:
			continue

		var object: Node3D

		# 13% de probabilidad de árbol.
		if tree_scene != null and rng.randf() < 0.13:
			object = tree_scene.instantiate() as Node3D
		else:
			var random_index: int = rng.randi_range(0, building_scenes.size() - 1)
			object = building_scenes[random_index].instantiate() as Node3D

		if object == null:
			continue

		objects_root.add_child(object)

		# Colocar el objeto en el Marker3D.
		object.position = marker.position

		# Rotación aleatoria.
		object.rotation.y = rng.randf_range(0.0, TAU)
