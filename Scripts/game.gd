extends Node3D
class_name ShiftTaxiGame
## SHIFT TAXI 2.1 - Windows / Godot 4.x.
## El taxi conduce solo; el jugador supera minijuegos de subida y reduccion de marchas.
## Sectores infinitos, pasajeros animados, dos averias definitivas y record guardado.

const CityScene: PackedScene = preload("res://Scenes/city/City.tscn")
const TaxiScene: PackedScene = preload("res://Scenes/taxi/Taxi.tscn")
const PassengerScene: PackedScene = preload("res://Scenes/passenger/Passenger.tscn")
const GPSScene: PackedScene = preload("res://Scenes/ui/GPS.tscn")
const HUDScene: PackedScene = preload("res://Scenes/ui/HUD.tscn")
const BoardingCutsceneScene: PackedScene = preload("res://Scenes/cutscenes/BoardingCutscene.tscn")
const SFX_ENGINE: AudioStream = preload("res://audio/engine.wav")
const SFX_ENGINE_DRIVE: AudioStream = preload("res://audio/engine_drive.wav")
const SFX_ROAD: AudioStream = preload("res://audio/road_noise.wav")
const SFX_SHIFT_UP: AudioStream = preload("res://audio/gear_up.wav")
const SFX_SHIFT_DOWN: AudioStream = preload("res://audio/gear_down.wav")
const SFX_ARCADE: AudioStream = preload("res://audio/arcade_theme.wav")
const SFX_SUCCESS: AudioStream = preload("res://audio/success.wav")
const SFX_FAILURE: AudioStream = preload("res://audio/failure.wav")
const SFX_PASSENGER: AudioStream = preload("res://audio/passenger.wav")

const GPS_SIZE: Vector2i = Vector2i(256, 160)
const ROAD_VOLUME_MIN_DB: float = -52.0
const ROAD_VOLUME_MAX_DB: float = -27.0
const ROAD_PITCH_MIN: float = 0.88
const ROAD_PITCH_MAX: float = 1.12
const ENGINE_VOLUME_DRIVE_DB: float = -7.0
const ENGINE_VOLUME_AMBIENT_DB: float = -18.0
const ENGINE_VOLUME_PAUSE_DB: float = -30.0
const ENGINE_DRIVE_VOLUME_MIN_DB: float = -26.0
const ENGINE_DRIVE_VOLUME_MAX_DB: float = -9.0
const ENGINE_DRIVE_PITCH_MIN: float = 0.8
const ENGINE_DRIVE_PITCH_MAX: float = 2.1
const SHIFT_VOLUME_DB: float = -18.0
const SFX_VOLUME_DB: float = -7.0
const SILENT_DB: float = -60.0
const MUSIC_VOLUME_DB: float = -34.0

# Cada marcha tiene un tope de velocidad; el RPM depende solo de velocidad y marcha.
# Saltos amplios (~0.58) para que al subir de marcha el RPM caiga claramente por
# debajo de la zona verde (GOOD_SHIFT_RPM), incluso si se cambia tarde. La 4a y
# la 5a son largas; la 5a cruza el tope de velocidad por debajo de la zona verde.
const RATIOS: Array[float] = [0.0, 720.0, 420.0, 245.0, 150.0, 100.0]
const GEAR_TOP_SPEEDS: Array[float] = [0.0, 7.9, 13.5, TaxiCar.SPEED_CAP, TaxiCar.SPEED_CAP, TaxiCar.SPEED_CAP]
const IDLE_RPM: float = 850.0
const MAX_RPM: float = 7200.0
const MIN_SHIFT_RPM: float = 3500.0
const GOOD_SHIFT_RPM: float = 4200.0
const DAMAGE_RPM: float = 6550.0
# Reduccion: margen para reaccionar antes de que el motor se cale. Al reducir a
# 2600 RPM el RPM de la marcha inferior queda por debajo de GOOD_SHIFT_RPM.
const MAX_DOWNSHIFT_RPM: float = 2600.0
const GOOD_DOWNSHIFT_RPM: float = 2600.0
const STALL_RPM: float = 2300.0
const STALL_GRACE: float = 1.6
# Velocidad máxima al acercarse a una parada obligatoria ya en primera.
const STOP_APPROACH_SPEED: float = 4.5
# RPM maximo permitido al acercarse a una curva o parada para evitar avisos de subida.
const APPROACH_MAX_RPM: float = 3950.0
const CORNER_APPROACH_DISTANCE: float = 22.0
const SCENARIO_APPROACH_DISTANCE: float = 34.0
# Velocidad mínima de cada marcha al frenar (m/s), equivalente a 2600 RPM en
# cada marcha. Al reducir, la marcha inferior queda por debajo de GOOD_SHIFT_RPM.
const DOWNSHIFT_SPEEDS: Array[float] = [0.0, 0.0, 4.2, 7.1, 11.7, 17.5]
const DOWNSHIFT_GRACE: float = 2.5
const STOP_GRACE: float = 2.5
const ARRIVAL_BRAKE_MARGIN: float = 3.0
const PUMP_PRESSES: int = 6
const PUMP_TIME: float = 2.4
const BALANCE_TIME: float = 3.8
const BALANCE_HOLD: float = 0.65
const MEMORY_PREVIEW: float = 1.0
const MEMORY_TIME: float = 3.6
const MINIGAME_TIME_SCALE: float = 0.18
const DOUBLE_TARGETS: Array[float] = [0.30, 0.72]
const DOUBLE_TOLERANCE: float = 0.055
const SAVE_FILE: String = "user://shift_taxi_record.json"
const MINIGAMES: Array[String] = ["TIMING", "SEQUENCE", "CHARGE", "DOUBLE"]
const DOWN_MINIGAMES: Array[String] = ["PUMP", "BALANCE", "MEMORY"]
const SEQUENCE_KEYS: Array[int] = [KEY_A, KEY_S, KEY_D, KEY_F]

# ESCENARIOS URBANOS: aparecen en la ruta y obligan a reducir a primera.
enum ScenarioState { NONE, APPROACH, WAITING }

# Distancia (m) a la linea de parada para lanzar el escenario. Se avisa con
# margen para que el jugador pulse Q antes de la linea segura.
const SCENARIO_TRIGGER_DISTANCE: float = 18.0
# Linea segura: si la reduccion no esta hecha (gear > 1) al llegar aqui, el
# escenario falla en el acto; el taxi no se detiene a esperar la marcha.
const SCENARIO_SAFE_DISTANCE: float = 4.0
const SCENARIO_WAITS: Array[float] = [1.5, 1.5, 1.5]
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
var engine_drive_player: AudioStreamPlayer = null
var road_player: AudioStreamPlayer = null
var music_player: AudioStreamPlayer = null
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
var shift_start_speed: float = 0.0
var minigame_kind: String = "TIMING"
var last_minigame: int = -1
var last_down_minigame: int = -1
var shift_direction: int = 1
var shift_target_gear: int = 1
var downshift_pending: bool = false
var downshift_clock: float = 0.0
var arrival_stop_pending: bool = false
var stop_clock: float = 0.0
var pump_hits: int = 0
var balance_elapsed: float = 0.0
var minigame_elapsed: float = 0.0
var shift_value: float = 0.0
var shift_center: float = 0.54
var shift_width: float = 0.13
var sequence: Array[int] = []
var sequence_index: int = 0
var hold_down: bool = false
var dual_hits: int = 0

var failure_clock: float = 0.0
var late_clock: float = 0.0
var stall_clock: float = 0.0
var failure_title: String = ""
var failed_early: bool = false
var end_reason: String = ""
var message: String = ""
var message_timer: float = 0.0
var shake_clock: float = 0.0
var active_animation: Tween
var boarding_cutscene: BoardingCutscene = null

var scenario: RoadScenario = null
var scenario_state: ScenarioState = ScenarioState.NONE
var scenario_kind: RoadScenario.Kind = RoadScenario.Kind.RED_LIGHT
var scenario_path_index: int = -1
var scenario_cell: Vector2i = Vector2i.ZERO
var scenario_stop: Vector3 = Vector3.ZERO
var scenario_forward: Vector3 = Vector3.FORWARD
var scenario_timer: float = 0.0
var scenario_wait: float = 0.0
var scenario_label: String = ""
var scenario_hint: String = ""
var scenario_cycle: int = 0
var scenario_started: bool = false
var shift_forced: bool = false

var weather: WeatherSystem = null
var world_environment: WorldEnvironment = null
var sun: DirectionalLight3D = null

func _ready() -> void:
	rng.randomize()
	_create_environment()
	city = CityScene.instantiate() as CityMap
	city.name = "CiudadInfinita"
	add_child(city)
	city.build_city(rng.randi_range(1, 2000000000))
	_create_taxi()
	_create_weather()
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
	world_environment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#92a3ad")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c1c9bf")
	env.ambient_light_energy = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color("#92a3ad")
	env.fog_density = 0.006
	world_environment.environment = env
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = false
	add_child(sun)

func _create_weather() -> void:
	weather = WeatherSystem.new()
	weather.name = "Clima"
	add_child(weather)
	if world_environment == null or world_environment.environment == null or sun == null or camera == null:
		return
	weather.setup(world_environment.environment, sun, camera)
	weather.apply_random(true)
	weather.set_paused(phase == "PAUSE" or phase == "MENU")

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
	taxi.set_dashboard_state(rpm, gear)

func _create_audio() -> void:
	AudioUtil.enable_loop(SFX_ENGINE)
	engine_player = AudioStreamPlayer.new()
	engine_player.stream = SFX_ENGINE
	engine_player.volume_db = ENGINE_VOLUME_AMBIENT_DB
	add_child(engine_player)
	engine_player.play()
	AudioUtil.enable_loop(SFX_ENGINE_DRIVE)
	engine_drive_player = AudioStreamPlayer.new()
	engine_drive_player.stream = SFX_ENGINE_DRIVE
	engine_drive_player.volume_db = SILENT_DB
	engine_drive_player.pitch_scale = ENGINE_DRIVE_PITCH_MIN
	add_child(engine_drive_player)
	engine_drive_player.play()
	AudioUtil.enable_loop(SFX_ROAD)
	road_player = AudioStreamPlayer.new()
	road_player.stream = SFX_ROAD
	road_player.volume_db = SILENT_DB
	road_player.pitch_scale = ROAD_PITCH_MIN
	add_child(road_player)
	road_player.play()
	AudioUtil.enable_loop(SFX_ARCADE)
	music_player = AudioStreamPlayer.new()
	music_player.stream = SFX_ARCADE
	music_player.volume_db = MUSIC_VOLUME_DB
	add_child(music_player)
	music_player.play()
	fx_player = AudioStreamPlayer.new()
	fx_player.volume_db = SFX_VOLUME_DB
	add_child(fx_player)

func _sound(sfx: AudioStream, volume_db: float = SFX_VOLUME_DB) -> void:
	if fx_player != null:
		fx_player.stop()
		fx_player.stream = sfx
		fx_player.volume_db = volume_db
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

	# CHARGE juzga al soltar; BALANCE permite pulsar y soltar varias veces.
	if _is_driving() and shift_active and key.keycode == KEY_SPACE:
		if minigame_kind == "CHARGE":
			if key.pressed:
				hold_down = true
			elif hold_down:
				hold_down = false
				_judge_value(shift_value)
			return
		if minigame_kind == "BALANCE":
			hold_down = key.pressed
			return
	if not key.pressed:
		return

	if key.keycode == KEY_ESCAPE:
		if phase == "PAUSE":
			phase = paused_phase
		elif _is_driving():
			paused_phase = phase
			hold_down = false
			phase = "PAUSE"
		elif phase == "GAME_OVER":
			phase = "MENU"
			current_target_label = "INICIAR TURNO"
		return
	if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		if phase == "MENU" or phase == "GAME_OVER":
			_restart()
		return
	if key.keycode == KEY_R and phase == "GAME_OVER":
		_restart()
		return
	if not _is_driving():
		return
	if shift_active:
		_minigame_key(key.keycode)
		return
	if event.is_action_pressed("shift_up"):
		_start_shift()
	elif event.is_action_pressed("shift_down"):
		_start_downshift()

func _is_driving() -> bool:
	return phase == "TO_PICKUP" or phase == "TO_DROPOFF"

func _rpm_for(gear_index: int, velocity: float) -> float:
	var index: int = clampi(gear_index, 1, RATIOS.size() - 1)
	return clampf(IDLE_RPM + maxf(0.0, velocity) * RATIOS[index], IDLE_RPM, MAX_RPM)

func _exit_tree() -> void:
	for player: AudioStreamPlayer in [engine_player, engine_drive_player, road_player, music_player, fx_player]:
		if player != null:
			player.stop()
			player.stream = null

func _physics_process(delta: float) -> void:
	if phase == "PAUSE" or not _is_driving():
		return
	taxi.speed_limit = GEAR_TOP_SPEEDS[clampi(gear, 1, GEAR_TOP_SPEEDS.size() - 1)]
	var next_corner_dist: float = _distance_to_next_corner()
	var next_scenario_dist: float = _distance_to_scenario_stop()
	var near_corner: bool = next_corner_dist >= 0.0 and next_corner_dist <= CORNER_APPROACH_DISTANCE
	var near_scenario: bool = next_scenario_dist >= 0.0 and next_scenario_dist <= SCENARIO_APPROACH_DISTANCE
	if near_corner or near_scenario or is_full_stop():
		var approach_rpm_speed: float = (APPROACH_MAX_RPM - IDLE_RPM) / RATIOS[clampi(gear, 1, RATIOS.size() - 1)]
		taxi.speed_limit = minf(taxi.speed_limit, approach_rpm_speed)
	if near_scenario:
		taxi.speed_limit = minf(taxi.speed_limit,
			sqrt(2.0 * TaxiCar.APPROACH_BRAKE * maxf(0.0, next_scenario_dist)))
	if gear <= 1 and is_full_stop():
		taxi.speed_limit = minf(taxi.speed_limit, STOP_APPROACH_SPEED)
	# Evita que el taxi vuelva a acelerar demasiado antes de reducir o durante un minijuego.
	if downshift_pending or (shift_active and shift_direction < 0 and shift_target_gear > 0 and not is_full_stop()):
		taxi.speed_limit = minf(taxi.speed_limit, DOWNSHIFT_SPEEDS[gear])
	if shift_active:
		taxi.speed_limit = minf(taxi.speed_limit, shift_start_speed)
	var previous_speed: float = speed
	taxi.route_speed_limited = false
	_drive(delta * focus_scale, delta)
	if _is_driving():
		_check_scenario_distance()
	if _is_driving() and not shift_active:
		rpm = _rpm_for(gear, speed)
		_update_downshift_request(previous_speed)


func _process(delta: float) -> void:
	var minigame_active: bool = shift_active and _is_driving()
	var paused: bool = phase == "PAUSE"
	if weather != null:
		weather.set_paused(paused or phase == "MENU")
		weather.set_minigame_ducked(minigame_active)
	# Solo se pausa de verdad con ESC; en minijuego el fondo baja mucho de volumen.
	for player: AudioStreamPlayer in [engine_player, engine_drive_player, road_player, music_player]:
		if player != null:
			player.stream_paused = paused
	if paused:
		if engine_player != null:
			engine_player.volume_db = ENGINE_VOLUME_PAUSE_DB
		if engine_drive_player != null:
			engine_drive_player.volume_db = SILENT_DB
		if road_player != null:
			road_player.volume_db = SILENT_DB
		return
	if music_player != null:
		music_player.volume_db = MUSIC_VOLUME_DB
	if engine_player != null:
		engine_player.pitch_scale = clampf(rpm / 2400.0, 0.6, 3.3)
		engine_player.volume_db = ENGINE_VOLUME_DRIVE_DB if _is_driving() else ENGINE_VOLUME_AMBIENT_DB
	if engine_drive_player != null:
		var rpm_ratio: float = clampf((rpm - IDLE_RPM) / (MAX_RPM - IDLE_RPM), 0.0, 1.0)
		var drive_target: float = SILENT_DB
		if _is_driving():
			drive_target = lerpf(ENGINE_DRIVE_VOLUME_MIN_DB, ENGINE_DRIVE_VOLUME_MAX_DB, rpm_ratio)
		engine_drive_player.volume_db = move_toward(engine_drive_player.volume_db, drive_target, delta * 36.0)
		engine_drive_player.pitch_scale = lerpf(ENGINE_DRIVE_PITCH_MIN, ENGINE_DRIVE_PITCH_MAX, rpm_ratio)
	if road_player != null:
		var speed_ratio: float = clampf(speed / TaxiCar.SPEED_CAP, 0.0, 1.0)
		var road_target: float = SILENT_DB
		if _is_driving():
			road_target = lerpf(ROAD_VOLUME_MIN_DB, ROAD_VOLUME_MAX_DB, sqrt(speed_ratio))
		road_player.volume_db = move_toward(road_player.volume_db, road_target, delta * 40.0)
		road_player.pitch_scale = lerpf(ROAD_PITCH_MIN, ROAD_PITCH_MAX, speed_ratio)
	if minigame_active:
		# El fondo sigue sonando, pero muy bajo, para no tapar el minijuego.
		for player: AudioStreamPlayer in [engine_player, engine_drive_player, road_player, music_player]:
			if player != null:
				player.volume_db = AudioUtil.MINIGAME_VOLUME_DB
	if message_timer > 0.0:
		message_timer = maxf(0.0, message_timer - delta)

	var focus_target: float = MINIGAME_TIME_SCALE if (shift_active and _is_driving()) else 1.0
	focus_scale = move_toward(focus_scale, focus_target, delta * 8.0)

	if _is_driving():
		if shift_active:
			_tick_minigame(delta)
		if _is_driving():
			if (not is_full_stop() and not shift_active
					and gear < 5 and rpm >= DAMAGE_RPM):
				late_clock += delta
				if late_clock > 0.42:
					_fail(false)
			else:
				late_clock = 0.0
			if _is_driving():
				_check_stall(delta)
			if _is_driving():
				_check_stop_deadline(delta)
	elif phase == "FAIL_EARLY" or phase == "FAIL_LATE" or phase == "FAIL_SCENARIO":
		failure_clock -= delta
		shake_clock += delta
		var amount: float = 0.080
		if phase == "FAIL_EARLY":
			amount = 0.045
		elif phase == "FAIL_SCENARIO":
			amount = 0.130
		camera.position.x = -0.34 + sin(shake_clock * 46.0) * amount
		camera.rotation_degrees.z = sin(shake_clock * 40.0) * 2.3
		if phase == "FAIL_EARLY":
			speed = move_toward(speed, 0.0, 7.0 * delta)
			rpm = move_toward(rpm, 0.0, 2100.0 * delta)
		elif phase == "FAIL_SCENARIO":
			speed = move_toward(speed, 0.0, 14.0 * delta)
			rpm = move_toward(rpm, IDLE_RPM, 2400.0 * delta)
		else:
			speed = move_toward(speed, 0.0, 4.0 * delta)
			rpm = 7200.0 + sin(shake_clock * 30.0) * 250.0
		if failure_clock <= 0.0:
			_end_game()
	else:
		camera.position.x = lerpf(camera.position.x, -0.34, minf(1.0, delta * 6.0))
		camera.rotation_degrees.z = lerpf(camera.rotation_degrees.z, 0.0, minf(1.0, delta * 6.0))
		rpm = IDLE_RPM

	var yaw_target: float = deg_to_rad(-48.0) if phase == "EXITING" else 0.0
	camera.rotation.y = lerp_angle(camera.rotation.y, yaw_target, minf(1.0, delta * 2.5))
	if is_instance_valid(taxi):
		taxi.set_dashboard_state(rpm, gear)
	if gps != null:
		gps.vehicle_pos = taxi.position
		gps.vehicle_yaw = taxi.rotation.y
		gps.target = current_target
		gps.destination_label = "DESTINO" if passenger_onboard else "RECOGER"
		gps.queue_redraw()

func _drive(delta: float, real_delta: float) -> void:
	if scenario_state == ScenarioState.NONE and _scenario_due():
		if not shift_active or shift_direction < 0:
			_start_scenario()
		elif gear > 1:
			var to_stop: Vector3 = scenario_stop - taxi.position
			to_stop.y = 0.0
			if to_stop.length() <= SCENARIO_SAFE_DISTANCE:
				_scenario_fail()
				return
	if scenario_state != ScenarioState.NONE:
		_update_scenario(delta, real_delta)
		city.stream_around(taxi.position)
		if scenario_state != ScenarioState.NONE:
			return
	if path_index >= path.size():
		_on_route_end()
		return
	var point: Vector3 = city.grid_pos(path[path_index])
	var heading: Vector3 = point - taxi.position
	heading.y = 0.0
	var turning_here: bool = _turn_at(path_index)
	var is_last: bool = path_index >= path.size() - 1
	if is_last and heading.length() <= speed * speed / (2.0 * TaxiCar.BRAKE) + ARRIVAL_BRAKE_MARGIN:
		_start_arrival_stop()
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
	var scenario_dist: float = _distance_to_scenario_stop()
	if scenario_dist >= 0.0:
		remaining = minf(remaining, scenario_dist)
	taxi.drive_to(point, remaining, turning_here, delta, _distance_to_next_corner())
	city.stream_around(taxi.position)

func _distance_to_next_corner() -> float:
	if path_index >= path.size() or not is_instance_valid(taxi):
		return -1.0
	var first_point: Vector3 = city.grid_pos(path[path_index])
	var delta_vec: Vector3 = first_point - taxi.position
	delta_vec.y = 0.0
	var dist: float = delta_vec.length()
	var max_check: int = mini(path.size() - 1, path_index + 2)
	for i: int in range(path_index, max_check + 1):
		if i > path_index:
			dist += CityMap.STEP
		if _turn_at(i):
			return dist
	return -1.0

func _distance_to_scenario_stop() -> float:
	if scenario_path_index < 0 or not is_instance_valid(scenario) or not is_instance_valid(taxi):
		return -1.0
	if path_index > scenario_path_index:
		return -1.0
	if path_index == scenario_path_index:
		var offset: Vector3 = scenario_stop - taxi.position
		offset.y = 0.0
		if offset.dot(scenario_forward) < -TaxiCar.ARRIVAL_RADIUS:
			return -1.0
		return offset.length()
	var first_point: Vector3 = city.grid_pos(path[path_index])
	var delta_vec: Vector3 = first_point - taxi.position
	delta_vec.y = 0.0
	var cells_after: int = scenario_path_index - path_index
	return maxf(0.0, delta_vec.length() + float(cells_after) * CityMap.STEP - TaxiCar.STOP_GAP)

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

func _start_shift() -> void:
	if is_full_stop() or downshift_pending:
		_notify("PRIMERO REDUCE CON Q", 1.6)
		return
	if gear >= 5:
		_notify("YA ESTÁS EN QUINTA", 1.5)
		return
	if rpm < MIN_SHIFT_RPM:
		_fail(true)
		return
	if rpm >= DAMAGE_RPM:
		_fail(false)
		return
	_begin_minigame(false)

# Una parada completa tiene prioridad sobre cualquier reducción ordinaria.
func is_full_stop() -> bool:
	return scenario_state != ScenarioState.NONE or arrival_stop_pending

func _clear_downshift_request() -> void:
	downshift_pending = false
	downshift_clock = 0.0
	stall_clock = 0.0

func _start_arrival_stop() -> void:
	if arrival_stop_pending:
		return
	arrival_stop_pending = true
	stop_clock = 0.0
	_clear_downshift_request()
	# Si Q ya inició una reducción mientras frenábamos, la misma prueba
	# sirve para detenerse: no se abre un segundo minijuego.
	if shift_active and shift_direction < 0:
		shift_target_gear = 1

func _start_downshift() -> void:
	if gear <= 1:
		_notify("YA ESTÁS EN PRIMERA", 1.5)
		if scenario_state == ScenarioState.APPROACH:
			_resolve_scenario()
		return
	if scenario_state == ScenarioState.APPROACH:
		_begin_minigame(true, -1, 1)
		return
	if scenario_state == ScenarioState.WAITING:
		return
	if arrival_stop_pending:
		_begin_minigame(false, -1, 1)
		return
	if not downshift_pending and rpm > MAX_DOWNSHIFT_RPM:
		_notify("ESPERA A QUE BAJE LA VELOCIDAD", 1.6)
		return
	_begin_minigame(false, -1)

func _update_downshift_request(previous_speed: float) -> void:
	if is_full_stop() or shift_active or gear <= 1:
		return
	# Se pide la marcha inferior cuando la velocidad cae por debajo del
	# mínimo, aunque todavía no se haya alcanzado la zona de calado.
	var threshold: float = DOWNSHIFT_SPEEDS[gear]
	var slowing: bool = speed < previous_speed - 0.001
	var slow_section: bool = taxi.route_speed_limited and taxi.route_target_speed <= threshold
	if not downshift_pending and speed <= threshold and (slowing or slow_section):
		downshift_pending = true
		downshift_clock = 0.0

func _check_stall(delta: float) -> void:
	if is_full_stop() or gear <= 1 or shift_active:
		stall_clock = 0.0
		return
	if downshift_pending:
		downshift_clock += delta
		if downshift_clock >= DOWNSHIFT_GRACE:
			_fail(true, "CALADO: NO REDUJISTE AL FRENAR", "NO REDUJISTE A TIEMPO")
			return
	if rpm >= STALL_RPM:
		stall_clock = 0.0
	else:
		stall_clock += delta
		if stall_clock >= STALL_GRACE:
			_fail(true, "CALADO: RPM DEMASIADO BAJAS", "NO REDUJISTE A TIEMPO")

func _check_scenario_distance() -> void:
	if scenario_state != ScenarioState.APPROACH or gear <= 1 or not is_instance_valid(taxi):
		return
	var offset: Vector3 = scenario_stop - taxi.position
	offset.y = 0.0
	if offset.length() <= SCENARIO_SAFE_DISTANCE:
		_scenario_fail()

func _check_stop_deadline(delta: float) -> void:
	if shift_active or speed > 0.25:
		return
	# Solo la parada final del viaje espera a que el jugador reduzca.
	# En los escenarios la reduccion se exige antes de la distancia segura.
	if arrival_stop_pending and gear > 1:
		stop_clock += delta
		if stop_clock >= STOP_GRACE:
			_fail(true, "CALADO: NO REDUJISTE EN LA PARADA", "PULSA Q A TIEMPO")

func _begin_minigame(forced: bool, direction: int = 1, target: int = 0) -> void:
	shift_active = true
	shift_start_speed = speed
	shift_forced = forced
	shift_direction = -1 if forced else direction
	shift_target_gear = target if target > 0 else clampi(gear + shift_direction, 1, 5)
	pump_hits = 0
	balance_elapsed = 0.0
	minigame_elapsed = 0.0
	shift_value = 0.0
	hold_down = false
	dual_hits = 0
	sequence.clear()
	sequence_index = 0
	shift_center = rng.randf_range(0.49, 0.65)
	shift_width = rng.randf_range(0.10, 0.135)
	var pool: Array[String] = DOWN_MINIGAMES if shift_direction < 0 else MINIGAMES
	var previous: int = last_down_minigame if shift_direction < 0 else last_minigame
	var index: int = rng.randi_range(0, pool.size() - 1)
	if index == previous:
		index = (index + rng.randi_range(1, pool.size() - 1)) % pool.size()
	if shift_direction < 0:
		last_down_minigame = index
	else:
		last_minigame = index
	minigame_kind = pool[index]
	if minigame_kind == "CHARGE":
		shift_center = rng.randf_range(0.52, 0.69)
		shift_width = 0.16
	elif minigame_kind == "SEQUENCE" or minigame_kind == "MEMORY":
		for i in range(3):
			sequence.append(SEQUENCE_KEYS[rng.randi_range(0, SEQUENCE_KEYS.size() - 1)])
	if minigame_kind == "BALANCE":
		shift_center = 0.56
		shift_width = 0.28
	if is_instance_valid(taxi):
		taxi.set_shift_state(true, shift_direction)
	if forced:
		_notify("¡%s! REDUCE CON EL MINIJUEGO" % scenario_label, 2.2)
	elif shift_direction < 0:
		_notify("¡REDUCE! SUPERA EL MINIJUEGO", 1.8)
	else:
		_notify("¡CAMBIO DE MARCHA! SUPERA EL MINIJUEGO", 1.8)

func _tick_minigame(delta: float) -> void:
	minigame_elapsed += delta
	match minigame_kind:
		"TIMING":
			shift_value = minigame_elapsed / 1.67
			if shift_value > shift_center + shift_width * 0.5:
				_fail(false)
		"SEQUENCE":
			shift_value = minigame_elapsed / 2.35
			if minigame_elapsed >= 2.35:
				_fail(false)
		"CHARGE":
			if hold_down:
				shift_value += delta * 0.72
				if shift_value > shift_center + shift_width * 0.5:
					_fail(false)
			if minigame_elapsed > 2.7:
				_fail(false)
		"DOUBLE":
			shift_value = minigame_elapsed / 2.15
			var next_target: float = DOUBLE_TARGETS[mini(dual_hits, DOUBLE_TARGETS.size() - 1)]
			if shift_value > next_target + DOUBLE_TOLERANCE:
				_fail(false)
		"PUMP":
			if minigame_elapsed >= PUMP_TIME:
				_fail_downshift()
		"BALANCE":
			var rate: float = 0.95 if hold_down else -0.65
			shift_value = clampf(shift_value + rate * delta, 0.0, 1.0)
			if absf(shift_value - shift_center) <= shift_width * 0.5:
				balance_elapsed += delta
			else:
				balance_elapsed = 0.0
			if balance_elapsed >= BALANCE_HOLD:
				_shift_success()
			elif minigame_elapsed >= BALANCE_TIME:
				_fail_downshift()
		"MEMORY":
			if minigame_elapsed >= MEMORY_TIME:
				_fail_downshift()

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
						_shift_success()
				else:
					_fail(true)
		"DOUBLE":
			if key_code == KEY_SPACE:
				var target: float = DOUBLE_TARGETS[mini(dual_hits, DOUBLE_TARGETS.size() - 1)]
				if shift_value < target - DOUBLE_TOLERANCE:
					_fail(true)
				elif shift_value > target + DOUBLE_TOLERANCE:
					_fail(false)
				else:
					dual_hits += 1
					_sound(SFX_SUCCESS)
					if dual_hits >= 2:
						_shift_success()
		"PUMP":
			if key_code == KEY_SPACE:
				pump_hits += 1
				if pump_hits >= PUMP_PRESSES:
					_shift_success()
		"MEMORY":
			if minigame_elapsed < MEMORY_PREVIEW:
				return
			if key_code in SEQUENCE_KEYS:
				if key_code != sequence[sequence_index]:
					_fail_downshift()
				else:
					sequence_index += 1
					if sequence_index >= sequence.size():
						_shift_success()

func _judge_value(value: float) -> void:
	if not shift_active:
		return
	if value < shift_center - shift_width * 0.5:
		_fail(true)
	elif value > shift_center + shift_width * 0.5:
		_fail(false)
	else:
		_shift_success()

func _shift_success() -> void:
	shift_active = false
	shift_start_speed = 0.0
	hold_down = false
	if is_instance_valid(taxi):
		taxi.set_shift_state(false, shift_direction)
	if shift_forced:
		shift_forced = false
		gear = 1
		speed = minf(speed, STOP_APPROACH_SPEED)
		rpm = _rpm_for(1, speed)
		late_clock = 0.0
		_clear_downshift_request()
		stop_clock = 0.0
		score += 20
		_sound(SFX_SHIFT_DOWN, SHIFT_VOLUME_DB)
		_resolve_scenario()
		return
	var target_gear: int = shift_target_gear
	if shift_direction < 0 and target_gear == 1 and is_full_stop():
		speed = minf(speed, STOP_APPROACH_SPEED)
	var target_rpm: float = _rpm_for(target_gear, speed)
	if shift_direction < 0 and target_rpm >= DAMAGE_RPM:
		var safe_speed: float = (DAMAGE_RPM - 150.0 - IDLE_RPM) / RATIOS[clampi(target_gear, 1, RATIOS.size() - 1)]
		speed = minf(speed, maxf(0.0, safe_speed))
		target_rpm = _rpm_for(target_gear, speed)
	gear = target_gear
	rpm = target_rpm
	late_clock = 0.0
	_clear_downshift_request()
	stop_clock = 0.0
	score += 15
	_sound(SFX_SHIFT_DOWN if shift_direction < 0 else SFX_SHIFT_UP, SHIFT_VOLUME_DB)
	var action: String = "REDUCCIÓN PERFECTA" if shift_direction < 0 else "CAMBIO PERFECTO"
	_notify("%s  |  MARCHA %d" % [action, gear], 2.0)

func _fail_downshift() -> void:
	_fail(true, "CALADO: MINIJUEGO DE REDUCCIÓN FALLIDO", "REDUCCIÓN FALLIDA")

func _fail(early: bool, custom_cause: String = "", custom_title: String = "") -> void:
	if is_instance_valid(taxi):
		taxi.set_shift_state(false, shift_direction)
	if shift_forced:
		_scenario_fail()
		return
	if not _is_driving():
		return
	shift_active = false
	shift_start_speed = 0.0
	hold_down = false
	failed_early = early
	failure_title = custom_title
	failure_clock = 2.4 if early else 2.1
	phase = "FAIL_EARLY" if early else "FAIL_LATE"
	_sound(SFX_FAILURE)
	var cause: String = "CALADO: CAMBIO PREMATURO" if early else "MOTOR ROTO: SOBRERREVOLUCIÓN"
	if not custom_cause.is_empty():
		cause = custom_cause
	if passenger_onboard:
		_notify("¡EL PASAJERO SE HA ENFADADO!", 3.0)
		#if is_instance_valid(passenger):
			#passenger.set_state(&"ANGRY")
		end_reason = "Pasajero enfadado. " + cause
	else:
		_notify("FIN DEL VIAJE", 3.0)
		end_reason = "Taxi vacío. " + cause
	_save_record_if_better()

# ESCENARIOS

func _scenario_due() -> bool:
	if scenario_path_index < 0 or not is_instance_valid(scenario) or not is_instance_valid(taxi):
		return false
	# Solo cuando el taxi esta en el tramo de aproximacion al escenario.
	if path_index < scenario_path_index - 1 or path_index > scenario_path_index:
		return false
	var offset: Vector3 = scenario_stop - taxi.position
	offset.y = 0.0
	if offset.dot(scenario_forward) < -TaxiCar.ARRIVAL_RADIUS:
		return false
	return offset.length() <= SCENARIO_TRIGGER_DISTANCE


func get_scenario_approach_fraction() -> float:
	if not is_instance_valid(taxi):
		return 1.0
	var offset: Vector3 = scenario_stop - taxi.position
	offset.y = 0.0
	var span: float = maxf(0.01, SCENARIO_TRIGGER_DISTANCE - SCENARIO_SAFE_DISTANCE)
	return clampf((offset.length() - SCENARIO_SAFE_DISTANCE) / span, 0.0, 1.0)

func _start_scenario() -> void:
	scenario_state = ScenarioState.APPROACH
	stop_clock = 0.0
	_clear_downshift_request()
	_sound(SFX_PASSENGER)
	if gear <= 1:
		# Ya va en primera: no hace falta reducir ni pulsar Q.
		_resolve_scenario()
	elif shift_active and shift_direction < 0:
		# Aprovecha el minijuego de reduccion que ya estaba en marcha.
		shift_forced = true
		shift_target_gear = 1
	else:
		# El jugador debe pulsar Q para iniciar la reduccion forzada.
		_notify("¡%s! PULSA Q PARA REDUCIR A PRIMERA" % scenario_label, 2.4)

## Frena el taxi en la linea del escenario y espera a que se despeje.
## `delta` es el tiempo de conduccion (ralentizado en minijuegos); `real_delta`
## mantiene la espera del escenario a tiempo real.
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
	var remaining: float = taxi.position.distance_to(scenario_stop)
	if remaining > TaxiCar.ARRIVAL_RADIUS:
		taxi.drive_to(scenario_stop, remaining, false, delta)
	else:
		taxi.position = scenario_stop
		taxi.speed = 0.0
	if scenario_state != ScenarioState.WAITING or taxi.speed > 0.25:
		return
	if not scenario_started:
		scenario_started = true
		if is_instance_valid(scenario):
			scenario.start_crossing()
	scenario_timer = maxf(0.0, scenario_timer - real_delta)
	if scenario_timer <= 0.0:
		_clear_scenario()

func _resolve_scenario() -> void:
	scenario_state = ScenarioState.WAITING
	scenario_timer = scenario_wait
	scenario_started = false
	_notify("¡ALTO CORRECTO! %s" % scenario_hint, 2.4)

## Termina el escenario y devuelve el control de la conduccion.
## Tambien retira el plan: si no, _scenario_due() volveria a dispararlo en el acto.
func _clear_scenario() -> void:
	scenario_state = ScenarioState.NONE
	scenario_timer = 0.0
	scenario_path_index = -1
	scenario_started = false
	stop_clock = 0.0
	if is_instance_valid(scenario):
		scenario.turn_green()
	_notify("VÍA LIBRE. ACELERA Y SUBE MARCHAS.", 2.4)

func _scenario_fail() -> void:
	if is_instance_valid(taxi):
		taxi.set_shift_state(false, shift_direction)
	if not _is_driving():
		return
	shift_active = false
	shift_start_speed = 0.0
	hold_down = false
	shift_forced = false
	scenario_state = ScenarioState.NONE
	failure_clock = 2.6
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
	scenario_started = false
	scenario_cycle = 0
	paused_phase = "TO_PICKUP"
	shift_forced = false
	if path.size() < 7:
		return
	var straight_candidates: Array[int] = []
	for candidate: int in range(3, path.size() - 2):
		if not _turn_at(candidate):
			straight_candidates.append(candidate)
	var index: int = rng.randi_range(3, path.size() - 3)
	if not straight_candidates.is_empty():
		index = straight_candidates[rng.randi_range(0, straight_candidates.size() - 1)]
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
	scenario = RoadScenario.new()
	scenario.name = "Escenario"
	add_child(scenario)
	scenario.position = city.grid_pos(scenario_cell)
	scenario.rotation.y = atan2(-forward.x, -forward.z)
	scenario.setup(scenario_kind)

func _end_game() -> void:
	phase = "GAME_OVER"
	speed = 0.0
	camera.position.x = -0.34
	camera.rotation_degrees.z = 0.0

func _on_route_end() -> void:
	speed = 0.0
	# Una sola reducción directa a primera, iniciada con Q.
	_start_arrival_stop()
	if gear > 1 or shift_active:
		return
	arrival_stop_pending = false
	stop_clock = 0.0
	rpm = IDLE_RPM
	late_clock = 0.0
	stall_clock = 0.0
	shift_active = false
	shift_forced = false
	scenario_state = ScenarioState.NONE
	scenario_path_index = -1
	scenario_started = false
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
		if blocks >= 7 and blocks <= 14:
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
		var segment_length: int = rng.randi_range(2, 4)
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
	var visible_route: Array[Vector2i] = []
	for i in range(maxi(0, path_index - 1), path.size()):
		visible_route.append(path[i])
	gps.route = visible_route

func _new_pickup() -> void:
	pickup_grid = _random_destination(current_grid)
	if is_instance_valid(passenger):
		passenger.queue_free()
	passenger = PassengerScene.instantiate()
	passenger.name = "PasajeroEsperando"
	add_child(passenger)
	#passenger.set_state(&"WAITING")
	taxi.set_passenger_visible(false)
	taxi.clear_mirror_passenger()
	
	passenger.set_passenger()
	
	current_target_label = "RECOGER CLIENTE"
	_set_route(current_grid, pickup_grid, "TO_PICKUP")
	# Se coloca en la acera del lado del copiloto segun la direccion de llegada.
	var approach: Vector2i = path[path.size() - 1] - path[path.size() - 2]
	var heading := Vector3(float(approach.x), 0.0, float(approach.y))
	var yaw: float = atan2(-heading.x, -heading.z)
	passenger.position = city.grid_pos(pickup_grid) + Basis(Vector3.UP, yaw) * Vector3(5.4, 0.09, 5.2)
	_notify("NUEVO CLIENTE - CONSULTA EL GPS", 3.0)

func _start_boarding() -> void:
	phase = "BOARDING"
	current_target_label = "PASAJERO SUBIENDO"
	_sound(SFX_PASSENGER)
	_notify("SUBIENDO PASAJERO...", 2.5)
	if not is_instance_valid(passenger):
		_finish_boarding()
		return
	passenger.global_position = taxi.passenger_entry.global_position
	passenger.visible = false
	if is_instance_valid(boarding_cutscene):
		boarding_cutscene.queue_free()
	boarding_cutscene = BoardingCutsceneScene.instantiate() as BoardingCutscene
	if boarding_cutscene == null:
		_finish_boarding()
		return
	boarding_cutscene.setup(passenger.get_current_texture())
	boarding_cutscene.finished.connect(_finish_boarding)
	add_child(boarding_cutscene)

func _finish_boarding() -> void:
	if is_instance_valid(boarding_cutscene):
		boarding_cutscene.queue_free()
	boarding_cutscene = null
	if is_instance_valid(taxi):
		taxi.camera.current = true
		taxi.camera.rotation.y = 0.0
	if not is_instance_valid(passenger):
		_begin_dropoff()
		return
	passenger.visible = true
	taxi.mount_passenger(passenger)
	taxi.set_mirror_passenger_texture(passenger.get_current_texture())
	#passenger.set_seated()
	passenger_onboard = true
	door.rotation = Vector3.ZERO
	_begin_dropoff()

func _begin_dropoff() -> void:
	if phase != "BOARDING":
		return
	destination_grid = _random_destination(current_grid)
	current_target_label = "LLEVAR PASAJERO"
	_set_route(current_grid, destination_grid, "TO_DROPOFF")
	_notify("PASAJERO A BORDO. CUIDA EL MOTOR.", 3.0)

func _start_exiting() -> void:
	phase = "EXITING"
	current_target_label = "PASAJERO BAJANDO"
	_sound(SFX_PASSENGER)
	_notify("DESTINO ALCANZADO. ABRIENDO PUERTA.", 2.3)
	if not is_instance_valid(passenger):
		_finish_exiting()
		return
	active_animation = create_tween()
	active_animation.tween_property(door, "rotation:y", 1.13, 0.40)
	active_animation.tween_callback(Callable(self, "_detach_passenger"))
	active_animation.tween_property(passenger, "global_position", taxi.to_global(Vector3(1.75, 0, 0.45)), 0.65)
	active_animation.tween_property(passenger, "global_position", taxi.passenger_exit.global_position, 1.0)
	active_animation.tween_callback(Callable(self, "_finish_exiting"))

func _detach_passenger() -> void:
	if not is_instance_valid(passenger):
		return
	taxi.clear_mirror_passenger()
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
	active_animation.tween_property(door, "rotation:y", 0.0, 0.42)
	deliveries += 1
	var fare: int = rng.randi_range(18, 42)
	cash += fare
	score += 100 + fare * 5
	_save_record_if_better()
	_notify("CARRERA %d COMPLETADA  +%d EUR" % [deliveries, fare], 3.0)
	current_target_label = "BUSCANDO OTRO CLIENTE"
	# No hay victoria tras un numero fijo: el siguiente viaje empieza siempre.
	_new_pickup()

func _place_marker(cell: Vector2i) -> void:
	if is_instance_valid(marker):
		marker.queue_free()
	marker = Node3D.new()
	marker.name = "DestinoActual"
	add_child(marker)
	var yaw: float = 0.0
	if path.size() >= 2:
		var approach: Vector2i = path[path.size() - 1] - path[path.size() - 2]
		var heading := Vector3(float(approach.x), 0.0, float(approach.y))
		yaw = atan2(-heading.x, -heading.z)
	marker.position = city.grid_pos(cell) + Basis(Vector3.UP, yaw) * Vector3(5.5, 0.0, 6.6)
	_solid(marker, Vector3(0, 1.20, 0), Vector3(0.18, 2.3, 0.18), Color("#f5d488"))
	_solid(marker, Vector3(0, 2.55, 0), Vector3(0.98, 0.32, 0.98), Color("#86d6aa"))
	var sign_label: Label3D = Label3D.new()
	sign_label.text = "TAXI STOP"
	sign_label.pixel_size = 0.013
	sign_label.font_size = 35
	sign_label.position = Vector3(0, 3.1, 0)
	sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.add_child(sign_label)

func _notify(text: String, seconds: float = 2.0) -> void:
	message = text
	message_timer = seconds

func _restart() -> void:
	if is_instance_valid(boarding_cutscene):
		boarding_cutscene.queue_free()
	boarding_cutscene = null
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
	scenario_started = false
	scenario_cycle = 0
	paused_phase = "TO_PICKUP"
	shift_forced = false
	city.build_city(rng.randi_range(1, 2000000000))
	if weather != null:
		weather.apply_random(true)
	current_grid = Vector2i.ZERO
	taxi.reset_vehicle()
	taxi.set_shift_state(false)
	taxi.position = city.grid_pos(current_grid)
	focus_scale = 1.0
	rpm = IDLE_RPM
	gear = 1
	deliveries = 0
	cash = 0
	score = 0
	passenger_onboard = false
	shift_active = false
	shift_start_speed = 0.0
	hold_down = false
	late_clock = 0.0
	failure_clock = 0.0
	last_minigame = -1
	last_down_minigame = -1
	shift_direction = 1
	shift_target_gear = 1
	arrival_stop_pending = false
	stop_clock = 0.0
	_clear_downshift_request()
	failure_title = ""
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
