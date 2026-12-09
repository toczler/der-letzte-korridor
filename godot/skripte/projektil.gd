extends Node2D

const TREFFER_SZENE := preload("res://szenen/treffer_effekt.tscn")
const SCHADEN_POPUP_SZENE := preload("res://szenen/schaden_popup.tscn")

var ziel
var schaden: float = 10.0
var geschwindigkeit: float = 540.0
var farbe: Color = Color(0.49, 0.72, 0.93, 1.0)
var typ_name: String = "MG-Nest"
var zusatzdaten: Dictionary = {}

# 2026-12-09: drawn look per weapon (tracer, shell, fireball, missile, energy bolt) with a short trail
# of past positions; the Koerper polygon only keeps its colour and shape for old callers.
const SPUR_LAENGE := 7
var _spur: Array[Vector2] = []
var _zeit := 0.0
var _art := "MG"


func _ready() -> void:
	add_to_group("projektile")
	_projektilform_aktualisieren()
	if has_node("Koerper"):
		$Koerper.visible = false


func richte_ein(neues_ziel, neuer_schaden: float, neue_farbe: Color, neuer_typ_name: String, neue_zusatzdaten: Dictionary = {}) -> void:
	ziel = neues_ziel
	schaden = neuer_schaden
	farbe = neue_farbe
	typ_name = neuer_typ_name
	zusatzdaten = neue_zusatzdaten.duplicate(true)
	_projektilform_aktualisieren()


func _process(delta: float) -> void:
	if ziel == null or not is_instance_valid(ziel):
		queue_free()
		return
	var ziel_position: Vector2 = ziel.global_position
	_zeit += delta
	_spur.push_front(global_position)
	if _spur.size() > SPUR_LAENGE:
		_spur.pop_back()
	queue_redraw()
	rotation = global_position.angle_to_point(ziel_position) + PI / 2.0
	global_position = global_position.move_toward(ziel_position, geschwindigkeit * delta)
	if global_position.distance_to(ziel_position) <= 14.0:
		var war_kritisch := _schlag_ausfuehren(ziel_position)
		var treffer = TREFFER_SZENE.instantiate()
		treffer.global_position = ziel_position
		treffer.richte_ein(farbe, typ_name, war_kritisch)
		var baum := get_tree()
		if baum != null and baum.current_scene != null:
			baum.current_scene.add_child(treffer)
		queue_free()


func _schlag_ausfuehren(ziel_position: Vector2) -> bool:
	var radius := float(zusatzdaten.get("radius", 0.0))
	var minimum_faktor := float(zusatzdaten.get("minimum_faktor", 1.0))
	if radius <= 0.0:
		return _triff_ziel(ziel, schaden)
	var baum := get_tree()
	if baum == null:
		return false
	var irgendein_krit := false
	for zombie in baum.get_nodes_in_group("zombies"):
		if zombie == null or not is_instance_valid(zombie):
			continue
		var distanz: float = zombie.global_position.distance_to(ziel_position)
		if distanz > radius:
			continue
		var faktor: float = lerpf(1.0, minimum_faktor, clampf(distanz / radius, 0.0, 1.0))
		if _triff_ziel(zombie, schaden * faktor):
			irgendein_krit = true
	return irgendein_krit


func _triff_ziel(zombie, schaden_wert: float) -> bool:
	if zombie == null or not is_instance_valid(zombie):
		return false
	var quelle = zusatzdaten.get("quelle", null)
	var leben_vorher := float(zombie.get("leben"))
	var endgueltiger_schaden := schaden_wert
	var krit_chance := float(zusatzdaten.get("krit_chance", 0.0))
	var krit_schaden_faktor := float(zusatzdaten.get("krit_schaden_faktor", 1.7))
	var war_kritisch := randf() < krit_chance
	if war_kritisch:
		endgueltiger_schaden *= krit_schaden_faktor
	var bonus_gegen_schwere := float(zusatzdaten.get("bonus_gegen_schwere", 1.0))
	var zombie_typ := String(zombie.get("typ_name"))
	if zombie_typ == "Panzer" or zombie_typ == "Koloss":
		endgueltiger_schaden *= bonus_gegen_schwere
		if bonus_gegen_schwere > 1.001 and zombie.has_method("markiere_panzerbrecher"):
			zombie.markiere_panzerbrecher()
	zombie.nimm_schaden(endgueltiger_schaden)
	if quelle != null and is_instance_valid(quelle) and quelle.has_method("registriere_trefferschaden"):
		quelle.registriere_trefferschaden(endgueltiger_schaden)
	var leben_nachher := float(zombie.get("leben"))
	if leben_vorher > 0.0 and leben_nachher <= 0.0:
		if quelle != null and is_instance_valid(quelle) and quelle.has_method("registriere_abschuss"):
			quelle.registriere_abschuss()
	_spawn_schaden_popup(zombie.global_position + Vector2(0.0, -14.0), endgueltiger_schaden, war_kritisch)
	var verlangsamung_faktor := float(zusatzdaten.get("verlangsamung_faktor", 1.0))
	var verlangsamung_dauer := float(zusatzdaten.get("verlangsamung_dauer", 0.0))
	if verlangsamung_faktor < 0.999 and zombie.has_method("verlangsame"):
		zombie.verlangsame(verlangsamung_faktor, verlangsamung_dauer)
	var brand_schaden := float(zusatzdaten.get("brand_schaden", 0.0))
	var brand_dauer := float(zusatzdaten.get("brand_dauer", 0.0))
	if brand_schaden > 0.0 and brand_dauer > 0.0 and zombie.has_method("entzuende"):
		zombie.entzuende(brand_schaden, brand_dauer)
	var radius := float(zusatzdaten.get("radius", 0.0))
	if radius > 0.0 and zombie.has_method("markiere_explosion"):
		zombie.markiere_explosion()
	return war_kritisch


func _spawn_schaden_popup(position: Vector2, schaden_wert: float, war_kritisch: bool) -> void:
	var baum := get_tree()
	if baum == null or baum.current_scene == null:
		return
	var popup = SCHADEN_POPUP_SZENE.instantiate()
	popup.global_position = position
	popup.richte_ein(schaden_wert, war_kritisch, typ_name)
	baum.current_scene.add_child(popup)


func _projektilform_aktualisieren() -> void:
	for schluessel in ["MG", "Scharf", "Granat", "Flammen", "Flakpanzer", "Raketenwerfer", "Abwehrdrohne"]:
		if typ_name.contains(schluessel):
			_art = schluessel
	if not has_node("Koerper"):
		return
	$Koerper.color = farbe
	if typ_name.contains("MG"):
		geschwindigkeit = 620.0
		$Koerper.polygon = PackedVector2Array([
			Vector2(0, -8), Vector2(7, 0), Vector2(0, 8), Vector2(-7, 0)
		])
	elif typ_name.contains("Scharf"):
		geschwindigkeit = 880.0
		$Koerper.polygon = PackedVector2Array([
			Vector2(-3, -16), Vector2(3, -16), Vector2(5, 8), Vector2(-5, 8)
		])
	elif typ_name.contains("Granat"):
		geschwindigkeit = 420.0
		$Koerper.polygon = PackedVector2Array([
			Vector2(0, -11), Vector2(9, -5), Vector2(9, 5), Vector2(0, 11),
			Vector2(-9, 5), Vector2(-9, -5)
		])
		$Koerper.color = Color(0.93, 0.63, 0.30, 1.0)
	elif typ_name.contains("Flammen"):
		geschwindigkeit = 320.0
		$Koerper.polygon = PackedVector2Array([
			Vector2(0, -18), Vector2(8, -6), Vector2(6, 10), Vector2(0, 18),
			Vector2(-6, 10), Vector2(-8, -6)
		])
		$Koerper.color = Color(1.0, 0.52, 0.18, 0.92)
	elif typ_name.contains("Flakpanzer"):
		geschwindigkeit = 760.0
		$Koerper.polygon = PackedVector2Array([
			Vector2(-2, -16), Vector2(2, -16), Vector2(4, 8), Vector2(-4, 8)
		])
		$Koerper.color = Color(0.98, 0.94, 0.62, 1.0)
	elif typ_name.contains("Raketenwerfer"):
		geschwindigkeit = 560.0
		$Koerper.polygon = PackedVector2Array([
			Vector2(0, -16), Vector2(8, -4), Vector2(8, 8), Vector2(0, 16), Vector2(-8, 8), Vector2(-8, -4)
		])
		$Koerper.color = Color(0.90, 0.82, 0.66, 1.0)
	elif typ_name.contains("Abwehrdrohne"):
		geschwindigkeit = 680.0
		$Koerper.polygon = PackedVector2Array([
			Vector2(0, -12), Vector2(12, 0), Vector2(0, 12), Vector2(-12, 0)
		])
		$Koerper.color = Color(0.68, 0.88, 1.0, 0.96)
	else:
		geschwindigkeit = 540.0
		$Koerper.polygon = PackedVector2Array([
			Vector2(0, -8), Vector2(8, 0), Vector2(0, 8), Vector2(-8, 0)
		])


# --- Look ---------------------------------------------------------------------------
# Local coordinates: forward is up (-y).

func _draw() -> void:
	match _art:
		"Scharf":
			_spur_zeichnen(Color(1.0, 0.95, 0.8), 2.2, 1.0)
			_leuchtstrich(26.0, 2.6, Color(1.0, 0.97, 0.85), Color(0.75, 0.9, 1.0, 0.35))
		"Granat":
			_rauchspur(Color(0.55, 0.52, 0.46), 4.0)
			_granate()
		"Flammen":
			_glutspur()
			_feuerball()
		"Flakpanzer":
			_spur_zeichnen(Color(1.0, 0.86, 0.4), 2.0, 0.8)
			_leuchtstrich(12.0, 2.6, Color(1.0, 0.96, 0.7), Color(1.0, 0.7, 0.25, 0.35))
		"Raketenwerfer":
			_rauchspur(Color(0.82, 0.82, 0.8), 5.0)
			_rakete()
		"Abwehrdrohne":
			_spur_zeichnen(Color(0.5, 0.85, 1.0), 3.0, 0.9)
			_energie()
		_:
			_spur_zeichnen(Color(1.0, 0.8, 0.35), 1.8, 0.8)
			_leuchtstrich(9.0, 2.4, Color(1.0, 0.93, 0.6), Color(1.0, 0.6, 0.2, 0.35))


## Bright core line with a soft glow around it, tip at the front.
func _leuchtstrich(laenge: float, breite: float, kern: Color, schein: Color) -> void:
	# Glow as a capsule (line plus round ends), the plain wide line had square ends.
	var hinten := Vector2(0, laenge * 0.3)
	var vorne := Vector2(0, -laenge * 0.7)
	draw_line(hinten, vorne, schein, breite * 2.4, true)
	draw_circle(hinten, breite * 1.2, schein)
	draw_circle(vorne, breite * 1.2, schein)
	draw_line(Vector2(0, laenge * 0.3), Vector2(0, -laenge * 0.7), kern, breite, true)
	draw_circle(Vector2(0, -laenge * 0.7), breite * 0.7, Color(1, 1, 1, 0.95))


## Fading line through the last positions (tracer tail).
func _spur_zeichnen(farbe_spur: Color, breite: float, deckkraft: float) -> void:
	var vorher := Vector2.ZERO
	for i in range(_spur.size()):
		var punkt := to_local(_spur[i])
		var anteil := 1.0 - float(i + 1) / float(SPUR_LAENGE + 1)
		draw_line(vorher, punkt, Color(farbe_spur, deckkraft * anteil), breite * (0.5 + 0.5 * anteil), true)
		vorher = punkt


## Puffs of smoke left behind, growing and fading.
func _rauchspur(rauch: Color, groesse: float) -> void:
	for i in range(1, _spur.size()):
		var anteil := float(i) / float(SPUR_LAENGE)
		draw_circle(to_local(_spur[i]), groesse * (0.6 + anteil * 1.2), Color(rauch, 0.4 * (1.0 - anteil)))


func _granate() -> void:
	draw_circle(Vector2(1.5, 2.5), 6.5, Color(0, 0, 0, 0.18))
	var huelle := PackedVector2Array()
	for i in range(14):
		var w := TAU * float(i) / 14.0
		huelle.append(Vector2(cos(w) * 5.5, sin(w) * 8.0))
	draw_colored_polygon(huelle, Color(0.33, 0.37, 0.24))
	draw_line(Vector2(-5.2, 1), Vector2(5.2, 1), Color(0.82, 0.66, 0.3), 2.0)
	draw_circle(Vector2(-1.8, -3.5), 1.8, Color(0.55, 0.6, 0.42))
	# Tail fins.
	draw_line(Vector2(-4, 7), Vector2(4, 7), Color(0.22, 0.24, 0.16), 2.4)


func _feuerball() -> void:
	var flackern := 0.85 + 0.15 * sin(_zeit * 40.0)
	draw_circle(Vector2(0, 0), 11.0 * flackern, Color(1.0, 0.35, 0.08, 0.35))
	draw_circle(Vector2(0, -1), 7.5 * flackern, Color(1.0, 0.55, 0.12, 0.85))
	draw_circle(Vector2(0, -2), 4.2, Color(1.0, 0.88, 0.45))
	draw_circle(Vector2(0, -2.5), 2.0, Color(1.0, 1.0, 0.85))


func _glutspur() -> void:
	for i in range(1, _spur.size()):
		var anteil := float(i) / float(SPUR_LAENGE)
		var punkt := to_local(_spur[i]) + Vector2(sin(_zeit * 30.0 + i) * 2.0, 0)
		draw_circle(punkt, 7.0 * (1.0 - anteil * 0.6), Color(1.0, 0.45 + 0.3 * (1.0 - anteil), 0.1, 0.5 * (1.0 - anteil)))


func _rakete() -> void:
	# Exhaust flame first, then body, nose and fins.
	var flamme := 7.0 + 3.0 * sin(_zeit * 50.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-3, 9), Vector2(0, 9 + flamme), Vector2(3, 9)]), Color(1.0, 0.6, 0.15, 0.9))
	draw_colored_polygon(PackedVector2Array([Vector2(-1.5, 9), Vector2(0, 9 + flamme * 0.55), Vector2(1.5, 9)]), Color(1.0, 0.95, 0.7))
	for seite in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(seite * 3.0, 3), Vector2(seite * 7.0, 10), Vector2(seite * 3.0, 9)
		]), Color(0.35, 0.38, 0.32))
	draw_rect(Rect2(-3, -6, 6, 15), Color(0.9, 0.9, 0.86), true)
	draw_rect(Rect2(-3, -6, 6, 15), Color(0.45, 0.45, 0.42), false, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-3, -6), Vector2(0, -13), Vector2(3, -6)]), Color(0.86, 0.25, 0.2))
	draw_line(Vector2(-3, 1), Vector2(3, 1), Color(0.86, 0.25, 0.2), 1.4)


func _energie() -> void:
	var puls := 0.8 + 0.2 * sin(_zeit * 35.0)
	draw_circle(Vector2.ZERO, 9.0 * puls, Color(0.45, 0.8, 1.0, 0.25))
	draw_circle(Vector2.ZERO, 5.5, Color(0.55, 0.88, 1.0, 0.8))
	draw_circle(Vector2.ZERO, 2.8, Color(0.95, 1.0, 1.0))
