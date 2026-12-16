extends Control
class_name TaxiGPS
## GPS dinamico centrado en el taxi: admite coordenadas de mundo sin limites.

const FONT: Font = preload("res://Sprites/fonts/Silkscreen-Regular.ttf")
const FONT_BOLD: Font = preload("res://Sprites/fonts/Silkscreen-Bold.ttf")
const CELL_METERS: float = CityMap.STEP
const CELL_PIXELS: float = 15.0
const CENTER: Vector2 = Vector2(70.0, 88.0)
const MAP_X0: float = 8.0
const MAP_Y0: float = 24.0
const MAP_X1: float = 132.0
const MAP_Y1: float = 152.0
const BG: Color = Color("#0b1a25")
const HEADER: Color = Color("#08131c")
const PANEL: Color = Color("#101e29")
const EDGE: Color = Color("#2c5063")
const EDGE_SOFT: Color = Color("#1b3342")
const MAP_BG: Color = Color("#16303c")
const GRID: Color = Color("#587985")
const MINT: Color = Color("#87edb7")
const GOLD: Color = Color("#f8d58a")
const PAPER: Color = Color("#e0efe6")
const RED: Color = Color("#f4726d")
const SOFT: Color = Color("#9db4c0")

var vehicle_pos: Vector3 = Vector3.ZERO
var vehicle_yaw: float = 0.0
var target: Vector2i = Vector2i.ZERO
var route: Array[Vector2i] = []
var destination_label: String = "RECOGER"

func _to_map(grid: Vector2) -> Vector2:
	var vehicle_grid := Vector2(vehicle_pos.x / CELL_METERS, vehicle_pos.z / CELL_METERS)
	return CENTER + (grid - vehicle_grid) * CELL_PIXELS

func _inside(p: Vector2, extra: float = 0.0) -> bool:
	return p.x >= MAP_X0 - extra and p.x <= MAP_X1 + extra and p.y >= MAP_Y0 - extra and p.y <= MAP_Y1 + extra

func _text(font: Font, value: String, pos: Vector2, font_size: int, tint: Color) -> void:
	draw_string(font, Vector2(roundf(pos.x), roundf(pos.y)), value,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(Rect2(0.0, 0.0, size.x, 18.0), HEADER)
	draw_rect(Rect2(0.0, 18.0, size.x, 1.0), EDGE)
	_text(FONT_BOLD, "SHIFT TAXI // GPS", Vector2(8.0, 13.0), 8, GOLD)
	for i: int in range(3):
		var bar_h: float = 3.0 + float(i) * 2.0
		draw_rect(Rect2(232.0 + float(i) * 5.0, 14.0 - bar_h, 3.0, bar_h), MINT)

	# Mapa
	draw_rect(Rect2(MAP_X0, MAP_Y0, MAP_X1 - MAP_X0, MAP_Y1 - MAP_Y0), MAP_BG)
	var gx: int = floori(vehicle_pos.x / CELL_METERS)
	var gy: int = floori(vehicle_pos.z / CELL_METERS)
	for i: int in range(-6, 7):
		var x: float = _to_map(Vector2(float(gx + i), 0.0)).x
		if x >= MAP_X0 + 1.0 and x <= MAP_X1 - 1.0:
			draw_rect(Rect2(roundf(x), MAP_Y0, 2.0, MAP_Y1 - MAP_Y0), GRID)
		var y: float = _to_map(Vector2(0.0, float(gy + i))).y
		if y >= MAP_Y0 + 1.0 and y <= MAP_Y1 - 1.0:
			draw_rect(Rect2(MAP_X0, roundf(y), MAP_X1 - MAP_X0, 2.0), GRID)
	if route.size() > 1:
		for i: int in range(route.size() - 1):
			var a: Vector2 = _to_map(Vector2(route[i]))
			var b: Vector2 = _to_map(Vector2(route[i + 1]))
			if _inside(a, 20.0) or _inside(b, 20.0):
				a = a.clamp(Vector2(MAP_X0 + 2.0, MAP_Y0 + 2.0),
					Vector2(MAP_X1 - 2.0, MAP_Y1 - 2.0))
				b = b.clamp(Vector2(MAP_X0 + 2.0, MAP_Y0 + 2.0),
					Vector2(MAP_X1 - 2.0, MAP_Y1 - 2.0))
				draw_line(a, b, MINT, 4.0)
	var goal: Vector2 = _to_map(Vector2(target))
	goal = goal.clamp(Vector2(MAP_X0 + 5.0, MAP_Y0 + 5.0),
		Vector2(MAP_X1 - 5.0, MAP_Y1 - 5.0))
	draw_circle(goal, 5.5, GOLD)
	draw_circle(goal, 3.0, RED)

	var forward: Vector2 = Vector2(-sin(vehicle_yaw), -cos(vehicle_yaw))
	var side: Vector2 = Vector2(-forward.y, forward.x)
	draw_colored_polygon(PackedVector2Array([
		CENTER + forward * 7.0,
		CENTER - forward * 4.0 + side * 4.5,
		CENTER - forward * 2.0,
		CENTER - forward * 4.0 - side * 4.5
	]), PAPER)
	draw_rect(Rect2(MAP_X0, MAP_Y0, MAP_X1 - MAP_X0, 1.0), EDGE)
	draw_rect(Rect2(MAP_X0, MAP_Y1 - 1.0, MAP_X1 - MAP_X0, 1.0), EDGE)
	draw_rect(Rect2(MAP_X0, MAP_Y0, 1.0, MAP_Y1 - MAP_Y0), EDGE)
	draw_rect(Rect2(MAP_X1 - 1.0, MAP_Y0, 1.0, MAP_Y1 - MAP_Y0), EDGE)

	# Panel de datos
	draw_rect(Rect2(138.0, 24.0, 112.0, 128.0), PANEL)
	draw_rect(Rect2(138.0, 24.0, 112.0, 1.0), EDGE)
	draw_rect(Rect2(138.0, 151.0, 112.0, 1.0), EDGE_SOFT)
	draw_rect(Rect2(138.0, 24.0, 1.0, 128.0), EDGE)
	draw_rect(Rect2(249.0, 24.0, 1.0, 128.0), EDGE_SOFT)
	_text(FONT_BOLD, "GPS / TAXI", Vector2(146.0, 40.0), 8, MINT)
	draw_rect(Rect2(146.0, 46.0, 96.0, 1.0), EDGE_SOFT)
	_text(FONT, "SIGUIENTE", Vector2(146.0, 61.0), 8, SOFT)
	_text(FONT_BOLD, destination_label, Vector2(146.0, 80.0), 16, GOLD)
	draw_rect(Rect2(146.0, 88.0, 96.0, 1.0), EDGE_SOFT)
	var destination: Vector3 = Vector3(float(target.x) * CELL_METERS, 0.0,
		float(target.y) * CELL_METERS)
	var km: float = vehicle_pos.distance_to(destination) / 1000.0
	_text(FONT_BOLD, "%.2f km" % km, Vector2(146.0, 112.0), 16, PAPER)
	_text(FONT, "PILOTO AUTO", Vector2(146.0, 132.0), 8, MINT)

	draw_rect(Rect2(0.0, 0.0, size.x, 1.0), EDGE)
	draw_rect(Rect2(0.0, size.y - 1.0, size.x, 1.0), EDGE_SOFT)
	draw_rect(Rect2(0.0, 0.0, 1.0, size.y), EDGE)
	draw_rect(Rect2(size.x - 1.0, 0.0, 1.0, size.y), EDGE_SOFT)
