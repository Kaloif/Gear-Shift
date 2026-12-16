extends Node3D
class_name PassengerModel
## Pasajero animado: elige uno de los ocho personajes del spritesheet.

@onready var animated_sprite_3d: AnimatedSprite3D = $AnimatedSprite3D


func set_passenger() -> void:
	var frames: SpriteFrames = animated_sprite_3d.sprite_frames
	if frames == null or not frames.has_animation(animated_sprite_3d.animation):
		return
	var count: int = frames.get_frame_count(animated_sprite_3d.animation)
	if count > 0:
		animated_sprite_3d.frame = randi_range(0, count - 1)
