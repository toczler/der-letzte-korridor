extends Node2D
## Small badge above an enemy that shows an active effect (2026-12-09: replaces the flat
## plus/star polygons). Same look as the drops: dark outline, coloured disc, light symbol.
## "frost" = slowed (snowflake), "panzer" = armour broken (cracked plate),
## "explosion" = hit by splash damage (burst). Drawn once; zombie.gd only scales it.

const UMRISS := Color(0.10, 0.12, 0.10)

@export_enum("frost", "panzer", "explosion") var art: String = "frost"


func _draw() -> void:
	var farbe: Color
	var hell: Color
	match art:
		"panzer":
			farbe = Color(0.95, 0.70, 0.25)
			hell = Color(1.0, 0.95, 0.80)
		"explosion":
			farbe = Color(0.95, 0.45, 0.20)
			hell = Color(1.0, 0.90, 0.60)
		_:
			farbe = Color(0.35, 0.80, 0.92)
			hell = Color(0.92, 1.0, 1.0)
	draw_circle(Vector2(0, 1.5), 9.5, Color(0, 0, 0, 0.30))
	draw_circle(Vector2.ZERO, 9.5, UMRISS)
	draw_circle(Vector2.ZERO, 7.8, farbe)
	draw_circle(Vector2(0, -2.0), 5.5, farbe.lightened(0.18))
	match art:
		"panzer":
			_platte(hell)
		"explosion":
			_stoss(hell)
		_:
			_flocke(hell)


func _flocke(hell: Color) -> void:
	for i in 3:
		var w := PI / 3.0 * i + PI / 2.0
		var r := Vector2.from_angle(w)
		draw_line(-r * 5.6, r * 5.6, UMRISS, 3.2)
	for i in 6:
		var w := PI / 3.0 * i + PI / 2.0
		var r := Vector2.from_angle(w)
		var ast := r * 3.4
		draw_line(ast, ast + Vector2.from_angle(w + 0.8) * 2.2, hell, 1.2)
		draw_line(ast, ast + Vector2.from_angle(w - 0.8) * 2.2, hell, 1.2)
	for i in 3:
		var r := Vector2.from_angle(PI / 3.0 * i + PI / 2.0)
		draw_line(-r * 5.0, r * 5.0, hell, 1.5)
	draw_circle(Vector2.ZERO, 1.4, hell)


func _platte(hell: Color) -> void:
	var schild := PackedVector2Array([Vector2(-5, -5), Vector2(5, -5), Vector2(4.5, 1.5), Vector2(0, 5.5), Vector2(-4.5, 1.5)])
	draw_colored_polygon(schild, UMRISS)
	var innen := PackedVector2Array([Vector2(-3.6, -3.8), Vector2(3.6, -3.8), Vector2(3.2, 1.0), Vector2(0, 4.0), Vector2(-3.2, 1.0)])
	draw_colored_polygon(innen, hell)
	draw_polyline(PackedVector2Array([Vector2(0.6, -4.2), Vector2(-0.8, -1.2), Vector2(1.0, 0.6), Vector2(-0.4, 4.0)]), UMRISS, 1.3)


func _stoss(hell: Color) -> void:
	var punkte := PackedVector2Array()
	for i in 16:
		var w := TAU / 16.0 * i - PI / 2.0
		punkte.append(Vector2.from_angle(w) * (6.2 if i % 2 == 0 else 3.0))
	draw_colored_polygon(punkte, UMRISS)
	var innen := PackedVector2Array()
	for p in punkte:
		innen.append(p * 0.72)
	draw_colored_polygon(innen, hell)
