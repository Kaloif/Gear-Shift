extends Node3D
class_name TaxiBody
## La geometría está en CharacterModel.tscn. Este script sólo anima sus nodos.

@onready var door: Node3D = $PassengerDoorPivot
@onready var gps_display: MeshInstance3D = $Dashboard/GPSDisplay
@onready var needle: Node3D = $Dashboard/RPMDial/RPMNeedlePivot
@onready var gear_label: Label3D = $Dashboard/GearNumber
@onready var lever: Node3D = $Cabin/CenterConsole/GearLeverPivot
@onready var grip: Marker3D = $Cabin/CenterConsole/GearLeverPivot/Grip
@onready var mirror_passenger: MeshInstance3D = $Cabin/MirrorRig/MirrorPassenger
@onready var wheel: Node3D = $Cabin/SteeringWheel
@onready var left_arm: Node3D = $Cabin/DriverRig/LeftArm
@onready var right_arm: Node3D = $Cabin/DriverRig/RightArm

# Posiciones H: primera/segunda, tercera/cuarta, quinta.
const GEAR_POSES: Array[Vector3] = [Vector3.ZERO, Vector3(-15, 0, 15), Vector3(15, 0, 15), Vector3(-15, 0, 0), Vector3(15, 0, 0), Vector3(-15, 0, -15)]
var _gear: int = 1
var _rpm: float = 850.0
var _shown_rpm: float = 850.0
var _shifting: bool = false
var _blend: float = 0.0
var _release_time: float = 0.0
var _steer: float = 0.0

func _ready() -> void:
	reset_visuals()

func _process(delta: float) -> void:
	_release_time = maxf(0.0, _release_time - delta)
	var reaching: bool = _shifting or _release_time > 0.0
	_blend = move_toward(_blend, 1.0 if reaching else 0.0, delta * 5.0)
	_shown_rpm = lerpf(_shown_rpm, _rpm, minf(1.0, delta * 14.0))
	needle.rotation_degrees.z = 225.0 - clampf(_shown_rpm / 7000.0, 0.0, 1.0) * 270.0
	# La palanca se lleva al punto muerto durante la prueba y se encaja al ganar.
	var pose: Vector3 = Vector3.ZERO if _shifting else GEAR_POSES[_gear]
	lever.rotation_degrees = lever.rotation_degrees.lerp(pose, minf(1.0, delta * 14.0))
	wheel.rotation_degrees.z = lerpf(wheel.rotation_degrees.z, _steer * 36.0, minf(1.0, delta * 7.0))
	_pose_arms()

func _pose_arms() -> void:
	var left_hand: Vector3 = to_local(wheel.to_global(Vector3(-0.19, -0.10, 0.04)))
	var wheel_hand: Vector3 = to_local(wheel.to_global(Vector3(0.19, -0.10, 0.04)))
	var right_hand: Vector3 = wheel_hand.lerp(to_local(grip.global_position), _blend)
	var left_elbow: Vector3 = Vector3(-0.79, 0.96, 0.25)
	var right_elbow: Vector3 = Vector3(-0.19, 0.94, 0.29).lerp(Vector3(-0.05, 0.96, 0.28), _blend)
	_pose_arm(left_arm, Vector3(-0.72, 1.22, 0.51), left_elbow, left_hand)
	_pose_arm(right_arm, Vector3(-0.30, 1.22, 0.51), right_elbow, right_hand)

func _pose_arm(arm: Node3D, shoulder: Vector3, elbow: Vector3, hand: Vector3) -> void:
	_segment(arm.get_node("Upper") as MeshInstance3D, shoulder, elbow, 0.115)
	_segment(arm.get_node("Forearm") as MeshInstance3D, elbow, hand, 0.095)
	var hand_node: MeshInstance3D = arm.get_node("Hand") as MeshInstance3D
	hand_node.position = hand
	hand_node.rotation_degrees = Vector3(-15, 0, 0)

func _segment(segment: MeshInstance3D, a: Vector3, b: Vector3, width: float) -> void:
	var direction: Vector3 = b - a
	var length: float = maxf(0.001, direction.length())
	segment.position = (a + b) * 0.5
	segment.basis = Basis(Quaternion(Vector3.UP, direction.normalized())) * Basis.from_scale(Vector3(width, length, width))

func set_gps_texture(texture: Texture2D) -> void:
	gps_display.material_override = _screen_material(texture)

func set_dashboard_state(rpm_value: float, gear_value: int) -> void:
	_rpm = clampf(rpm_value, 0.0, 7400.0)
	var new_gear: int = clampi(gear_value, 1, 5)
	if new_gear != _gear:
		_gear = new_gear
		_release_time = 0.30
	gear_label.text = str(_gear)

func set_steer(value: float) -> void:
	_steer = clampf(value, -1.0, 1.0)

func set_shift_state(active: bool, _direction: int = 1) -> void:
	if _shifting and not active:
		_release_time = 0.30
	_shifting = active

func set_mirror_passenger_texture(texture: Texture2D) -> void:
	if texture == null:
		clear_mirror_passenger()
		return
	# Retrato del mismo personaje, recortado sin deformar la imagen original.
	var path: String = "res://Sprites/cockpit/" + texture.resource_path.get_file().get_basename() + "_mirror.png"
	var portrait: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else texture
	var material: StandardMaterial3D = _screen_material(portrait)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mirror_passenger.material_override = material
	mirror_passenger.visible = true

func clear_mirror_passenger() -> void:
	mirror_passenger.visible = false

func _screen_material(texture: Texture2D) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = texture
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

func reset_visuals() -> void:
	_shifting = false
	_blend = 0.0
	_release_time = 0.0
	_gear = 1
	_rpm = 850.0
	_shown_rpm = _rpm
	_steer = 0.0
	gear_label.text = "1"
	needle.rotation_degrees.z = 225.0 - _rpm / 7000.0 * 270.0
	lever.rotation_degrees = GEAR_POSES[1]
	wheel.rotation_degrees = Vector3.ZERO
	door.rotation = Vector3.ZERO
	clear_mirror_passenger()
	_pose_arms()
