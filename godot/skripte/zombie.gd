extends CharacterBody2D

const KLANG := preload("res://skripte/klang_bibliothek.gd")

signal zombie_beseitigt(basis_getroffen: bool, belohnung: int, daten: Dictionary)

@export var geschwindigkeit: float = 48.0
@export var leben: float = 45.0

var wegpunkte: Array[Vector2] = []
var aktueller_wegpunkt: int = 0
# Position of each route point in the original waypoints (set for smoothed ground routes).
var wegpunkt_stufen := PackedFloat32Array()
const EINHEIT_OPTIK := preload("res://skripte/einheit_optik.gd")
const TOD_EFFEKT := preload("res://skripte/tod_effekt.gd")
var _optik_unten: Node2D = null
var _optik_oben: Node2D = null
var _blickwinkel := 0.0
var _blick_gesetzt := false
# Swimmer on its way from the water to the road (first route segment).
var _schwimmt := false
var _land: Array = []
var _ufer_takt := 0.0
var _treffer_abklingzeit: float = 0.0
var _stillstand_zeit: float = 0.0
var _letzte_position: Vector2 = Vector2.ZERO
var _verlangsamung_faktor: float = 1.0
var _verlangsamung_zeit: float = 0.0
var _panzerbrecher_zeit: float = 0.0
var _explosion_zeit: float = 0.0
var _brand_zeit: float = 0.0
var _brand_tick: float = 0.0
var _brand_schaden: float = 0.0
var _verlangsamungs_resistenz: float = 0.0
var typ_name: String = "Laeufer"
var belohnung: int = 8
var basisfarbe: Color = Color(0.97, 0.46, 0.43, 1.0)
var kernfarbe: Color = Color(1.0, 0.86, 0.84, 1.0)
var _basis_schaden: int = 1
var _todesschub_radius: float = 0.0
var _todesschub_faktor: float = 1.0
var _todesschub_dauer: float = 0.0
var _debug_markierung_aktiv: bool = false
var _debug_text: Label = null
var _debug_linie: Line2D = null
var _flugring: Line2D = null
var _flugschweif: Line2D = null
var _ankunfts_radius: float = 12.0
var _spawn_zeit_ms: int = 0
var _ist_fliegend: bool = false
var _ist_beseitigt: bool = false
var _grund_skala: Vector2 = Vector2.ONE
var _treffer_tween: Tween = null


func _ready() -> void:
	add_to_group("zombies")
	collision_layer = 0
	collision_mask = 0
	safe_margin = 0.001
	z_as_relative = false
	z_index = 40
	_letzte_position = global_position
	_debug_markierung_aktiv = _ist_debug_markierung_aktiv()
	if _debug_markierung_aktiv:
		_debug_markierung_erstellen()


func richte_ein(neue_wegpunkte: Array[Vector2], neue_geschwindigkeit: float, neues_leben: float, typ_daten: Dictionary = {}) -> void:
	wegpunkte = neue_wegpunkte
	geschwindigkeit = neue_geschwindigkeit
	leben = neues_leben
	_spawn_zeit_ms = Time.get_ticks_msec()
	typ_name = String(typ_daten.get("name", "Laeufer"))
	belohnung = int(typ_daten.get("belohnung", 8))
	basisfarbe = typ_daten.get("farbe", Color(0.97, 0.46, 0.43, 1.0))
	kernfarbe = typ_daten.get("kernfarbe", Color(1.0, 0.86, 0.84, 1.0))
	_verlangsamungs_resistenz = float(typ_daten.get("verlangsamungs_resistenz", 0.0))
	_basis_schaden = int(typ_daten.get("basis_schaden", 1))
	_todesschub_radius = float(typ_daten.get("todesschub_radius", 0.0))
	_todesschub_faktor = float(typ_daten.get("todesschub_faktor", 1.0))
	_todesschub_dauer = float(typ_daten.get("todesschub_dauer", 0.0))
	_ist_fliegend = bool(typ_daten.get("fliegend", false))
	_ankunfts_radius = 4.0 if _ist_fliegend else 12.0
	_grund_skala = Vector2.ONE * float(typ_daten.get("groesse", 1.0))
	scale = _grund_skala
	_typ_darstellung_aktualisieren()
	if _ist_fliegend and _debug_markierung_aktiv:
		print("LUFT_TRACE Spawn ", typ_name, " start=", global_position, " ziel=", wegpunkte[wegpunkte.size() - 1], " speed=", geschwindigkeit)


func _physics_process(delta: float) -> void:
	if _ist_beseitigt:
		return
	if wegpunkte.is_empty():
		return
	_treffer_abklingzeit = max(_treffer_abklingzeit - delta, 0.0)
	_verlangsamung_zeit = max(_verlangsamung_zeit - delta, 0.0)
	_panzerbrecher_zeit = max(_panzerbrecher_zeit - delta, 0.0)
	_explosion_zeit = max(_explosion_zeit - delta, 0.0)
	_brand_zeit = max(_brand_zeit - delta, 0.0)
	_brand_tick -= delta
	if _verlangsamung_zeit <= 0.0:
		_verlangsamung_faktor = 1.0
		$DebuffSymbol.visible = false
	else:
		$DebuffSymbol.visible = true
		$DebuffSymbol.scale = Vector2.ONE * (1.0 + sin(Time.get_ticks_msec() / 110.0) * 0.06)
	$PanzerbrecherSymbol.visible = _panzerbrecher_zeit > 0.0
	$ExplosionSymbol.visible = _explosion_zeit > 0.0
	if _brand_zeit > 0.0 and _brand_tick <= 0.0:
		_brand_tick = 0.28
		nimm_schaden(_brand_schaden)
	_flugdarstellung_aktualisieren()
	if $PanzerbrecherSymbol.visible:
		$PanzerbrecherSymbol.scale = Vector2.ONE * (1.0 + sin(Time.get_ticks_msec() / 100.0) * 0.05)
	if $ExplosionSymbol.visible:
		$ExplosionSymbol.scale = Vector2.ONE * (1.0 + sin(Time.get_ticks_msec() / 90.0) * 0.07)
	if _treffer_abklingzeit <= 0.0:
		_effektfarben_aktualisieren()
	var ziel_punkt := wegpunkte[aktueller_wegpunkt]
	if _debug_markierung_aktiv:
		_debug_markierung_aktualisieren(ziel_punkt)
	var richtung := global_position.direction_to(ziel_punkt)
	if _schwimmt:
		_ufer_pruefen(delta)
	velocity = richtung * geschwindigkeit * _verlangsamung_faktor * (0.75 if _schwimmt else 1.0)
	move_and_slide()
	_optik_drehen(delta)
	var bewegung: float = global_position.distance_to(_letzte_position)
	var erwartete_bewegung: float = velocity.length() * delta
	var stillstand_grenze: float = maxf(0.04, erwartete_bewegung * 0.12)
	if bewegung < stillstand_grenze and global_position.distance_to(ziel_punkt) > _ankunfts_radius + 2.0:
		_stillstand_zeit += delta
	else:
		_stillstand_zeit = 0.0
	_letzte_position = global_position
	if _stillstand_zeit > 1.2:
		global_position = ziel_punkt
		_stillstand_zeit = 0.0
	if global_position.distance_to(ziel_punkt) < _ankunfts_radius:
		aktueller_wegpunkt += 1
		# Point 0 is the start in the water itself, point 1 the spot on the road.
		if _schwimmt and aktueller_wegpunkt >= 2:
			_schwimmt = false
			_schwimmen_anzeigen()
		if aktueller_wegpunkt >= wegpunkte.size():
			if _ist_beseitigt:
				return
			_ist_beseitigt = true
			if _ist_fliegend and _debug_markierung_aktiv:
				var sekunden_bis_basis := float(Time.get_ticks_msec() - _spawn_zeit_ms) / 1000.0
				print("LUFT_TRACE BASIS ", typ_name, " sek=", snappedf(sekunden_bis_basis, 0.01), " pos=", global_position)
			zombie_beseitigt.emit(true, 0, {"typ_name": typ_name, "basis_schaden": _basis_schaden, "position": global_position})
			queue_free()


func nimm_schaden(menge: float) -> void:
	if _ist_beseitigt:
		return
	leben -= menge
	_treffer_abklingzeit = 0.08
	$Koerper.color = Color(1, 0.93, 0.50, 1)
	$Kern.color = Color(1, 1, 1, 1)
	if _treffer_tween != null and _treffer_tween.is_valid():
		_treffer_tween.kill()
	_treffer_tween = create_tween()
	_treffer_tween.tween_property(self, "scale", _grund_skala * 1.16, 0.05)
	_treffer_tween.tween_property(self, "scale", _grund_skala, 0.08)
	if leben > 0.0:
		return
	if _ist_beseitigt:
		return
	_ist_beseitigt = true
	if _todesschub_radius > 0.0:
		_verteile_todesschub()
	if _ist_fliegend and _debug_markierung_aktiv:
		var sekunden_bis_tod := float(Time.get_ticks_msec() - _spawn_zeit_ms) / 1000.0
		print("LUFT_TRACE KILL ", typ_name, " sek=", snappedf(sekunden_bis_tod, 0.01), " pos=", global_position)
	_spiele_klang(KLANG.zombie_tod(), global_position, -9.0)
	_tod_effekt_zeigen()
	zombie_beseitigt.emit(false, belohnung, {"typ_name": typ_name, "basis_schaden": 0, "position": global_position})
	queue_free()


## Splat or wreck where the enemy died, below the living enemies (see tod_effekt.gd).
## Swimmer: the first route segment is water; slower there, shown half under water.
func starte_schwimmstrecke(land: Array) -> void:
	_schwimmt = true
	_land = land
	_schwimmen_anzeigen()


## Climbs out when it reaches an island (checked ten times a second).
func _ufer_pruefen(delta: float) -> void:
	_ufer_takt -= delta
	if _ufer_takt > 0.0:
		return
	_ufer_takt = 0.1
	for umriss: PackedVector2Array in _land:
		if Geometry2D.is_point_in_polygon(global_position, umriss):
			_schwimmt = false
			_schwimmen_anzeigen()
			return


func _schwimmen_anzeigen() -> void:
	for teil in [_optik_unten, _optik_oben]:
		if teil != null:
			teil.setze_schwimmen(_schwimmt)


func _tod_effekt_zeigen() -> void:
	var ebene := get_parent()
	if ebene == null or not TOD_EFFEKT.erlaubt(get_tree()):
		return
	var effekt := TOD_EFFEKT.new()
	effekt.richte_ein(basisfarbe, kernfarbe, _grund_skala.x, _ist_fliegend, _blickwinkel)
	effekt.position = position
	ebene.add_child(effekt)
	ebene.move_child(effekt, 0)


func verlangsame(faktor: float, dauer: float) -> void:
	var wirksamer_faktor := lerpf(faktor, 1.0, clampf(_verlangsamungs_resistenz, 0.0, 0.9))
	_verlangsamung_faktor = min(_verlangsamung_faktor, clampf(wirksamer_faktor, 0.25, 1.0))
	_verlangsamung_zeit = max(_verlangsamung_zeit, dauer)
	$DebuffSymbol.visible = true


func markiere_panzerbrecher(dauer: float = 0.45) -> void:
	_panzerbrecher_zeit = max(_panzerbrecher_zeit, dauer)
	$PanzerbrecherSymbol.visible = true


func markiere_explosion(dauer: float = 0.35) -> void:
	_explosion_zeit = max(_explosion_zeit, dauer)
	$ExplosionSymbol.visible = true


func entzuende(schaden_pro_tick: float, dauer: float) -> void:
	_brand_schaden = max(_brand_schaden, schaden_pro_tick)
	_brand_zeit = max(_brand_zeit, dauer)
	_brand_tick = min(_brand_tick, 0.12)


func tempoboost(faktor: float, dauer: float) -> void:
	_verlangsamung_faktor = max(_verlangsamung_faktor, faktor)
	_verlangsamung_zeit = max(_verlangsamung_zeit, dauer)
	$DebuffSymbol.visible = false


func _typ_darstellung_aktualisieren() -> void:
	_effektfarben_aktualisieren()
	var ist_flieger := typ_name == "Drohne" or typ_name == "Stördrohne" or typ_name == "Bomberdrohne"
	# 2026-12-09: new look. Flyers no longer get the white marker ring; shadow, rotors and lights
	# (einheit_optik.gd) show that they fly. Ground enemies: shoulders (Koerper) and head (Kern).
	_stelle_flugmarkierung_ein(false)
	match typ_name:
		"Drohne":
			$Koerper.polygon = _ellipse(Vector2.ZERO, Vector2(9, 9), 16)
			$Kern.polygon = _ellipse(Vector2(0, -1), Vector2(4, 4), 12)
		"Stördrohne":
			$Koerper.polygon = _ellipse(Vector2.ZERO, Vector2(10, 10), 8)
			$Kern.polygon = _ellipse(Vector2(0, -1), Vector2(4.5, 4.5), 12)
		"Bomberdrohne":
			$Koerper.polygon = _ellipse(Vector2(0, 3), Vector2(5.5, 19), 20)
			$Kern.polygon = _ellipse(Vector2(0, -8), Vector2(3, 5), 12)
		"Sprinter":
			$Koerper.polygon = _ellipse(Vector2(0, 1), Vector2(11, 7), 18)
			$Kern.polygon = _ellipse(Vector2(0, -9), Vector2(5.5, 5.5), 14)
		"Panzer":
			$Koerper.polygon = _ellipse(Vector2.ZERO, Vector2(17, 11), 20)
			$Kern.polygon = _ellipse(Vector2(0, -11), Vector2(7, 7), 14)
		"Schwimmer":
			$Koerper.polygon = _ellipse(Vector2.ZERO, Vector2(12.5, 8.5), 20)
			$Kern.polygon = _ellipse(Vector2(0, -9), Vector2(6, 6.5), 14)
		"Koloss":
			$Koerper.polygon = _ellipse(Vector2.ZERO, Vector2(21, 13), 22)
			$Kern.polygon = _ellipse(Vector2(0, -13), Vector2(8.5, 8.5), 16)
		_:
			$Koerper.polygon = _ellipse(Vector2.ZERO, Vector2(14, 9), 20)
			$Kern.polygon = _ellipse(Vector2(0, -9), Vector2(6.5, 6.5), 14)
	_optik_einrichten(ist_flieger)
	_effektfarben_aktualisieren()


func _effektfarben_aktualisieren() -> void:
	var koerperfarbe := basisfarbe
	var kernfarbe_aktuell := kernfarbe
	if _verlangsamung_zeit > 0.0:
		koerperfarbe = koerperfarbe.lerp(Color(0.64, 0.84, 1.0, 1.0), 0.34)
		kernfarbe_aktuell = kernfarbe_aktuell.lerp(Color(0.92, 0.98, 1.0, 1.0), 0.42)
	if _explosion_zeit > 0.0:
		koerperfarbe = koerperfarbe.lerp(Color(1.0, 0.68, 0.34, 1.0), 0.26)
		kernfarbe_aktuell = kernfarbe_aktuell.lerp(Color(1.0, 0.93, 0.74, 1.0), 0.22)
	if _brand_zeit > 0.0:
		koerperfarbe = koerperfarbe.lerp(Color(1.0, 0.43, 0.16, 1.0), 0.32)
		kernfarbe_aktuell = kernfarbe_aktuell.lerp(Color(1.0, 0.84, 0.48, 1.0), 0.30)
	if _panzerbrecher_zeit > 0.0:
		koerperfarbe = koerperfarbe.lerp(Color(0.88, 0.66, 0.22, 1.0), 0.24)
		kernfarbe_aktuell = kernfarbe_aktuell.lerp(Color(1.0, 0.95, 0.80, 1.0), 0.18)
	$Koerper.color = koerperfarbe
	$Kern.color = kernfarbe_aktuell


func _spiele_klang(stream: AudioStreamWAV, position: Vector2, lautstaerke_db: float) -> void:
	var baum := get_tree()
	if baum == null or baum.current_scene == null:
		return
	KLANG.spiele_effekt(baum.current_scene, stream, position, lautstaerke_db)

func _verteile_todesschub() -> void:
	var baum := get_tree()
	if baum == null:
		return
	for zombie in baum.get_nodes_in_group("zombies"):
		if zombie == self or zombie == null or not is_instance_valid(zombie):
			continue
		if zombie.global_position.distance_to(global_position) > _todesschub_radius:
			continue
		if zombie.has_method("tempoboost"):
			zombie.tempoboost(_todesschub_faktor, _todesschub_dauer)


func _ist_debug_markierung_aktiv() -> bool:
	if not is_inside_tree():
		return false
	var baum := get_tree()
	if baum == null or baum.current_scene == null:
		return false
	if baum.current_scene.has_meta("debug_luftmarkierung"):
		return bool(baum.current_scene.get_meta("debug_luftmarkierung", false))
	var spielfeld := baum.current_scene.get_node_or_null("Spielfeld")
	if spielfeld != null and spielfeld.has_meta("debug_luftmarkierung"):
		return bool(spielfeld.get_meta("debug_luftmarkierung", false))
	return false


func _debug_markierung_erstellen() -> void:
	var ring := Line2D.new()
	ring.width = 3.0
	ring.default_color = Color(1.0, 0.18, 0.82, 0.96)
	ring.closed = true
	ring.z_as_relative = false
	ring.z_index = 120
	ring.points = PackedVector2Array([
		Vector2(0, -20), Vector2(14, -14), Vector2(20, 0), Vector2(14, 14),
		Vector2(0, 20), Vector2(-14, 14), Vector2(-20, 0), Vector2(-14, -14)
	])
	add_child(ring)

	var linie := Line2D.new()
	linie.width = 2.0
	linie.default_color = Color(0.28, 1.0, 1.0, 0.96)
	linie.z_as_relative = false
	linie.z_index = 121
	add_child(linie)
	_debug_linie = linie

	var text := Label.new()
	text.position = Vector2(-34, -56)
	text.size = Vector2(68, 18)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.z_as_relative = false
	text.z_index = 122
	text.add_theme_font_size_override("font_size", 12)
	text.add_theme_color_override("font_color", Color(1.0, 0.96, 0.98, 1.0))
	text.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05, 1.0))
	text.add_theme_constant_override("outline_size", 4)
	add_child(text)
	_debug_text = text


func _debug_markierung_aktualisieren(ziel_punkt: Vector2) -> void:
	if _debug_linie != null:
		_debug_linie.points = PackedVector2Array([Vector2.ZERO, to_local(ziel_punkt)])
	if _debug_text != null:
		_debug_text.text = "%.0f" % global_position.distance_to(ziel_punkt)


func _stelle_flugmarkierung_ein(aktiv: bool) -> void:
	if not aktiv:
		if _flugring != null:
			_flugring.visible = false
		if _flugschweif != null:
			_flugschweif.visible = false
		return
	if _flugring == null:
		_flugring = Line2D.new()
		_flugring.width = 3.0
		_flugring.default_color = Color(0.92, 0.98, 1.0, 0.96)
		_flugring.closed = true
		_flugring.z_as_relative = false
		_flugring.z_index = 126
		_flugring.points = PackedVector2Array([
			Vector2(0, -20), Vector2(14, -14), Vector2(20, 0), Vector2(14, 14),
			Vector2(0, 20), Vector2(-14, 14), Vector2(-20, 0), Vector2(-14, -14)
		])
		add_child(_flugring)
	if _flugschweif == null:
		_flugschweif = Line2D.new()
		_flugschweif.width = 4.0
		_flugschweif.default_color = Color(0.58, 0.96, 1.0, 0.55)
		_flugschweif.z_as_relative = false
		_flugschweif.z_index = 125
		add_child(_flugschweif)
	_flugring.visible = true
	_flugschweif.visible = true


func _flugdarstellung_aktualisieren() -> void:
	if _flugring == null or _flugschweif == null or not _flugring.visible:
		return
	var kontrast := Color(0.92, 0.98, 1.0, 0.96)
	if typ_name == "Stördrohne":
		kontrast = Color(1.0, 0.88, 0.52, 0.98)
	elif typ_name == "Bomberdrohne":
		kontrast = Color(1.0, 0.76, 0.58, 0.98)
	_flugring.default_color = kontrast
	var schweif_farbe := kontrast
	schweif_farbe.a = 0.58
	_flugschweif.default_color = schweif_farbe
	var richtung := velocity.normalized()
	if richtung.length_squared() <= 0.001:
		richtung = Vector2.UP
	var seitlich := richtung.orthogonal() * 8.0
	var hinten := -richtung * 28.0
	_flugschweif.points = PackedVector2Array([seitlich, hinten, -seitlich])


## Progress along the route in original waypoints, for tower targeting.
func fortschritt_wert() -> float:
	if wegpunkt_stufen.is_empty():
		return float(aktueller_wegpunkt)
	return wegpunkt_stufen[mini(aktueller_wegpunkt, wegpunkt_stufen.size() - 1)]


static func _ellipse(mitte: Vector2, radien: Vector2, ecken: int) -> PackedVector2Array:
	var punkte := PackedVector2Array()
	for i in range(ecken):
		var winkel := TAU * float(i) / float(ecken) - PI / 2.0
		punkte.append(mitte + Vector2(cos(winkel) * radien.x, sin(winkel) * radien.y))
	return punkte


## Detail layers behind and in front of the body (see einheit_optik.gd).
func _optik_einrichten(ist_flieger: bool) -> void:
	if _optik_unten == null:
		_optik_unten = EINHEIT_OPTIK.new()
		add_child(_optik_unten)
		move_child(_optik_unten, $Koerper.get_index())
		_optik_oben = EINHEIT_OPTIK.new()
		add_child(_optik_oben)
		move_child(_optik_oben, $Kern.get_index() + 1)
	_optik_unten.richte_ein("unten", typ_name, basisfarbe, ist_flieger)
	_optik_oben.richte_ein("oben", typ_name, basisfarbe, ist_flieger)


## Turns body and details towards the direction of travel (forward is up in the drawings).
func _optik_drehen(delta: float) -> void:
	if _optik_unten == null or velocity.length_squared() < 1.0:
		return
	var ziel := velocity.angle() + PI / 2.0
	if not _blick_gesetzt:
		# 2026-12-09: face the direction of travel right away; before, new enemies first turned on the spot.
		_blick_gesetzt = true
		_blickwinkel = ziel
	else:
		_blickwinkel = lerp_angle(_blickwinkel, ziel, clampf(delta * 8.0, 0.0, 1.0))
	for teil in [$Koerper, $Kern, _optik_unten, _optik_oben]:
		teil.rotation = _blickwinkel
