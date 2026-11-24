extends VehicleBody3D

@export var engine_power = 800.0
@export var braking_power = 45.0
@export var max_steering = 0.5
@export var steering_speed = 4.0

# Gear ratios: Index 0 = Reverse (-1), Index 1 = Neutral (0), Index 2-7 = Gears 1 to 5
var gear_ratios = [-0.3, 0.0, 0.4, 0.65, 0.9, 1.2, 1.5]
var current_gear_index = 5 # Starts in 1st gear (ratio 0.4)

var engine_rpm = 1000.0
var max_rpm = 7000.0
var min_rpm = 800.0


func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	# 1. Steering Input
	var steer_input = Input.get_axis("ui_right", "ui_left")
	steering = move_toward(steering, steer_input * max_steering, steering_speed * delta)

	# 2. Throttle & Brake Input
	var accel_input = Input.get_action_strength("ui_up")
	var brake_input = Input.get_action_strength("ui_down")
	
	# 4. Engine Power & RPM Calculation
	var ratio = gear_ratios[current_gear_index]
	var current_speed_ms = linear_velocity.length()
	
	if ratio == 0.0: # Neutral
		engine_rpm = move_toward(engine_rpm, min_rpm + (accel_input * (max_rpm - min_rpm)), 6000 * delta)
		engine_force = 0.0
	else:
		# Calculate RPM based on wheel speed and current gear ratio
		var target_rpm = min_rpm + (abs(current_speed_ms) * 120.0 * abs(ratio))
		engine_rpm = move_toward(engine_rpm, clamp(target_rpm, min_rpm, max_rpm), 4000 * delta)
		
		# Rev limiter check
		if engine_rpm >= max_rpm - 100:
			engine_force = 0.0
		else:
			engine_force = accel_input * engine_power * ratio
	
	# 5. Braking
	brake = brake_input * braking_power

func get_gear_string() -> String:
	if current_gear_index == 0:
		return "R"
	elif current_gear_index == 1:
		return "N"
	else:
		return str(current_gear_index - 1)
