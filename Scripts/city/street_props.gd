extends RefCounted
class_name StreetProps
## Generador ligero de mobiliario urbano low-poly PS1 sobre la acera.
## Coloca farolas, hidrantes, papeleras, bancos, buzones y marquesinas en el
## tramo central de cada borde para no interferir con esquinas ni escenarios.

const SIDEWALK_Y: float = 0.09
const EDGE_INSET: float = 9.35

static var _initialized: bool = false
static var _mat_iron: StandardMaterial3D
static var _mat_lamp_glow: StandardMaterial3D
static var _mat_hydrant: StandardMaterial3D
static var _mat_bin: StandardMaterial3D
static var _mat_mailbox: StandardMaterial3D
static var _mat_wood: StandardMaterial3D
static var _mat_news: StandardMaterial3D
static var _mat_shelter_glass: StandardMaterial3D

static var _mesh_lamp_post: CylinderMesh
static var _mesh_lamp_arm: BoxMesh
static var _mesh_lamp_head: BoxMesh
static var _mesh_lamp_bulb: BoxMesh
static var _mesh_hydrant_body: CylinderMesh
static var _mesh_hydrant_cap: CylinderMesh
static var _mesh_hydrant_nozzle: BoxMesh
static var _mesh_bin: CylinderMesh
static var _mesh_mailbox_body: BoxMesh
static var _mesh_mailbox_leg: BoxMesh
static var _mesh_bench_seat: BoxMesh
static var _mesh_bench_back: BoxMesh
static var _mesh_bench_leg: BoxMesh
static var _mesh_news_box: BoxMesh
static var _mesh_shelter_post: BoxMesh
static var _mesh_shelter_roof: BoxMesh
static var _mesh_shelter_back: BoxMesh


static func populate(parent: Node3D, rng: RandomNumberGenerator, is_park: bool) -> void:
	_ensure_resources()
	# 2 farolas en bordes opuestos (norte/sur o este/oeste), siempre en zona segura.
	var ns_lamps: bool = rng.randf() < 0.5
	if ns_lamps:
		_add_lamp(parent, Vector3(-2.6, SIDEWALK_Y, -EDGE_INSET), PI)
		_add_lamp(parent, Vector3(2.6, SIDEWALK_Y, EDGE_INSET), 0.0)
	else:
		_add_lamp(parent, Vector3(EDGE_INSET, SIDEWALK_Y, -2.6), PI * 0.5)
		_add_lamp(parent, Vector3(-EDGE_INSET, SIDEWALK_Y, 2.6), -PI * 0.5)

	# Recorrer los 4 lados de la manzana y añadir 1-2 props variados.
	var shelter_placed: bool = false
	for side: int in range(4):
		var roll: float = rng.randf()
		var along: float = rng.randf_range(-4.2, 4.2)
		var pos: Vector3 = _side_pos(side, along)
		var yaw: float = _side_yaw(side)
		if is_park:
			if roll < 0.55:
				_add_bench(parent, pos, yaw)
			elif roll < 0.8:
				_add_trash_bin(parent, pos)
			continue
		if not shelter_placed and roll < 0.16:
			_add_bus_shelter(parent, _side_pos(side, 0.0), yaw)
			shelter_placed = true
		elif roll < 0.36:
			_add_hydrant(parent, pos)
		elif roll < 0.56:
			_add_trash_bin(parent, pos)
			if rng.randf() < 0.5:
				_add_news_box(parent, _side_pos(side, clampf(along + 1.0, -4.6, 4.6)), yaw)
		elif roll < 0.74:
			_add_mailbox(parent, pos, yaw)
		elif roll < 0.90:
			_add_bench(parent, pos, yaw)


static func _side_pos(side: int, along: float) -> Vector3:
	match side:
		0:
			return Vector3(along, SIDEWALK_Y, EDGE_INSET)
		1:
			return Vector3(along, SIDEWALK_Y, -EDGE_INSET)
		2:
			return Vector3(EDGE_INSET, SIDEWALK_Y, along)
		_:
			return Vector3(-EDGE_INSET, SIDEWALK_Y, along)


static func _side_yaw(side: int) -> float:
	match side:
		0:
			return 0.0
		1:
			return PI
		2:
			return PI * 0.5
		_:
			return -PI * 0.5


static func _add_lamp(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	_part(root, _mesh_lamp_post, _mat_iron, Vector3(0.0, 2.3, 0.0))
	_part(root, _mesh_lamp_arm, _mat_iron, Vector3(0.0, 4.55, 0.5))
	_part(root, _mesh_lamp_head, _mat_iron, Vector3(0.0, 4.52, 0.95))
	_part(root, _mesh_lamp_bulb, _mat_lamp_glow, Vector3(0.0, 4.42, 0.95))


static func _add_hydrant(parent: Node3D, pos: Vector3) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	parent.add_child(root)
	_part(root, _mesh_hydrant_body, _mat_hydrant, Vector3(0.0, 0.36, 0.0))
	_part(root, _mesh_hydrant_cap, _mat_hydrant, Vector3(0.0, 0.75, 0.0))
	_part(root, _mesh_hydrant_nozzle, _mat_hydrant, Vector3(0.0, 0.52, 0.0))


static func _add_trash_bin(parent: Node3D, pos: Vector3) -> void:
	_part(parent, _mesh_bin, _mat_bin, pos + Vector3(0.0, 0.42, 0.0))


static func _add_mailbox(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	_part(root, _mesh_mailbox_leg, _mat_iron, Vector3(-0.18, 0.2, 0.0))
	_part(root, _mesh_mailbox_leg, _mat_iron, Vector3(0.18, 0.2, 0.0))
	_part(root, _mesh_mailbox_body, _mat_mailbox, Vector3(0.0, 0.78, 0.0))


static func _add_news_box(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var item: MeshInstance3D = _part(parent, _mesh_news_box, _mat_news, pos + Vector3(0.0, 0.48, 0.0))
	item.rotation.y = yaw


static func _add_bench(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	_part(root, _mesh_bench_leg, _mat_iron, Vector3(-0.68, 0.22, 0.0))
	_part(root, _mesh_bench_leg, _mat_iron, Vector3(0.68, 0.22, 0.0))
	_part(root, _mesh_bench_seat, _mat_wood, Vector3(0.0, 0.44, 0.0))
	_part(root, _mesh_bench_back, _mat_wood, Vector3(0.0, 0.72, -0.24))


static func _add_bus_shelter(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	_part(root, _mesh_shelter_post, _mat_iron, Vector3(-1.35, 1.15, -0.45))
	_part(root, _mesh_shelter_post, _mat_iron, Vector3(1.35, 1.15, -0.45))
	_part(root, _mesh_shelter_roof, _mat_iron, Vector3(0.0, 2.34, 0.0))
	_part(root, _mesh_shelter_back, _mat_shelter_glass, Vector3(0.0, 1.2, -0.46))
	_part(root, _mesh_bench_seat, _mat_wood, Vector3(0.0, 0.45, -0.18))


static func _part(parent: Node3D, mesh: Mesh, mat: StandardMaterial3D, pos: Vector3) -> MeshInstance3D:
	var item: MeshInstance3D = MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	item.position = pos
	parent.add_child(item)
	return item


static func _make_mat(color: Color, unshaded: bool = false, alpha: float = 1.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.roughness = 0.92
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if unshaded else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func _ensure_resources() -> void:
	if _initialized:
		return
	_initialized = true
	_mat_iron = _make_mat(Color("#243038"))
	_mat_lamp_glow = _make_mat(Color("#ffe9a6"), true)
	_mat_hydrant = _make_mat(Color("#c93832"))
	_mat_bin = _make_mat(Color("#2f4a3f"))
	_mat_mailbox = _make_mat(Color("#2c5385"))
	_mat_wood = _make_mat(Color("#8c5e3c"))
	_mat_news = _make_mat(Color("#d9a938"))
	_mat_shelter_glass = _make_mat(Color("#6b95a6"), false, 0.35)

	_mesh_lamp_post = CylinderMesh.new()
	_mesh_lamp_post.top_radius = 0.07
	_mesh_lamp_post.bottom_radius = 0.1
	_mesh_lamp_post.height = 4.6
	_mesh_lamp_post.radial_segments = 6
	_mesh_lamp_post.rings = 1

	_mesh_lamp_arm = BoxMesh.new()
	_mesh_lamp_arm.size = Vector3(0.09, 0.09, 1.05)

	_mesh_lamp_head = BoxMesh.new()
	_mesh_lamp_head.size = Vector3(0.32, 0.12, 0.42)

	_mesh_lamp_bulb = BoxMesh.new()
	_mesh_lamp_bulb.size = Vector3(0.24, 0.08, 0.32)

	_mesh_hydrant_body = CylinderMesh.new()
	_mesh_hydrant_body.top_radius = 0.14
	_mesh_hydrant_body.bottom_radius = 0.16
	_mesh_hydrant_body.height = 0.72
	_mesh_hydrant_body.radial_segments = 8
	_mesh_hydrant_body.rings = 1

	_mesh_hydrant_cap = CylinderMesh.new()
	_mesh_hydrant_cap.top_radius = 0.08
	_mesh_hydrant_cap.bottom_radius = 0.16
	_mesh_hydrant_cap.height = 0.14
	_mesh_hydrant_cap.radial_segments = 8
	_mesh_hydrant_cap.rings = 1

	_mesh_hydrant_nozzle = BoxMesh.new()
	_mesh_hydrant_nozzle.size = Vector3(0.38, 0.12, 0.12)

	_mesh_bin = CylinderMesh.new()
	_mesh_bin.top_radius = 0.24
	_mesh_bin.bottom_radius = 0.2
	_mesh_bin.height = 0.84
	_mesh_bin.radial_segments = 8
	_mesh_bin.rings = 1

	_mesh_mailbox_body = BoxMesh.new()
	_mesh_mailbox_body.size = Vector3(0.48, 0.76, 0.42)

	_mesh_mailbox_leg = BoxMesh.new()
	_mesh_mailbox_leg.size = Vector3(0.07, 0.4, 0.07)

	_mesh_bench_seat = BoxMesh.new()
	_mesh_bench_seat.size = Vector3(1.65, 0.1, 0.5)

	_mesh_bench_back = BoxMesh.new()
	_mesh_bench_back.size = Vector3(1.65, 0.38, 0.08)

	_mesh_bench_leg = BoxMesh.new()
	_mesh_bench_leg.size = Vector3(0.1, 0.44, 0.44)

	_mesh_news_box = BoxMesh.new()
	_mesh_news_box.size = Vector3(0.46, 0.96, 0.4)

	_mesh_shelter_post = BoxMesh.new()
	_mesh_shelter_post.size = Vector3(0.1, 2.3, 0.1)

	_mesh_shelter_roof = BoxMesh.new()
	_mesh_shelter_roof.size = Vector3(2.95, 0.12, 1.25)

	_mesh_shelter_back = BoxMesh.new()
	_mesh_shelter_back.size = Vector3(2.65, 1.9, 0.06)
