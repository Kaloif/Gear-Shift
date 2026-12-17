extends Node3D
class_name PassengerModel
## Pasajero animado: elige uno de los cinco personajes del spritesheet.

@onready var animated_sprite_3d: AnimatedSprite3D = $AnimatedSprite3D


func set_passenger() -> void:
	animated_sprite_3d.frame = randi_range(0, 4)


func get_current_texture() -> Texture2D:
	if animated_sprite_3d.sprite_frames == null:
		return null
	return animated_sprite_3d.sprite_frames.get_frame_texture(&"default", animated_sprite_3d.frame)
