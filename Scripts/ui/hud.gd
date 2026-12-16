extends Control
class_name ShiftHUD
## HUD estilo recreativa/PS1 (640 x 360), con cuatro minijuegos.

var game: ShiftTaxiGame = null
var clock: float = 0.0
const BG: Color = Color(0.02, 0.08, 0.12, 0.92)
const GOLD: Color = Color("#f8d58a")
const MINT: Color = Color("#87edb7")
const PAPER: Color = Color("#e0efe6")
const RED: Color = Color("#f4726d")
const DARK: Color = Color("#253441")

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func textline(value: String, position_2d: Vector2, font_size: int = 14,
		tint: Color = PAPER) -> void:
	draw_string(ThemeDB.fallback_font, position_2d, value,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func rect(pos: Vector2, dimensions: Vector2, tint: Color) -> void:
	draw_rect(Rect2(pos, dimensions), tint)

func _draw() -> void:
	if game == null:
		return
	rect(Vector2(8, 7), Vector2(413, 44), BG)
	textline("SHIFT TAXI  /  " + game.current_target_label, Vector2(17, 25), 17, GOLD)
	textline("VIAJES %d     %d EUR     PUNTOS %d     RECORD %d" % [
		game.deliveries, game.cash, game.score, game.record_trips], Vector2(17, 43), 12, MINT)
	rect(Vector2(433, 7), Vector2(199, 37), BG)
	textline("%03d km/h" % int(game.speed * 3.6), Vector2(444, 31), 21, PAPER)
	textline("AUTO", Vector2(558, 31), 13, MINT)
	_run_status()

	rect(Vector2(8, 276), Vector2(267, 76), BG)
	textline("MARCHA", Vector2(19, 290), 12, MINT)
	textline(str(game.gear), Vector2(21, 339), 43, GOLD)
	textline("RPM  %04d" % int(game.rpm), Vector2(85, 302), 17, PAPER)
	rect(Vector2(85, 315), Vector2(171, 12), DARK)
	var fill: float = clampf(game.rpm / 7200.0, 0.0, 1.0)
	var bar_color: Color = RED if game.rpm >= 6050 else MINT if game.rpm >= 3800 else GOLD
	rect(Vector2(85, 315), Vector2(171.0 * fill, 12), bar_color)
	rect(Vector2(85.0 + 171.0 * (4200.0 / 7200.0), 314), Vector2(2, 14), PAPER)
	textline("E: CAMBIAR   ESC: PAUSA", Vector2(85, 344), 11, PAPER)

	if game.message_timer > 0.0 and game.phase != "MENU":
		rect(Vector2(98, 55), Vector2(330, 33), BG)
		textline(game.message, Vector2(110, 76), 13, GOLD)

	if game.phase == "MENU":
		_menu()
	elif game.phase == "PAUSE":
		_pause()
	elif game.phase == "GAME_OVER":
		_game_over()
	elif game.phase == "FAIL_LATE" or game.phase == "FAIL_SCENARIO":
		_failing()
	elif game.phase == "BOARDING" or game.phase == "EXITING":
		_passenger_animation()
	elif game.shift_active:
		_minigame()
	elif game.phase == "TO_PICKUP" or game.phase == "TO_DROPOFF":
		if game.scenario_state != ShiftTaxiGame.ScenarioState.NONE:
			_scenario_banner()
		elif game.stall_clock <= 0.0 and game.rpm >= ShiftTaxiGame.GOOD_SHIFT_RPM and game.gear < 5:
			var pulse: float = sin(clock * 8.0) * 0.5 + 0.5
			rect(Vector2(162, 231), Vector2(318, 33),
				Color(0.2, 0.14 + pulse * 0.11, 0.035, 0.91))
			textline("¡PULSA E! CAMBIA DE MARCHA", Vector2(184, 253), 15, GOLD)
	if game.stall_clock > 0.0:
		_stalled()

## Cronometro de carrera, tarifa estimada y cadena de cambios perfectos.
func _run_status() -> void:
	if game.phase == "TO_DROPOFF":
		rect(Vector2(433, 48), Vector2(199, 27), BG)
		textline("TIEMPO %.1f s" % game.trip_clock, Vector2(444, 67), 13, PAPER)
		textline("TARIFA %d EUR" % game.projected_fare(), Vector2(529, 67), 12, MINT)
	if game.combo > 0:
		var tint: Color = GOLD if game.perfect_flash > 0.0 else MINT
		rect(Vector2(433, 79), Vector2(199, 34), BG)
		textline("CADENA x%d" % game.combo, Vector2(444, 96), 14, tint)
		var detail: String = "¡PERFECTO!" if game.perfect_flash > 0.0 else "+%d PTS" % (game.combo * 2)
		textline(detail, Vector2(444, 108), 10, tint)

func _stalled() -> void:
	rect(Vector2(216, 132), Vector2(208, 44), Color(0.34, 0.045, 0.065, 0.95))
	rect(Vector2(216, 132), Vector2(208, 4), RED)
	textline("¡CALADO!", Vector2(284, 157), 17, GOLD)
	var left: float = clampf(game.stall_clock / ShiftTaxiGame.STALL_TIME, 0.0, 1.0)
	rect(Vector2(232, 165), Vector2(176.0 * left, 5), GOLD)

func _menu() -> void:
	rect(Vector2(58, 49), Vector2(525, 262), Color(0.015, 0.083, 0.13, 0.97))
	rect(Vector2(58, 49), Vector2(525, 5), GOLD)
	textline("SHIFT TAXI", Vector2(129, 113), 49, GOLD)
	textline("CIUDAD INFINITA  /  GRAFICOS RETRO", Vector2(135, 145), 17, MINT)
	textline("El coche conduce SOLO. Tu trabajo: cambiar marchas.", Vector2(91, 176), 14)
	textline("E = iniciar minijuego   /   A S D F + ESPACIO = jugar", Vector2(93, 201), 13)
	textline("Muy pronto: calada.  Sin subir marcha: motor roto.", Vector2(101, 224), 13, RED)
	textline("Record guardado: %d carreras / %d puntos" % [game.record_trips, game.record_score],
		Vector2(147, 250), 13, MINT)
	textline("SEMAFORO / ALTO / PEATON: REDUCE A PRIMERA", Vector2(118, 266), 11, MINT)
	textline("ENTER = EMPEZAR", Vector2(185, 288), 22, GOLD)

func _pause() -> void:
	rect(Vector2(112, 107), Vector2(416, 141), BG)
	textline("PAUSA", Vector2(263, 154), 37, GOLD)
	textline("ESC = CONTINUAR", Vector2(210, 209), 20, PAPER)

func _passenger_animation() -> void:
	rect(Vector2(133, 122), Vector2(375, 74), BG)
	textline("PASAJERO %s..." % ("SUBIENDO" if game.phase == "BOARDING" else "BAJANDO"),
		Vector2(154, 154), 19, GOLD)
	textline("MIRA A LA DERECHA: LA PUERTA ESTA ABIERTA", Vector2(144, 177), 12)

func _scenario_banner() -> void:
	var waiting: bool = game.scenario_state == ShiftTaxiGame.ScenarioState.WAITING
	rect(Vector2(286, 300), Vector2(346, 46), Color(0.07, 0.05, 0.02, 0.94))
	rect(Vector2(286, 300), Vector2(346, 4), RED if waiting else GOLD)
	textline("ALTO: " + game.scenario_label, Vector2(302, 324), 16, GOLD)
	if waiting:
		textline("%s   %.1f s" % [game.scenario_hint, maxf(0.0, game.scenario_timer)],
			Vector2(302, 341), 11, MINT)
	else:
		textline("SUPERA EL MINIJUEGO PARA REDUCIR", Vector2(302, 341), 11, PAPER)

func _minigame() -> void:
	rect(Vector2(90, 96), Vector2(460, 161), Color(0.012, 0.085, 0.13, 0.97))
	rect(Vector2(90, 96), Vector2(460, 4), GOLD)
	if game.shift_forced:
		textline("ALTO: %s" % game.scenario_label, Vector2(114, 122), 18, GOLD)
		textline("REDUCE A 1A", Vector2(452, 122), 12, MINT)
	else:
		textline("CAMBIO DE MARCHA   %d > %d" % [game.gear, game.gear + 1],
			Vector2(116, 124), 20, GOLD)
	match game.minigame_kind:
		"TIMING":
			textline("PULSA ESPACIO EN LA ZONA VERDE", Vector2(134, 148), 14, PAPER)
			_precision_bar(161, game.shift_value, game.shift_center, game.shift_width)
			textline("MUY PRONTO", Vector2(116, 214), 12, RED)
			textline("A TIEMPO", Vector2(274, 214), 12, MINT)
			textline("MUY TARDE", Vector2(452, 214), 12, RED)
		"SEQUENCE":
			textline("TECLEA LA SECUENCIA ANTES DEL LIMITE", Vector2(128, 149), 14)
			for i: int in range(game.sequence.size()):
				var character: String = char(game.sequence[i])
				var pos := Vector2(196.0 + float(i) * 81.0, 170)
				rect(pos, Vector2(63, 46), MINT if i < game.sequence_index else DARK)
				textline(character, pos + Vector2(20, 33), 29,
					Color("#10232c") if i < game.sequence_index else GOLD)
			_time_meter(234, 1.0 - game.shift_value)
		"CHARGE":
			textline("MANTEN ESPACIO Y SUELTA EN VERDE", Vector2(126, 150), 14)
			_precision_bar(164, game.shift_value, game.shift_center, game.shift_width)
			textline("MANTEN  >  CARGA  >  ¡SUELTA!", Vector2(174, 231), 17, GOLD)
		"DOUBLE":
			textline("DOS PULSOS: ESPACIO EN CADA MARCA", Vector2(134, 147), 14)
			rect(Vector2(117, 164), Vector2(405, 31), DARK)
			for i: int in range(ShiftTaxiGame.DOUBLE_TARGETS.size()):
				var target: float = ShiftTaxiGame.DOUBLE_TARGETS[i]
				var green: Color = MINT if i >= game.dual_hits else GOLD
				rect(Vector2(117.0 + (target - ShiftTaxiGame.DOUBLE_TOLERANCE) * 405.0, 164),
					Vector2(ShiftTaxiGame.DOUBLE_TOLERANCE * 2.0 * 405.0, 31), green)
			var marker_x: float = 117.0 + game.shift_value * 405.0
			rect(Vector2(marker_x - 2.0, 159), Vector2(4, 42), PAPER)
			textline("PULSOS SUPERADOS: %d / 2" % game.dual_hits, Vector2(207, 228), 16, GOLD)

func _precision_bar(y: float, value: float, center: float, width: float) -> void:
	var x: float = 117.0
	var span: float = 405.0
	rect(Vector2(x, y), Vector2(span, 31), Color("#a95c5e"))
	rect(Vector2(x + (center - width * 0.5) * span, y), Vector2(width * span, 31), MINT)
	rect(Vector2(x + clampf(value, 0.0, 1.0) * span - 2.0, y - 6.0),
		Vector2(4, 43), PAPER)

func _time_meter(y: float, portion: float) -> void:
	rect(Vector2(158, y), Vector2(324, 9), DARK)
	rect(Vector2(158, y), Vector2(324.0 * clampf(portion, 0.0, 1.0), 9), GOLD)

func _failing() -> void:
	rect(Vector2(75, 111), Vector2(490, 129), Color(0.34, 0.045, 0.065, 0.94))
	if game.phase == "FAIL_SCENARIO":
		textline("ALTO IGNORADO", Vector2(110, 149), 27, RED)
		textline(game.end_reason, Vector2(104, 185), 13, PAPER)
		textline("EL TURNO TERMINA AQUI   (ENTER)", Vector2(110, 215), 15, GOLD)
		return
	textline("MOTOR DESTRUIDO", Vector2(110, 149), 27, RED)
	textline("SOBRERREVOLUCION: SUBISTE DE MARCHA DEMASIADO TARDE", Vector2(96, 185), 13, PAPER)
	if game.passenger_onboard:
		textline("PASAJERO: ¡¿PERO QUE HACES?!   (ENTER)", Vector2(140, 218), 14, GOLD)
	else:
		textline("NOTIFICACION: FIN DEL VIAJE   (ENTER)", Vector2(158, 218), 14, GOLD)

func _game_over() -> void:
	rect(Vector2(69, 60), Vector2(502, 244), Color(0.018, 0.074, 0.12, 0.98))
	rect(Vector2(69, 60), Vector2(502, 5), RED)
	textline("FIN DEL VIAJE", Vector2(139, 110), 40, RED)
	textline(game.end_reason, Vector2(89, 144), 13, GOLD)
	textline("CARRERAS: %d   INGRESOS: %d EUR" % [game.deliveries, game.cash],
		Vector2(105, 185), 15)
	textline("PUNTOS: %d   CADENA MAXIMA: x%d" % [game.score, game.best_combo],
		Vector2(105, 207), 14, GOLD)
	textline("MEJOR MARCA: %d CARRERAS  /  %d PUNTOS" % [game.record_trips, game.record_score],
		Vector2(111, 229), 13, MINT)
	textline("ENTER O R = REINTENTAR", Vector2(168, 268), 20, PAPER)
	textline("ESC = MENU", Vector2(267, 291), 12, GOLD)
