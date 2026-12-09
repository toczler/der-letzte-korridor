extends Node2D
## Death of an enemy (2026-12-09; before, enemies simply vanished).
## Walkers burst into a splat with flying chunks; flyers explode into a small fireball with debris.
## Chunks fly for BEWEGUNG seconds (redrawn every frame), then only the stain is left and fades
## through modulate, without further redraws.

const BEWEGUNG := 0.5
const STAIN_DAUER := 1.4
const MAX_GLEICHZEITIG := 28

var _flieger := false
var _farbe := Color(0.8, 0.4, 0.4)
var _kern := Color(1, 0.9, 0.9)
var _groesse := 1.0
var _zeit := 0.0
var _brocken: Array = []
var _fleck := PackedVector2Array()
var _tropfen: Array = []


## Too many effects at once (late waves) would cost frame time: then the death just shows no effect.
static func erlaubt(baum: SceneTree) -> bool:
	return baum != null and baum.get_nodes_in_group("tod_effekte").size() < MAX_GLEICHZEITIG


func richte_ein(farbe: Color, kernfarbe: Color, groesse: float, flieger: bool, blickwinkel: float) -> void:
	_flieger = flieger
	_farbe = farbe
	_kern = kernfarbe
	_groesse = groesse
	rotation = blickwinkel
	var anzahl := 6 if flieger else 7
	for i in range(anzahl):
		var winkel := TAU * float(i) / float(anzahl) + randf_range(-0.4, 0.4)
		_brocken.append({
			"richtung": Vector2.RIGHT.rotated(winkel),
			"weite": randf_range(16.0, 32.0) * groesse,
			"radius": randf_range(1.8, 3.4) * groesse,
			"farbe": (kernfarbe if i % 3 == 0 else farbe.darkened(randf_range(0.0, 0.3))) if not flieger else Color(0.28, 0.28, 0.3).lightened(randf() * 0.25),
			"drehung": randf_range(-9.0, 9.0),
		})
	# Smooth, irregular splat: radius as a sum of two slow waves around the circle.
	var ecken := 22
	var a := randf() * TAU
	var b := randf() * TAU
	for i in range(ecken):
		var w := TAU * float(i) / float(ecken)
		var r := 11.0 * (1.0 + 0.22 * sin(3.0 * w + a) + 0.12 * sin(5.0 * w + b))
		_fleck.append(Vector2(cos(w), sin(w) * 0.85) * r * groesse)
	for i in range(6):
		_tropfen.append([Vector2.RIGHT.rotated(randf() * TAU) * randf_range(13.0, 24.0) * groesse, randf_range(1.2, 3.2) * groesse])


func _ready() -> void:
	add_to_group("tod_effekte")


func _process(delta: float) -> void:
	_zeit += delta
	queue_redraw()
	if _zeit >= BEWEGUNG:
		set_process(false)
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, STAIN_DAUER).set_ease(Tween.EASE_IN)
		tween.finished.connect(queue_free)


func _fleck_farbe() -> Color:
	if _flieger:
		return Color(0.08, 0.08, 0.07, 0.42)
	# Zombie goo: the body colour pulled towards a dark rotten green.
	return Color(_farbe.darkened(0.45).lerp(Color(0.22, 0.27, 0.10), 0.5), 0.62)


func _draw() -> void:
	var t := clampf(_zeit / BEWEGUNG, 0.0, 1.0)
	var aus := 1.0 - pow(1.0 - t, 3.0)
	# Stain on the ground, growing quickly at first.
	var wachsen := minf(t * 3.0, 1.0)
	var fleck := PackedVector2Array()
	for punkt in _fleck:
		fleck.append(punkt * (0.4 + 0.6 * wachsen))
	draw_colored_polygon(fleck, _fleck_farbe())
	for tropfen in _tropfen:
		draw_circle(tropfen[0] * (0.5 + 0.5 * wachsen), tropfen[1], _fleck_farbe())
	if t >= 1.0:
		return
	if _flieger:
		# Small fireball and flash.
		var r := (6.0 + 14.0 * aus) * _groesse
		draw_circle(Vector2.ZERO, r, Color(1.0, 0.55, 0.15, 0.75 * (1.0 - t)))
		draw_circle(Vector2.ZERO, r * 0.6, Color(1.0, 0.88, 0.45, 0.9 * (1.0 - t * 1.4)))
		for k in range(3):
			var rauch := Vector2.RIGHT.rotated(k * 2.1) * 10.0 * aus * _groesse
			draw_circle(rauch, (5.0 + 7.0 * aus) * _groesse, Color(0.3, 0.3, 0.3, 0.35 * (1.0 - t)))
	else:
		# Burst: a light puff at the start.
		if t < 0.5:
			draw_circle(Vector2.ZERO, (7.0 + 16.0 * t) * _groesse, Color(_kern, 0.45 * (1.0 - t * 2.0)))
	for brocken in _brocken:
		var ort: Vector2 = brocken["richtung"] * brocken["weite"] * aus
		var farbe: Color = brocken["farbe"]
		farbe.a = 1.0 - maxf(t - 0.6, 0.0) * 2.5
		if _flieger:
			var halb := Vector2(brocken["radius"] * 1.3, brocken["radius"] * 0.6)
			draw_set_transform(ort, brocken["drehung"] * t, Vector2.ONE)
			draw_rect(Rect2(-halb, halb * 2.0), farbe, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_circle(ort, brocken["radius"], farbe)
