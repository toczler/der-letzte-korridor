extends Area2D
## A drop left by a killed enemy (2026-12-09: drawn objects instead of flat hexagons).
## An object floats above a glowing ring on the ground, with a soft beam of its colour:
## crate (supplies), repair case (bunker), scope (range), golden bullet (critical hits),
## energy cell (EMP/slow). Everything is drawn once; floating, pulsing and the blinking
## before it expires only move or fade nodes.

signal eingesammelt(art: String, wert: int, position: Vector2)

const UMRISS := Color(0.10, 0.12, 0.10)
const FARBEN := {
	"vorrat": Color(0.93, 0.72, 0.33),
	"basis": Color(0.92, 0.36, 0.36),
	"reichweite": Color(0.42, 0.74, 0.98),
	"krit": Color(1.0, 0.80, 0.25),
	"frost": Color(0.45, 0.95, 0.95),
}

var _art: String = "vorrat"
var _wert: int = 0
var _lebensdauer: float = 10.0
var _eingesammelt: bool = false
var _boden: Node2D
var _strahl: Node2D
var _objekt: Node2D


func richte_ein(art: String, wert: int) -> void:
	_art = art if FARBEN.has(art) else "vorrat"
	_wert = wert
	# Only supplies show a number; the other drops say what they are through their object.
	$Label.text = "+%d" % wert if _art == "vorrat" else ""


func einsammeln() -> void:
	# Auto drops and a click can happen in the same frame.
	if _eingesammelt:
		return
	_eingesammelt = true
	eingesammelt.emit(_art, _wert, global_position)
	queue_free()


func _ready() -> void:
	add_to_group("drops")
	input_pickable = true
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_boden = _ebene("Boden", _zeichne_boden)
	_strahl = _ebene("Strahl", _zeichne_strahl)
	_objekt = _ebene("Objekt", _zeichne_objekt)
	move_child($Label, -1)
	var schweben := create_tween().set_loops()
	schweben.tween_property(_objekt, "position:y", -5.0, 0.72).set_trans(Tween.TRANS_SINE)
	schweben.tween_property(_objekt, "position:y", 0.0, 0.72).set_trans(Tween.TRANS_SINE)
	var pulsieren := create_tween().set_loops()
	pulsieren.tween_property(_boden, "scale", Vector2.ONE * 1.12, 0.9).set_trans(Tween.TRANS_SINE)
	pulsieren.tween_property(_boden, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)


func _ebene(name: String, zeichnen: Callable) -> Node2D:
	var ebene := Node2D.new()
	ebene.name = name
	add_child(ebene)
	ebene.draw.connect(zeichnen.bind(ebene))
	return ebene


func _process(delta: float) -> void:
	_lebensdauer -= delta
	if _lebensdauer <= 0.0:
		queue_free()
		return
	# Blinks during its last three seconds.
	if _lebensdauer < 3.0:
		modulate.a = 1.0 if fmod(_lebensdauer, 0.4) > 0.14 else 0.35


func _on_mouse_entered() -> void:
	scale = Vector2.ONE * 1.12


func _on_mouse_exited() -> void:
	scale = Vector2.ONE


# --- Drawing ---------------------------------------------------------------------

func _zeichne_boden(ebene: Node2D) -> void:
	var farbe: Color = FARBEN[_art]
	ebene.draw_set_transform(Vector2(0, 10), 0.0, Vector2(1.0, 0.5))
	ebene.draw_circle(Vector2.ZERO, 20.0, Color(farbe, 0.16))
	ebene.draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 28, Color(farbe, 0.85), 2.4)
	ebene.draw_circle(Vector2(2, 3), 11.0, Color(0.05, 0.08, 0.05, 0.25))


func _zeichne_strahl(ebene: Node2D) -> void:
	var farbe: Color = FARBEN[_art]
	ebene.draw_polygon(PackedVector2Array([Vector2(-9, 10), Vector2(9, 10), Vector2(5, -38), Vector2(-5, -38)]),
		PackedColorArray([Color(farbe, 0.30), Color(farbe, 0.30), Color(farbe, 0.0), Color(farbe, 0.0)]))


func _zeichne_objekt(ebene: Node2D) -> void:
	match _art:
		"basis":
			_reparaturkoffer(ebene)
		"reichweite":
			_zielfernrohr(ebene)
		"krit":
			_goldpatrone(ebene)
		"frost":
			_energiezelle(ebene)
		_:
			_kiste(ebene)


func _kiste(e: Node2D) -> void:
	e.draw_rect(Rect2(-11, -14, 22, 18), UMRISS)
	e.draw_rect(Rect2(-9, -12, 18, 14), Color(0.76, 0.52, 0.26))
	e.draw_rect(Rect2(-9, -12, 18, 4), Color(0.93, 0.72, 0.33))
	for x in [-5.5, 4.0]:
		e.draw_rect(Rect2(x, -12, 1.6, 14), Color(0.42, 0.40, 0.36))
	e.draw_rect(Rect2(-3, -5, 6, 3.5), Color(0.95, 0.90, 0.78))


func _reparaturkoffer(e: Node2D) -> void:
	e.draw_rect(Rect2(-4, -18, 8, 4), UMRISS)
	e.draw_rect(Rect2(-11, -15, 22, 18), UMRISS)
	e.draw_rect(Rect2(-9, -13, 18, 14), Color(0.86, 0.30, 0.30))
	e.draw_rect(Rect2(-9, -13, 18, 3), Color(0.98, 0.50, 0.48))
	e.draw_rect(Rect2(-1.8, -10.5, 3.6, 9), Color(0.98, 0.96, 0.92))
	e.draw_rect(Rect2(-4.5, -7.8, 9, 3.6), Color(0.98, 0.96, 0.92))


func _zielfernrohr(e: Node2D) -> void:
	var mitte := Vector2(0, -6)
	e.draw_circle(mitte, 11.5, UMRISS)
	e.draw_circle(mitte, 9.5, Color(0.42, 0.74, 0.98))
	e.draw_circle(mitte, 6.5, Color(0.80, 0.93, 1.0))
	e.draw_line(mitte + Vector2(-9, 0), mitte + Vector2(9, 0), UMRISS, 1.6)
	e.draw_line(mitte + Vector2(0, -9), mitte + Vector2(0, 9), UMRISS, 1.6)
	e.draw_circle(mitte, 1.8, Color(0.95, 0.30, 0.25))
	e.draw_circle(mitte + Vector2(-3, -3), 1.6, Color(1, 1, 1, 0.8))


func _goldpatrone(e: Node2D) -> void:
	var umriss := PackedVector2Array([Vector2(-6, 4), Vector2(-6, -8), Vector2(0, -19), Vector2(6, -8), Vector2(6, 4)])
	e.draw_colored_polygon(_aufblasen(umriss, 2.0), UMRISS)
	e.draw_colored_polygon(umriss, Color(1.0, 0.80, 0.25))
	e.draw_rect(Rect2(-6, -2, 12, 6), Color(0.78, 0.52, 0.18))
	e.draw_line(Vector2(-2.5, -8), Vector2(-2.5, -1), Color(1, 0.97, 0.8, 0.9), 1.6)
	# Sparkle.
	var stern := PackedVector2Array()
	for i in 8:
		stern.append(Vector2(10, -14) + Vector2.from_angle(TAU / 8.0 * i) * (4.5 if i % 2 == 0 else 1.2))
	e.draw_colored_polygon(stern, Color(1, 1, 0.85))


func _energiezelle(e: Node2D) -> void:
	e.draw_rect(Rect2(-3.5, -20, 7, 4), UMRISS)
	e.draw_rect(Rect2(-8, -17, 16, 21), UMRISS)
	e.draw_rect(Rect2(-6, -15, 12, 17), Color(0.20, 0.42, 0.48))
	e.draw_colored_polygon(PackedVector2Array([
		Vector2(1.5, -14), Vector2(-4, -5), Vector2(-0.5, -5), Vector2(-2, 1), Vector2(4, -8), Vector2(0.5, -8)
	]), Color(0.55, 1.0, 1.0))


static func _aufblasen(punkte: PackedVector2Array, breite: float) -> PackedVector2Array:
	var ergebnis := Geometry2D.offset_polygon(punkte, breite)
	return ergebnis[0] if not ergebnis.is_empty() else punkte
