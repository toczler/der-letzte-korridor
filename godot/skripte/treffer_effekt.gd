extends Node2D
## Impact of a projectile (2026-12-09: drawn sparks and explosions instead of two growing octagons).
## Normal hit: short sparks and a flash. Grenade and missile: flash, fireball, shock ring, smoke,
## flying debris and a scorch mark. Critical hits are bigger and golden, with the KRIT label.

const KLANG := preload("res://skripte/klang_bibliothek.gd")

# richte_ein() runs before add_child(), so the sound only starts in _ready().
var _explosion := false
var _mit_knall := false
var _farbe := Color(1, 0.95, 0.8)
var _dauer := 0.2
var _zeit := 0.0
var _funken: Array = []
var _rauch: Array = []


func richte_ein(farbe: Color, typ_name: String = "", war_kritisch: bool = false) -> void:
	_farbe = farbe.lightened(0.45)
	$KritText.visible = war_kritisch
	if typ_name.contains("Granat") or typ_name.contains("Raketenwerfer"):
		_explosion = true
		_mit_knall = typ_name.contains("Granat")
		_dauer = 0.75
		if typ_name.contains("Raketenwerfer"):
			scale = Vector2.ONE * 0.8
	if war_kritisch:
		_farbe = Color(1.0, 0.86, 0.32)
		scale *= 1.25
		_dauer = maxf(_dauer, 0.3)
	var anzahl := 8 if _explosion else 5
	for i in range(anzahl):
		var winkel := TAU * float(i) / float(anzahl) + randf_range(-0.35, 0.35)
		_funken.append([Vector2.RIGHT.rotated(winkel), randf_range(0.7, 1.2)])
	if _explosion:
		for i in range(4):
			_rauch.append([Vector2.RIGHT.rotated(randf() * TAU), randf_range(0.8, 1.2)])


func _ready() -> void:
	add_to_group("treffer_effekte")
	if _mit_knall:
		KLANG.spiele_effekt(get_parent(), KLANG.explosion(), global_position, -7.0)
	if $KritText.visible:
		create_tween().tween_property($KritText, "position:y", -64.0, 0.54)


func _process(delta: float) -> void:
	_zeit += delta
	if _zeit >= maxf(_dauer, 0.54 if $KritText.visible else 0.0):
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_zeit / _dauer, 0.0, 1.0)
	if t >= 1.0:
		return
	var aus := 1.0 - pow(1.0 - t, 3.0)
	if not _explosion:
		# Flash and a few short sparks.
		draw_circle(Vector2.ZERO, 6.0 * (1.0 - t), Color(1, 1, 0.92, 0.95 * (1.0 - t)))
		for funke in _funken:
			var richtung: Vector2 = funke[0]
			var weite: float = funke[1]
			var innen := richtung * (3.0 + 10.0 * aus) * weite
			var aussen := richtung * (7.0 + 16.0 * aus) * weite
			draw_line(innen, aussen, Color(_farbe, 1.0 - t), 1.6)
		return
	# Scorch mark first, so everything else lies on top.
	draw_circle(Vector2.ZERO, 16.0 * minf(t * 4.0, 1.0), Color(0.12, 0.10, 0.08, 0.28 * (1.0 - t * t)))
	# Smoke puffs drift outwards and grow.
	for puff in _rauch:
		var ort: Vector2 = puff[0] * 18.0 * aus * puff[1] + Vector2(0, -8.0 * aus)
		draw_circle(ort, (6.0 + 10.0 * aus) * puff[1], Color(0.32, 0.31, 0.29, 0.42 * (1.0 - t)))
	# Fireball: yellow at first, then orange and dark red, gone by the middle.
	var feuer := clampf(t * 2.0, 0.0, 1.0)
	if feuer < 1.0:
		var r := 9.0 + 13.0 * minf(t * 3.0, 1.0)
		var farbe := Color(1.0, 0.62, 0.16).lerp(Color(0.78, 0.22, 0.06), feuer)
		draw_circle(Vector2.ZERO, r, Color(farbe, 0.95 * (1.0 - feuer)))
		draw_circle(Vector2(r * 0.2, -r * 0.15), r * 0.62, Color(1.0, 0.82, 0.3, 0.95 * (1.0 - feuer)))
		draw_circle(Vector2(r * 0.25, -r * 0.2), r * 0.3, Color(1.0, 0.97, 0.8, 1.0 - feuer))
	# Shock ring.
	if t < 0.45:
		var ring := t / 0.45
		draw_arc(Vector2.ZERO, 10.0 + 34.0 * ring, 0.0, TAU, 24, Color(1.0, 0.9, 0.7, 0.7 * (1.0 - ring)), 3.0 * (1.0 - ring) + 0.6)
	# Debris and sparks flying out.
	for funke in _funken:
		var ort: Vector2 = funke[0] * (6.0 + 30.0 * aus) * funke[1]
		draw_circle(ort, 1.6, Color(1.0, 0.75, 0.35, 1.0 - t))
