extends Node3D
class_name CityBlock
## Coloca edificios alineados a la calle, parques y mobiliario urbano por manzana.

enum Archetype { DOWNTOWN, RESIDENTIAL, INDUSTRIAL, PARK }

const CORNER_SHOP_SCENE: PackedScene = preload("res://Scenes/city/buildings/CornerShop.tscn")
const BROWNSTONE_SCENE: PackedScene = preload("res://Scenes/city/buildings/Brownstone.tscn")
const OFFICE_MIDRISE_SCENE: PackedScene = preload("res://Scenes/city/buildings/OfficeMidrise.tscn")
const WAREHOUSE_LOFT_SCENE: PackedScene = preload("res://Scenes/city/buildings/WarehouseLoft.tscn")
const PARK_PLAZA_SCENE: PackedScene = preload("res://Scenes/city/buildings/ParkPlaza.tscn")
const StreetPropsUtil = preload("res://Scripts/city/street_props.gd")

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

	var archetype: Archetype = _pick_archetype(rng)
	if archetype == Archetype.PARK:
		_generate_park(rng)
		StreetPropsUtil.populate(objects_root, rng, true)
		return

	var pool: Array[PackedScene] = _pool_for(archetype)
	if pool.is_empty():
		push_warning("CityBlock: no hay edificios configurados en building_scenes.")
		return

	# Recorrer los cuatro puntos de aparición alineados a la calle.
	for slot: Node in slots_root.get_children():
		var marker: Node3D = slot as Node3D
		if marker == null:
			continue

		var object: Node3D = null
		var is_tree: bool = false
		var tree_chance: float = 0.16 if archetype == Archetype.RESIDENTIAL else 0.08
		if tree_scene != null and rng.randf() < tree_chance:
			object = tree_scene.instantiate() as Node3D
			is_tree = true
		else:
			var random_index: int = rng.randi_range(0, pool.size() - 1)
			object = pool[random_index].instantiate() as Node3D

		if object == null:
			continue

		objects_root.add_child(object)
		object.position = marker.position
		if is_tree:
			object.rotation.y = rng.randf_range(0.0, TAU)
		else:
			object.rotation.y = _street_facing_yaw(marker.position, rng)
			object.scale.y = rng.randf_range(0.92, 1.18)

	StreetPropsUtil.populate(objects_root, rng, false)


func _pick_archetype(rng: RandomNumberGenerator) -> Archetype:
	var roll: float = rng.randf()
	if roll < 0.10:
		return Archetype.PARK
	if roll < 0.40:
		return Archetype.DOWNTOWN
	if roll < 0.80:
		return Archetype.RESIDENTIAL
	return Archetype.INDUSTRIAL


func _pool_for(archetype: Archetype) -> Array[PackedScene]:
	var pool: Array[PackedScene] = []
	for scene: PackedScene in building_scenes:
		if scene != null:
			pool.append(scene)
	match archetype:
		Archetype.DOWNTOWN:
			pool.append(OFFICE_MIDRISE_SCENE)
			pool.append(OFFICE_MIDRISE_SCENE)
			pool.append(CORNER_SHOP_SCENE)
			pool.append(BROWNSTONE_SCENE)
		Archetype.RESIDENTIAL:
			pool.append(BROWNSTONE_SCENE)
			pool.append(BROWNSTONE_SCENE)
			pool.append(CORNER_SHOP_SCENE)
		Archetype.INDUSTRIAL:
			pool.append(WAREHOUSE_LOFT_SCENE)
			pool.append(WAREHOUSE_LOFT_SCENE)
			pool.append(CORNER_SHOP_SCENE)
	return pool


func _generate_park(rng: RandomNumberGenerator) -> void:
	var plaza: Node3D = PARK_PLAZA_SCENE.instantiate() as Node3D
	if plaza != null:
		objects_root.add_child(plaza)
		plaza.position = Vector3.ZERO
	if tree_scene == null:
		return
	var corners: Array[Vector3] = [
		Vector3(-5.2, 0.09, -5.2),
		Vector3(5.2, 0.09, -5.2),
		Vector3(-5.2, 0.09, 5.2),
		Vector3(5.2, 0.09, 5.2)
	]
	for corner: Vector3 in corners:
		var tree: Node3D = tree_scene.instantiate() as Node3D
		if tree != null:
			objects_root.add_child(tree)
			tree.position = corner
			tree.rotation.y = rng.randf_range(0.0, TAU)


## Orienta la fachada (+Z) hacia una de las dos calles adyacentes a la esquina.
func _street_facing_yaw(slot_pos: Vector3, rng: RandomNumberGenerator) -> float:
	var yaw_x: float = PI * 0.5 if slot_pos.x >= 0.0 else -PI * 0.5
	var yaw_z: float = 0.0 if slot_pos.z >= 0.0 else PI
	return yaw_x if rng.randf() < 0.5 else yaw_z
