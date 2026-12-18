extends Node3D
class_name RoadScenario
## Escenario urbano que obliga a reducir a primera: semaforo, senal de ALTO o peatones.
## Se construye por codigo, igual que el marcador de destino, para no depender de arte externo.

enum Kind {
	RED_LIGHT,
	STOP_SIGN,
	PEDESTRIAN
}

const TRAFFIC_LIGHT_OFFSET: Vector3 = Vector3(5.5, 0.0, -5.5)
const STOP_SIGN_OFFSET: Vector3 = Vector3(5.5, 0.0, 7.6)
const POLE_HEIGHT: float = 2.9
const STOP_LINE_Z: float = 7.8
const ZEBRA_Z: float = 6.1
const ZEBRA_LENGTH: float = 2.2
const PEDESTRIAN_WALK_START: float = 5.4
const PEDESTRIAN_WALK_TIME: float = 2.6

var kind: Kind = Kind.RED_LIGHT
var walker: Node3D = null
var red_lens: MeshInstance3D = null
var green_lens: MeshInstance3D = null
var red_on: StandardMaterial3D = null
var red_off: StandardMaterial3D = null
var green_on: StandardMaterial3D = null
var green_off: StandardMaterial3D = null
var crossing_started: bool = false


func setup(new_kind: Kind) -> void:
	kind = new_kind
	_build_stop_line()
	match kind:
		Kind.RED_LIGHT:
			_build_traffic_light()
		Kind.STOP_SIGN:
			_build_stop_sign()
		Kind.PEDESTRIAN:
			_build_crossing()


## Pone el semaforo en verde cuando el taxi ya puede seguir.
func turn_green() -> void:
	if kind != Kind.RED_LIGHT:
		return
	if red_lens != null:
		red_lens.material_override = red_off
	if green_lens != null:
		green_lens.material_override = green_on


## Lanza al peaton cuando el taxi se ha detenido por completo.
func start_crossing() -> void:
	if kind != Kind.PEDESTRIAN or crossing_started or walker == null:
		return
	crossing_started = true
	var walk: Tween = create_tween()
	walk.set_trans(Tween.TRANS_SINE)
	walk.tween_property(walker, "position:x",
		-PEDESTRIAN_WALK_START, PEDESTRIAN_WALK_TIME)
	var bob: Tween = create_tween()
	bob.set_loops(9)
	bob.tween_property(walker, "position:y", 0.17, 0.15)
	bob.tween_property(walker, "position:y", 0.05, 0.15)
	walk.finished.connect(_stop_walk.bind(bob))


func _stop_walk(bob: Tween) -> void:
	if bob.is_valid():
		bob.kill()
	if walker != null:
		walker.position.y = 0.05


func _build_stop_line() -> void:
	var paint: StandardMaterial3D = _flat(Color("#e6ece4"))
	_box(self, Vector3(0, 0.065, STOP_LINE_Z), Vector3(8.4, 0.02, 0.4), paint)


func _build_traffic_light() -> void:
	_box(self, TRAFFIC_LIGHT_OFFSET + Vector3(0, POLE_HEIGHT * 0.5, 0),
		Vector3(0.16, POLE_HEIGHT, 0.16), _flat(Color("#2f3d45")))
	_box(self, TRAFFIC_LIGHT_OFFSET + Vector3(0, POLE_HEIGHT, 0),
		Vector3(0.66, 1.5, 0.36), _flat(Color("#1d2a31")))
	red_on = _flat(Color("#ff5150"), 2.2)
	red_off = _flat(Color("#57262a"))
	green_on = _flat(Color("#5cf08c"), 2.2)
	green_off = _flat(Color("#1f3b2b"))
	red_lens = _box(self, TRAFFIC_LIGHT_OFFSET + Vector3(0, POLE_HEIGHT + 0.47, 0.2),
		Vector3(0.36, 0.36, 0.06), red_on)
	_box(self, TRAFFIC_LIGHT_OFFSET + Vector3(0, POLE_HEIGHT, 0.2),
		Vector3(0.36, 0.36, 0.06), _flat(Color("#553d22")))
	green_lens = _box(self, TRAFFIC_LIGHT_OFFSET + Vector3(0, POLE_HEIGHT - 0.47, 0.2),
		Vector3(0.36, 0.36, 0.06), green_off)


func _build_stop_sign() -> void:
	_box(self, STOP_SIGN_OFFSET + Vector3(0, 1.25, 0),
		Vector3(0.13, 2.5, 0.13), _flat(Color("#39474e")))
	var sign_mesh: MeshInstance3D = MeshInstance3D.new()
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 0.44
	disc.bottom_radius = 0.44
	disc.height = 0.07
	disc.radial_segments = 8
	disc.rings = 1
	sign_mesh.mesh = disc
	sign_mesh.position = STOP_SIGN_OFFSET + Vector3(0, 2.42, 0)
	sign_mesh.rotation_degrees.x = 90.0
	sign_mesh.material_override = _flat(Color("#d24a44"))
	add_child(sign_mesh)
	var rim: MeshInstance3D = MeshInstance3D.new()
	var rim_mesh: CylinderMesh = CylinderMesh.new()
	rim_mesh.top_radius = 0.49
	rim_mesh.bottom_radius = 0.49
	rim_mesh.height = 0.05
	rim_mesh.radial_segments = 8
	rim_mesh.rings = 1
	rim.mesh = rim_mesh
	rim.position = STOP_SIGN_OFFSET + Vector3(0, 2.42, -0.02)
	rim.rotation_degrees.x = 90.0
	rim.material_override = _flat(Color("#e9efe8"))
	add_child(rim)
	var label: Label3D = Label3D.new()
	label.text = "ALTO"
	label.font_size = 30
	label.pixel_size = 0.006
	label.modulate = Color("#ffffff")
	label.position = STOP_SIGN_OFFSET + Vector3(0, 2.42, 0.06)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)


func _build_crossing() -> void:
	var paint: StandardMaterial3D = _flat(Color("#e6ece4"))
	for index: int in range(6):
		var x: float = -3.3 + float(index) * 1.32
		_box(self, Vector3(x, 0.065, ZEBRA_Z), Vector3(0.6, 0.02, ZEBRA_LENGTH), paint)
	walker = Node3D.new()
	walker.name = "Peaton"
	walker.position = Vector3(PEDESTRIAN_WALK_START, 0.05, ZEBRA_Z)
	add_child(walker)
	_build_pedestrian(walker)


func _build_pedestrian(parent: Node3D) -> void:
	var skin: StandardMaterial3D = _flat(Color("#e6b58f"))
	var jacket: StandardMaterial3D = _flat(Color("#e3cd4a"))
	var trousers: StandardMaterial3D = _flat(Color("#2f4a6b"))
	_box(parent, Vector3(0, 1.07, 0), Vector3(0.36, 0.66, 0.26), jacket)
	_box(parent, Vector3(0, 1.56, 0), Vector3(0.3, 0.3, 0.3), skin)
	_box(parent, Vector3(-0.22, 1.05, 0), Vector3(0.1, 0.5, 0.12), jacket)
	_box(parent, Vector3(0.22, 1.05, 0), Vector3(0.1, 0.5, 0.12), jacket)
	_box(parent, Vector3(-0.09, 0.44, 0), Vector3(0.15, 0.62, 0.18), trousers)
	_box(parent, Vector3(0.09, 0.44, 0), Vector3(0.15, 0.62, 0.18), trousers)


func _flat(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material


func _box(parent: Node3D, at: Vector3, dimensions: Vector3,
		material: StandardMaterial3D) -> MeshInstance3D:
	var item: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	item.position = at
	item.material_override = material
	parent.add_child(item)
	return item
