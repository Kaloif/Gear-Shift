extends Node3D
class_name TaxiBody
## Modelo visual del taxi. Separado del controlador para poder sustituirlo sin tocar la conduccion.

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
	_solid(self, Vector3(0, 0.70, 0), Vector3(1.98, 0.85, 4.0), Color("#d7a746"))
	_solid(self, Vector3(0, 1.14, -1.65), Vector3(1.90, 0.29, 1.45), Color("#e6b953"))
	_solid(self, Vector3(0, 1.10, -0.7), Vector3(1.97, 0.29, 0.78), Color("#172934"))
	_solid(self, Vector3(0, 1.97, 0.1), Vector3(1.99, 0.10, 1.58), Color("#24363d"))
	_solid(self, Vector3(-0.98, 1.62, -0.75), Vector3(0.09, 0.93, 0.10), Color("#26333c"))
	_solid(self, Vector3(0.98, 1.62, -0.75), Vector3(0.09, 0.93, 0.10), Color("#26333c"))
	_solid(self, Vector3(-0.96, 1.45, 0.7), Vector3(0.10, 0.99, 0.13), Color("#24363d"))
	_solid(self, Vector3(0.96, 1.45, 0.7), Vector3(0.10, 0.99, 0.13), Color("#24363d"))
	_solid(self, Vector3(-0.47, 0.84, 0.43), Vector3(0.57, 0.45, 0.60), Color("#395161"))
	_solid(self, Vector3(0.54, 0.84, 0.43), Vector3(0.57, 0.45, 0.60), Color("#395161"))
	_solid(self, Vector3(0, 0.61, -0.20), Vector3(0.31, 0.30, 1.50), Color("#253642"))
	_solid(self, Vector3(-0.43, 1.20, -0.73), Vector3(0.6, 0.23, 0.14), Color("#1b2b36"))

	var steering: MeshInstance3D = MeshInstance3D.new()
	var wheel: TorusMesh = TorusMesh.new()
	wheel.inner_radius = 0.20
	wheel.outer_radius = 0.25
	wheel.rings = 8
	wheel.ring_segments = 10
	steering.mesh = wheel
	steering.position = Vector3(-0.44, 1.30, -0.51)
	steering.rotation_degrees.x = 67.0
	var black: StandardMaterial3D = StandardMaterial3D.new()
	black.albedo_color = Color("#0b1b24")
	steering.material_override = black
	add_child(steering)
	_solid(self, Vector3(-0.44, 1.28, -0.52), Vector3(0.28, 0.05, 0.07), Color("#536873"))
	_solid(self, Vector3(0.53, 1.13, -0.53), Vector3(0.82, 0.39, 0.10), Color("#071722"))

	_solid(door, Vector3(0.0, 0.08, 0.48), Vector3(0.09, 0.65, 1.08), Color("#dfb34f"))
	_solid(door, Vector3(0.0, 0.58, 0.48), Vector3(0.045, 0.38, 1.08), Color("#84b6bb"))


func _build_dashboard() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.78, 0.49)
	gps_display.mesh = quad
	gps_display.position = Vector3(0.51, 1.30, -0.43)
	gps_display.rotation_degrees.x = 0.0
	var placeholder: StandardMaterial3D = StandardMaterial3D.new()
	placeholder.albedo_color = Color("#0b1c28")
	placeholder.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gps_display.material_override = placeholder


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
