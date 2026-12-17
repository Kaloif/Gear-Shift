extends Control
class_name ShiftHUD
## HUD estilo recreativa/PS1 (640 x 360), con minijuegos de subida y reduccion.

const FONT: Font = preload("res://Sprites/fonts/Silkscreen-Regular.ttf")
const FONT_BOLD: Font = preload("res://Sprites/fonts/Silkscreen-Bold.ttf")

const BG: Color = Color(0.043, 0.102, 0.145, 0.94)
const BG_DEEP: Color = Color(0.027, 0.071, 0.106, 0.97)
const EDGE: Color = Color("#2c5063")
const EDGE_SOFT: Color = Color("#1b3342")
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.35)
const GOLD: Color = Color("#f8d58a")
const GOLD_BRIGHT: Color = Color("#ffe7ac")
const MINT: Color = Color("#87edb7")
const PAPER: Color = Color("#e0efe6")
const RED: Color = Color("#f4726d")
const DARK: Color = Color("#253441")
const INK: Color = Color("#1c2b32")
const INK_SOFT: Color = Color("#4e5f66")
const STAMP_RED: Color = Color("#b24943")
const RECEIPT: Color = Color("#efe6cf")
const RECEIPT_EDGE: Color = Color("#c9bd9f")

var game: ShiftTaxiGame = null
var clock: float = 0.0
var _toast_text: String = ""
var _toast_age: float = 0.0
var _prev_message_timer: float = 0.0
var _flash_time: float = 0.0
var _flash_color: Color = MINT
var _prev_score: int = 0
var _prev_phase: String = ""
var _minigame_age: float = 0.0
var _prev_shift_active: bool = false

func _process(delta: float) -> void:
	clock += delta
	if game != null:
		_update_feedback(delta)
	queue_redraw()

func _update_feedback(delta: float) -> void:
	if game.message != _toast_text or (game.message_timer > 0.0 and _prev_message_timer <= 0.0):
		_toast_text = game.message
		_toast_age = 0.0
	_toast_age += delta
	_prev_message_timer = game.message_timer
	if game.shift_active and not _prev_shift_active:
		_minigame_age = 0.0
	elif game.shift_active:
		_minigame_age += delta
	_prev_shift_active = game.shift_active
	if game.score > _prev_score:
		_flash_time = 0.35
		_flash_color = MINT
	if _is_fail_phase(game.phase) and game.phase != _prev_phase:
		_flash_time = 0.35
		_flash_color = RED
	_prev_score = game.score
	_prev_phase = game.phase
	_flash_time = maxf(0.0, _flash_time - delta)

func _is_fail_phase(value: String) -> bool:
	return value == "FAIL_EARLY" or value == "FAIL_LATE" or value == "FAIL_SCENARIO"

# ---------------------------------------------------------------- primitivas

func _font(bold: bool) -> Font:
	return FONT_BOLD if bold else FONT

func _poly(pos: Vector2, dims: Vector2, cut: float) -> PackedVector2Array:
	var x0: float = pos.x
	var y0: float = pos.y
	var x1: float = pos.x + dims.x
	var y1: float = pos.y + dims.y
	return PackedVector2Array([
		Vector2(x0 + cut, y0), Vector2(x1 - cut, y0),
		Vector2(x1, y0 + cut), Vector2(x1, y1 - cut),
		Vector2(x1 - cut, y1), Vector2(x0 + cut, y1),
		Vector2(x0, y1 - cut), Vector2(x0, y0 + cut)
	])

func panel(pos: Vector2, dims: Vector2, fill: Color = BG, edge: Color = EDGE,
		accent: Color = Color(0.0, 0.0, 0.0, 0.0), cut: float = 3.0) -> void:
	draw_colored_polygon(_poly(pos + Vector2(2.0, 2.0), dims, cut), SHADOW)
	draw_colored_polygon(_poly(pos, dims, cut), edge)
	draw_colored_polygon(_poly(pos + Vector2.ONE, dims - Vector2(2.0, 2.0),
		maxf(1.0, cut - 1.0)), fill)
	draw_rect(Rect2(pos + Vector2(cut + 1.0, dims.y - 2.0),
		Vector2(dims.x - cut * 2.0 - 2.0, 1.0)), Color(0.0, 0.0, 0.0, 0.22))
	if accent.a > 0.0:
		draw_rect(Rect2(pos + Vector2(cut + 2.0, 1.0),
			Vector2(dims.x - cut * 2.0 - 4.0, 2.0)), accent)

func text(value: String, pos: Vector2, font_size: int = 16, tint: Color = PAPER,
		bold: bool = false) -> void:
	draw_string(_font(bold), Vector2(roundf(pos.x), roundf(pos.y)), value,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func text_center(value: String, center_x: float, baseline_y: float,
		font_size: int = 16, tint: Color = PAPER, bold: bool = false) -> void:
	var f: Font = _font(bold)
	var w: float = f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(f, Vector2(roundf(center_x - w * 0.5), roundf(baseline_y)), value,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func text_right(value: String, right_x: float, baseline_y: float,
		font_size: int = 16, tint: Color = PAPER, bold: bool = false) -> void:
	var f: Font = _font(bold)
	var w: float = f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(f, Vector2(roundf(right_x - w), roundf(baseline_y)), value,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func _vbaseline(top: float, height: float, font_size: int = 16,
		bold: bool = false) -> float:
	var f: Font = _font(bold)
	var asc: float = f.get_ascent(font_size)
	var desc: float = f.get_descent(font_size)
	return roundf(top + (height - (asc + desc)) * 0.5 + asc)

func _wrap(value: String, font_size: int, max_width: float,
		bold: bool = false) -> Array[String]:
	var f: Font = _font(bold)
	var lines: Array[String] = []
	for raw_line: String in value.split("\n", true):
		var current: String = ""
		for word: String in raw_line.split(" ", false):
			var candidate: String = word if current.is_empty() else current + " " + word
			if current.is_empty() or f.get_string_size(candidate,
					HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= max_width:
				current = candidate
			else:
				lines.append(current)
				current = word
		if not current.is_empty():
			lines.append(current)
	return lines

func paragraph(value: String, center_x: float, top: float, max_width: float,
		font_size: int = 16, tint: Color = PAPER, bold: bool = false,
		line_step: float = 20.0) -> float:
	var f: Font = _font(bold)
	var lines: Array[String] = _wrap(value, font_size, max_width, bold)
	var index: int = 0
	for line: String in lines:
		var w: float = f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(f, Vector2(roundf(center_x - w * 0.5),
			roundf(top + float(index) * line_step + f.get_ascent(font_size))), line,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
		index += 1
	return top + float(lines.size()) * line_step

func _keycap_size(label: String, font_size: int = 8, bold: bool = true) -> Vector2:
	var f: Font = _font(bold)
	var text_size: Vector2 = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	return Vector2(text_size.x + 10.0, float(font_size) + 8.0)

func keycap(label: String, pos: Vector2, font_size: int = 8, tint: Color = GOLD,
		label_tint: Color = PAPER) -> Vector2:
	var dims: Vector2 = _keycap_size(label, font_size)
	draw_rect(Rect2(pos + Vector2(0.0, 2.0), dims), SHADOW)
	draw_rect(Rect2(pos, dims), tint.darkened(0.35))
	draw_rect(Rect2(pos + Vector2(1.0, 1.0), dims - Vector2(2.0, 3.0)), Color("#1b3040"))
	draw_rect(Rect2(pos + Vector2(1.0, 1.0), Vector2(dims.x - 2.0, 1.0)), tint.lightened(0.25))
	draw_rect(Rect2(pos + Vector2(1.0, dims.y - 3.0), Vector2(dims.x - 2.0, 2.0)),
		tint.darkened(0.55))
	var f: Font = FONT_BOLD
	var w: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline: float = _vbaseline(pos.y + 1.0, dims.y - 3.0, font_size, true)
	draw_string(f, Vector2(roundf(pos.x + (dims.x - w) * 0.5), baseline), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, label_tint)
	return dims

func badge(value: String, pos: Vector2, font_size: int = 8, tint: Color = MINT) -> void:
	var f: Font = FONT_BOLD
	var w: float = f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 10.0
	var h: float = float(font_size) + 5.0
	draw_rect(Rect2(pos + Vector2(0.0, 1.0), Vector2(w, h)), SHADOW)
	draw_rect(Rect2(pos, Vector2(w, h)), tint.darkened(0.35))
	draw_rect(Rect2(pos + Vector2(1.0, 1.0), Vector2(w - 2.0, h - 2.0)), BG_DEEP)
	text_center(value, pos.x + w * 0.5, _vbaseline(pos.y, h, font_size, true),
		font_size, tint, true)

func _divider(x0: float, x1: float, y: float, color: Color = EDGE) -> void:
	draw_rect(Rect2(roundf(x0), roundf(y), roundf(x1 - x0), 1.0), color)

func _dotted(x0: float, x1: float, y: float, color: Color, dash: float = 4.0,
		gap: float = 3.0) -> void:
	var x: float = x0
	while x < x1:
		var w: float = minf(dash, x1 - x)
		draw_rect(Rect2(roundf(x), roundf(y), w, 1.0), color)
		x += dash + gap

func _progress(area: Rect2, fraction: float, tint: Color) -> void:
	draw_rect(Rect2(area.position - Vector2(1.0, 1.0), area.size + Vector2(2.0, 2.0)), EDGE)
	draw_rect(area, BG_DEEP)
	var fill_w: float = floorf(area.size.x * clampf(fraction, 0.0, 1.0))
	if fill_w > 0.0:
		draw_rect(Rect2(area.position, Vector2(fill_w, area.size.y)), tint)
		draw_rect(Rect2(area.position, Vector2(fill_w, 1.0)), Color(1.0, 1.0, 1.0, 0.28))

# ---------------------------------------------------------------- raiz

func _draw() -> void:
	if game == null:
		return
	if game.phase == "MENU":
		draw_rect(Rect2(0.0, 0.0, 640.0, 360.0), Color(0.02, 0.06, 0.09, 0.42))
		_menu()
		_draw_flash()
		return
	if game.phase == "GAME_OVER":
		draw_rect(Rect2(0.0, 0.0, 640.0, 360.0), Color(0.02, 0.06, 0.09, 0.50))
		_game_over()
		_draw_flash()
		return
	if game.phase == "PAUSE":
		draw_rect(Rect2(0.0, 0.0, 640.0, 360.0), Color(0.02, 0.06, 0.09, 0.45))
		_pause()
		_draw_flash()
		return
	_draw_trip_card()
	_draw_speed_card()
	_draw_gauge()
	if _is_fail_phase(game.phase):
		_failing()
	elif game.phase == "BOARDING" or game.phase == "EXITING":
		_passenger_animation()
	elif game.shift_active:
		_minigame()
	elif game.phase == "TO_PICKUP" or game.phase == "TO_DROPOFF":
		if game.scenario_state != ShiftTaxiGame.ScenarioState.NONE:
			_scenario_banner()
		elif game.arrival_stop_pending:
			if game.gear > 1:
				_shift_prompt(true, true)
		elif game.gear > 1 and (game.downshift_pending or game.rpm <= ShiftTaxiGame.GOOD_DOWNSHIFT_RPM):
			_shift_prompt(true)
		elif game.rpm >= ShiftTaxiGame.GOOD_SHIFT_RPM and game.gear < 5:
			_shift_prompt()
	if game.message_timer > 0.0 and not game.shift_active:
		_draw_toast()
	_draw_flash()

func _draw_flash() -> void:
	if _flash_time <= 0.0:
		return
	var strength: float = clampf(_flash_time / 0.35, 0.0, 1.0)
	var edge: Color = Color(_flash_color.r, _flash_color.g, _flash_color.b, 0.35 * strength)
	draw_rect(Rect2(0.0, 0.0, 640.0, 360.0),
		Color(_flash_color.r, _flash_color.g, _flash_color.b, 0.07 * strength))
	draw_rect(Rect2(0.0, 0.0, 640.0, 5.0), edge)
	draw_rect(Rect2(0.0, 355.0, 640.0, 5.0), edge)
	draw_rect(Rect2(0.0, 0.0, 5.0, 360.0), edge)
	draw_rect(Rect2(635.0, 0.0, 5.0, 360.0), edge)

# ---------------------------------------------------------------- tarjetas

func _draw_trip_card() -> void:
	panel(Vector2(8.0, 7.0), Vector2(412.0, 48.0), BG, EDGE, GOLD)
	text("SHIFT TAXI", Vector2(20.0, 28.0), 16, GOLD, true)
	text("/ " + game.current_target_label, Vector2(128.0, 28.0), 16, PAPER)
	text("VIAJES %d   %d EUR   PUNTOS %d   RÉCORD %d" % [
		game.deliveries, game.cash, game.score, game.record_trips],
		Vector2(20.0, 46.0), 8, MINT)
	_draw_waypoint_arrow(Vector2(392.0, 26.0))
	text_right(_distance_label(), 406.0, 46.0, 8, GOLD)

func _distance_label() -> String:
	if game.gps == null:
		return "--"
	var target: Vector2i = game.gps.target
	var world_target: Vector3 = Vector3(float(target.x) * CityMap.STEP, 0.0,
		float(target.y) * CityMap.STEP)
	var d: Vector3 = world_target - game.gps.vehicle_pos
	d.y = 0.0
	var meters: float = d.length()
	if meters >= 1000.0:
		return "%.1f KM" % (meters / 1000.0)
	return "%d M" % int(roundf(meters))

func _rotate(v: Vector2, angle: float) -> Vector2:
	return Vector2(v.x * cos(angle) - v.y * sin(angle),
		v.x * sin(angle) + v.y * cos(angle))

func _draw_waypoint_arrow(center: Vector2) -> void:
	if game.gps == null:
		return
	var target: Vector2i = game.gps.target
	var world_target: Vector3 = Vector3(float(target.x) * CityMap.STEP, 0.0,
		float(target.y) * CityMap.STEP)
	var d: Vector3 = world_target - game.gps.vehicle_pos
	d.y = 0.0
	var yaw: float = game.gps.vehicle_yaw
	var forward: Vector2 = Vector2(-sin(yaw), -cos(yaw))
	var side: Vector2 = Vector2(-forward.y, forward.x)
	var planar: Vector2 = Vector2(d.x, d.z)
	var distance: float = planar.length()
	var along: float = 1.0
	var cross: float = 0.0
	if distance > 0.01:
		var unit: Vector2 = planar / distance
		along = unit.dot(forward)
		cross = unit.dot(side)
	var angle: float = atan2(cross, along)
	var box: Vector2 = center - Vector2(10.0, 10.0)
	draw_rect(Rect2(box, Vector2(20.0, 20.0)), BG_DEEP)
	draw_rect(Rect2(box, Vector2(20.0, 1.0)), EDGE)
	draw_rect(Rect2(box, Vector2(1.0, 20.0)), EDGE)
	draw_rect(Rect2(box + Vector2(0.0, 19.0), Vector2(20.0, 1.0)), EDGE_SOFT)
	draw_rect(Rect2(box + Vector2(19.0, 0.0), Vector2(1.0, 20.0)), EDGE_SOFT)
	var tip: Vector2 = _rotate(Vector2(0.0, -6.0), angle) + center
	var left: Vector2 = _rotate(Vector2(-4.5, 4.0), angle) + center
	var back: Vector2 = _rotate(Vector2(0.0, 1.5), angle) + center
	var right: Vector2 = _rotate(Vector2(4.5, 4.0), angle) + center
	draw_colored_polygon(PackedVector2Array([tip, left, back, right]), GOLD)

func _draw_speed_card() -> void:
	panel(Vector2(428.0, 7.0), Vector2(204.0, 48.0), BG, EDGE, MINT)
	text("%03d" % int(game.speed * 3.6), Vector2(440.0, 45.0), 32, PAPER, true)
	text_right("KM/H", 620.0, 26.0, 8, MINT)
	var badge_pos: Vector2 = Vector2(586.0, 32.0)
	badge("AUTO", badge_pos, 8, MINT)

func _draw_gauge() -> void:
	# El instrumento principal es el cuentarrevoluciones 3D del salpicadero.
	panel(Vector2(8.0, 284.0), Vector2(193.0, 68.0), BG, EDGE, GOLD)
	var rpm_tint: Color = PAPER
	if game.rpm >= ShiftTaxiGame.DAMAGE_RPM:
		rpm_tint = RED
	elif game.gear < 5 and game.rpm >= ShiftTaxiGame.GOOD_SHIFT_RPM:
		rpm_tint = MINT
	text("%dª  %04d RPM" % [game.gear, int(game.rpm)], Vector2(16.0, 299.0), 8, rpm_tint, true)
	var bar_pos: Vector2 = Vector2(16.0, 305.0)
	var bar_width: float = 177.0
	var bar_height: float = 13.0
	var ideal_center: float = bar_pos.x + ((ShiftTaxiGame.GOOD_SHIFT_RPM + ShiftTaxiGame.DAMAGE_RPM)
		* 0.5 / ShiftTaxiGame.MAX_RPM) * bar_width
	text_center("CAMBIO", roundf(ideal_center), 299.0, 8, MINT, true)
	_draw_rpm_bar(bar_pos, bar_width, bar_height)
	var cursor_x: float = _key_with_label("E", "SUBIR", Vector2(16.0, 335.0))
	cursor_x = _key_with_label("Q", "BAJAR", Vector2(cursor_x + 5.0, 335.0))
	_key_with_label("ESC", "PAUSA", Vector2(cursor_x + 5.0, 335.0))

func _draw_rpm_bar(pos: Vector2, width: float, height: float) -> void:
	var max_rpm: float = ShiftTaxiGame.MAX_RPM
	var damage_rpm: float = ShiftTaxiGame.DAMAGE_RPM
	draw_rect(Rect2(pos - Vector2(1.0, 1.0), Vector2(width + 2.0, height + 2.0)), EDGE)
	draw_rect(Rect2(pos, Vector2(width, height)), Color("#162833"))
	# Zona baja (riesgo de calado) y zona neutra.
	var stall_x: float = roundf(pos.x + ShiftTaxiGame.STALL_RPM / max_rpm * width)
	draw_rect(Rect2(pos.x, pos.y, maxf(0.0, stall_x - pos.x), height), Color("#213646"))
	# Zona ideal para subir de marcha: GOOD_SHIFT_RPM .. DAMAGE_RPM.
	var ideal_x0: float = roundf(pos.x + ShiftTaxiGame.GOOD_SHIFT_RPM / max_rpm * width)
	var ideal_x1: float = roundf(pos.x + damage_rpm / max_rpm * width)
	var ideal_w: float = maxf(1.0, ideal_x1 - ideal_x0)
	draw_rect(Rect2(ideal_x0, pos.y, ideal_w, height), MINT)
	draw_rect(Rect2(ideal_x0, pos.y, ideal_w, 1.0), Color(1.0, 1.0, 1.0, 0.32))
	# Zona roja: sobrerrevolucion.
	draw_rect(Rect2(ideal_x1, pos.y, maxf(1.0, pos.x + width - ideal_x1), height), RED.darkened(0.12))
	draw_rect(Rect2(ideal_x0, pos.y - 2.0, 1.0, height + 4.0), PAPER)
	draw_rect(Rect2(ideal_x1 - 1.0, pos.y - 2.0, 1.0, height + 4.0), PAPER)
	# Aguja de RPM actual.
	var cursor_x: float = roundf(pos.x + clampf(game.rpm / max_rpm, 0.0, 1.0) * width)
	draw_rect(Rect2(cursor_x - 1.0, pos.y - 3.0, 3.0, height + 6.0), Color(0.0, 0.0, 0.0, 0.65))
	draw_rect(Rect2(cursor_x, pos.y - 2.0, 1.0, height + 4.0), PAPER)

func _key_with_label(key: String, label: String, pos: Vector2) -> float:
	var dims: Vector2 = keycap(key, pos, 8, GOLD, PAPER)
	var baseline: float = _vbaseline(pos.y, dims.y, 8, true)
	text(label, Vector2(pos.x + dims.x + 5.0, baseline), 8, PAPER)
	var label_w: float = FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	return pos.x + dims.x + 5.0 + label_w

# ---------------------------------------------------------------- avisos

func _shift_prompt(down: bool = false, full_stop: bool = false) -> void:
	draw_set_transform(Vector2(0.0, -57.0))
	var pulse: float = sin(clock * 8.0) * 0.5 + 0.5
	var accent: Color = GOLD.lerp(GOLD_BRIGHT, pulse)
	var label: String = "REDUCE DE MARCHA" if down else "CAMBIA DE MARCHA"
	var key: String = "Q" if down else "E"
	if full_stop:
		label = "PARADA: REDUCE A 1ª"
	elif down and game.rpm < ShiftTaxiGame.STALL_RPM:
		accent = RED.lerp(PAPER, pulse * 0.35)
		label = "¡REDUCE! RIESGO DE CALADO"
	var label_w: float = FONT_BOLD.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var key_dims: Vector2 = _keycap_size(key, 16)
	var total_w: float = key_dims.x + 10.0 + label_w
	var panel_pos: Vector2 = Vector2(roundf(320.0 - (total_w + 36.0) * 0.5), 222.0)
	panel(panel_pos, Vector2(total_w + 36.0, 38.0), BG, EDGE, accent)
	var key_pos: Vector2 = Vector2(panel_pos.x + 18.0, 231.0)
	keycap(key, key_pos, 16, accent, PAPER)
	text(label, Vector2(key_pos.x + key_dims.x + 10.0, _vbaseline(222.0, 38.0, 16, true)),
		16, accent, true)
	if full_stop or (down and (game.downshift_pending or game.rpm < ShiftTaxiGame.STALL_RPM)):
		var remaining: float = 1.0
		if full_stop:
			remaining = 1.0 - game.stop_clock / ShiftTaxiGame.STOP_GRACE
		else:
			remaining = minf(1.0 - game.downshift_clock / ShiftTaxiGame.DOWNSHIFT_GRACE,
				1.0 - game.stall_clock / ShiftTaxiGame.STALL_GRACE)
		_progress(Rect2(panel_pos.x + 8.0, 254.0, total_w + 20.0, 3.0), remaining, RED)

	draw_set_transform(Vector2.ZERO)

func _scenario_banner() -> void:
	var waiting: bool = game.scenario_state == ShiftTaxiGame.ScenarioState.WAITING
	var accent: Color = RED if waiting else GOLD
	panel(Vector2(296.0, 280.0), Vector2(336.0, 72.0), BG, EDGE, accent)
	_draw_scenario_icon(game.scenario_kind, waiting, Vector2(306.0, 298.0))
	text("ALTO: " + game.scenario_label, Vector2(350.0, 302.0), 16, GOLD, true)
	if waiting:
		text(game.scenario_hint, Vector2(350.0, 318.0), 8, MINT)
		text_right("%.1f s" % maxf(0.0, game.scenario_timer), 620.0, 318.0, 8, PAPER, true)
		var fraction: float = 0.0
		if game.scenario_wait > 0.0:
			fraction = clampf(game.scenario_timer / game.scenario_wait, 0.0, 1.0)
		_progress(Rect2(350.0, 326.0, 270.0, 10.0), fraction, accent)
	else:
		keycap("Q", Vector2(350.0, 310.0), 8, GOLD, PAPER)
		text("REDUCE A 1ª" if game.gear > 1 else "CONFIRMA EL ALTO", Vector2(375.0, 318.0), 8, PAPER)
		_progress(Rect2(350.0, 326.0, 270.0, 10.0),
			1.0 - game.stop_clock / ShiftTaxiGame.STOP_GRACE, accent)

func _draw_scenario_icon(kind: RoadScenario.Kind, waiting: bool, top_left: Vector2) -> void:
	draw_rect(Rect2(top_left, Vector2(36.0, 36.0)), BG_DEEP)
	draw_rect(Rect2(top_left, Vector2(36.0, 1.0)), EDGE)
	draw_rect(Rect2(top_left, Vector2(1.0, 36.0)), EDGE)
	draw_rect(Rect2(top_left + Vector2(0.0, 35.0), Vector2(36.0, 1.0)), EDGE_SOFT)
	draw_rect(Rect2(top_left + Vector2(35.0, 0.0), Vector2(1.0, 36.0)), EDGE_SOFT)
	var origin: Vector2 = top_left + Vector2(8.0, 4.0)
	match kind:
		RoadScenario.Kind.RED_LIGHT:
			draw_rect(Rect2(origin + Vector2(3.0, 0.0), Vector2(14.0, 28.0)), DARK)
			draw_rect(Rect2(origin + Vector2(3.0, 0.0), Vector2(14.0, 1.0)), EDGE)
			draw_rect(Rect2(origin + Vector2(5.0, 3.0), Vector2(10.0, 7.0)),
				RED if waiting else Color("#5a2a2c"))
			draw_rect(Rect2(origin + Vector2(5.0, 12.0), Vector2(10.0, 4.0)), Color("#5a4722"))
			draw_rect(Rect2(origin + Vector2(5.0, 18.0), Vector2(10.0, 7.0)),
				Color("#1f3b2b") if waiting else MINT)
			draw_rect(Rect2(origin + Vector2(9.0, 28.0), Vector2(2.0, 2.0)), DARK)
		RoadScenario.Kind.STOP_SIGN:
			var cx: float = origin.x + 10.0
			var cy: float = origin.y + 13.0
			var points: PackedVector2Array = PackedVector2Array()
			for i: int in range(8):
				var a: float = TAU * (float(i) + 0.5) / 8.0
				points.append(Vector2(roundf(cx + cos(a) * 11.0), roundf(cy + sin(a) * 11.0)))
			draw_colored_polygon(points, PAPER)
			points = PackedVector2Array()
			for i: int in range(8):
				var a: float = TAU * (float(i) + 0.5) / 8.0
				points.append(Vector2(roundf(cx + cos(a) * 9.0), roundf(cy + sin(a) * 9.0)))
			draw_colored_polygon(points, RED)
			draw_rect(Rect2(roundf(cx) - 5.0, roundf(cy) - 1.0, 10.0, 3.0), PAPER)
			draw_rect(Rect2(origin + Vector2(9.0, 24.0), Vector2(2.0, 6.0)), DARK)
		_:
			var figure: Vector2 = origin + Vector2(1.0, 0.0)
			draw_rect(Rect2(figure + Vector2(6.0, 1.0), Vector2(6.0, 6.0)), PAPER)
			draw_rect(Rect2(figure + Vector2(5.0, 7.0), Vector2(8.0, 9.0)), GOLD)
			draw_rect(Rect2(figure + Vector2(2.0, 10.0), Vector2(3.0, 2.0)), GOLD)
			draw_rect(Rect2(figure + Vector2(13.0, 10.0), Vector2(3.0, 2.0)), GOLD)
			draw_rect(Rect2(figure + Vector2(4.0, 16.0), Vector2(3.0, 8.0)), PAPER)
			draw_rect(Rect2(figure + Vector2(10.0, 16.0), Vector2(3.0, 8.0)), PAPER)
			draw_rect(Rect2(figure + Vector2(2.0, 24.0), Vector2(5.0, 2.0)), PAPER)
			draw_rect(Rect2(figure + Vector2(11.0, 24.0), Vector2(5.0, 2.0)), PAPER)

func _draw_toast() -> void:
	var label: String = game.message
	var label_size: int = 8
	var width: float = FONT_BOLD.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
	if width > 560.0:
		label_size = 8
		width = FONT_BOLD.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
	var panel_w: float = clampf(width + 24.0, 130.0, 423.0)
	var enter: float = clampf(_toast_age / 0.14, 0.0, 1.0)
	var offset: float = -8.0 * (1.0 - ease(enter, 0.25))
	draw_set_transform(Vector2(0.0, roundf(offset)))
	var pos: Vector2 = Vector2(8.0, 59.0)
	panel(pos, Vector2(panel_w, 22.0), BG, EDGE, GOLD)
	text_center(label, pos.x + panel_w * 0.5, _vbaseline(pos.y, 22.0, label_size, true), label_size, GOLD, true)
	draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- pantallas

func _passenger_animation() -> void:
	var boarding: bool = game.phase == "BOARDING"
	panel(Vector2(136.0, 124.0), Vector2(368.0, 72.0), BG, EDGE, MINT)
	text_center("PASAJERO %s..." % ("SUBIENDO" if boarding else "BAJANDO"),
		320.0, 150.0, 16, GOLD, true)
	text_center("MIRA A LA DERECHA: LA PUERTA ESTÁ ABIERTA",
		320.0, 174.0, 8, PAPER)

func _pause() -> void:
	panel(Vector2(170.0, 118.0), Vector2(300.0, 104.0), BG, EDGE, GOLD)
	text_center("PAUSA", 320.0, 162.0, 32, GOLD, true)
	text_center("ESC = CONTINUAR", 320.0, 198.0, 16, PAPER)

func _failing() -> void:
	panel(Vector2(62.0, 100.0), Vector2(516.0, 140.0),
		Color(0.20, 0.06, 0.08, 0.96), RED, RED)
	if game.phase == "FAIL_SCENARIO":
		text_center("ALTO IGNORADO", 320.0, 134.0, 24, RED, true)
		_divider(98.0, 542.0, 142.0, Color(0.96, 0.45, 0.43, 0.35))
		var bottom: float = paragraph(game.end_reason, 320.0, 148.0, 440.0, 16, PAPER)
		text_center("EL TURNO TERMINA AQUÍ", 320.0, bottom + 28.0, 16, GOLD, true)
	else:
		var early: bool = game.failed_early
		var headline: String = game.failure_title
		if headline.is_empty():
			headline = "CAMBIO DEMASIADO %s" % ("PRONTO" if early else "TARDE")
		text_center(headline, 320.0, 134.0, 24, RED, true)
		_divider(98.0, 542.0, 142.0, Color(0.96, 0.45, 0.43, 0.35))
		var subtitle: String = "EL COCHE TIEMBLA Y SE CALA" if early else "SOBRERREVOLUCIÓN: MOTOR DESTRUIDO"
		text_center(subtitle, 320.0, 168.0, 16, PAPER)
		var line: String = "PASAJERO: ¡¿PERO QUÉ HACES?!" if game.passenger_onboard else "NOTIFICACIÓN: FIN DEL VIAJE"
		text_center(line, 320.0, 204.0, 16, GOLD, true)

func _game_over() -> void:
	var pos: Vector2 = Vector2(64.0, 24.0)
	var dims: Vector2 = Vector2(512.0, 294.0)
	draw_rect(Rect2(pos + Vector2(3.0, 3.0), dims), Color(0.0, 0.0, 0.0, 0.45))
	draw_rect(Rect2(pos, dims), RECEIPT_EDGE)
	draw_rect(Rect2(pos + Vector2.ONE, dims - Vector2(2.0, 2.0)), RECEIPT)
	for i: int in range(64):
		if i % 2 == 0:
			var tx: float = pos.x + float(i) * 8.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(tx, pos.y + dims.y - 1.0),
				Vector2(tx + 8.0, pos.y + dims.y - 1.0),
				Vector2(tx + 4.0, pos.y + dims.y + 4.0)
			]), RECEIPT)
	for i: int in range(63):
		var stripe: Color = GOLD if i % 2 == 0 else INK
		draw_rect(Rect2(pos.x + 4.0 + float(i) * 8.0, pos.y + 2.0, 8.0, 8.0), stripe)
	text_center("TICKET DE TURNO", 320.0, 48.0, 8, INK_SOFT, true)
	_dotted(92.0, 548.0, 54.0, RECEIPT_EDGE)
	text_center("FIN DEL VIAJE", 320.0, 98.0, 32, STAMP_RED, true)
	_dotted(92.0, 548.0, 106.0, RECEIPT_EDGE)
	var y: float = paragraph(game.end_reason, 320.0, 112.0, 432.0, 16, STAMP_RED, false, 19.0)
	y += 4.0
	_dotted(92.0, 548.0, y, RECEIPT_EDGE)
	y += 8.0
	var rows: Array[String] = ["CARRERAS", "INGRESOS", "PUNTOS"]
	var values: Array[String] = ["%d" % game.deliveries, "%d EUR" % game.cash, "%d" % game.score]
	for i: int in range(3):
		var row_baseline: float = _vbaseline(y, 20.0, 16, false)
		text(rows[i], Vector2(100.0, row_baseline), 16, INK)
		text_right(values[i], 540.0, row_baseline, 16, INK, true)
		y += 20.0
	y += 3.0
	_dotted(92.0, 548.0, y, RECEIPT_EDGE)
	y += 7.0
	text_center("MEJOR MARCA", 320.0, y + 11.0, 8, INK_SOFT)
	y += 17.0
	text_center("%d CARRERAS  /  %d PUNTOS" % [game.record_trips, game.record_score],
		320.0, y + 16.0, 16, INK, true)
	y += 23.0
	_dotted(92.0, 548.0, y, RECEIPT_EDGE)
	y += 8.0
	text_center("ENTER / R = REINTENTAR", 320.0, y + 15.0, 16, INK, true)
	y += 23.0
	text_center("ESC = MENÚ", 320.0, y + 9.0, 8, INK_SOFT)

func _menu() -> void:
	var pos: Vector2 = Vector2(52.0, 30.0)
	panel(pos, Vector2(536.0, 300.0), Color(0.027, 0.071, 0.106, 0.94), GOLD, GOLD)
	for i: int in range(65):
		var stripe: Color = GOLD if i % 2 == 0 else Color("#1d313d")
		draw_rect(Rect2(pos.x + 8.0 + float(i) * 8.0, pos.y + 4.0, 8.0, 8.0), stripe)
	text_center("SHIFT TAXI", 320.0, 98.0, 48, GOLD, true)
	text_center("CIUDAD INFINITA  /  GRÁFICOS RETRO", 320.0, 118.0, 8, MINT)
	_divider(92.0, 548.0, 126.0, EDGE)
	text_center("EL COCHE CONDUCE SOLO.", 320.0, 148.0, 16, PAPER)
	text_center("TU TRABAJO: CAMBIAR MARCHAS.", 320.0, 170.0, 16, GOLD, true)
	_key_with_label("E", "SUBIR MARCHA", Vector2(210.0, 184.0))
	_key_with_label("Q", "BAJAR MARCHA", Vector2(330.0, 184.0))
	var gap: float = 2.0
	var small: Vector2 = _keycap_size("A", 8)
	var space_dims: Vector2 = _keycap_size("ESPACIO", 8)
	var jugar_w: float = FONT.get_string_size("JUGAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var row2_w: float = small.x * 4.0 + gap * 3.0 + 6.0 + space_dims.x + 6.0 + jugar_w
	var row2_x: float = roundf(320.0 - row2_w * 0.5)
	var row2_y: float = 208.0
	var key_x: float = row2_x
	for ch: String in ["A", "S", "D", "F"]:
		keycap(ch, Vector2(key_x, row2_y), 8, GOLD, PAPER)
		key_x += small.x + gap
	key_x += 6.0 - gap
	keycap("ESPACIO", Vector2(key_x, row2_y), 8, MINT, PAPER)
	key_x += space_dims.x + 6.0
	text("JUGAR", Vector2(key_x, _vbaseline(row2_y, small.y, 8, true)), 8, PAPER)
	text_center("RPM BAJAS: CALADO.  RPM ALTAS: ROTURA DEL MOTOR.", 320.0, 242.0, 8, RED)
	text_center("PARADAS: Q PARA REDUCIR A PRIMERA", 320.0, 256.0, 8, MINT)
	text_center("RÉCORD: %d CARRERAS / %d PUNTOS" % [game.record_trips, game.record_score],
		320.0, 270.0, 8, GOLD)
	var pulse: float = sin(clock * 4.0) * 0.5 + 0.5
	text_center("ENTER = EMPEZAR", 320.0, 303.0, 24, GOLD.lerp(GOLD_BRIGHT, pulse), true)

# ---------------------------------------------------------------- minijuegos

func _minigame() -> void:
	var forced: bool = game.shift_forced
	var accent: Color = RED if forced else (MINT if game.shift_direction < 0 else GOLD)
	var enter: float = clampf(_minigame_age / 0.14, 0.0, 1.0)
	var slide: float = roundf(-10.0 * (1.0 - ease(enter, 0.25)))
	draw_set_transform(Vector2(0.0, slide - 28.0))
	panel(Vector2(84.0, 96.0), Vector2(472.0, 132.0), BG, EDGE, accent)
	if forced:
		text("ALTO: " + game.scenario_label, Vector2(100.0, 117.0), 16, GOLD, true)
		text_right("REDUCE A PRIMERA", 540.0, 115.0, 8, MINT, true)
	else:
		var title: String = "REDUCCIÓN" if game.shift_direction < 0 else "CAMBIO DE MARCHA"
		if game.arrival_stop_pending and game.shift_direction < 0:
			title = "PARADA"
		text("%s  %d > %d" % [title, game.gear, game.shift_target_gear],
			Vector2(100.0, 117.0), 16, accent, true)
	_divider(100.0, 540.0, 123.0, EDGE_SOFT)
	match game.minigame_kind:
		"TIMING":
			text_center("PULSA ESPACIO EN LA ZONA VERDE", 320.0, 142.0, 16, PAPER)
			_precision_bar(150.0, game.shift_value, game.shift_center, game.shift_width)
			text("MUY PRONTO", Vector2(112.0, 198.0), 8, RED)
			text_center("A TIEMPO", 320.0, 198.0, 8, MINT)
			text_right("MUY TARDE", 528.0, 198.0, 8, RED)
		"SEQUENCE":
			text_center("TECLEA LA SECUENCIA ANTES DEL LÍMITE", 320.0, 142.0, 16, PAPER)
			var box_w: float = 64.0
			var box_h: float = 42.0
			var box_gap: float = 12.0
			var total: float = float(game.sequence.size()) * box_w + float(maxi(0, game.sequence.size() - 1)) * box_gap
			var start_x: float = roundf(320.0 - total * 0.5)
			for i: int in range(game.sequence.size()):
				var bx: float = start_x + float(i) * (box_w + box_gap)
				var by: float = 150.0
				var character: String = char(game.sequence[i])
				var done: bool = i < game.sequence_index
				var current: bool = i == game.sequence_index
				draw_rect(Rect2(bx, by + 3.0, box_w, box_h), SHADOW)
				var border: Color = MINT if done else (GOLD if current else EDGE)
				var fill: Color = MINT if done else (DARK if current else Color("#182b37"))
				draw_rect(Rect2(bx, by, box_w, box_h), border)
				draw_rect(Rect2(bx + 2.0, by + 2.0, box_w - 4.0, box_h - 4.0), fill)
				if current:
					var pulse: float = sin(clock * 10.0) * 0.5 + 0.5
					draw_rect(Rect2(bx + 2.0, by + 2.0, box_w - 4.0, 2.0),
						GOLD.lerp(GOLD_BRIGHT, pulse))
				var char_tint: Color = INK if done else (GOLD if current else PAPER)
				text_center(character, bx + box_w * 0.5, _vbaseline(by, box_h, 24, true),
					24, char_tint, true)
			text("TIEMPO", Vector2(112.0, 207.0), 8, MINT)
			_progress(Rect2(112.0, 212.0, 416.0, 8.0), 1.0 - game.shift_value, GOLD)
		"CHARGE":
			text_center("MANTÉN ESPACIO Y SUELTA EN VERDE", 320.0, 142.0, 16, PAPER)
			_precision_bar(150.0, game.shift_value, game.shift_center, game.shift_width)
			var pulse: float = 0.5 + 0.5 * (sin(clock * 7.0) * 0.5 + 0.5)
			text_center("MANTÉN > CARGA > ¡SUELTA!", 320.0, 202.0, 16,
				GOLD.lerp(GOLD_BRIGHT, pulse), true)
		"DOUBLE":
			text_center("DOS PULSOS: ESPACIO EN CADA MARCA", 320.0, 142.0, 16, PAPER)
			_draw_double_bar(game.dual_hits)
			text_center("PULSOS SUPERADOS: %d / 2" % game.dual_hits, 320.0, 202.0, 16, GOLD, true)
		"PUMP":
			text_center("BOMBEA EL EMBRAGUE: ESPACIO", 320.0, 142.0, 16, PAPER)
			var count: int = ShiftTaxiGame.PUMP_PRESSES
			for i: int in range(count):
				var bx: float = 112.0 + float(i) * 70.0
				var tint: Color = MINT if i < game.pump_hits else EDGE
				draw_rect(Rect2(bx, 151.0, 64.0, 29.0), tint)
				draw_rect(Rect2(bx + 2.0, 153.0, 60.0, 25.0), tint if i < game.pump_hits else BG_DEEP)
				text_center(str(i + 1), bx + 32.0, _vbaseline(151.0, 29.0, 16, true), 16,
					INK if i < game.pump_hits else PAPER, true)
			text_center("PULSACIONES: %d / %d" % [game.pump_hits, count], 320.0, 201.0, 16, GOLD, true)
			_progress(Rect2(112.0, 212.0, 416.0, 8.0),
				1.0 - game.minigame_elapsed / ShiftTaxiGame.PUMP_TIME, GOLD)
		"BALANCE":
			text_center("MANTÉN Y SUELTA ESPACIO", 320.0, 142.0, 16, PAPER)
			_precision_bar(150.0, game.shift_value, game.shift_center, game.shift_width)
			text_center("NO SALGAS DEL VERDE", 320.0, 194.0, 8, MINT, true)
			_progress(Rect2(112.0, 199.0, 416.0, 6.0),
				game.balance_elapsed / ShiftTaxiGame.BALANCE_HOLD, MINT)
			_progress(Rect2(112.0, 212.0, 416.0, 8.0),
				1.0 - game.minigame_elapsed / ShiftTaxiGame.BALANCE_TIME, GOLD)
		"MEMORY":
			var preview: bool = game.minigame_elapsed < ShiftTaxiGame.MEMORY_PREVIEW
			var instruction: String = "MEMORIZA LAS TECLAS" if preview else "REPITE DE MEMORIA: A S D F"
			text_center(instruction, 320.0, 142.0, 16, PAPER)
			for i: int in range(game.sequence.size()):
				var bx: float = 212.0 + float(i) * 76.0
				var done: bool = i < game.sequence_index
				var tint: Color = MINT if done else GOLD
				var character: String = char(game.sequence[i]) if preview or done else "?"
				draw_rect(Rect2(bx, 150.0, 64.0, 42.0), tint)
				draw_rect(Rect2(bx + 2.0, 152.0, 60.0, 38.0), tint if done else BG_DEEP)
				text_center(character, bx + 32.0, _vbaseline(150.0, 42.0, 24, true), 24,
					INK if done else PAPER, true)
			text_center("OBSERVA" if preview else "%d / %d" % [game.sequence_index, game.sequence.size()],
				320.0, 207.0, 8, MINT, true)
			_progress(Rect2(112.0, 212.0, 416.0, 8.0),
				1.0 - game.minigame_elapsed / ShiftTaxiGame.MEMORY_TIME, GOLD)
	draw_set_transform(Vector2.ZERO)

func _precision_bar(y: float, value: float, center: float, width: float) -> void:
	var x: float = 112.0
	var span: float = 416.0
	var h: float = 30.0
	draw_rect(Rect2(x - 1.0, y - 1.0, span + 2.0, h + 2.0), EDGE)
	draw_rect(Rect2(x, y, span, h), Color("#7c3d44"))
	draw_rect(Rect2(x, y, span, 1.0), Color(0.0, 0.0, 0.0, 0.25))
	var zone_x: float = x + (center - width * 0.5) * span
	var zone_w: float = width * span
	var pulse: float = 0.5 + 0.5 * (sin(clock * 7.0) * 0.5 + 0.5)
	draw_rect(Rect2(zone_x, y, zone_w, h), MINT.lerp(PAPER, pulse * 0.25))
	draw_rect(Rect2(zone_x, y, 1.0, h), PAPER)
	draw_rect(Rect2(zone_x + zone_w - 1.0, y, 1.0, h), PAPER)
	for i: int in range(1, 10):
		var tx: float = x + span * float(i) / 10.0
		draw_rect(Rect2(roundf(tx), y + h - 5.0, 1.0, 4.0), Color(0.0, 0.0, 0.0, 0.30))
	var nx: float = x + clampf(value, 0.0, 1.0) * span
	draw_rect(Rect2(roundf(nx) - 2.0, y - 4.0, 4.0, h + 8.0), PAPER)
	draw_rect(Rect2(roundf(nx) - 4.0, y - 2.0, 8.0, 3.0), GOLD)
	draw_rect(Rect2(roundf(nx) - 4.0, y + h - 1.0, 8.0, 3.0), GOLD)

func _draw_double_bar(hits: int) -> void:
	var x: float = 112.0
	var y: float = 150.0
	var span: float = 416.0
	var h: float = 30.0
	draw_rect(Rect2(x - 1.0, y - 1.0, span + 2.0, h + 2.0), EDGE)
	draw_rect(Rect2(x, y, span, h), BG_DEEP)
	for i: int in range(ShiftTaxiGame.DOUBLE_TARGETS.size()):
		var target: float = ShiftTaxiGame.DOUBLE_TARGETS[i]
		var left: float = x + (target - ShiftTaxiGame.DOUBLE_TOLERANCE) * span
		var width_px: float = ShiftTaxiGame.DOUBLE_TOLERANCE * 2.0 * span
		var done: bool = i < hits
		var zone: Color = MINT if done else GOLD
		draw_rect(Rect2(roundf(left), y, roundf(width_px), h), zone)
		draw_rect(Rect2(roundf(left), y, 1.0, h), PAPER)
		draw_rect(Rect2(roundf(left + width_px) - 1.0, y, 1.0, h), PAPER)
		text_center("%d" % (i + 1), left + width_px * 0.5, _vbaseline(y, h, 8, true),
			8, INK, true)
	var nx: float = x + clampf(game.shift_value, 0.0, 1.0) * span
	draw_rect(Rect2(roundf(nx) - 2.0, y - 4.0, 4.0, h + 8.0), PAPER)
	draw_rect(Rect2(roundf(nx) - 4.0, y - 2.0, 8.0, 3.0), GOLD)
	draw_rect(Rect2(roundf(nx) - 4.0, y + h - 1.0, 8.0, 3.0), GOLD)
