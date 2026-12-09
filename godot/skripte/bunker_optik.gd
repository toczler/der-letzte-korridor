extends Node2D
## Look of the end station (Basis), drawn in place of the flat polygons of spielfeld.tscn.
## The colours still come from those polygons (Wand, Dach, Tor, Fenster, Fahne), which the
## level scripts set per map and _basis_darstellung_aktualisieren() darkens with damage;
## the polygons themselves are made invisible.

## Direction (radians, local) from which the road arrives: sandbag gap and door face it.
var eingang := PI / 2.0

var _zeit := 0.0
var _bis_neu := 0.0
var _bewegt: Node2D
var _letzter_zustand := ""
var _basis: Node2D


func _ready() -> void:
	_basis = get_parent()
	for pfad in ["Fahne", "Gebaeude/Wand", "Gebaeude/Dach", "Gebaeude/Tor", "Gebaeude/FensterLinks",
			"Gebaeude/FensterRechts", "Gebaeude/SchadenA", "Gebaeude/SchadenB"]:
		(_basis.get_node(pfad) as CanvasItem).self_modulate.a = 0.0
	_bewegt = Node2D.new()
	_bewegt.name = "Bewegt"
	add_child(_bewegt)
	_bewegt.draw.connect(_zeichne_bewegtes)


## 2026-12-09: the whole bunker was redrawn for a waving flag (3.6 ms per redraw on a laptop CPU).
## Now the still parts are drawn only when the damage look changes, and flag, radar, light and
## smoke on a small layer on top, 30 times a second.
func _process(delta: float) -> void:
	_zeit += delta
	var zustand := _zustand()
	if zustand != _letzter_zustand:
		_letzter_zustand = zustand
		queue_redraw()
	_bis_neu -= delta
	if _bis_neu <= 0.0:
		_bis_neu = 1.0 / 30.0
		_bewegt.queue_redraw()


func _zustand() -> String:
	# The road side (eingang) is set by the battlefield after _ready.
	return "%s|%s|%s|%s|%s|%s|%s" % [eingang, _farbe("Gebaeude/Wand"), _farbe("Gebaeude/Dach"), _farbe("Gebaeude/Tor"),
		_farbe("Fahne"), _basis.get_node("Gebaeude/SchadenA").visible, _basis.get_node("Gebaeude/SchadenB").visible]


func _farbe(pfad: String) -> Color:
	return (_basis.get_node(pfad) as Polygon2D).color


func _draw() -> void:
	var wand := _farbe("Gebaeude/Wand")
	var dach := _farbe("Gebaeude/Dach")
	var tor := _farbe("Gebaeude/Tor")
	var fenster := _farbe("Gebaeude/FensterLinks")
	var schaden_a: bool = _basis.get_node("Gebaeude/SchadenA").visible
	var schaden_b: bool = _basis.get_node("Gebaeude/SchadenB").visible

	# Shadow and a ring of sandbags with an opening at the front.
	draw_circle(Vector2(5, 7), 56.0, Color(0.05, 0.08, 0.05, 0.14))
	var sack := Color(0.80, 0.72, 0.53)
	var anzahl := 18
	var luecke := 0.85
	for i in range(anzahl):
		var winkel := eingang + luecke + (TAU - 2.0 * luecke) * float(i) / float(anzahl - 1)
		var mitte := Vector2.RIGHT.rotated(winkel) * 54.0
		_ellipse(mitte, Vector2(5.0, 8.5), winkel, sack.darkened(0.25))
		_ellipse(mitte, Vector2(4.0, 7.5), winkel, sack.lightened(0.04 * float(i % 3)))

	# Concrete hexagon: outer wall, bevel and roof.
	var aussen := _sechseck(44.0)
	draw_colored_polygon(aussen, wand.darkened(0.18))
	draw_colored_polygon(_sechseck(40.0), wand)
	draw_colored_polygon(_sechseck(32.0), dach)
	draw_polyline(_geschlossen(aussen), wand.darkened(0.4), 1.6, true)
	# Roof panels and a few camouflage spots.
	for i in range(3):
		var winkel := PI / 6.0 + i * PI / 3.0
		var richtung := Vector2.RIGHT.rotated(winkel)
		draw_line(-richtung * 31.0, richtung * 31.0, dach.darkened(0.18), 1.2)
	for punkt in [Vector2(-14, -8), Vector2(10, 12), Vector2(16, -14)]:
		draw_circle(punkt, 6.0, dach.lerp(Color(0.25, 0.32, 0.2), 0.35))
	# The wall facing the road gets the door, the others firing slits.
	var tuer_seite := 0
	for i in range(6):
		if absf(angle_difference(PI / 6.0 + i * PI / 3.0, eingang)) <= PI / 6.0 + 0.001:
			tuer_seite = i
			break
	for i in range(6):
		var winkel := PI / 6.0 + i * PI / 3.0
		if i == tuer_seite:
			continue
		var mitte := Vector2.RIGHT.rotated(winkel) * 36.5
		var quer := Vector2.RIGHT.rotated(winkel + PI / 2.0) * 7.0
		draw_line(mitte - quer, mitte + quer, Color(0.08, 0.08, 0.08), 3.4)
		draw_line(mitte - quer * 0.8, mitte + quer * 0.8, fenster, 1.6)
	# Steel door at the front with handle.
	var tuer_winkel := PI / 6.0 + tuer_seite * PI / 3.0
	var tuer := Vector2.RIGHT.rotated(tuer_winkel) * 38.0
	var tuer_quer := Vector2.RIGHT.rotated(tuer_winkel + PI / 2.0) * 9.0
	draw_line(tuer - tuer_quer, tuer + tuer_quer, tor, 7.0)
	draw_circle(tuer + tuer_quer * 0.5, 1.4, Color(0.75, 0.75, 0.7))

	# Roof hatch, vent, turning radar and antenna with a blinking light.
	draw_circle(Vector2(0, 0), 9.0, dach.darkened(0.3))
	draw_circle(Vector2(0, 0), 7.0, dach.lightened(0.12))
	draw_line(Vector2(-5, 0), Vector2(5, 0), dach.darkened(0.3), 1.4)
	draw_rect(Rect2(-24, 6, 9, 9), dach.darkened(0.35), true)
	for k in range(3):
		draw_line(Vector2(-23, 8 + k * 3), Vector2(-16, 8 + k * 3), dach.lightened(0.2), 1.0)
	draw_circle(Vector2(14, 16), 2.4, Color(0.2, 0.2, 0.2))
	var mast := Vector2(-18, -16)
	draw_circle(mast, 2.4, Color(0.25, 0.25, 0.25))
	draw_line(mast, mast + Vector2(-6, -18), Color(0.3, 0.3, 0.3), 1.4)
	var stange := Vector2(22, -26)
	draw_line(stange, stange + Vector2(0, -26), Color(0.3, 0.3, 0.28), 1.6)

	# Damage: cracks (smoke is on the moving layer).
	if schaden_a:
		draw_polyline(PackedVector2Array([Vector2(-30, -6), Vector2(-20, -2), Vector2(-16, 8), Vector2(-6, 12)]), Color(0.12, 0.1, 0.08), 1.6, true)
		draw_circle(Vector2(-22, -2), 5.0, Color(0.18, 0.15, 0.12, 0.8))
	if schaden_b:
		draw_polyline(PackedVector2Array([Vector2(24, -4), Vector2(18, 6), Vector2(26, 14), Vector2(20, 24)]), Color(0.12, 0.1, 0.08), 1.6, true)


## Turning radar, blinking light, waving flag and smoke, drawn on the child layer.
func _zeichne_bewegtes() -> void:
	var radar_mitte := Vector2(14, 16)
	var radar := Vector2.RIGHT.rotated(_zeit * 1.6) * 8.0
	_bewegt.draw_line(radar_mitte - radar, radar_mitte + radar, Color(0.86, 0.88, 0.84), 2.6)
	var licht := 1.0 if fmod(_zeit, 1.4) < 0.25 else 0.25
	_bewegt.draw_circle(Vector2(-24, -34), 2.2, Color(1.0, 0.3, 0.25, licht))

	# Flag on its pole, waving.
	var stange := Vector2(22, -26)
	var tuch := PackedVector2Array()
	var unten := PackedVector2Array()
	for k in range(7):
		var t := float(k) / 6.0
		var welle := sin(_zeit * 5.0 - t * 4.0) * 2.4 * t
		tuch.append(stange + Vector2(t * 22.0, -26.0 + welle))
		unten.append(stange + Vector2(t * 22.0, -14.0 + welle))
	unten.reverse()
	tuch.append_array(unten)
	_bewegt.draw_colored_polygon(tuch, Color(_farbe("Fahne"), 1.0))

	if _basis.get_node("Gebaeude/SchadenB").visible:
		for k in range(4):
			var t := fmod(_zeit * 0.35 + k * 0.25, 1.0)
			_bewegt.draw_circle(Vector2(20, 10) + Vector2(10.0 * t, -34.0 * t), 4.0 + 9.0 * t, Color(0.3, 0.3, 0.3, 0.45 * (1.0 - t)))


func _sechseck(radius: float) -> PackedVector2Array:
	var punkte := PackedVector2Array()
	for i in range(6):
		punkte.append(Vector2.RIGHT.rotated(PI / 6.0 + i * PI / 3.0) * radius)
	return punkte


func _geschlossen(punkte: PackedVector2Array) -> PackedVector2Array:
	var ergebnis := PackedVector2Array(punkte)
	ergebnis.append(punkte[0])
	return ergebnis


func _ellipse(mitte: Vector2, radien: Vector2, winkel: float, f: Color) -> void:
	var punkte := PackedVector2Array()
	for i in range(12):
		var w := TAU * float(i) / 12.0
		punkte.append(mitte + Vector2(cos(w) * radien.x, sin(w) * radien.y).rotated(winkel))
	draw_colored_polygon(punkte, f)
