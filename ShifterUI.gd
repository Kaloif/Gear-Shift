extends Control

signal gear_selected(gear_name: String)

@onready var knob = $Knob

# Define pixel coordinates for each gear position inside the Shifter UI
var gear_positions = {
	"1": Vector2(40, 30),
	"2": Vector2(40, 130),
	"3": Vector2(90, 30),
	"4": Vector2(90, 130),
	"5": Vector2(140, 30),
	"R": Vector2(140, 130),
	"N": Vector2(90, 80)
}

var current_gear = "N"
var is_dragging = false

func _ready() -> void:
	# Center knob at Neutral on start
	knob.position = gear_positions["N"]

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		print("aaaa")
		if event.pressed:
			# Check if clicking on or near the knob
			if knob.get_rect().has_point(event.position):
				is_dragging = true
		else:
			if is_dragging:
				is_dragging = false
				snap_to_nearest_gear()

	elif event is InputEventMouseMotion and is_dragging:
		# Move knob with mouse position (clamped inside the control bounds)
		knob.position = event.position - (knob.size / 2.0)

func snap_to_nearest_gear() -> void:
	var closest_gear = "N"
	var min_distance = INF
	
	# Find which gear slot is closest to the knob's drop position
	for gear in gear_positions.keys():
		var pos = gear_positions[gear]
		var dist = knob.position.distance_to(pos)
		if dist < min_distance:
			min_distance = dist
			closest_gear = gear

	# Snap knob position to the exact gear coordinates
	knob.position = gear_positions[closest_gear]
	current_gear = closest_gear
	
	# Emit signal to notify the car controller
	emit_signal("gear_selected", current_gear)
	print("Shifted to gear: ", current_gear)
