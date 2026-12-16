extends Node3D
class_name ShiftTaxiGame
## SHIFT TAXI 2.1 - Windows / Godot 4.x.
## El taxi conduce solo; el jugador supera cuatro minijuegos de marchas.
## Sectores infinitos, pasajeros animados, dos averias definitivas y record guardado.

const CityScene: PackedScene = preload("res://Scenes/city/City.tscn")
const TaxiScene: PackedScene = preload("res://Scenes/taxi/Taxi.tscn")
const PassengerScene: PackedScene = preload("res://Scenes/passenger/Passenger.tscn")
const GPSScene: PackedScene = preload("res://Scenes/ui/GPS.tscn")
const HUDScene: PackedScene = preload("res://Scenes/ui/HUD.tscn")
const SFX_ENGINE: AudioStream = preload("res://audio/engine.wav")
const SFX_SUCCESS: AudioStream = preload("res://audio/success.wav")
const SFX_FAILURE: AudioStream = preload("res://audio/failure.wav")
const SFX_PASSENGER: AudioStream = preload("res://audio/passenger.wav")

const GPS_SIZE: Vector2i = Vector2i(256, 160)

# Cada marcha tiene un tope de velocidad; el RPM sube con la velocidad hasta el rojo.
# RATIOS[i] = (DAMAGE_RPM - IDLE_RPM) / tope de la marcha (la 5a cruza por debajo del rojo).
const RATIOS: Array[float] = [0.0, 712.5, 475.0, 356.25, 285.0, 215.0]
const GEAR_TOP_SPEEDS: Array[float] = [0.0, 8.0, 12.0, 16.0, 20.0, TaxiCar.SPEED_CAP]
const IDLE_RPM: float = 850.0
const MAX_RPM: float = 7200.0
const MIN_SHIFT_RPM: float = 3500.0
const GOOD_SHIFT_RPM: float = 5200.0
const DAMAGE_RPM: float = 6550.0
const MINIGAME_TIME_SCALE: float = 0.18
const DOUBLE_TARGETS: Array[float] = [0.30, 0.72]
const DOUBLE_TOLERANCE: float = 0.055
const DOUBLE_PERFECT_ACCURACY: float = 0.65
const SAVE_FILE: String = "user://shift_taxi_record.json"
const MINIGAMES: Array[String] = ["TIMING", "SEQUENCE", "CHARGE", "DOUBLE"]
const SEQUENCE_KEYS: Array[int] = [KEY_A, KEY_S, KEY_D, KEY_F]

# RITMO ARCADE: minijuegos con margen de reaccion y fallos que cuestan tiempo, no la partida.
const TIMING_TIME: float = 1.8
const SEQUENCE_TIME: float = 2.8
const CHARGE_TIME: float = 2.6
const CHARGE_RATE: float = 0.55
const DOUBLE_TIME: float = 2.3
const SHIFT_WIDTH_MIN: float = 0.13
const SHIFT_WIDTH_MAX: float = 0.17
const PERFECT_ACCURACY: float = 0.6
const STALL_TIME: float = 1.5
const FAIL_CLOCK: float = 1.2
const SCENARIO_FAIL_CLOCK: float = 1.5
# Margen en regimen rojo antes de romper el motor: da tiempo a pulsar E.
const OVERREV_GRACE_TIME: float = 1.2
const GOOD_SCORE: int = 15
const PERFECT_SCORE: int = 30

# RUTAS CORTAS: menos rectas largas, mas curvas y mas cambios por carrera.
const ROUTE_MIN_BLOCKS: int = 5
const ROUTE_MAX_BLOCKS: int = 8
const ROUTE_MIN_SEGMENT: int = 2
const ROUTE_MAX_SEGMENT: int = 3

# TARIFA: par segun la longitud de la ruta, bonus por rapidez y por cadena.
const TRIP_TARGET_BASE: float = 14.0
const TRIP_TARGET_PER_BLOCK: float = 2.0
const FARE_PAR: int = 40
const FARE_MIN: int = 12
const FARE_MAX: int = 82
const FARE_PER_SECOND: float = 2.0
const FARE_PER_COMBO: int = 2

# ESCENARIOS URBANOS: aparecen en la ruta y obligan a reducir a primera.
enum ScenarioState { NONE, APPROACH, WAITING }

const SCENARIO_TRIGGER_DISTANCE: float = 14.0
const CREEP_SPEED: float = 3.0
const SCENARIO_LINE_REACHED: float = 1.6
const SCENARIO_WAITS: Array[float] = [1.4, 0.8, 1.2]
const GEAR_ORDINALS: Array[String] = ["", "PRIMERA", "SEGUNDA", "TERCERA", "CUARTA", "QUINTA"]
const CORNER_LABEL: String = "CURVA"
const CORNER_GEAR: int = 2
const CORNER_TRIGGER_DISTANCE: float = 10.0
const SCENARIO_LABELS: Array[String] = [
	"SEMÁFORO EN ROJO",
	"SEÑAL DE ALTO",
	"PEATÓN CRUZANDO"
]
const SCENARIO_HINTS: Array[String] = [
	"ESPERANDO EL VERDE",
	"REANUDA LA MARCHA",
	"PEATÓN CRUZANDO"
]
const SCENARIO_MISSES: Array[String] = [
	"No redujiste a primera. Te saltaste el semáforo en rojo.",
	"No redujiste a primera. Ignoraste la señal de ALTO.",
	"No redujiste a primera. Atropellaste a un peatón."
]

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var city: CityMap = null
var taxi: TaxiCar = null
var camera: Camera3D = null
var door: Node3D = null
var gps: TaxiGPS = null
var hud: ShiftHUD = null
var passenger: PassengerModel = null
var marker: Node3D = null
var engine_player: AudioStreamPlayer = null
var fx_player: AudioStreamPlayer = null
var current_grid: Vector2i = Vector2i.ZERO
var pickup_grid: Vector2i = Vector2i.ZERO
var destination_grid: Vector2i = Vector2i.ZERO
var current_target: Vector2i = Vector2i.ZERO
var path: Array[Vector2i] = []
var path_index: int = 1

var phase: String = "MENU"
var paused_phase: String = "TO_PICKUP"
var current_target_label: String = "INICIAR TURNO"
var speed: float:
	get:
		return taxi.speed if is_instance_valid(taxi) else 0.0
	set(value):
		if is_instance_valid(taxi):
			taxi.speed = value
var rpm: float = IDLE_RPM
var gear: int = 1
var focus_scale: float = 1.0
var deliveries: int = 0
var cash: int = 0
var score: int = 0
var record_trips: int = 0
var record_score: int = 0
var passenger_onboard: bool = false

var shift_active: bool = false
var minigame_kind: String = "TIMING"
var last_minigame: int = -1
var minigame_elapsed: float = 0.0
var shift_value: float = 0.0
var shift_center: float = 0.54
var shift_width: float = 0.13
var sequence: Array[int] = []
var sequence_index: int = 0
var hold_down: bool = false
var dual_hits: int = 0
var dual_perfect: bool = true

var combo: int = 0
var best_combo: int = 0
var perfect_flash: float = 0.0
var trip_clock: float = 0.0
var stall_clock: float = 0.0

var failure_clock: float = 0.0
var late_clock: float = 0.0
var end_reason: String = ""
var message: String = ""
var message_timer: float = 0.0
var shake_clock: float = 0.0
var active_animation: Tween

var scenario: RoadScenario = null
var scenario_state: ScenarioState = ScenarioState.NONE
var scenario_kind: RoadScenario.Kind = RoadScenario.Kind.RED_LIGHT
var scenario_path_index: int = -1
var scenario_cell: Vector2i = Vector2i.ZERO
var scenario_stop: Vector3 = Vector3.ZERO
var scenario_release: Vector3 = Vector3.ZERO
var scenario_forward: Vector3 = Vector3(0.0, 0.0, -1.0)
var scenario_timer: float = 0.0
var scenario_wait: float = 0.0
var scenario_label: String = ""
var scenario_hint: String = ""
var scenario_cycle: int = 0
var scenario_ready: bool = false
var shift_forced: bool = false
var forced_corner: bool = false
var corner_consumed_index: int = -1

func _ready() -> void:
	rng.randomize()
	_create_environment()
	city = CityScene.instantiate() as CityMap
	city.name = "CiudadInfinita"
	add_child(city)
	city.build_city(rng.randi_range(1, 2000000000))
	_create_taxi()
	_create_audio()
	_create_gps()
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	hud = HUDScene.instantiate() as ShiftHUD
	hud.game = self
	hud.size = get_viewport().get_visible_rect().size
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	_load_record()
	taxi.position = Vector3.ZERO
	phase = "MENU"

func _create_environment() -> void:
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#92a3ad")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c1c9bf")
	env.ambient_light_energy = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color("#92a3ad")
	env.fog_density = 0.006
	env_node.environment = env
	add_child(env_node)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = false
	add_child(sun)

func _solid(parent: Node3D, p: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var item: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	item.position = p
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	item.material_override = material
	parent.add_child(item)
	return item

func _create_taxi() -> void:
	taxi = TaxiScene.instantiate() as TaxiCar
	taxi.name = "TaxiAutonomo"
	add_child(taxi)
	camera = taxi.camera
	door = taxi.door

func _create_audio() -> void:
	engine_player = AudioStreamPlayer.new()
	engine_player.stream = SFX_ENGINE
	engine_player.volume_db = -22.0
	add_child(engine_player)
	var engine_wav: AudioStreamWAV = SFX_ENGINE as AudioStreamWAV
	if engine_wav != null:
		engine_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	engine_player.play()
	fx_player = AudioStreamPlayer.new()
	fx_player.volume_db = -7.0
	add_child(fx_player)

func _sound(sfx: AudioStream) -> void:
	if fx_player != null:
		fx_player.stop()
		fx_player.stream = sfx
		fx_player.play()

func _create_gps() -> void:
	var render: SubViewport = SubViewport.new()
	render.name = "RenderGPS"
	render.size = GPS_SIZE
	render.disable_3d = true
	render.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(render)
	gps = GPSScene.instantiate() as TaxiGPS
	gps.size = Vector2(GPS_SIZE)
	render.add_child(gps)
	taxi.set_gps_texture(render.get_texture())

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key: InputEventKey = event
	if key.echo:
		return

	# En el minijuego de mantener, SOLTAR es la accion decisiva.
	if shift_active and minigame_kind == "CHARGE" and key.keycode == KEY_SPACE:
		if key.pressed:
			hold_down = true
		elif hold_down:
			hold_down = false
			_judge_value(shift_value)
		return
	if not key.pressed:
		return

	if key.keycode == KEY_ESCAPE:
		if phase == "PAUSE":
			phase = paused_phase
		elif _is_driving():
			paused_phase = phase
			phase = "PAUSE"
		elif phase == "GAME_OVER":
			phase = "MENU"
			current_target_label = "INICIAR TURNO"
		return
	if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		if phase == "MENU" or phase == "GAME_OVER":
			_restart()
		elif _is_failing():
			_end_game()
		return
	if key.keycode == KEY_R:
		if phase == "GAME_OVER":
			_restart()
		elif _is_failing():
			_end_game()
		return
	if not _is_driving():
		return
	if shift_active:
		_minigame_key(key.keycode)
		return
	if key.keycode == KEY_E:
		_start_shift()

func _is_driving() -> bool:
	return phase == "TO_PICKUP" or phase == "TO_DROPOFF"

## Fases de derrota que se pueden saltar con ENTER o R.
func _is_failing() -> bool:
	return phase == "FAIL_LATE" or phase == "FAIL_SCENARIO"

func _process(delta: float) -> void:
	if phase == "PAUSE":
		if engine_player != null:
			engine_player.volume_db = -35.0
		return
	if engine_player != null:
		engine_player.pitch_scale = clampf(rpm / 2400.0, 0.6, 3.3)
		engine_player.volume_db = -17.0 if _is_driving() else -29.0
	if message_timer > 0.0:
		message_timer = maxf(0.0, message_timer - delta)
	if perfect_flash > 0.0:
		perfect_flash = maxf(0.0, perfect_flash - delta)

	var focus_target: float = MINIGAME_TIME_SCALE if (shift_active and _is_driving()) else 1.0
	focus_scale = move_toward(focus_scale, focus_target, delta * 8.0)

	if _is_driving():
		taxi.speed_limit = GEAR_TOP_SPEEDS[clampi(gear, 1, GEAR_TOP_SPEEDS.size() - 1)]
		if scenario_state == ScenarioState.NONE:
			taxi.speed_limit = minf(taxi.speed_limit, _scenario_approach_limit())
		_drive(delta * focus_scale, delta)
		if _is_driving():
			rpm = minf(IDLE_RPM + speed * RATIOS[gear], MAX_RPM)
			if phase == "TO_DROPOFF":
				trip_clock += delta
			if shift_active:
				_tick_minigame(delta)
			if _is_driving():
				if (scenario_state == ScenarioState.NONE and not shift_active
						and gear < 5 and rpm >= DAMAGE_RPM):
					late_clock += delta
					if late_clock > OVERREV_GRACE_TIME:
						_blow_engine()
				else:
					late_clock = 0.0
	elif _is_failing():
		failure_clock -= delta
		shake_clock += delta
		var amount: float = 0.080
		if phase == "FAIL_SCENARIO":
			amount = 0.130
		camera.position.x = -0.42 + sin(shake_clock * 46.0) * amount
		camera.rotation_degrees.z = sin(shake_clock * 40.0) * 2.3
		if phase == "FAIL_SCENARIO":
			speed = move_toward(speed, 0.0, 14.0 * delta)
			rpm = move_toward(rpm, IDLE_RPM, 2400.0 * delta)
		else:
			speed = move_toward(speed, 0.0, 4.0 * delta)
			rpm = 7200.0 + sin(shake_clock * 30.0) * 250.0
		if failure_clock <= 0.0:
			_end_game()
	else:
		camera.position.x = lerpf(camera.position.x, -0.42, minf(1.0, delta * 6.0))
		camera.rotation_degrees.z = lerpf(camera.rotation_degrees.z, 0.0, minf(1.0, delta * 6.0))
		if phase != "MENU":
			rpm = IDLE_RPM

	var yaw_target: float = deg_to_rad(-52.0) if (phase == "BOARDING" or phase == "EXITING") else 0.0
	camera.rotation.y = lerp_angle(camera.rotation.y, yaw_target, minf(1.0, delta * 2.5))
	if gps != null:
		gps.vehicle_pos = taxi.position
		gps.vehicle_yaw = taxi.rotation.y
		gps.target = current_target
		gps.destination_label = "DESTINO" if passenger_onboard else "RECOGER"
		gps.queue_redraw()

func _drive(delta: float, real_delta: float) -> void:
	if stall_clock > 0.0:
		stall_clock = maxf(0.0, stall_clock - real_delta)
		taxi.coast(delta)
		_resync_route_after_coast()
		if scenario_path_index >= 0 and _past_scenario_stop():
			stall_clock = 0.0
			_scenario_fail()
			return
		if path_index >= path.size():
			stall_clock = 0.0
			_on_route_end()
			return
		city.stream_around(taxi.position)
		return
	if scenario_state == ScenarioState.NONE and scenario_path_index >= 0 and _past_scenario_stop():
		_scenario_fail()
		return
	if scenario_state == ScenarioState.NONE and not shift_active and _scenario_due():
		_start_scenario()
	if scenario_state != ScenarioState.NONE:
		_update_scenario(delta, real_delta)
		city.stream_around(taxi.position)
		if scenario_state != ScenarioState.NONE:
			return
	if scenario_state == ScenarioState.NONE and not shift_active and _corner_due():
		_start_corner()
	if path_index >= path.size():
		_on_route_end()
		return
	var point: Vector3 = city.grid_pos(path[path_index])
	var heading: Vector3 = point - taxi.position
	heading.y = 0.0
	var turning_here: bool = _turn_at(path_index)
	var is_last: bool = path_index >= path.size() - 1
	var reached: bool = false
	if turning_here:
		reached = heading.length() <= TaxiCar.CORNER_LOOKAHEAD
	elif is_last:
		reached = heading.length() < TaxiCar.ARRIVAL_RADIUS
	else:
		reached = (heading.length() < TaxiCar.ARRIVAL_RADIUS
			or _passed_waypoint(point, city.grid_pos(path[path_index - 1])))
	if reached:
		if is_last:
			taxi.position = point
		current_grid = path[path_index]
		path_index += 1
		_update_gps_path()
		if path_index >= path.size():
			_on_route_end()
		return

	var remaining: float = heading.length() + float(path.size() - path_index - 1) * CityMap.STEP
	taxi.drive_to(point, remaining, turning_here, delta)
	city.stream_around(taxi.position)

func _turn_at(index: int) -> bool:
	if index <= 0 or index + 1 >= path.size():
		return false
	var before: Vector2i = path[index] - path[index - 1]
	var after: Vector2i = path[index + 1] - path[index]
	return before != after

func _passed_waypoint(point: Vector3, previous: Vector3) -> bool:
	var leg: Vector3 = point - previous
	leg.y = 0.0
	if leg.length_squared() < 0.001:
		return true
	var offset: Vector3 = taxi.position - point
	offset.y = 0.0
	return offset.dot(leg) >= 0.0

## Durante una calada el taxi rueda recto: da por pasados los puntos de ruta
## que ya dejo atras para no obligarle a dar marcha atras al recuperar el motor.
func _resync_route_after_coast() -> void:
	while path_index < path.size():
		var point: Vector3 = city.grid_pos(path[path_index])
		var previous: Vector3 = city.grid_pos(path[path_index - 1])
		var offset: Vector3 = taxi.position - point
		offset.y = 0.0
		var arrived: bool = offset.length() < TaxiCar.ARRIVAL_RADIUS
		var passed: bool = _passed_waypoint(point, previous)
		if not arrived and not passed:
			break
		if path_index == path.size() - 1:
			taxi.position = Vector3(point.x, taxi.position.y, point.z)
		current_grid = path[path_index]
		path_index += 1
		_update_gps_path()

func _start_shift() -> void:
	if stall_clock > 0.0:
		return
	if scenario_state != ScenarioState.NONE:
		_notify("PRIMERO SUPERA EL ALTO", 1.6)
		return
	if gear >= 5:
		_notify("YA ESTÁS EN QUINTA", 1.5)
		return
	if rpm < MIN_SHIFT_RPM:
		_shift_miss(true)
		return
	if rpm >= DAMAGE_RPM:
		_blow_engine()
		return
	_begin_minigame(false)

func _begin_minigame(forced: bool) -> void:
	shift_active = true
	shift_forced = forced
	if not forced:
		forced_corner = false
	minigame_elapsed = 0.0
	shift_value = 0.0
	hold_down = false
	dual_hits = 0
	dual_perfect = true
	sequence.clear()
	sequence_index = 0
	shift_center = rng.randf_range(0.49, 0.65)
	shift_width = rng.randf_range(SHIFT_WIDTH_MIN, SHIFT_WIDTH_MAX)
	var index: int = rng.randi_range(0, MINIGAMES.size() - 1)
	if index == last_minigame:
		index = (index + rng.randi_range(1, MINIGAMES.size() - 1)) % MINIGAMES.size()
	last_minigame = index
	minigame_kind = MINIGAMES[index]
	if minigame_kind == "CHARGE":
		shift_center = rng.randf_range(0.52, 0.69)
		shift_width = SHIFT_WIDTH_MAX
	elif minigame_kind == "SEQUENCE":
		for i in range(3):
			sequence.append(SEQUENCE_KEYS[rng.randi_range(0, SEQUENCE_KEYS.size() - 1)])
	if forced:
		if forced_corner:
			_notify("¡%s! REDUCE A %s" % [CORNER_LABEL, GEAR_ORDINALS[CORNER_GEAR]], 2.2)
		else:
			_notify("¡%s! REDUCE CON EL MINIJUEGO" % scenario_label, 2.2)
	else:
		_notify("¡CAMBIO DE MARCHA! SUPERA EL MINIJUEGO", 1.8)

func _tick_minigame(delta: float) -> void:
	minigame_elapsed += delta
	match minigame_kind:
		"TIMING":
			shift_value = minigame_elapsed / TIMING_TIME
			if shift_value > shift_center + shift_width * 0.5:
				_shift_miss(false)
		"SEQUENCE":
			shift_value = minigame_elapsed / SEQUENCE_TIME
			if minigame_elapsed >= SEQUENCE_TIME:
				_shift_miss(false)
		"CHARGE":
			if hold_down:
				shift_value += delta * CHARGE_RATE
				if shift_value > shift_center + shift_width * 0.5:
					_shift_miss(false)
			if minigame_elapsed > CHARGE_TIME:
				_shift_miss(false)
		"DOUBLE":
			shift_value = minigame_elapsed / DOUBLE_TIME
			var next_target: float = DOUBLE_TARGETS[mini(dual_hits, DOUBLE_TARGETS.size() - 1)]
			if shift_value > next_target + DOUBLE_TOLERANCE:
				_shift_miss(false)

func _minigame_key(key_code: int) -> void:
	match minigame_kind:
		"TIMING":
			if key_code == KEY_SPACE:
				_judge_value(shift_value)
		"SEQUENCE":
			if key_code in SEQUENCE_KEYS:
				if key_code == sequence[sequence_index]:
					sequence_index += 1
					if sequence_index >= sequence.size():
						_shift_success(minigame_elapsed <= SEQUENCE_TIME * 0.55)
				else:
					_shift_miss(true)
		"DOUBLE":
			if key_code == KEY_SPACE:
				var target: float = DOUBLE_TARGETS[mini(dual_hits, DOUBLE_TARGETS.size() - 1)]
				if shift_value < target - DOUBLE_TOLERANCE:
					_shift_miss(true)
				elif shift_value > target + DOUBLE_TOLERANCE:
					_shift_miss(false)
				else:
					if absf(shift_value - target) > DOUBLE_TOLERANCE * DOUBLE_PERFECT_ACCURACY:
						dual_perfect = false
					dual_hits += 1
					_sound(SFX_SUCCESS)
					if dual_hits >= 2:
						_shift_success(dual_perfect)

func _judge_value(value: float) -> void:
	if not shift_active:
		return
	var edge: float = shift_width * 0.5
	if value < shift_center - edge:
		_shift_miss(true)
	elif value > shift_center + edge:
		_shift_miss(false)
	else:
		var accuracy: float = 1.0 - absf(value - shift_center) / edge
		_shift_success(accuracy >= PERFECT_ACCURACY)

func _shift_success(perfect: bool = false) -> void:
	shift_active = false
	hold_down = false
	combo += 1
	best_combo = maxi(best_combo, combo)
	if perfect:
		perfect_flash = 0.55
		score += PERFECT_SCORE + combo * 2
	else:
		score += GOOD_SCORE
	if shift_forced:
		shift_forced = false
		if forced_corner:
			forced_corner = false
			gear = CORNER_GEAR
			rpm = minf(IDLE_RPM + speed * RATIOS[gear], MAX_RPM)
			late_clock = 0.0
			score += 20
			_sound(SFX_SUCCESS)
			_notify("¡CURVA SUPERADA! MARCHA %d" % gear, 1.8)
			return
		gear = 1
		rpm = IDLE_RPM
		late_clock = 0.0
		score += 20
		_resolve_scenario()
		return
	gear = mini(gear + 1, 5)
	rpm = minf(IDLE_RPM + speed * RATIOS[gear], MAX_RPM)
	late_clock = 0.0
	_sound(SFX_SUCCESS)
	var title: String = "¡PERFECTO!" if perfect else "CAMBIO CORRECTO"
	_notify("%s  |  MARCHA %d" % [title, gear], 1.6)

## Fallo blando: el motor se cala, el coche pierde velocidad y la cadena se rompe.
## Nunca termina la partida; solo el sobre-régimen y saltarse un alto lo hacen.
func _shift_miss(early: bool) -> void:
	if shift_forced:
		if not forced_corner:
			_scenario_fail()
			return
		shift_forced = false
		forced_corner = false
	if not _is_driving():
		return
	shift_active = false
	hold_down = false
	combo = 0
	stall_clock = STALL_TIME
	_sound(SFX_FAILURE)
	_notify("¡CALADO! PIERDES TIEMPO" if early else "¡TARDE! PIERDES TIEMPO", 2.0)

func _blow_engine() -> void:
	if not _is_driving():
		return
	shift_active = false
	hold_down = false
	combo = 0
	stall_clock = 0.0
	failure_clock = FAIL_CLOCK
	shake_clock = 0.0
	phase = "FAIL_LATE"
	_sound(SFX_FAILURE)
	end_reason = "Motor roto: sobrerrevolución."
	_notify("SOBRERREVOLUCIÓN: MOTOR DESTRUIDO", 3.0)
	_save_record_if_better()

# ESCENARIOS

## Limite de velocidad para llegar frenando a la linea del escenario pendiente.
## Fuera de juego cuando el escenario ya arranco o el taxi lo supero.
func _scenario_approach_limit() -> float:
	if scenario_path_index < 0 or not is_instance_valid(scenario):
		return INF
	var offset: Vector3 = taxi.position - scenario_stop
	offset.y = 0.0
	if offset.dot(scenario_forward) > 0.0:
		return INF
	return sqrt(2.0 * TaxiCar.BRAKE * offset.length())

## Dispara el minijuego forzado cuando el taxi ya esta cerca de la linea de parada
## (y todavia no la ha rebasado).
func _scenario_due() -> bool:
	if scenario_path_index < 0 or not is_instance_valid(scenario):
		return false
	var offset: Vector3 = taxi.position - scenario_stop
	offset.y = 0.0
	return offset.dot(scenario_forward) <= 0.0 and offset.length() <= SCENARIO_TRIGGER_DISTANCE

## Las curvas tambien son escenarios: al acercarse a un giro con una marcha
## demasiado alta se lanza un minijuego forzado para reducir a `CORNER_GEAR`.
func _corner_due() -> bool:
	if path_index <= 0 or path_index >= path.size():
		return false
	if corner_consumed_index == path_index or not _turn_at(path_index):
		return false
	var point: Vector3 = city.grid_pos(path[path_index])
	var offset: Vector3 = taxi.position - point
	offset.y = 0.0
	return offset.length() <= CORNER_TRIGGER_DISTANCE

func _start_corner() -> void:
	corner_consumed_index = path_index
	if gear <= CORNER_GEAR:
		return
	forced_corner = true
	_begin_minigame(true)

## Cierto si el taxi ya rebaso la linea de parada del escenario pendiente.
## Si ocurre antes de resolver el alto (por ejemplo, porque una calada lo
## arrastro), se considera saltarse el escenario y termina la partida.
func _past_scenario_stop() -> bool:
	var offset: Vector3 = taxi.position - scenario_stop
	offset.y = 0.0
	return offset.dot(scenario_forward) > 0.0

func _start_scenario() -> void:
	scenario_state = ScenarioState.APPROACH
	scenario_ready = false
	_sound(SFX_PASSENGER)
	_begin_minigame(true)

## Lleva el taxi hasta la linea del escenario y espera a que se despeje.
## `delta` es el tiempo de conduccion (ralentizado en minijuegos); `real_delta`
## mantiene la espera del escenario a tiempo real.
## Antes de la linea frena con la curva normal; solo durante la espera rueda
## a `CREEP_SPEED`, lo justo para no atravesar el cruce antes de tiempo.
func _update_scenario(delta: float, real_delta: float) -> void:
	while path_index < path.size() and path_index < scenario_path_index:
		var point: Vector3 = city.grid_pos(path[path_index])
		var heading: Vector3 = point - taxi.position
		heading.y = 0.0
		var turning_here: bool = _turn_at(path_index)
		var reached: bool = false
		if turning_here:
			reached = heading.length() <= TaxiCar.CORNER_LOOKAHEAD
		else:
			reached = (heading.length() < TaxiCar.ARRIVAL_RADIUS
				or _passed_waypoint(point, city.grid_pos(path[path_index - 1])))
		if reached:
			current_grid = path[path_index]
			path_index += 1
			_update_gps_path()
			continue
		taxi.drive_to(point, taxi.position.distance_to(scenario_stop), turning_here, delta)
		return
	if (scenario_ready and scenario_state == ScenarioState.APPROACH
			and taxi.position.distance_to(scenario_stop) <= SCENARIO_LINE_REACHED):
		_begin_scenario_wait()
	var target: Vector3 = scenario_stop
	if scenario_state == ScenarioState.WAITING:
		taxi.speed_limit = minf(taxi.speed_limit, CREEP_SPEED)
		target = scenario_release
	taxi.drive_to(target, taxi.position.distance_to(target), false, delta)
	if scenario_state != ScenarioState.WAITING:
		return
	scenario_timer = maxf(0.0, scenario_timer - real_delta)
	if scenario_timer <= 0.0:
		_clear_scenario()

## El minijuego forzado ya esta ganado: primera metida, falta rodar hasta la linea.
func _resolve_scenario() -> void:
	scenario_ready = true
	_notify("¡ALTO CORRECTO! RUEDA HASTA LA LÍNEA", 1.6)

## El taxi ya esta en la linea: sin primera metida el alto no se supera.
func _begin_scenario_wait() -> void:
	if gear != 1:
		_scenario_fail()
		return
	scenario_state = ScenarioState.WAITING
	scenario_timer = scenario_wait
	if is_instance_valid(scenario):
		scenario.start_crossing()
	_sound(SFX_SUCCESS)

## Termina el escenario y devuelve el control de la conduccion.
## Tambien retira el plan: si no, _scenario_due() volveria a dispararlo en el acto.
func _clear_scenario() -> void:
	scenario_state = ScenarioState.NONE
	scenario_timer = 0.0
	scenario_path_index = -1
	scenario_ready = false
	if is_instance_valid(scenario):
		scenario.turn_green()
	_notify("VÍA LIBRE. ACELERA Y SUBE MARCHAS.", 1.6)

func _scenario_fail() -> void:
	if not _is_driving():
		return
	shift_active = false
	hold_down = false
	shift_forced = false
	forced_corner = false
	scenario_ready = false
	scenario_state = ScenarioState.NONE
	combo = 0
	failure_clock = SCENARIO_FAIL_CLOCK
	shake_clock = 0.0
	phase = "FAIL_SCENARIO"
	end_reason = SCENARIO_MISSES[scenario_kind]
	_sound(SFX_FAILURE)
	_notify("¡%s! FIN DEL TURNO" % scenario_label, 3.0)
	_save_record_if_better()

## Elige el escenario de este tramo y lo construye sobre una celda de la ruta.
func _plan_scenarios() -> void:
	if is_instance_valid(scenario):
		scenario.queue_free()
	scenario = null
	scenario_state = ScenarioState.NONE
	scenario_path_index = -1
	scenario_timer = 0.0
	scenario_ready = false
	scenario_forward = Vector3(0.0, 0.0, -1.0)
	shift_forced = false
	forced_corner = false
	corner_consumed_index = -1
	if path.size() < 6:
		return
	var straight: Array[int] = []
	var any_cell: Array[int] = []
	for candidate: int in range(3, path.size() - 1):
		any_cell.append(candidate)
		if not _turn_at(candidate):
			straight.append(candidate)
	var candidates: Array[int] = straight if not straight.is_empty() else any_cell
	if candidates.is_empty():
		return
	var index: int = candidates[rng.randi_range(0, candidates.size() - 1)]
	scenario_path_index = index
	scenario_cell = path[index]
	var next_kind: int = scenario_cycle % SCENARIO_LABELS.size()
	scenario_cycle = (scenario_cycle + 1) % SCENARIO_LABELS.size()
	match next_kind:
		0:
			scenario_kind = RoadScenario.Kind.RED_LIGHT
		1:
			scenario_kind = RoadScenario.Kind.STOP_SIGN
		_:
			scenario_kind = RoadScenario.Kind.PEDESTRIAN
	scenario_wait = SCENARIO_WAITS[scenario_kind]
	scenario_label = SCENARIO_LABELS[scenario_kind]
	scenario_hint = SCENARIO_HINTS[scenario_kind]
	var ahead: Vector2i = path[index] - path[index - 1]
	var forward: Vector3 = Vector3(float(ahead.x), 0.0, float(ahead.y)).normalized()
	scenario_forward = forward
	scenario_stop = city.grid_pos(scenario_cell) - forward * TaxiCar.STOP_GAP
	scenario_release = city.grid_pos(scenario_cell) + forward * (CityMap.STEP * 0.5)
	scenario = RoadScenario.new()
	scenario.name = "Escenario"
	add_child(scenario)
	scenario.position = city.grid_pos(scenario_cell)
	scenario.rotation.y = atan2(-forward.x, -forward.z)
	scenario.setup(scenario_kind)

func _end_game() -> void:
	phase = "GAME_OVER"
	speed = 0.0
	camera.position.x = -0.42
	camera.rotation_degrees.z = 0.0

func _on_route_end() -> void:
	speed = 0.0
	gear = 1
	rpm = IDLE_RPM
	late_clock = 0.0
	shift_active = false
	shift_forced = false
	forced_corner = false
	corner_consumed_index = -1
	scenario_state = ScenarioState.NONE
	scenario_path_index = -1
	scenario_timer = 0.0
	scenario_ready = false
	if phase == "TO_PICKUP":
		_start_boarding()
	elif phase == "TO_DROPOFF":
		_start_exiting()

func _random_destination(from_cell: Vector2i) -> Vector2i:
	var offset := Vector2i.ZERO
	var attempts: int = 0
	while attempts < 100:
		offset = Vector2i(rng.randi_range(-8, 8), rng.randi_range(-8, 8))
		var blocks: int = absi(offset.x) + absi(offset.y)
		if blocks >= ROUTE_MIN_BLOCKS and blocks <= ROUTE_MAX_BLOCKS:
			break
		attempts += 1
	return from_cell + offset

func _set_route(from_cell: Vector2i, to_cell: Vector2i, new_phase: String) -> void:
	path.clear()
	var at := from_cell
	path.append(at)
	while at != to_cell:
		var choose_x: bool = rng.randf() < 0.5
		if at.x == to_cell.x:
			choose_x = false
		if at.y == to_cell.y:
			choose_x = true
		var segment_length: int = rng.randi_range(ROUTE_MIN_SEGMENT, ROUTE_MAX_SEGMENT)
		for i in range(segment_length):
			if choose_x and at.x != to_cell.x:
				at.x += 1 if to_cell.x > at.x else -1
			elif not choose_x and at.y != to_cell.y:
				at.y += 1 if to_cell.y > at.y else -1
			else:
				break
			path.append(at)
	current_target = to_cell
	path_index = 1
	phase = new_phase
	_update_gps_path()
	_place_marker(to_cell)
	_plan_scenarios()

func _update_gps_path() -> void:
	if gps == null:
		return
	var visible: Array[Vector2i] = []
	for i in range(maxi(0, path_index - 1), path.size()):
		visible.append(path[i])
	gps.route = visible

func _new_pickup() -> void:
	pickup_grid = _random_destination(current_grid)
	if is_instance_valid(passenger):
		passenger.queue_free()
	passenger = PassengerScene.instantiate()
	passenger.name = "PasajeroEsperando"
	add_child(passenger)
	#passenger.set_state(&"WAITING")
	taxi.set_passenger_visible(false)
	
	passenger.set_passenger()
	
	current_target_label = "RECOGER CLIENTE"
	_set_route(current_grid, pickup_grid, "TO_PICKUP")
	# Se coloca en el lado del copiloto segun la direccion de llegada.
	var approach: Vector2i = path[path.size() - 1] - path[path.size() - 2]
	var heading := Vector3(float(approach.x), 0.0, float(approach.y))
	var yaw: float = atan2(-heading.x, -heading.z)
	passenger.position = city.grid_pos(pickup_grid) + Basis(Vector3.UP, yaw) * Vector3(3.5, 0.0, 0.2)
	_notify("NUEVO CLIENTE - CONSULTA EL GPS", 3.0)

func _start_boarding() -> void:
	phase = "BOARDING"
	current_target_label = "PASAJERO SUBIENDO"
	_sound(SFX_PASSENGER)
	_notify("ABRIENDO PUERTA DEL COPILOTO", 2.5)
	passenger.global_position = taxi.passenger_entry.global_position
	#passenger.set_state(&"ENTERING")
	active_animation = create_tween()
	active_animation.tween_property(door, "rotation:y", -1.13, 0.26)
	active_animation.tween_property(passenger, "global_position", taxi.to_global(Vector3(2.0, 0, 0.42)), 0.62)
	active_animation.tween_property(passenger, "global_position", taxi.to_global(Vector3(1.25, 0, 0.45)), 0.26)
	active_animation.tween_callback(Callable(self, "_finish_boarding"))

func _finish_boarding() -> void:
	if not is_instance_valid(passenger):
		return
	taxi.mount_passenger(passenger)
	#passenger.set_seated()
	passenger_onboard = true
	active_animation = create_tween()
	active_animation.tween_property(door, "rotation:y", 0.0, 0.26)
	active_animation.tween_callback(Callable(self, "_begin_dropoff"))

func _begin_dropoff() -> void:
	if phase != "BOARDING":
		return
	destination_grid = _random_destination(current_grid)
	current_target_label = "LLEVAR PASAJERO"
	trip_clock = 0.0
	_set_route(current_grid, destination_grid, "TO_DROPOFF")
	_notify("PASAJERO A BORDO. CUIDA EL MOTOR.", 2.4)

func _start_exiting() -> void:
	phase = "EXITING"
	current_target_label = "PASAJERO BAJANDO"
	_sound(SFX_PASSENGER)
	_notify("DESTINO ALCANZADO. ABRIENDO PUERTA.", 1.8)
	active_animation = create_tween()
	active_animation.tween_property(door, "rotation:y", -1.13, 0.24)
	active_animation.tween_callback(Callable(self, "_detach_passenger"))
	active_animation.tween_property(passenger, "global_position", taxi.to_global(Vector3(2.0, 0, 0.45)), 0.42)
	active_animation.tween_property(passenger, "global_position", taxi.passenger_exit.global_position, 0.60)
	active_animation.tween_callback(Callable(self, "_finish_exiting"))

func _detach_passenger() -> void:
	if not is_instance_valid(passenger):
		return
	taxi.unmount_passenger(passenger, self)
	var ground: Vector3 = passenger.global_position
	ground.y = 0.0
	passenger.global_position = ground
	#passenger.set_state(&"EXITING")

func _finish_exiting() -> void:
	if is_instance_valid(passenger):
		passenger.queue_free()
	passenger = null
	passenger_onboard = false
	active_animation = create_tween()
	active_animation.tween_property(door, "rotation:y", 0.0, 0.28)
	deliveries += 1
	var fare: int = projected_fare()
	cash += fare
	score += 100 + fare * 5
	combo = 0
	_save_record_if_better()
	_notify("CARRERA %d COMPLETADA  +%d EUR" % [deliveries, fare], 2.4)
	current_target_label = "BUSCANDO OTRO CLIENTE"
	# No hay victoria tras un numero fijo: el siguiente viaje empieza siempre.
	_new_pickup()

## Tiempo par del viaje actual: crece con la longitud de la ruta.
func trip_target() -> float:
	var blocks: int = maxi(0, path.size() - 1)
	return TRIP_TARGET_BASE + float(blocks) * TRIP_TARGET_PER_BLOCK

## Tarifa que se lleva el pasajero si llega ahora: rapidez + cadena de cambios.
func projected_fare() -> int:
	var time_bonus: float = (trip_target() - trip_clock) * FARE_PER_SECOND
	var total: int = int(round(FARE_PAR + time_bonus)) + combo * FARE_PER_COMBO
	return clampi(total, FARE_MIN, FARE_MAX)

func _place_marker(cell: Vector2i) -> void:
	if is_instance_valid(marker):
		marker.queue_free()
	marker = Node3D.new()
	marker.name = "DestinoActual"
	add_child(marker)
	marker.position = city.grid_pos(cell)
	_solid(marker, Vector3(0, 1.20, 0), Vector3(0.18, 2.3, 0.18), Color("#f5d488"))
	_solid(marker, Vector3(0, 2.55, 0), Vector3(0.98, 0.32, 0.98), Color("#86d6aa"))
	var sign: Label3D = Label3D.new()
	sign.text = "TAXI STOP"
	sign.pixel_size = 0.013
	sign.font_size = 35
	sign.position = Vector3(0, 3.1, 0)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.add_child(sign)

func _notify(text: String, seconds: float = 2.0) -> void:
	message = text
	message_timer = seconds

func _restart() -> void:
	if active_animation != null and active_animation.is_running():
		active_animation.kill()
	if is_instance_valid(passenger):
		passenger.queue_free()
	passenger = null
	if is_instance_valid(marker):
		marker.queue_free()
	marker = null
	if is_instance_valid(scenario):
		scenario.queue_free()
	scenario = null
	scenario_state = ScenarioState.NONE
	scenario_path_index = -1
	scenario_timer = 0.0
	scenario_ready = false
	scenario_forward = Vector3(0.0, 0.0, -1.0)
	shift_forced = false
	forced_corner = false
	corner_consumed_index = -1
	city.build_city(rng.randi_range(1, 2000000000))
	current_grid = Vector2i.ZERO
	taxi.reset_vehicle()
	taxi.position = city.grid_pos(current_grid)
	focus_scale = 1.0
	rpm = IDLE_RPM
	gear = 1
	deliveries = 0
	cash = 0
	score = 0
	combo = 0
	best_combo = 0
	trip_clock = 0.0
	stall_clock = 0.0
	perfect_flash = 0.0
	passenger_onboard = false
	shift_active = false
	hold_down = false
	late_clock = 0.0
	failure_clock = 0.0
	last_minigame = -1
	_new_pickup()

func _load_record() -> void:
	if not FileAccess.file_exists(SAVE_FILE):
		return
	var file := FileAccess.open(SAVE_FILE, FileAccess.READ)
	if file == null:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if data is Dictionary:
		record_trips = maxi(0, int(data.get("trips", 0)))
		record_score = maxi(0, int(data.get("points", 0)))

func _save_record_if_better() -> void:
	if deliveries < record_trips:
		return
	if deliveries == record_trips and score <= record_score:
		return
	record_trips = deliveries
	record_score = score
	var file := FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"trips": record_trips, "points": record_score}))
