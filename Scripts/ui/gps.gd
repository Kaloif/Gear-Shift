extends Control
class_name TaxiGPS
## GPS dinamico centrado en el taxi: admite coordenadas de mundo sin limites.

const CELL_METERS: float = CityMap.STEP
const CELL_PIXELS: float = 15.0
const CENTER: Vector2 = Vector2(69.0, 84.0)
const MAP_X0: float = 9.0
const MAP_Y0: float = 20.0
const MAP_X1: float = 132.0
const MAP_Y1: float = 149.0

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

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0b1c28"))
	draw_rect(Rect2(MAP_X0, MAP_Y0, MAP_X1 - MAP_X0, MAP_Y1 - MAP_Y0), Color("#213a46"))
	var gx: int = floori(vehicle_pos.x / CELL_METERS)
	var gy: int = floori(vehicle_pos.z / CELL_METERS)
	for i in range(-6, 7):
		var x: float = _to_map(Vector2(float(gx + i), 0)).x
		if x >= MAP_X0 and x <= MAP_X1:
			draw_line(Vector2(x, MAP_Y0), Vector2(x, MAP_Y1), Color("#6d8994"), 2.3)
		var y: float = _to_map(Vector2(0, float(gy + i))).y
		if y >= MAP_Y0 and y <= MAP_Y1:
			draw_line(Vector2(MAP_X0, y), Vector2(MAP_X1, y), Color("#6d8994"), 2.3)

	if route.size() > 1:
		for i in range(route.size() - 1):
			var a: Vector2 = _to_map(Vector2(route[i]))
			var b: Vector2 = _to_map(Vector2(route[i + 1]))
			if _inside(a, 20.0) or _inside(b, 20.0):
				a = a.clamp(Vector2(MAP_X0, MAP_Y0), Vector2(MAP_X1, MAP_Y1))
				b = b.clamp(Vector2(MAP_X0, MAP_Y0), Vector2(MAP_X1, MAP_Y1))
				draw_line(a, b, Color("#82ecaf"), 4.0)

	var goal: Vector2 = _to_map(Vector2(target))
	goal = goal.clamp(Vector2(MAP_X0 + 4.0, MAP_Y0 + 4.0),
		Vector2(MAP_X1 - 4.0, MAP_Y1 - 4.0))
	draw_circle(goal, 5.6, Color("#ffe091"))
	draw_circle(goal, 2.9, Color("#b35c4f"))

	var forward: Vector2 = Vector2(-sin(vehicle_yaw), -cos(vehicle_yaw))
	var side: Vector2 = Vector2(-forward.y, forward.x)
	draw_colored_polygon(PackedVector2Array([
		CENTER + forward * 7.0,
		CENTER - forward * 4.0 + side * 4.0,
		CENTER - forward * 4.0 - side * 4.0
	]), Color("#f6eee0"))

	draw_rect(Rect2(138, 20, 109, 130), Color("#101e29"))
	var f: Font = ThemeDB.fallback_font
	draw_string(f, Vector2(147, 39), "GPS / TAXI", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#92ebae"))
	draw_string(f, Vector2(147, 60), "SIGUIENTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#abbfca"))
	draw_string(f, Vector2(147, 78), destination_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ffe7a1"))
	var destination: Vector3 = Vector3(float(target.x) * CELL_METERS, 0.0,
		float(target.y) * CELL_METERS)
	var km: float = vehicle_pos.distance_to(destination) / 1000.0
	draw_string(f, Vector2(147, 112), "%.2f km" % km, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	draw_string(f, Vector2(147, 135), "PILOTO AUTO", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#81eab0"))
	draw_rect(Rect2(0, 0, 256, 17), Color("#08131d"))
	draw_string(f, Vector2(8, 13), "SHIFT TAXI  //  GPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#d4eae4"))
