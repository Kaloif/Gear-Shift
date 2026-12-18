extends Node3D
class_name TaxiCar
## Controlador del prefab Taxi: conduccion automatica, camara y anclajes del pasajero.

const ACCEL: float = 2.2
const BRAKE: float = 5.1
const APPROACH_BRAKE: float = 2.6
const SPEED_CAP: float = 23.0
const ARRIVAL_RADIUS: float = 0.24
const STOP_GAP: float = 10.2
const CORNER_LOOKAHEAD: float = 3.5
const CORNER_SPEED: float = 4.2
const STEER_SPEED: float = 4.5
const STEER_ALIGN_ANGLE: float = 0.35
const STEER_GAIN: float = 6.0
const MAX_TURN_RATE: float = 2.4

@onready var character_model: TaxiBody = $CharacterModel
@onready var camera: Camera3D = $Camera3D
@onready var door: Node3D = $CharacterModel/PassengerDoorPivot
@onready var passenger_socket: Marker3D = $PassengerSocket
@onready var passenger_entry: Marker3D = $PassengerEntry
@onready var passenger_exit: Marker3D = $PassengerExit

var speed: float = 0.0
var speed_limit: float = SPEED_CAP
var route_speed_limited: bool = false
var route_target_speed: float = 0.0


func _ready() -> void:
	camera.current = true


func drive_to(point: Vector3, remaining_distance: float, turning_ahead: bool,
		delta: float, corner_distance: float = -1.0) -> bool:
	var heading: Vector3 = point - global_position
	heading.y = 0.0
	var distance: float = heading.length()
	if distance < ARRIVAL_RADIUS:
		global_position = point
		return true

	var desired: float = minf(speed_limit, sqrt(2.0 * BRAKE * remaining_distance))
	var dist_to_turn: float = corner_distance
	if dist_to_turn < 0.0 and turning_ahead:
		dist_to_turn = distance
	if dist_to_turn >= 0.0:
		var to_corner: float = maxf(0.0, dist_to_turn - CORNER_LOOKAHEAD)
		desired = minf(desired,
			sqrt(CORNER_SPEED * CORNER_SPEED + 2.0 * APPROACH_BRAKE * to_corner))

	var direction: Vector3 = heading / distance
	var desired_yaw: float = atan2(-direction.x, -direction.z)
	var angle_diff: float = wrapf(desired_yaw - rotation.y, -PI, PI)
	if absf(angle_diff) > STEER_ALIGN_ANGLE:
		desired = minf(desired, STEER_SPEED)

	route_speed_limited = desired < speed_limit - 0.1
	route_target_speed = desired

	if speed < desired:
		speed = move_toward(speed, desired, ACCEL * delta)
	else:
		speed = move_toward(speed, desired, BRAKE * delta)

	var steer_rate: float = clampf(angle_diff * STEER_GAIN,
		-MAX_TURN_RATE, MAX_TURN_RATE)
	rotation.y = wrapf(rotation.y + steer_rate * delta, -PI, PI)
	character_model.set_steer(steer_rate / MAX_TURN_RATE)
	var forward: Vector3 = Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))
	global_position += forward * minf(distance, speed * delta)
	return false


func set_gps_texture(texture: Texture2D) -> void:
	character_model.set_gps_texture(texture)


func set_dashboard_state(rpm_value: float, gear_value: int) -> void:
	character_model.set_dashboard_state(rpm_value, gear_value)


func set_shift_state(active: bool, direction: int = 1) -> void:
	character_model.set_shift_state(active, direction)


func set_mirror_passenger_texture(texture: Texture2D) -> void:
	character_model.set_mirror_passenger_texture(texture)


func clear_mirror_passenger() -> void:
	character_model.clear_mirror_passenger()


func set_passenger_visible(value: bool) -> void:
	passenger_socket.visible = value


func mount_passenger(passenger: Node3D) -> void:
	passenger.reparent(passenger_socket, true)
	passenger.position = Vector3.ZERO
	passenger.rotation = Vector3.ZERO
	passenger.scale = Vector3.ONE * 0.45
	passenger_socket.visible = true


func unmount_passenger(passenger: Node3D, new_parent: Node) -> void:
	passenger.reparent(new_parent, true)
	passenger.scale = Vector3.ONE
	passenger_socket.visible = false


func reset_vehicle() -> void:
	speed = 0.0
	speed_limit = SPEED_CAP
	route_speed_limited = false
	route_target_speed = 0.0
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	door.rotation = Vector3.ZERO
	camera.position = Vector3(-0.34, 1.67, 0.67)
	camera.rotation_degrees = Vector3(-12.0, 0.0, 0.0)
	camera.current = true
	passenger_socket.visible = false
	clear_mirror_passenger()
	set_shift_state(false)
	set_dashboard_state(850.0, 1)
	character_model.reset_visuals()
