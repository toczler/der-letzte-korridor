extends Node2D

const TREFFER_SZENE := preload("res://szenen/treffer_effekt.tscn")
const SCHADEN_POPUP_SZENE := preload("res://szenen/schaden_popup.tscn")

var ziel
var schaden: float = 10.0
var geschwindigkeit: float = 540.0
var farbe: Color = Color(0.49, 0.72, 0.93, 1.0)
var typ_name: String = "MG-Nest"
var zusatzdaten: Dictionary = {}


func _ready() -> void:
	add_to_group("projektile")
	_projektilform_aktualisieren()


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
