@tool
extends Node3D

signal city_generated

@export_group("Generación al iniciar")
@export var generate_on_ready: bool = true
@export var random_seed_each_run: bool = false
@export var player_spawn_path: NodePath # Opcional: un Marker3D o el nodo del coche

@export_group("Escala Vial (metros)")
@export var cols: int = 8
@export var rows: int = 8
@export var block_size: float = 130.0
@export var base_road_width: float = 16.0
@export var avenue_bonus: float = 6.0
@export var avenue_every: int = 3
@export var sidewalk_height: float = 0.10

@export_group("Variación y Visibilidad")
@export var seed_value: int = 42069
@export_range(0.0, 0.5) var open_lot_chance: float = 0.18
@export var building_scenes: Array[PackedScene] = []
@export var smooth_generation_frames: bool = true

@export var rebuild_city: bool = false:
	set(value):
		if value:
			rebuild_city = false
			build_city()

var rng := RandomNumberGenerator.new()
var lane_points: Array[Vector3] = []

func _ready() -> void:
	if Engine.is_editor_hint():
		return

	if generate_on_ready:
		if random_seed_each_run:
			seed_value = randi()
		await build_city()
		_place_player_at_start()

func build_city() -> void:
	_clear_previous()
	lane_points.clear()
	rng.seed = seed_value

	var pitch := block_size + base_road_width
	var road_root := Node3D.new()
	road_root.name = "RoadNetwork"
	add_child(road_root)

	var city_root := Node3D.new()
	city_root.name = "CityBlocks"
	add_child(city_root)

	var total_w := cols * pitch + base_road_width
	var total_d := rows * pitch + base_road_width
	_build_ground(road_root, total_w, total_d)
	_build_lane_guides(road_root, pitch)

	var placed := 0
	for r in range(rows):
		for c in range(cols):
			var center := Vector3(
				c * pitch + base_road_width * 0.5 + block_size * 0.5,
				0.0,
				r * pitch + base_road_width * 0.5 + block_size * 0.5
			)
			_build_block(city_root, center, c, r)
			placed += 1
			if smooth_generation_frames and not Engine.is_editor_hint() and placed % 8 == 0:
				await get_tree().process_frame

	city_generated.emit()

func get_start_road_position() -> Vector3:
	# Coloca el coche en una recta cómoda en el carril derecho al inicio
	var start_z := base_road_width * 0.25
	var start_x := base_road_width + 12.0
	return Vector3(start_x, 0.6, start_z)

func _place_player_at_start() -> void:
	if player_spawn_path.is_empty():
		return
	var target := get_node_or_null(player_spawn_path)
	if target is Node3D:
		target.global_position = get_start_road_position()
		target.rotation.y = -PI * 0.5 # Mirando hacia +X en Godot

func _clear_previous() -> void:
	for child in get_children():
		child.queue_free()

func _build_ground(parent: Node3D, width: float, depth: float) -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, depth)
	ground.mesh = plane
	ground.position = Vector3(width * 0.5 - base_road_width * 0.5, 0.0, depth * 0.5 - base_road_width * 0.5)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.16, 0.18)
	mat.roughness = 0.85
	ground.material_override = mat

	ground.create_trimesh_collision()
	parent.add_child(ground)

func _build_lane_guides(parent: Node3D, pitch: float) -> void:
	var mark_mat := StandardMaterial3D.new()
	mark_mat.albedo_color = Color(0.95, 0.86, 0.55)

	for r in range(rows + 1):
		var z_pos := r * pitch
		var w := base_road_width + (avenue_bonus if r % avenue_every == 0 else 0.0)
		var length := (cols + 1) * pitch

		var line := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(length, 0.02, 0.20)
		line.mesh = box
		line.material_override = mark_mat
		line.position = Vector3(length * 0.5 - base_road_width * 0.5, 0.01, z_pos)
		parent.add_child(line)

		for step in range(cols * 2 + 1):
			var x_wp := step * (pitch * 0.5)
			lane_points.append(Vector3(x_wp, 0.25, z_pos + w * 0.25))

	for c in range(cols + 1):
		var x_pos := c * pitch
		var length := (rows + 1) * pitch

		var line := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.20, 0.02, length)
		line.mesh = box
		line.material_override = mark_mat
		line.position = Vector3(x_pos, 0.01, length * 0.5 - base_road_width * 0.5)
		parent.add_child(line)

func _build_block(parent: Node3D, center: Vector3, col: int, row: int) -> void:
	var block := Node3D.new()
	block.name = "Block_%d_%d" % [col, row]
	block.position = center
	parent.add_child(block)

	var curb := MeshInstance3D.new()
	var curb_mesh := BoxMesh.new()
	curb_mesh.size = Vector3(block_size, sidewalk_height, block_size)
	curb.mesh = curb_mesh
	var curb_mat := StandardMaterial3D.new()
	curb_mat.albedo_color = Color(0.46, 0.47, 0.50)
	curb.material_override = curb_mat
	curb.position.y = sidewalk_height * 0.5
	curb.create_trimesh_collision()
	block.add_child(curb)

	if rng.randf() < open_lot_chance:
		return

	var setback := 10.0
	var inner_size := maxf(24.0, block_size - setback * 2.0)

	if building_scenes.size() > 0:
		var scene := building_scenes[rng.randi() % building_scenes.size()]
		var inst := scene.instantiate()
		if inst is Node3D:
			inst.position = Vector3(0.0, sidewalk_height, 0.0)
			inst.rotation.y = (PI * 0.5) * rng.randi_range(0, 3)
			block.add_child(inst)
	else:
		var b_mesh_inst := MeshInstance3D.new()
		var b_mesh := BoxMesh.new()
		var bw := rng.randf_range(inner_size * 0.5, inner_size * 0.85)
		var bd := rng.randf_range(inner_size * 0.5, inner_size * 0.85)
		var bh := rng.randf_range(10.0, 36.0)
		b_mesh.size = Vector3(bw, bh, bd)
		b_mesh_inst.mesh = b_mesh

		var b_mat := StandardMaterial3D.new()
		b_mat.albedo_color = Color.from_hsv(rng.randf_range(0.04, 0.62), 0.20, rng.randf_range(0.50, 0.78))
		b_mesh_inst.material_override = b_mat
		b_mesh_inst.position = Vector3(0.0, sidewalk_height + bh * 0.5, 0.0)
		b_mesh_inst.create_trimesh_collision()
		block.add_child(b_mesh_inst)
