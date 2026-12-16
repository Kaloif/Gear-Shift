extends Node3D
class_name TaxiBody
## Modelo visual del taxi. Separado del controlador para poder sustituirlo sin tocar la conduccion.

const BODY_COLOR: Color = Color("#d7a746")
const BODY_LIGHT: Color = Color("#e6b953")
const TRIM_DARK: Color = Color("#24363d")
const CABIN_DARK: Color = Color("#1b2b36")
const DASH_DARK: Color = Color("#1d2f39")
const INTERIOR_MID: Color = Color("#2f4652")
const INTERIOR_LIGHT: Color = Color("#3d5966")
const DOOR_LOWER: Color = Color("#162832")
const CHROME: Color = Color("#8fa9b4")
const GLASS_COLOR: Color = Color(0.45, 0.72, 0.84, 0.26)

@onready var door: Node3D = $PassengerDoorPivot
@onready var gps_display: MeshInstance3D = $Dashboard/GPSDisplay


func _ready() -> void:
	_build_body()
	_build_dashboard()


func set_gps_texture(texture: Texture2D) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = texture
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	gps_display.material_override = material


func _build_body() -> void:
	# Carroceria ancha y larga, con capo, parachoques, faros, faldones y ruedas.
	_solid(self, Vector3(0, 0.68, 0), Vector3(2.30, 0.82, 4.50), BODY_COLOR)
	_solid(self, Vector3(0, 1.13, -1.62), Vector3(2.16, 0.20, 1.55), BODY_LIGHT)
	_solid(self, Vector3(0, 1.25, -1.02), Vector3(2.08, 0.10, 0.32), BODY_COLOR)
	_solid(self, Vector3(0, 0.52, -2.31), Vector3(2.34, 0.20, 0.16), TRIM_DARK)
	_solid(self, Vector3(0, 0.52, 2.31), Vector3(2.34, 0.20, 0.16), TRIM_DARK)
	_solid(self, Vector3(0, 0.86, -2.27), Vector3(1.10, 0.22, 0.08), CABIN_DARK)
	_solid(self, Vector3(-0.78, 0.88, -2.27), Vector3(0.30, 0.18, 0.08), Color("#f5e6a8"))
	_solid(self, Vector3(0.78, 0.88, -2.27), Vector3(0.30, 0.18, 0.08), Color("#f5e6a8"))

	for side: float in [-1.0, 1.0]:
		# Faldones, pasos de rueda y espejos exteriores.
		_solid(self, Vector3(side * 1.12, 0.86, -1.48), Vector3(0.22, 0.34, 1.25), BODY_LIGHT)
		_solid(self, Vector3(side * 1.12, 0.82, 1.52), Vector3(0.22, 0.30, 1.15), BODY_LIGHT)
		_solid(self, Vector3(side * 1.28, 1.47, -0.72), Vector3(0.22, 0.14, 0.16), BODY_LIGHT)
		_solid(self, Vector3(side * 1.28, 1.47, -0.635), Vector3(0.15, 0.09, 0.015), Color("#8fb6c4"))
		# Pilar B y marco superior de las ventanillas.
		_solid(self, Vector3(side * 1.11, 1.66, 0.64), Vector3(0.07, 0.46, 0.12), CABIN_DARK)
		_solid(self, Vector3(side * 1.09, 1.90, 0.04), Vector3(0.11, 0.09, 1.84), CABIN_DARK)
		if side < 0.0:
			# Lado del conductor: puerta fija con panel interior y cristal.
			_build_driver_door()
		else:
			# Lado del copiloto: el pivot movil lleva la puerta.
			_build_passenger_door()

	# Techo exterior, forro interior y piso de la cabina.
	_solid(self, Vector3(0, 2.01, 0.08), Vector3(2.30, 0.12, 1.98), BODY_LIGHT)
	_solid(self, Vector3(0, 1.94, 0.10), Vector3(2.12, 0.035, 1.82), Color("#22343e"))
	_solid(self, Vector3(0, 1.095, 0.15), Vector3(2.14, 0.04, 1.70), DOOR_LOWER)

	# Marco delantero: pilares A inclinados y cabecera. Sin cristal delantero.
	var left_pillar: MeshInstance3D = _solid(self, Vector3(-1.06, 1.63, -0.84),
		Vector3(0.14, 0.72, 0.16), CABIN_DARK)
	left_pillar.rotation_degrees.x = -16.0
	var right_pillar: MeshInstance3D = _solid(self, Vector3(1.06, 1.63, -0.84),
		Vector3(0.14, 0.72, 0.16), CABIN_DARK)
	right_pillar.rotation_degrees.x = -16.0
	_solid(self, Vector3(0, 1.93, -0.80), Vector3(2.12, 0.10, 0.14), CABIN_DARK)
	_solid(self, Vector3(0, 1.28, -0.96), Vector3(2.18, 0.08, 0.22), TRIM_DARK)

	# Viseras y retrovisor interior junto a la cabecera.
	_solid(self, Vector3(-0.56, 1.89, -0.68), Vector3(0.62, 0.045, 0.20), INTERIOR_MID)
	_solid(self, Vector3(0.56, 1.89, -0.68), Vector3(0.62, 0.045, 0.20), INTERIOR_MID)
	_solid(self, Vector3(0, 1.88, -0.75), Vector3(0.05, 0.13, 0.05), CABIN_DARK)
	_solid(self, Vector3(0, 1.80, -0.71), Vector3(0.56, 0.18, 0.05), CABIN_DARK)
	_solid(self, Vector3(0, 1.80, -0.682), Vector3(0.47, 0.115, 0.012), Color("#8fb0bd"))

	_build_wheels()


func _build_driver_door() -> void:
	# Exterior de la puerta izquierda.
	_solid(self, Vector3(-1.15, 0.90, 0.12), Vector3(0.08, 1.04, 1.72), BODY_COLOR)
	_solid(self, Vector3(-1.195, 0.80, 0.70), Vector3(0.03, 0.12, 0.22), Color("#172934"))

	# Panel interior de la puerta, a la vista del conductor.
	_solid(self, Vector3(-1.085, 0.80, 0.12), Vector3(0.05, 0.62, 1.68), CABIN_DARK)
	_solid(self, Vector3(-1.085, 1.24, 0.12), Vector3(0.05, 0.32, 1.68), INTERIOR_MID)
	_solid(self, Vector3(-1.07, 1.17, 0.12), Vector3(0.03, 0.025, 1.60), INTERIOR_LIGHT)
	# Reposabrazos, manilla interior y botonera.
	_solid(self, Vector3(-1.02, 1.17, 0.30), Vector3(0.14, 0.09, 0.62), DOOR_LOWER)
	_solid(self, Vector3(-0.995, 1.34, -0.10), Vector3(0.07, 0.05, 0.26), CHROME)
	_solid(self, Vector3(-0.995, 1.285, 0.10), Vector3(0.05, 0.025, 0.18), Color("#0b1b24"))
	# Marco y cristal de la ventanilla izquierda.
	_solid(self, Vector3(-1.075, 1.425, 0.10), Vector3(0.15, 0.07, 1.78), INTERIOR_MID)
	_solid(self, Vector3(-0.995, 1.46, 0.10), Vector3(0.025, 0.02, 1.68), CHROME)
	_glass_box(self, Vector3(-1.11, 1.66, -0.10), Vector3(0.035, 0.42, 1.48), GLASS_COLOR)
	var shine: MeshInstance3D = _glass_box(self, Vector3(-1.087, 1.72, -0.40),
		Vector3(0.004, 0.025, 0.58), Color(0.86, 0.96, 1.0, 0.20))
	shine.rotation_degrees.x = -28.0
	var shine_b: MeshInstance3D = _glass_box(self, Vector3(-1.087, 1.69, -0.25),
		Vector3(0.004, 0.014, 0.50), Color(0.86, 0.96, 1.0, 0.14))
	shine_b.rotation_degrees.x = -28.0
	# Detalle vertical del marco delantero de la ventanilla.
	_solid(self, Vector3(-1.075, 1.68, -0.82), Vector3(0.10, 0.46, 0.07), CABIN_DARK)


func _build_passenger_door() -> void:
	_solid(door, Vector3(0.0, 0.08, 0.12), Vector3(0.09, 1.00, 1.72), BODY_COLOR)
	_solid(door, Vector3(-0.055, 0.03, 0.12), Vector3(0.03, 0.82, 1.62), INTERIOR_MID)
	_solid(door, Vector3(-0.045, 0.44, 0.12), Vector3(0.04, 0.07, 1.62), INTERIOR_MID)
	_solid(door, Vector3(0.0, 0.44, 0.90), Vector3(0.10, 0.07, 1.60), INTERIOR_MID)
	_glass_box(door, Vector3(-0.04, 0.83, -0.10), Vector3(0.035, 0.42, 1.48), GLASS_COLOR)
	var shine: MeshInstance3D = _glass_box(door, Vector3(-0.017, 0.89, -0.40),
		Vector3(0.004, 0.025, 0.58), Color(0.86, 0.96, 1.0, 0.20))
	shine.rotation_degrees.x = -28.0
	_solid(door, Vector3(0.06, 0.27, 0.70), Vector3(0.04, 0.10, 0.20), Color("#172934"))
	_solid(door, Vector3(-0.08, 0.50, -0.10), Vector3(0.06, 0.05, 0.24), CHROME)


func _build_wheels() -> void:
	var rubber: StandardMaterial3D = StandardMaterial3D.new()
	rubber.albedo_color = Color("#0d1a22")
	rubber.roughness = 0.9
	for side: float in [-1.0, 1.0]:
		for wheel_z: float in [-1.45, 1.45]:
			var wheel: MeshInstance3D = MeshInstance3D.new()
			var mesh: CylinderMesh = CylinderMesh.new()
			mesh.top_radius = 0.36
			mesh.bottom_radius = 0.36
			mesh.height = 0.24
			mesh.radial_segments = 10
			mesh.rings = 1
			wheel.mesh = mesh
			wheel.position = Vector3(side * 1.18, 0.38, wheel_z)
			wheel.rotation_degrees.z = 90.0
			wheel.material_override = rubber
			add_child(wheel)


func _build_dashboard() -> void:
	# Salpicadero ancho con parte superior acolchada.
	_solid(self, Vector3(0, 1.23, -0.74), Vector3(2.16, 0.34, 0.52), DASH_DARK)
	_solid(self, Vector3(0, 1.415, -0.74), Vector3(2.14, 0.05, 0.50), Color("#2c4450"))
	_solid(self, Vector3(0, 1.44, -0.94), Vector3(1.86, 0.015, 0.10), Color("#0e1c24"))
	_solid(self, Vector3(0, 1.07, -0.475), Vector3(2.08, 0.10, 0.03), Color("#15252e"))

	# Capilla y esferas del cuadro de instrumentos.
	_solid(self, Vector3(-0.44, 1.495, -0.61), Vector3(0.66, 0.06, 0.34), Color("#182a33"))
	_solid(self, Vector3(-0.44, 1.405, -0.448), Vector3(0.58, 0.20, 0.03), Color("#07141c"))
	_build_gauge(Vector3(-0.578, 1.405, -0.428), -0.55, Color("#87edb7"))
	_build_gauge(Vector3(-0.302, 1.405, -0.428), 0.40, Color("#f8d58a"))
	_flat_box(self, Vector3(-0.49, 1.335, -0.430), Vector3(0.055, 0.018, 0.01), Color("#3f8f73"))
	_flat_box(self, Vector3(-0.39, 1.335, -0.430), Vector3(0.055, 0.018, 0.01), Color("#9a7a45"))

	# Consola central: rejillas, radio y mandos.
	_solid(self, Vector3(0.10, 1.21, -0.475), Vector3(0.40, 0.34, 0.05), Color("#14252e"))
	for vent_x: float in [-0.01, 0.21]:
		_solid(self, Vector3(vent_x, 1.315, -0.446), Vector3(0.14, 0.055, 0.025), Color("#07141c"))
		_solid(self, Vector3(vent_x, 1.315, -0.432), Vector3(0.11, 0.012, 0.008), INTERIOR_LIGHT)
	_solid(self, Vector3(0.10, 1.205, -0.445), Vector3(0.24, 0.095, 0.03), Color("#061119"))
	_flat_box(self, Vector3(0.10, 1.215, -0.428), Vector3(0.12, 0.038, 0.008), Color("#87edb7"))
	_solid(self, Vector3(0.02, 1.115, -0.445), Vector3(0.07, 0.05, 0.03), Color("#0b1b24"))
	_solid(self, Vector3(0.18, 1.115, -0.445), Vector3(0.07, 0.05, 0.03), Color("#0b1b24"))

	# Guantera y remate del lado del copiloto.
	_solid(self, Vector3(0.71, 1.16, -0.468), Vector3(0.48, 0.13, 0.025), Color("#172a33"))
	_solid(self, Vector3(0.71, 1.205, -0.452), Vector3(0.14, 0.025, 0.02), CHROME)

	# Consola inferior con palanca de cambios.
	_solid(self, Vector3(0.06, 1.00, -0.32), Vector3(0.36, 0.26, 0.90), Color("#13242e"))
	_solid(self, Vector3(0.08, 1.145, -0.20), Vector3(0.06, 0.18, 0.06), Color("#536873"))
	_solid(self, Vector3(0.08, 1.25, -0.20), Vector3(0.13, 0.075, 0.13), Color("#0b1b24"))

	# Pantalla del GPS con bisel.
	_solid(self, Vector3(0.58, 1.35, -0.455), Vector3(0.76, 0.50, 0.06), Color("#0e1b23"))
	_solid(self, Vector3(0.58, 1.08, -0.455), Vector3(0.22, 0.10, 0.07), Color("#0e1b23"))
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.66, 0.4125)
	gps_display.mesh = quad
	gps_display.position = Vector3(0.58, 1.35, -0.420)
	gps_display.rotation_degrees.x = 0.0
	var placeholder: StandardMaterial3D = StandardMaterial3D.new()
	placeholder.albedo_color = Color("#0b1c28")
	placeholder.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gps_display.material_override = placeholder

	_build_steering_wheel()


func _build_gauge(center: Vector3, needle_angle: float, needle_color: Color) -> void:
	var face: MeshInstance3D = MeshInstance3D.new()
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 0.072
	disc.bottom_radius = 0.072
	disc.height = 0.012
	disc.radial_segments = 14
	disc.rings = 1
	face.mesh = disc
	face.position = center
	face.rotation_degrees.x = 90.0
	var face_material: StandardMaterial3D = StandardMaterial3D.new()
	face_material.albedo_color = Color("#102832")
	face_material.roughness = 0.7
	face.material_override = face_material
	add_child(face)

	var rim: MeshInstance3D = MeshInstance3D.new()
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.070
	ring.outer_radius = 0.084
	ring.rings = 14
	ring.ring_segments = 8
	rim.mesh = ring
	rim.position = center + Vector3(0.0, 0.0, 0.006)
	rim.rotation_degrees.x = 90.0
	var rim_material: StandardMaterial3D = StandardMaterial3D.new()
	rim_material.albedo_color = CHROME
	rim_material.roughness = 0.45
	rim.material_override = rim_material
	add_child(rim)

	var pivot: Node3D = Node3D.new()
	pivot.position = center + Vector3(0.0, 0.0, 0.014)
	pivot.rotation_degrees.z = rad_to_deg(needle_angle)
	add_child(pivot)
	_flat_box(pivot, Vector3(0.0, 0.030, 0.0), Vector3(0.011, 0.060, 0.006), needle_color)
	_flat_box(pivot, Vector3(0.0, 0.0, 0.004), Vector3(0.024, 0.024, 0.008), CABIN_DARK)


func _build_steering_wheel() -> void:
	var rig: Node3D = Node3D.new()
	rig.position = Vector3(-0.44, 1.29, -0.46)
	rig.rotation_degrees.x = 68.0
	add_child(rig)

	var rim: MeshInstance3D = MeshInstance3D.new()
	var wheel: TorusMesh = TorusMesh.new()
	wheel.inner_radius = 0.205
	wheel.outer_radius = 0.255
	wheel.rings = 12
	wheel.ring_segments = 16
	rim.mesh = wheel
	var rim_material: StandardMaterial3D = StandardMaterial3D.new()
	rim_material.albedo_color = Color("#0b1b24")
	rim_material.roughness = 0.85
	rim.material_override = rim_material
	rig.add_child(rim)

	# Columna, buje y radios.
	var column: MeshInstance3D = MeshInstance3D.new()
	var column_mesh: CylinderMesh = CylinderMesh.new()
	column_mesh.top_radius = 0.045
	column_mesh.bottom_radius = 0.055
	column_mesh.height = 0.30
	column_mesh.radial_segments = 8
	column.mesh = column_mesh
	column.position = Vector3(0.0, -0.14, 0.0)
	var column_material: StandardMaterial3D = StandardMaterial3D.new()
	column_material.albedo_color = Color("#2a404b")
	column_material.roughness = 0.8
	column.material_override = column_material
	rig.add_child(column)

	var hub: MeshInstance3D = MeshInstance3D.new()
	var hub_mesh: CylinderMesh = CylinderMesh.new()
	hub_mesh.top_radius = 0.075
	hub_mesh.bottom_radius = 0.085
	hub_mesh.height = 0.055
	hub_mesh.radial_segments = 12
	hub.mesh = hub_mesh
	var hub_material: StandardMaterial3D = StandardMaterial3D.new()
	hub_material.albedo_color = Color("#253b45")
	hub_material.roughness = 0.75
	hub.material_override = hub_material
	rig.add_child(hub)

	_solid(rig, Vector3(-0.125, 0.0, 0.0), Vector3(0.21, 0.038, 0.06), Color("#2a404b"))
	_solid(rig, Vector3(0.125, 0.0, 0.0), Vector3(0.21, 0.038, 0.06), Color("#2a404b"))
	_solid(rig, Vector3(0.0, 0.0, 0.125), Vector3(0.06, 0.038, 0.20), Color("#2a404b"))
	_flat_box(rig, Vector3(0.0, 0.032, 0.0), Vector3(0.055, 0.012, 0.045), Color("#d7a746"))

	# Palancas de intermitentes y limpiaparabrisas.
	_solid(rig, Vector3(-0.19, -0.055, 0.0), Vector3(0.18, 0.025, 0.025), Color("#304752"))
	_solid(rig, Vector3(0.19, -0.055, 0.0), Vector3(0.18, 0.025, 0.025), Color("#304752"))


func _glass_box(parent: Node3D, p: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var item: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	item.position = p
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	item.material_override = material
	parent.add_child(item)
	return item


func _flat_box(parent: Node3D, p: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var item: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	item.position = p
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	item.material_override = material
	parent.add_child(item)
	return item


func _solid(parent: Node3D, p: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var item: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	item.position = p
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	item.material_override = material
	parent.add_child(item)
	return item
