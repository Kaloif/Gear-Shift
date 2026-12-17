extends CanvasLayer
class_name BoardingCutscene
## Escena independiente: mundo 3D propio, misma carrocería y pasajero real.
signal finished

@onready var camera: Camera3D = $View/Viewport/Stage/Camera
@onready var car: TaxiBody = $View/Viewport/Stage/Taxi
@onready var passenger: Sprite3D = $View/Viewport/Stage/Passenger
@onready var fade: ColorRect = $Fade
@onready var caption: Label = $Caption
var passenger_texture: Texture2D
var elapsed: float = 0.0
var done: bool = false

func setup(texture: Texture2D) -> void:
	passenger_texture = texture

func _ready() -> void:
	passenger.texture = passenger_texture
	camera.look_at(Vector3(0.65, 1.08, 0.0))

func _process(delta: float) -> void:
	if done:
		return
	elapsed += delta
	fade.color.a = 1.0 - clampf(elapsed / 0.30, 0.0, 1.0)
	# Plano lateral con acercamiento del personaje a la puerta.
	var approach: float = clampf((elapsed - 0.20) / 1.10, 0.0, 1.0)
	passenger.position = Vector3(lerpf(3.5, 1.80, approach), 0.92 + 0.05 * absf(sin(elapsed * 17.0)) * (1.0 if approach < 1.0 else 0.0), 0.38)
	car.door.rotation.y = 1.18 * smoothstep(0.80, 1.35, elapsed)
	camera.position = Vector3(lerpf(6.6, 6.1, clampf(elapsed / 3.0, 0.0, 1.0)), 2.45, -3.1)
	camera.look_at(Vector3(0.65, 1.08, 0.0))
	if elapsed > 1.35:
		caption.text = "PASAJERO SUBIENDO"
		var entering: float = clampf((elapsed - 1.35) / 0.65, 0.0, 1.0)
		passenger.position = Vector3(lerpf(1.80, 0.48, entering), lerpf(0.92, 0.78, entering), lerpf(0.38, 0.16, entering))
		passenger.scale = Vector3.ONE * lerpf(1.0, 0.72, entering)
		passenger.visible = entering < 0.94
	if elapsed > 2.0:
		car.door.rotation.y = lerpf(1.18, 0.0, smoothstep(2.0, 2.45, elapsed))
		caption.text = "PASAJERO A BORDO"
	if elapsed > 2.65:
		fade.color.a = clampf((elapsed - 2.65) / 0.30, 0.0, 1.0)
	if elapsed >= 2.95:
		done = true
		finished.emit()
		queue_free()
