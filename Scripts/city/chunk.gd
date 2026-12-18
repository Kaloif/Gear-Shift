extends Node3D
class_name CityChunk
## Genera las manzanas y las calles de un sector cuadrado de la ciudad.

@export var block_scene: PackedScene
@export var road_scene: PackedScene

@onready var blocks_root: Node3D = $Blocks
@onready var roads_root: Node3D = $Roads

const GRID_SIZE: float = CityMap.STEP
const BLOCKS_PER_SIDE: int = CityMap.CHUNK_CELLS

var chunk_coords: Vector2i = Vector2i.ZERO


func generate(map_seed: int, coords: Vector2i) -> void:
	chunk_coords = coords

	# Limpiar generación anterior.
	for child: Node in blocks_root.get_children():
		child.queue_free()

	for child: Node in roads_root.get_children():
		child.queue_free()

	generate_blocks(map_seed)
	generate_roads()


func generate_blocks(map_seed: int) -> void:
	for x: int in range(BLOCKS_PER_SIDE):
		for z: int in range(BLOCKS_PER_SIDE):

			var block: CityBlock = block_scene.instantiate() as CityBlock

			blocks_root.add_child(block)

			block.position = Vector3(
				x * GRID_SIZE + GRID_SIZE / 2.0,
				0.0,
				z * GRID_SIZE + GRID_SIZE / 2.0
			)

			# Semilla diferente para cada manzana.
			var global_x: int = chunk_coords.x * BLOCKS_PER_SIDE + x
			var global_z: int = chunk_coords.y * BLOCKS_PER_SIDE + z
			var block_seed: int = hash(
				str(global_x) + "_" + str(global_z) + "_" + str(map_seed)
			)
			block.generate(block_seed)


func generate_roads() -> void:

	# Carreteras verticales (cada sector es dueño de sus bordes 0..BLOCKS_PER_SIDE-1
	# para evitar duplicados con los sectores vecinos).
	for x: int in range(BLOCKS_PER_SIDE):
		for z: int in range(BLOCKS_PER_SIDE):

			var road: Node3D = road_scene.instantiate() as Node3D
			roads_root.add_child(road)

			road.position = Vector3(
				x * GRID_SIZE,
				0.0,
				z * GRID_SIZE + GRID_SIZE / 2.0
			)

	# Carreteras horizontales: desplazadas 4 mm en Y para evitar z-fighting en cruces.
	for x: int in range(BLOCKS_PER_SIDE):
		for z: int in range(BLOCKS_PER_SIDE):

			var road: Node3D = road_scene.instantiate() as Node3D
			roads_root.add_child(road)

			road.position = Vector3(
				x * GRID_SIZE + GRID_SIZE / 2.0,
				-0.004,
				z * GRID_SIZE
			)

			road.rotation_degrees.y = 90.0
