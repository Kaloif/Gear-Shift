extends Node3D
class_name PassengerModel
## Pasajero animado: elige uno de los cinco personajes del spritesheet.

@onready var animated_sprite_3d: AnimatedSprite3D = $AnimatedSprite3D


func set_passenger() -> void:
	animated_sprite_3d.frame = randi_range(0, 4)
