extends Node3D
class_name WeatherSystem
## Clima cosmetico y aleatorio: despejado, lluvia, nieve y tormenta.
## No modifica la conduccion, los escenarios ni los minijuegos.

enum WeatherKind { CLEAR, RAIN, SNOW, STORM }

const RAIN_SOUND: AudioStream = preload("res://audio/rain_loop.wav")
const THUNDER_SOUND: AudioStream = preload("res://audio/thunder.wav")

# Probabilidad relativa: despejado, lluvia, nieve, tormenta.
const WEIGHTS: Array[int] = [40, 25, 20, 15]

const CHANGE_MIN: float = 45.0
const CHANGE_MAX: float = 90.0
const TRANSITION_TIME: float = 2.5

# Particulas.
const RAIN_AMOUNT: int = 650
const STORM_AMOUNT: int = 1050
const SNOW_AMOUNT: int = 480
const RAIN_LIFETIME: float = 0.85
const STORM_LIFETIME: float = 0.72
const SNOW_LIFETIME: float = 5.0
const EMITTER_EXTENTS: Vector3 = Vector3(14.0, 5.5, 14.0)
const EMITTER_OFFSET: Vector3 = Vector3(0.0, 6.0, 0.0)
const RAIN_MESH_SIZE: Vector3 = Vector3(0.035, 0.55, 0.035)
const SNOW_MESH_SIZE: Vector3 = Vector3(0.04, 0.04, 0.04)
const RAIN_COLOR: Color = Color(0.78, 0.86, 0.95, 0.55)
const SNOW_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)
const RAIN_SPEED: Vector2 = Vector2(15.0, 20.0)
const STORM_SPEED: Vector2 = Vector2(19.0, 25.0)
const SNOW_SPEED: Vector2 = Vector2(1.8, 3.2)
const RAIN_GRAVITY: Vector3 = Vector3(0.0, -4.0, 0.0)
const STORM_GRAVITY: Vector3 = Vector3(0.0, -5.0, 0.0)
const SNOW_GRAVITY: Vector3 = Vector3(0.0, -0.35, 0.0)
const RAIN_DIRECTION: Vector3 = Vector3(0.12, -1.0, 0.04)
const STORM_DIRECTION: Vector3 = Vector3(0.38, -1.0, 0.10)

# Audio.
const RAIN_VOLUME_RAIN_DB: float = -30.0
const RAIN_VOLUME_STORM_DB: float = -24.0
const SILENT_DB: float = -60.0
const THUNDER_DB: float = -26.0

# Relampagos.
const LIGHTNING_MIN: float = 4.0
const LIGHTNING_MAX: float = 10.0
const LIGHTNING_DURATION: float = 0.45
const THUNDER_DELAY_MIN: float = 0.3
const THUNDER_DELAY_MAX: float = 1.2
const FLASH_COLOR: Color = Color("#dbe6ff")

class Look:
	var background: Color
	var ambient: Color
	var ambient_energy: float
	var fog: Color
	var fog_density: float
	var sun_energy: float

	func _init(p_background: Color, p_ambient: Color, p_ambient_energy: float,
			p_fog: Color, p_fog_density: float, p_sun_energy: float) -> void:
		background = p_background
		ambient = p_ambient
		ambient_energy = p_ambient_energy
		fog = p_fog
		fog_density = p_fog_density
		sun_energy = p_sun_energy

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var kind: WeatherKind = WeatherKind.CLEAR

var _environment: Environment = null
var _sun: DirectionalLight3D = null
var _camera: Camera3D = null
var _rain: CPUParticles3D = null
var _storm_rain: CPUParticles3D = null
var _snow: CPUParticles3D = null
var _rain_material: StandardMaterial3D = null
var _storm_material: StandardMaterial3D = null
var _snow_material: StandardMaterial3D = null
var _rain_player: AudioStreamPlayer = null
var _thunder_player: AudioStreamPlayer = null
var _looks: Array[Look] = []
var _current: Look = null
var _from: Look = null
var _to: Look = null

var _transitioning: bool = false
var _transition_clock: float = 0.0
var _rain_alpha: float = 0.0
var _rain_alpha_from: float = 0.0
var _rain_alpha_to: float = 0.0
var _storm_alpha: float = 0.0
var _storm_alpha_from: float = 0.0
var _storm_alpha_to: float = 0.0
var _snow_alpha: float = 0.0
var _snow_alpha_from: float = 0.0
var _snow_alpha_to: float = 0.0
var _rain_db: float = SILENT_DB
var _rain_db_from: float = SILENT_DB
var _rain_db_to: float = SILENT_DB

var _paused: bool = false
var _minigame_ducked: bool = false
var _change_clock: float = 0.0
var _lightning_clock: float = 0.0
var _flash_clock: float = 0.0
var _thunder_clock: float = -1.0


func setup(environment: Environment, sun: DirectionalLight3D, camera: Camera3D) -> void:
	_environment = environment
	_sun = sun
	_camera = camera
	rng.randomize()
	_build_looks()
	_current = _copy_look(_looks[WeatherKind.CLEAR])
	_from = _copy_look(_current)
	_to = _copy_look(_current)
	_build_emitters()
	_build_audio()
	_change_clock = rng.randf_range(CHANGE_MIN, CHANGE_MAX)
	_lightning_clock = rng.randf_range(LIGHTNING_MIN, LIGHTNING_MAX)
	_apply_emitters_and_audio()
	_apply_environment(0.0)


func apply_random(instant: bool = false) -> void:
	var next_kind: WeatherKind = _pick_weighted()
	if not instant and next_kind == kind:
		next_kind = _pick_weighted(int(kind))
	set_weather(next_kind, instant)
	_change_clock = rng.randf_range(CHANGE_MIN, CHANGE_MAX)


func set_weather(next_kind: WeatherKind, instant: bool = false) -> void:
	kind = next_kind
	if kind != WeatherKind.STORM:
		_flash_clock = 0.0
		_thunder_clock = -1.0
	if instant:
		_current = _copy_look(_looks[kind])
		_from = _copy_look(_current)
		_to = _copy_look(_current)
		_transitioning = false
		_transition_clock = TRANSITION_TIME
		_rain_alpha = _rain_alpha_for(kind)
		_rain_alpha_from = _rain_alpha
		_rain_alpha_to = _rain_alpha
		_storm_alpha = _storm_alpha_for(kind)
		_storm_alpha_from = _storm_alpha
		_storm_alpha_to = _storm_alpha
		_snow_alpha = _snow_alpha_for(kind)
		_snow_alpha_from = _snow_alpha
		_snow_alpha_to = _snow_alpha
		_rain_db = _rain_db_for(kind)
		_rain_db_from = _rain_db
		_rain_db_to = _rain_db
		_apply_emitters_and_audio()
		if _rain != null and _rain_alpha > 0.0:
			_rain.restart()
		if _storm_rain != null and _storm_alpha > 0.0:
			_storm_rain.restart()
		if _snow != null and _snow_alpha > 0.0:
			_snow.restart()
		_apply_environment(0.0)
	else:
		_from = _copy_look(_current)
		_to = _copy_look(_looks[kind])
		_transitioning = true
		_transition_clock = 0.0
		_rain_alpha_from = _rain_alpha
		_rain_alpha_to = _rain_alpha_for(kind)
		_storm_alpha_from = _storm_alpha
		_storm_alpha_to = _storm_alpha_for(kind)
		_snow_alpha_from = _snow_alpha
		_snow_alpha_to = _snow_alpha_for(kind)
		_rain_db_from = _rain_db
		_rain_db_to = _rain_db_for(kind)


func set_paused(paused: bool) -> void:
	if _paused == paused:
		return
	_paused = paused
	_apply_audio_pause()
	var scale_val: float = 0.0 if _paused else 1.0
	for emitter: CPUParticles3D in [_rain, _storm_rain, _snow]:
		if emitter != null:
			emitter.speed_scale = scale_val


## Baja mucho el volumen de lluvia y tormenta mientras dura un minijuego,
## sin detenerlos.
func set_minigame_ducked(ducked: bool) -> void:
	if _minigame_ducked == ducked:
		return
	_minigame_ducked = ducked
	_apply_emitters_and_audio()


func _apply_audio_pause() -> void:
	if _rain_player != null:
		_rain_player.stream_paused = _paused
	if _thunder_player != null:
		_thunder_player.stream_paused = _paused


func _exit_tree() -> void:
	if _rain_player != null:
		_rain_player.stop()
	if _thunder_player != null:
		_thunder_player.stop()

func _process(delta: float) -> void:
	if _environment == null:
		return
	if _camera != null and is_instance_valid(_camera):
		global_position = _camera.global_position + EMITTER_OFFSET

	if _paused:
		return

	if _transitioning:
		_transition_clock = minf(_transition_clock + delta, TRANSITION_TIME)
		var t: float = smoothstep(0.0, 1.0, _transition_clock / TRANSITION_TIME)
		_current.background = _from.background.lerp(_to.background, t)
		_current.ambient = _from.ambient.lerp(_to.ambient, t)
		_current.ambient_energy = lerpf(_from.ambient_energy, _to.ambient_energy, t)
		_current.fog = _from.fog.lerp(_to.fog, t)
		_current.fog_density = lerpf(_from.fog_density, _to.fog_density, t)
		_current.sun_energy = lerpf(_from.sun_energy, _to.sun_energy, t)
		_rain_alpha = lerpf(_rain_alpha_from, _rain_alpha_to, t)
		_storm_alpha = lerpf(_storm_alpha_from, _storm_alpha_to, t)
		_snow_alpha = lerpf(_snow_alpha_from, _snow_alpha_to, t)
		_rain_db = lerpf(_rain_db_from, _rain_db_to, t)
		if _transition_clock >= TRANSITION_TIME:
			_transitioning = false
		_apply_emitters_and_audio()

	if not _paused:
		_change_clock -= delta
		if _change_clock <= 0.0:
			apply_random(false)
		if kind == WeatherKind.STORM:
			_tick_lightning(delta)
		if _thunder_clock >= 0.0:
			_thunder_clock -= delta
			if _thunder_clock <= 0.0:
				_thunder_clock = -1.0
				if _thunder_player != null and _thunder_player.stream != null:
					_thunder_player.stop()
					_thunder_player.play()

	var flash: float = 0.0
	if _flash_clock > 0.0:
		_flash_clock = maxf(0.0, _flash_clock - delta)
		var progress: float = 1.0 - _flash_clock / LIGHTNING_DURATION
		flash = absf(sin(progress * PI * 2.0)) * (1.0 - progress)
	_apply_environment(flash)


func _tick_lightning(delta: float) -> void:
	if _flash_clock > 0.0:
		return
	_lightning_clock -= delta
	if _lightning_clock <= 0.0:
		_lightning_clock = rng.randf_range(LIGHTNING_MIN, LIGHTNING_MAX)
		_flash_clock = LIGHTNING_DURATION
		_thunder_clock = rng.randf_range(THUNDER_DELAY_MIN, THUNDER_DELAY_MAX)


func _pick_weighted(excluded: int = -1) -> WeatherKind:
	var total: int = 0
	for i: int in range(WEIGHTS.size()):
		if i != excluded:
			total += WEIGHTS[i]
	if total <= 0:
		return WeatherKind.CLEAR
	var roll: int = rng.randi_range(1, total)
	for i: int in range(WEIGHTS.size()):
		if i == excluded:
			continue
		roll -= WEIGHTS[i]
		if roll <= 0:
			match i:
				0:
					return WeatherKind.CLEAR
				1:
					return WeatherKind.RAIN
				2:
					return WeatherKind.SNOW
				_:
					return WeatherKind.STORM
	return WeatherKind.CLEAR


func _rain_alpha_for(value: WeatherKind) -> float:
	return 1.0 if value == WeatherKind.RAIN else 0.0


func _storm_alpha_for(value: WeatherKind) -> float:
	return 1.0 if value == WeatherKind.STORM else 0.0


func _snow_alpha_for(value: WeatherKind) -> float:
	return 1.0 if value == WeatherKind.SNOW else 0.0


func _rain_db_for(value: WeatherKind) -> float:
	match value:
		WeatherKind.RAIN:
			return RAIN_VOLUME_RAIN_DB
		WeatherKind.STORM:
			return RAIN_VOLUME_STORM_DB
		_:
			return SILENT_DB


func _build_looks() -> void:
	_looks.clear()
	# Despejado: mismos valores que el entorno original del juego.
	_looks.append(Look.new(Color("#92a3ad"), Color("#c1c9bf"), 0.85,
		Color("#92a3ad"), 0.006, 1.3))
	_looks.append(Look.new(Color("#647480"), Color("#9fb0b8"), 0.72,
		Color("#647480"), 0.011, 0.78))
	_looks.append(Look.new(Color("#bcc8ce"), Color("#dfe6e8"), 0.95,
		Color("#bcc8ce"), 0.014, 0.95))
	_looks.append(Look.new(Color("#3a4650"), Color("#78858f"), 0.58,
		Color("#3a4650"), 0.018, 0.45))


func _copy_look(source: Look) -> Look:
	return Look.new(source.background, source.ambient, source.ambient_energy,
		source.fog, source.fog_density, source.sun_energy)


func _build_emitters() -> void:
	_rain_material = _make_material(RAIN_COLOR)
	_storm_material = _make_material(RAIN_COLOR)
	_snow_material = _make_material(SNOW_COLOR)

	_rain = _make_emitter("Rain", RAIN_AMOUNT, RAIN_LIFETIME, RAIN_MESH_SIZE, _rain_material)
	_rain.fixed_fps = 30
	_rain.preprocess = RAIN_LIFETIME
	_rain.gravity = RAIN_GRAVITY
	_rain.direction = RAIN_DIRECTION.normalized()
	_rain.spread = 2.0
	_rain.initial_velocity_min = RAIN_SPEED.x
	_rain.initial_velocity_max = RAIN_SPEED.y
	_rain.particle_flag_align_y = true

	_storm_rain = _make_emitter("StormRain", STORM_AMOUNT, STORM_LIFETIME,
		RAIN_MESH_SIZE, _storm_material)
	_storm_rain.fixed_fps = 30
	_storm_rain.preprocess = STORM_LIFETIME
	_storm_rain.gravity = STORM_GRAVITY
	_storm_rain.direction = STORM_DIRECTION.normalized()
	_storm_rain.spread = 1.5
	_storm_rain.initial_velocity_min = STORM_SPEED.x
	_storm_rain.initial_velocity_max = STORM_SPEED.y
	_storm_rain.particle_flag_align_y = true

	_snow = _make_emitter("Snow", SNOW_AMOUNT, SNOW_LIFETIME, SNOW_MESH_SIZE, _snow_material)
	_snow.fixed_fps = 24
	_snow.preprocess = SNOW_LIFETIME
	_snow.gravity = SNOW_GRAVITY
	_snow.direction = Vector3(0.0, -1.0, 0.0)
	_snow.spread = 28.0
	_snow.initial_velocity_min = SNOW_SPEED.x
	_snow.initial_velocity_max = SNOW_SPEED.y


func _make_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_receive_shadows = true
	return material


func _make_emitter(node_name: String, amount: int, lifetime: float,
		mesh_size: Vector3, material: StandardMaterial3D) -> CPUParticles3D:
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.name = node_name
	particles.amount = amount
	particles.lifetime = lifetime
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = EMITTER_EXTENTS
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var aabb_half: Vector3 = EMITTER_EXTENTS + Vector3(6.0, 10.0, 6.0)
	particles.visibility_aabb = AABB(-aabb_half, aabb_half * 2.0)
	particles.emitting = false
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = mesh_size
	mesh.material = material
	particles.mesh = mesh
	add_child(particles)
	return particles


func _build_audio() -> void:
	_rain_player = AudioStreamPlayer.new()
	_rain_player.name = "RainAudio"
	_rain_player.stream = RAIN_SOUND
	_rain_player.volume_db = SILENT_DB
	AudioUtil.enable_loop(RAIN_SOUND)
	add_child(_rain_player)
	if _rain_player.stream != null:
		_rain_player.play()
	_thunder_player = AudioStreamPlayer.new()
	_thunder_player.name = "ThunderAudio"
	_thunder_player.stream = THUNDER_SOUND
	_thunder_player.volume_db = THUNDER_DB
	add_child(_thunder_player)


func _apply_emitters_and_audio() -> void:
	_apply_emitter(_rain, _rain_material, RAIN_COLOR.a, _rain_alpha)
	_apply_emitter(_storm_rain, _storm_material, RAIN_COLOR.a, _storm_alpha)
	_apply_emitter(_snow, _snow_material, SNOW_COLOR.a, _snow_alpha)
	if _rain_player != null:
		_rain_player.volume_db = minf(_rain_db, AudioUtil.MINIGAME_VOLUME_DB) if _minigame_ducked else _rain_db
	if _thunder_player != null:
		_thunder_player.volume_db = minf(THUNDER_DB, AudioUtil.MINIGAME_VOLUME_DB) if _minigame_ducked else THUNDER_DB


func _apply_emitter(particles: CPUParticles3D, material: StandardMaterial3D,
		base_alpha: float, alpha: float) -> void:
	if particles == null or material == null:
		return
	var clamped: float = clampf(alpha, 0.0, 1.0)
	particles.emitting = clamped > 0.001
	var tint: Color = material.albedo_color
	tint.a = base_alpha * clamped
	material.albedo_color = tint


func _apply_environment(flash: float) -> void:
	if _environment == null:
		return
	_environment.background_color = _current.background.lerp(FLASH_COLOR, flash * 0.55)
	_environment.ambient_light_color = _current.ambient.lerp(FLASH_COLOR, flash * 0.40)
	_environment.ambient_light_energy = _current.ambient_energy + flash * 1.1
	_environment.fog_light_color = _current.fog.lerp(FLASH_COLOR, flash * 0.35)
	_environment.fog_density = _current.fog_density
	if _sun != null:
		_sun.light_energy = _current.sun_energy + flash * 2.0
