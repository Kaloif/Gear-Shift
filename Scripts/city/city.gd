extends Node3D
class_name CityMap
## Ciudad infinita por sectores: mantiene un área activa de 3x3 alrededor del taxi.

# Escena que representa cada sector de la ciudad.
@export var chunk_scene: PackedScene

@onready var chunks_root: Node3D = $Chunks


# DIMENSIONES DEL MAPA

const STEP: float = 30.0
const CHUNK_CELLS: int = 4
const CHUNK_METERS: float = STEP * CHUNK_CELLS

# Un radio de 1 significa 3x3 sectores.
const ACTIVE_RADIUS: int = 1


# ESTADO DE LA CIUDAD

var map_seed: int = 1987

# Diccionario: coordenadas del sector -> instancia.
var chunks: Dictionary[Vector2i, CityChunk] = {}

var last_center: Vector2i = Vector2i(999999, 999999)


func grid_pos(cell: Vector2i) -> Vector3:
	return Vector3(
		float(cell.x) * STEP,
		0.0,
		float(cell.y) * STEP
	)


func build_city(new_seed: int) -> void:
	map_seed = new_seed

	# Eliminar los sectores anteriores.
	for chunk: CityChunk in chunks.values():
		if is_instance_valid(chunk):
			chunk.queue_free()

	chunks.clear()

	# Forzar una nueva actualización.
	last_center = Vector2i(999999, 999999)

	# Generar la ciudad alrededor del origen.
	stream_around(Vector3.ZERO)


func stream_around(world_position: Vector3) -> void:

	# Calcular en qué sector está el taxi.
	var center := Vector2i(
		floori(world_position.x / CHUNK_METERS),
		floori(world_position.z / CHUNK_METERS)
	)

	# No actualizar si seguimos en el mismo sector.
	if center == last_center:
		return

	last_center = center

	var needed: Dictionary[Vector2i, bool] = {}

	# Crear los sectores necesarios alrededor del taxi.
	for z: int in range(-ACTIVE_RADIUS, ACTIVE_RADIUS + 1):
		for x: int in range(-ACTIVE_RADIUS, ACTIVE_RADIUS + 1):

			var coords: Vector2i = center + Vector2i(x, z)

			needed[coords] = true

			if not chunks.has(coords):
				chunks[coords] = _make_chunk(coords)

	# Descargar los sectores que ya no necesitamos.
	for coords: Vector2i in chunks.keys():
		if not needed.has(coords):

			var old_chunk: CityChunk = chunks[coords]

			old_chunk.queue_free()
			chunks.erase(coords)


func _make_chunk(coords: Vector2i) -> CityChunk:

	var chunk: CityChunk = chunk_scene.instantiate() as CityChunk

	chunk.name = "Chunk_%d_%d" % [
		coords.x,
		coords.y
	]

	# Colocar el sector en su posición global.
	chunk.position = Vector3(
		coords.x * CHUNK_METERS,
		0.0,
		coords.y * CHUNK_METERS
	)

	chunks_root.add_child(chunk)

	# Pedir al Chunk que genere su contenido.
	chunk.generate(map_seed, coords)

	return chunk
