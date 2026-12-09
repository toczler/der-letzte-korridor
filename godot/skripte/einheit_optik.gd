extends Node2D
## Details of an enemy, drawn around the body polygons of zombie.gd (Koerper, Kern).
## Two instances per enemy: "unten" (shadow, arms, rotor discs; behind the body) and
## "oben" (lights, rotor blades, flames, armour; in front of the body).
## Forward is up (-y); zombie.gd turns the whole look towards the direction of travel.

## Animations are redrawn 30 times a second, not every frame: drawing in GDScript is the
## biggest cost per frame on laptop CPUs. Movement stays smooth (it is the node position).
const ANIMATIONS_TAKT := 1.0 / 30.0

var ebene := "unten"
var typ := ""
var grundfarbe := Color(0.97, 0.46, 0.43)
var fliegend := false
# Swimmer still in the water (set by zombie.gd).
var schwimmt := false

var _zeit := 0.0
var _bis_neu := 0.0
# Heading the layer was last drawn with (flyers' shadow layer, see _process).
var _gezeichnet_bei := 0.0
var _phase := 0.0


func richte_ein(neue_ebene: String, neuer_typ: String, farbe: Color, ist_fliegend: bool) -> void:
	ebene = neue_ebene
	typ = neuer_typ
	grundfarbe = farbe
	fliegend = ist_fliegend
	_phase = randf() * TAU
	_bis_neu = randf() * ANIMATIONS_TAKT
	set_process(_ist_animiert())
	queue_redraw()


## The top layer of walkers (eyes, armour, spikes) never moves: drawn once.
func _ist_animiert() -> bool:
	if ebene == "unten":
		return true
	return _ist_flieger() or typ in ["Brandläufer", "Schwimmer"]


func setze_schwimmen(neu: bool) -> void:
	schwimmt = neu
	queue_redraw()


func _ist_flieger() -> bool:
	return fliegend or typ in ["Drohne", "Stördrohne", "Bomberdrohne"]


func _ready() -> void:
	# Processing is switched on at ready if _process exists, whatever richte_ein() said.
	set_process(_ist_animiert())


func _process(delta: float) -> void:
	_zeit += delta
	if ebene == "unten" and _ist_flieger():
		# Shadow, arms and rotor rings of flyers do not animate; they only follow the heading.
		if absf(angle_difference(rotation, _gezeichnet_bei)) > 0.03:
			queue_redraw()
		return
	_bis_neu -= delta
	if _bis_neu <= 0.0:
		_bis_neu = ANIMATIONS_TAKT
		queue_redraw()


func _draw() -> void:
	_gezeichnet_bei = rotation
	match typ:
		"Drohne", "Stördrohne":
			_zeichne_quadrokopter()
		"Bomberdrohne":
			_zeichne_bomber()
		"Schwimmer":
			_zeichne_schwimmer()
		_:
			_zeichne_laeufer()


# --- Flyers -------------------------------------------------------------------

func _zeichne_quadrokopter() -> void:
	var arm := 15.0 if typ == "Drohne" else 17.0
	var rotoren := [Vector2(-arm, -arm), Vector2(arm, -arm), Vector2(arm, arm), Vector2(-arm, arm)]
	var dunkel := grundfarbe.darkened(0.55)
	if ebene == "unten":
		# Shadow on the ground: the drone's own outline, offset and faint, so it reads as flying.
		var versatz := Vector2(10, 16).rotated(-rotation)
		var schatten_farbe := Color(0.05, 0.08, 0.05, 0.13)
		# Parts must not overlap, otherwise the translucent shadow gets darker spots.
		for punkt: Vector2 in rotoren:
			var richtung := punkt.normalized()
			draw_line(versatz + richtung * 9.0, versatz + punkt - richtung * 8.0, schatten_farbe, 4.0)
			draw_circle(versatz + punkt, 8.0, schatten_farbe)
		draw_circle(versatz, 9.0, schatten_farbe)
		for punkt: Vector2 in rotoren:
			draw_line(Vector2.ZERO, punkt, dunkel, 4.0, true)
			draw_circle(punkt, 9.0, Color(1, 1, 1, 0.16))
			draw_arc(punkt, 9.0, 0.0, TAU, 20, Color(dunkel, 0.7), 1.4, true)
		return
	# Rotor blades: two spinning bars per rotor.
	for i in range(rotoren.size()):
		var punkt: Vector2 = rotoren[i]
		var winkel := _zeit * 38.0 * (1.0 if i % 2 == 0 else -1.0) + _phase + i
		var blatt := Vector2.RIGHT.rotated(winkel) * 8.0
		draw_line(punkt - blatt, punkt + blatt, Color(0.12, 0.12, 0.12, 0.75), 2.0, true)
		draw_circle(punkt, 2.2, dunkel)
	# Position lights: red left, green right, white strobe at the back.
	draw_circle(Vector2(-6, -7), 2.0, Color(1.0, 0.25, 0.2))
	draw_circle(Vector2(6, -7), 2.0, Color(0.3, 1.0, 0.45))
	if fmod(_zeit + _phase, 1.0) < 0.12:
		draw_circle(Vector2(0, 8), 3.0, Color(1, 1, 1, 0.95))
	if typ == "Stördrohne":
		# Antenna and jamming waves.
		draw_line(Vector2(0, -4), Vector2(0, -16), dunkel, 2.0, true)
		draw_circle(Vector2(0, -17), 2.4, Color(1.0, 0.85, 0.35))
		for k in range(2):
			var t := fmod(_zeit * 0.9 + k * 0.5 + _phase, 1.0)
			draw_arc(Vector2.ZERO, 14.0 + t * 26.0, 0.0, TAU, 32, Color(1.0, 0.86, 0.45, 0.45 * (1.0 - t)), 2.0, true)


func _zeichne_bomber() -> void:
	var dunkel := grundfarbe.darkened(0.5)
	var fluegel := PackedVector2Array([
		Vector2(0, -8), Vector2(34, 6), Vector2(34, 11), Vector2(6, 6),
		Vector2(-6, 6), Vector2(-34, 11), Vector2(-34, 6)
	])
	var leitwerk := PackedVector2Array([Vector2(0, 14), Vector2(12, 24), Vector2(-12, 24)])
	if ebene == "unten":
		# One outline for wings, fuselage and tail, so the translucent shadow stays even.
		var umriss := [
			Vector2(0, -28), Vector2(5, -20), Vector2(5, -3), Vector2(34, 6), Vector2(34, 11),
			Vector2(6, 8), Vector2(5, 16), Vector2(12, 24), Vector2(-12, 24), Vector2(-5, 16),
			Vector2(-6, 8), Vector2(-34, 11), Vector2(-34, 6), Vector2(-5, -3), Vector2(-5, -20)
		]
		var versatz := Vector2(12, 18).rotated(-rotation)
		var schatten := PackedVector2Array()
		for punkt: Vector2 in umriss:
			schatten.append(punkt + versatz)
		draw_colored_polygon(schatten, Color(0.05, 0.08, 0.05, 0.13))
		draw_colored_polygon(fluegel, grundfarbe.darkened(0.18))
		draw_colored_polygon(leitwerk, grundfarbe.darkened(0.25))
		draw_polyline(_geschlossen(fluegel), dunkel, 1.5, true)
		return
	# Two propellers on the wings, blinking wing tips, bomb under the fuselage.
	for x in [-16.0, 16.0]:
		var nabe := Vector2(x, -1)
		draw_circle(nabe, 8.5, Color(1, 1, 1, 0.13))
		var blatt := Vector2.RIGHT.rotated(_zeit * 30.0 + _phase + x) * 8.0
		draw_line(nabe - blatt, nabe + blatt, Color(0.1, 0.1, 0.1, 0.75), 2.0, true)
		draw_circle(nabe, 2.4, dunkel)
	var blinken := 1.0 if fmod(_zeit + _phase, 0.8) < 0.4 else 0.35
	draw_circle(Vector2(-33, 9), 2.2, Color(1.0, 0.25, 0.2, blinken))
	draw_circle(Vector2(33, 9), 2.2, Color(0.3, 1.0, 0.45, blinken))
	draw_rect(Rect2(-3, 2, 6, 9), Color(0.15, 0.13, 0.12), true)


# --- Ground ------------------------------------------------------------------

func _zeichne_laeufer() -> void:
	var gross := 1.0
	var arm_laenge := 13.0
	var arm_breite := 5.0
	var schwung := 4.0
	var takt := 7.0
	match typ:
		"Sprinter":
			arm_laenge = 11.0
			arm_breite = 4.0
			schwung = 6.0
			takt = 12.0
		"Panzer":
			gross = 1.15
			arm_breite = 7.0
			schwung = 2.5
			takt = 4.5
		"Koloss":
			gross = 1.35
			arm_laenge = 15.0
			arm_breite = 8.0
			schwung = 2.0
			takt = 3.5
	var haut := grundfarbe.darkened(0.22)
	var welle := sin(_zeit * takt + _phase)
	if ebene == "unten":
		_schatten(Vector2(3, 6), Vector2(16, 12) * gross, 0.13)
		# Arms reach forward and sway in turn.
		for seite in [-1.0, 1.0]:
			var schulter := Vector2(seite * 12.0, -2.0) * gross
			var hand := schulter + Vector2(seite * 1.5, -arm_laenge - welle * seite * schwung) * gross
			if typ == "Sprinter":
				hand = schulter + Vector2(seite * 4.0, arm_laenge * 0.7 + welle * seite * schwung)
			draw_line(schulter, hand, haut, arm_breite * gross, true)
			draw_circle(hand, arm_breite * 0.62 * gross, haut.darkened(0.1))
		return
	# Eyes on the head (Kern is the head).
	var auge := Color(1.0, 0.95, 0.55) if typ != "Brandläufer" else Color(1.0, 0.75, 0.3)
	draw_circle(Vector2(-2.6, -9.5) * gross, 1.4 * gross, auge)
	draw_circle(Vector2(2.6, -9.5) * gross, 1.4 * gross, auge)
	match typ:
		"Panzer":
			# Armour plates on the shoulders.
			for seite in [-1.0, 1.0]:
				draw_rect(Rect2(Vector2(seite * 15.0 - 5.0, -6.0) * gross, Vector2(10, 12) * gross), Color(0.36, 0.38, 0.4), true)
				draw_rect(Rect2(Vector2(seite * 15.0 - 5.0, -6.0) * gross, Vector2(10, 12) * gross), Color(0.18, 0.18, 0.2), false, 1.5)
		"Koloss":
			# 2026-12-09: hunched back instead of a row of white spikes (read as teeth):
			# a darker hump with small ridges in the body colour, bone stubs at the shoulders, a scar.
			var buckel := grundfarbe.darkened(0.2)
			_ellipse_gedreht(Vector2(0, 4.5) * gross, Vector2(13.5, 7.5) * gross, 0.0, buckel)
			var knochen := Color(0.80, 0.76, 0.66).lerp(grundfarbe, 0.35)
			for i in range(4):
				# Vertebrae: short ridges getting smaller towards the back.
				var mitte := Vector2(0, 0.5 + i * 3.0) * gross
				var halb := (3.2 - i * 0.55) * gross
				draw_line(mitte - Vector2(halb, 0), mitte + Vector2(halb, 0), knochen, 1.8 * gross)
			for seite in [-1.0, 1.0]:
				var basis := Vector2(seite * 15.0, 1.0) * gross
				draw_colored_polygon(PackedVector2Array([
					basis + Vector2(seite * -1.0, -2.2) * gross, basis + Vector2(seite * 5.0, 2.0) * gross,
					basis + Vector2(seite * -0.5, 2.4) * gross]), knochen)
			var narbe := grundfarbe.darkened(0.5)
			draw_line(Vector2(5, 3) * gross, Vector2(11, 8) * gross, narbe, 1.3)
			for k in range(3):
				var p := (Vector2(5, 3) + Vector2(6, 5) * (0.2 + k * 0.3)) * gross
				draw_line(p + Vector2(-1.3, 1.3), p + Vector2(1.3, -1.3), narbe, 0.9)
		"Brandläufer":
			# Flickering flames on the back.
			for i in range(3):
				var flacker := 0.7 + 0.3 * sin(_zeit * 18.0 + i * 2.1 + _phase)
				var x := -6.0 + i * 6.0
				draw_colored_polygon(PackedVector2Array([
					Vector2(x - 4.0, 6.0), Vector2(x, 6.0 + 13.0 * flacker), Vector2(x + 4.0, 6.0)
				]), Color(1.0, 0.45 + 0.3 * flacker, 0.1, 0.85))


# --- Swimmer (map 4) -------------------------------------------------------------

func _zeichne_schwimmer() -> void:
	if not schwimmt:
		_zeichne_laeufer()
		if ebene == "oben":
			# Seaweed over the shoulders and water dripping off the back.
			var tang := Color(0.16, 0.36, 0.20, 0.9)
			for seite in [-1.0, 1.0]:
				var linie := PackedVector2Array()
				for k in range(5):
					var y := -4.0 + k * 3.0
					linie.append(Vector2(seite * (6.0 + k * 1.2) + sin(k * 1.7 + seite) * 1.5, y))
				draw_polyline(linie, tang, 1.6)
			for k in range(3):
				var t := fmod(_zeit * 1.4 + k * 0.33 + _phase, 1.0)
				draw_circle(Vector2(-6.0 + k * 6.0, 7.0 + t * 9.0), 1.3 * (1.0 - t * 0.5), Color(0.70, 0.88, 1.0, 0.8 * (1.0 - t)))
		return
	var welle := sin(_zeit * 4.0 + _phase)
	if ebene == "unten":
		# Ripples spreading from the swimmer and a V-shaped wake behind it.
		for k in range(2):
			var t := fmod(_zeit * 0.8 + k * 0.5 + _phase, 1.0)
			var ring := PackedVector2Array()
			for i in range(17):
				var w := TAU * float(i) / 16.0
				ring.append(Vector2(cos(w) * (14.0 + t * 16.0), sin(w) * (11.0 + t * 12.0)))
			draw_polyline(ring, Color(0.85, 0.95, 1.0, 0.45 * (1.0 - t)), 1.4)
		var schaum := Color(0.90, 0.97, 1.0, 0.5)
		draw_line(Vector2(-5, 8), Vector2(-14, 26), schaum, 1.6)
		draw_line(Vector2(5, 8), Vector2(14, 26), schaum, 1.6)
		# Breaststroke: arms sweep from the front out to the sides.
		var haut := grundfarbe.darkened(0.22)
		for seite in [-1.0, 1.0]:
			var schulter := Vector2(seite * 9.0, -2.0)
			var hand := schulter + Vector2(seite * (4.0 + 7.0 * (welle * 0.5 + 0.5)), -11.0 + 6.0 * (welle * 0.5 + 0.5))
			draw_line(schulter, hand, haut, 4.0)
			draw_circle(hand, 2.6, haut.darkened(0.1))
		return
	# Water over the shoulders, only the head above it.
	var wasser := PackedVector2Array()
	for i in range(20):
		var w := TAU * float(i) / 20.0
		wasser.append(Vector2(cos(w) * 15.0, 3.5 + sin(w) * 8.5))
	draw_colored_polygon(wasser, Color(0.27, 0.50, 0.63, 0.62))
	draw_arc(Vector2(0, -3.5), 8.0, PI * 1.05, PI * 1.95, 10, Color(0.9, 0.97, 1.0, 0.6), 1.4)
	var auge := Color(0.75, 1.0, 0.85)
	draw_circle(Vector2(-2.6, -9.5), 1.4, auge)
	draw_circle(Vector2(2.6, -9.5), 1.4, auge)


func _ellipse_gedreht(mitte: Vector2, radien: Vector2, winkel: float, farbe: Color) -> void:
	var punkte := PackedVector2Array()
	for i in range(14):
		var w := TAU * float(i) / 14.0
		punkte.append(mitte + Vector2(cos(w) * radien.x, sin(w) * radien.y).rotated(winkel))
	draw_colored_polygon(punkte, farbe)


## Shadow with a fixed offset on the ground (light from the top left), whatever the heading.
func _schatten(versatz: Vector2, radien: Vector2, deckkraft: float) -> void:
	var mitte := versatz.rotated(-rotation)
	var punkte := PackedVector2Array()
	for i in range(24):
		var winkel := TAU * float(i) / 24.0
		punkte.append(mitte + Vector2(cos(winkel) * radien.x, sin(winkel) * radien.y))
	draw_colored_polygon(punkte, Color(0, 0, 0, deckkraft))


static func _geschlossen(punkte: PackedVector2Array) -> PackedVector2Array:
	var ergebnis := PackedVector2Array(punkte)
	ergebnis.append(punkte[0])
	return ergebnis
