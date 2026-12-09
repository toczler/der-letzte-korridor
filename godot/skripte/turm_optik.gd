extends Node2D
## Look of a tower, drawn in place of the old octagon polygons of turm.tscn.
## Two instances per tower: "sockel" (shadow and emplacement, fixed) and "waffe"
## (child of LaufDrehpunkt, turns towards the target). Forward is up (-y).

## Tip of the weapon per tower type: where shots and the muzzle flash start.
const MUENDUNG := {
	"MG": -31.0,
	"Scharf": -40.0,
	"Granat": -23.0,
	"Flammen": -28.0,
	"Flakpanzer": -36.0,
	"Raketenwerfer": -28.0,
	"Abwehrdrohne": -18.0,
}

## Animations are redrawn 30 times a second, not every frame: drawing in GDScript is the
## biggest cost per frame on laptop CPUs. Movement stays smooth (it is the node position).
const ANIMATIONS_TAKT := 1.0 / 30.0

const SANDSACK := Color(0.80, 0.72, 0.53)
const HELM := Color(0.30, 0.36, 0.26)

var ebene := "sockel"
var art := "MG"
var farbe := Color(0.22, 0.31, 0.22)
var lauf_farbe := Color(0.09, 0.09, 0.09)

var _zeit := 0.0
var _bis_neu := 0.0
var _lichter := -1
var _phase := 0.0


static func art_von(typ_name: String) -> String:
	for schluessel: String in MUENDUNG.keys():
		if typ_name.contains(schluessel):
			return schluessel
	return "MG"


func richte_ein(neue_ebene: String, typ_name: String, neue_farbe: Color, neue_lauf_farbe: Color) -> void:
	ebene = neue_ebene
	art = art_von(typ_name)
	farbe = neue_farbe
	lauf_farbe = neue_lauf_farbe
	_phase = randf() * TAU
	_bis_neu = randf() * ANIMATIONS_TAKT
	set_process(_ist_animiert())
	queue_redraw()


## Only these parts move; everything else is drawn once.
func _ist_animiert() -> bool:
	if ebene == "sockel":
		return art == "Abwehrdrohne"
	return art in ["Flammen", "Flakpanzer", "Raketenwerfer", "Abwehrdrohne"]


func _ready() -> void:
	# 2026-12-09: richte_ein() usually runs before the tower is in the tree, and Godot then
	# switched processing back on at ready, so every tower redrew every frame (26 ms/frame).
	set_process(_ist_animiert())


func _process(delta: float) -> void:
	_zeit += delta
	if ebene == "sockel":
		# Drone pad: redraw only when one of the four lights switches.
		var lichter := 0
		for i in range(4):
			if _licht_an(i):
				lichter |= 1 << i
		if lichter != _lichter:
			_lichter = lichter
			queue_redraw()
		return
	_bis_neu -= delta
	if _bis_neu <= 0.0:
		_bis_neu = ANIMATIONS_TAKT
		queue_redraw()


func _draw() -> void:
	if ebene == "sockel":
		_zeichne_sockel()
		return
	match art:
		"MG":
			_zeichne_mg()
		"Scharf":
			_zeichne_scharfschuetze()
		"Granat":
			_zeichne_granatwerfer()
		"Flammen":
			_zeichne_flammenwerfer()
		"Flakpanzer":
			_zeichne_flakpanzer()
		"Raketenwerfer":
			_zeichne_raketenwerfer()
		"Abwehrdrohne":
			_zeichne_abwehrdrohne()


# --- Emplacements --------------------------------------------------------------

func _zeichne_sockel() -> void:
	draw_circle(Vector2(3, 5), 27.0, Color(0.05, 0.08, 0.05, 0.14))
	match art:
		"Flakpanzer", "Raketenwerfer":
			_zeichne_fahrgestell()
		"Abwehrdrohne":
			_zeichne_landeplatz()
		_:
			_zeichne_sandsaecke()


func _zeichne_sandsaecke() -> void:
	# Floor of the pit, then a ring of sandbags with a gap at the back.
	draw_circle(Vector2.ZERO, 19.0, farbe.lightened(0.12))
	draw_circle(Vector2.ZERO, 14.0, farbe.lightened(0.22))
	var sack := SANDSACK.lerp(farbe, 0.22)
	var anzahl := 11
	var luecke := 0.42
	for i in range(anzahl):
		var winkel := PI / 2.0 + luecke + (TAU - 2.0 * luecke) * float(i) / float(anzahl - 1)
		var mitte := Vector2.RIGHT.rotated(winkel) * 21.0
		_ellipse(mitte, Vector2(4.6, 7.2), winkel, sack.darkened(0.25))
		_ellipse(mitte, Vector2(3.6, 6.2), winkel, sack.lightened(0.04 * float(i % 3)))


func _zeichne_fahrgestell() -> void:
	# Tracked hull seen from above: two tracks and the hull between them.
	var kette := farbe.darkened(0.55)
	for seite in [-1.0, 1.0]:
		draw_rect(Rect2(Vector2(seite * 20.0 - 5.0, -24.0), Vector2(10, 48)), kette, true)
		for k in range(8):
			draw_line(Vector2(seite * 20.0 - 5.0, -21.0 + k * 6.0), Vector2(seite * 20.0 + 5.0, -21.0 + k * 6.0), kette.lightened(0.18), 1.2)
	_abgerundet(Rect2(-16, -25, 32, 50), 5.0, farbe.darkened(0.12))
	_abgerundet(Rect2(-14, -23, 28, 46), 4.0, farbe)
	# Driver hatch and engine grille.
	draw_rect(Rect2(-5, -21, 10, 6), farbe.darkened(0.3), true)
	for k in range(4):
		draw_line(Vector2(-9, 13 + k * 3), Vector2(9, 13 + k * 3), farbe.darkened(0.28), 1.2)


func _zeichne_landeplatz() -> void:
	draw_circle(Vector2.ZERO, 24.0, Color(0.42, 0.45, 0.48))
	draw_circle(Vector2.ZERO, 21.0, farbe.lightened(0.08))
	draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 40, Color(0.98, 0.84, 0.32, 0.85), 1.6, true)
	for i in range(4):
		var punkt := Vector2.RIGHT.rotated(PI / 4.0 + i * PI / 2.0) * 21.5
		var an := _licht_an(i)
		draw_circle(punkt, 1.8, Color(0.4, 1.0, 0.55) if an else Color(0.2, 0.4, 0.25))


func _licht_an(i: int) -> bool:
	return fmod(_zeit * 1.2 + i * 0.25, 1.0) < 0.5


# --- Weapons --------------------------------------------------------------------

func _zeichne_mg() -> void:
	var stahl := lauf_farbe.lightened(0.12)
	# Gunner behind the gun, ammo box at the side.
	_soldat(Vector2(0, 8))
	draw_rect(Rect2(5, -6, 7, 9), Color(0.36, 0.40, 0.24), true)
	draw_rect(Rect2(5, -6, 7, 9), Color(0.2, 0.22, 0.14), false, 1.0)
	draw_line(Vector2(5, -2), Vector2(2, -6), Color(0.78, 0.64, 0.30), 1.6)
	# Receiver, cooling jacket with holes and the barrel.
	draw_rect(Rect2(-3.5, -12, 7, 12), stahl, true)
	draw_rect(Rect2(-3, -26, 6, 14), lauf_farbe, true)
	for k in range(3):
		draw_circle(Vector2(0, -15 - k * 4), 1.0, stahl.lightened(0.25))
	draw_line(Vector2(0, -26), Vector2(0, MUENDUNG["MG"]), lauf_farbe, 2.4)
	# Bipod.
	draw_line(Vector2(0, -22), Vector2(-6, -18), lauf_farbe, 1.2)
	draw_line(Vector2(0, -22), Vector2(6, -18), lauf_farbe, 1.2)


func _zeichne_scharfschuetze() -> void:
	# Prone sniper: legs, body, helmet, long rifle with scope.
	var tarn := farbe.lightened(0.08)
	draw_line(Vector2(-2, 10), Vector2(-5, 20), tarn.darkened(0.15), 3.4)
	draw_line(Vector2(2, 10), Vector2(5, 20), tarn.darkened(0.15), 3.4)
	_ellipse(Vector2(0, 4), Vector2(6.0, 9.0), 0.0, tarn)
	draw_line(Vector2(-5, 0), Vector2(-1.5, -9), tarn, 2.6)
	draw_line(Vector2(5, 0), Vector2(1.5, -12), tarn, 2.6)
	draw_line(Vector2(0, -4), Vector2(0, MUENDUNG["Scharf"]), lauf_farbe, 2.2)
	draw_rect(Rect2(-2.2, -19, 4.4, 9), lauf_farbe.lightened(0.18), true)
	draw_circle(Vector2(0, -19.5), 1.6, Color(0.55, 0.85, 1.0))
	draw_rect(Rect2(-2.0, MUENDUNG["Scharf"] + 1.0, 4.0, 3.0), lauf_farbe, true)
	_helm(Vector2(0, -3), 4.8)


func _zeichne_granatwerfer() -> void:
	# Mortar on a base plate, loader beside it, ammo crate behind.
	draw_rect(Rect2(-14, 6, 9, 7), Color(0.46, 0.38, 0.22), true)
	draw_rect(Rect2(-14, 6, 9, 7), Color(0.26, 0.2, 0.1), false, 1.0)
	_soldat(Vector2(9, 8))
	draw_circle(Vector2(0, 2), 8.0, lauf_farbe.lightened(0.2))
	draw_line(Vector2(0, -12), Vector2(-7, -3), lauf_farbe, 1.4)
	draw_line(Vector2(0, -12), Vector2(7, -3), lauf_farbe, 1.4)
	draw_line(Vector2(0, 2), Vector2(0, MUENDUNG["Granat"] + 1.0), lauf_farbe, 7.0)
	draw_circle(Vector2(0, MUENDUNG["Granat"] + 1.0), 4.4, lauf_farbe.lightened(0.15))
	draw_circle(Vector2(0, MUENDUNG["Granat"] + 1.0), 2.4, Color(0.05, 0.05, 0.05))


func _zeichne_flammenwerfer() -> void:
	# Two fuel tanks on the back, hose, nozzle with a small pilot flame.
	var tank := Color(0.78, 0.30, 0.18)
	for x in [-4.0, 4.0]:
		_abgerundet(Rect2(x - 3.4, 6, 6.8, 13), 3.0, tank)
		draw_line(Vector2(x - 2, 8), Vector2(x - 2, 17), tank.lightened(0.3), 1.0)
	_soldat(Vector2(0, 4))
	draw_line(Vector2(4, 8), Vector2(5, -6), Color(0.15, 0.15, 0.15), 1.6)
	draw_rect(Rect2(-2.5, -22, 5, 18), lauf_farbe.lightened(0.15), true)
	draw_rect(Rect2(-3.5, -26, 7, 4), lauf_farbe, true)
	var flacker := 0.75 + 0.25 * sin(_zeit * 20.0 + _phase)
	var spitze := MUENDUNG["Flammen"]
	draw_colored_polygon(PackedVector2Array([
		Vector2(-2.5, spitze + 2.0), Vector2(0, spitze - 6.0 * flacker), Vector2(2.5, spitze + 2.0)
	]), Color(1.0, 0.55, 0.12, 0.9))
	draw_circle(Vector2(0, spitze + 1.0), 1.6, Color(1.0, 0.9, 0.5))


func _zeichne_flakpanzer() -> void:
	# Turret with twin cannons and a spinning search radar at the back.
	var turm := farbe.lightened(0.1)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-11, -10), Vector2(11, -10), Vector2(13, 6), Vector2(8, 12), Vector2(-8, 12), Vector2(-13, 6)
	]), turm)
	draw_polyline(PackedVector2Array([
		Vector2(-11, -10), Vector2(11, -10), Vector2(13, 6), Vector2(8, 12), Vector2(-8, 12), Vector2(-13, 6), Vector2(-11, -10)
	]), turm.darkened(0.35), 1.2, true)
	for x in [-8.0, 8.0]:
		draw_rect(Rect2(x - 2.5, -14, 5, 6), lauf_farbe.lightened(0.2), true)
		draw_line(Vector2(x, -12), Vector2(x, MUENDUNG["Flakpanzer"]), lauf_farbe, 2.2)
		draw_rect(Rect2(x - 1.6, MUENDUNG["Flakpanzer"], 3.2, 3.0), lauf_farbe.lightened(0.1), true)
	draw_circle(Vector2(0, 0), 3.0, turm.darkened(0.25))
	var radar := Vector2.RIGHT.rotated(_zeit * 3.0 + _phase) * 7.0
	draw_line(Vector2(0, 8) - radar, Vector2(0, 8) + radar, Color(0.85, 0.9, 0.85), 2.4)
	draw_circle(Vector2(0, 8), 1.8, lauf_farbe)


func _zeichne_raketenwerfer() -> void:
	# Turret with a missile container on each side and a tracking radar dish.
	var turm := farbe.lightened(0.1)
	_abgerundet(Rect2(-9, -10, 18, 22), 4.0, turm)
	for x in [-14.0, 14.0]:
		_abgerundet(Rect2(x - 4.5, -26, 9, 30), 2.0, farbe.darkened(0.15))
		draw_rect(Rect2(x - 3, -26, 6, 3), Color(0.15, 0.15, 0.15), true)
		draw_circle(Vector2(x, -24.5), 2.0, Color(0.95, 0.35, 0.25))
	var schwenk := sin(_zeit * 2.2 + _phase) * 0.6
	var schuessel := Vector2.RIGHT.rotated(schwenk) * 6.0
	draw_line(Vector2(0, -3) - schuessel, Vector2(0, -3) + schuessel, Color(0.88, 0.9, 0.84), 3.0)
	draw_circle(Vector2(0, 6), 3.2, turm.darkened(0.3))


func _zeichne_abwehrdrohne() -> void:
	# Small quadcopter hovering above the pad, bobbing, with a gun pod in front.
	var hoehe := sin(_zeit * 2.4 + _phase) * 1.5
	var mitte := Vector2(0, -2 + hoehe)
	draw_circle(Vector2(3, 6), 8.0, Color(0.05, 0.08, 0.05, 0.12))
	var hell := lauf_farbe
	for i in range(4):
		var punkt := mitte + Vector2.RIGHT.rotated(PI / 4.0 + i * PI / 2.0) * 12.0
		draw_line(mitte, punkt, farbe.darkened(0.2), 2.4)
		draw_circle(punkt, 6.0, Color(1, 1, 1, 0.18))
		var blatt := Vector2.RIGHT.rotated(_zeit * 40.0 * (1.0 if i % 2 == 0 else -1.0) + i) * 5.5
		draw_line(punkt - blatt, punkt + blatt, Color(0.1, 0.1, 0.1, 0.7), 1.4)
	draw_circle(mitte, 6.5, hell)
	draw_circle(mitte, 3.0, hell.lightened(0.4))
	draw_line(mitte + Vector2(0, -5), Vector2(0, MUENDUNG["Abwehrdrohne"]), farbe.darkened(0.4), 2.0)


# --- Helpers --------------------------------------------------------------------

func _soldat(position_: Vector2) -> void:
	_ellipse(position_ + Vector2(0, 2), Vector2(6.5, 4.5), 0.0, farbe.lightened(0.05))
	_helm(position_, 4.6)


func _helm(position_: Vector2, radius: float) -> void:
	draw_circle(position_, radius, HELM.lerp(farbe, 0.3).darkened(0.1))
	draw_circle(position_ + Vector2(-1, -1), radius * 0.55, HELM.lerp(farbe, 0.3).lightened(0.15))


func _ellipse(mitte: Vector2, radien: Vector2, winkel: float, f: Color) -> void:
	var punkte := PackedVector2Array()
	for i in range(14):
		var w := TAU * float(i) / 14.0
		punkte.append(mitte + Vector2(cos(w) * radien.x, sin(w) * radien.y).rotated(winkel))
	draw_colored_polygon(punkte, f)


func _abgerundet(rechteck: Rect2, radius: float, f: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = f
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing = true
	draw_style_box(box, rechteck)
