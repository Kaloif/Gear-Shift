extends Node3D
class_name TaxiCar
## Controlador del prefab Taxi: conduccion automatica, camara y anclajes del pasajero.

const ACCEL: float = 3.5
const BRAKE: float = 5.1
const SPEED_CAP: float = 23.0
const ARRIVAL_RADIUS: float = 0.24
const STOP_GAP: float = 3.6

@onready var character_model: TaxiBody = $CharacterModel
@onready var camera: Camera3D = $Camera3D
@onready var door: Node3D = $CharacterModel/PassengerDoorPivot
@onready var passenger_socket: Marker3D = $PassengerSocket
@onready var passenger_entry: Marker3D = $PassengerEntry
@onready var passenger_exit: Marker3D = $PassengerExit

var speed: float = 0.0


func _ready() -> void:
	camera.current = true


## Avanza hacia el siguiente punto de ruta. Devuelve true al alcanzar el waypoint.
## speed_limit permite rodar despacio (por ejemplo al pasar un alto ya resuelto).
func drive_to(point: Vector3, remaining_distance: float, turning_ahead: bool,
		delta: float, speed_limit: float = SPEED_CAP) -> bool:
	var heading: Vector3 = point - global_position
	heading.y = 0.0
	if heading.length() < ARRIVAL_RADIUS:
		global_position = point
		return true

	var desired: float = minf(speed_limit, sqrt(2.0 * BRAKE * remaining_distance))
	if turning_ahead:
		desired = minf(desired, sqrt(2.0 * BRAKE * (heading.length() + 4.0)))

	if speed < desired:
		speed = move_toward(speed, desired, ACCEL * delta)
	else:
		speed = move_toward(speed, desired, BRAKE * delta)

	var direction: Vector3 = heading.normalized()
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z),
		minf(1.0, delta * 4.5))
	global_position += direction * minf(heading.length(), speed * delta)
	return false


## Calada: el coche rueda sin motor, perdiendo velocidad en linea recta.
func coast(delta: float) -> void:
	speed = move_toward(speed, 0.0, BRAKE * 1.2 * delta)
	var forward: Vector3 = -global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() > 0.0001:
		global_position += forward.normalized() * speed * delta


func set_gps_texture(texture: Texture2D) -> void:
	character_model.set_gps_texture(texture)


func set_passenger_visible(value: bool) -> void:
	passenger_socket.visible = value


func mount_passenger(passenger: Node3D) -> void:
	passenger.reparent(passenger_socket, true)
	passenger.position = Vector3.ZERO
	passenger.rotation = Vector3.ZERO
	passenger.scale = Vector3.ONE * 0.72
	passenger_socket.visible = true


func unmount_passenger(passenger: Node3D, new_parent: Node) -> void:
	passenger.reparent(new_parent, true)
	passenger.scale = Vector3.ONE
	passenger_socket.visible = false


func reset_vehicle() -> void:
	speed = 0.0
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	door.rotation = Vector3.ZERO
	camera.position = Vector3(-0.42, 1.67, 0.56)
	camera.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	passenger_socket.visible = false
