extends Area2D

signal statistik_geaendert(turm: Area2D)

const PROJEKTIL_SZENE := preload("res://szenen/projektil.tscn")
const PROJEKTIL_SKRIPT := preload("res://skripte/projektil.gd")
const AUDIO_EINSTELLUNGEN := preload("res://skripte/audio_einstellungen.gd")
const KLANG := preload("res://skripte/klang_bibliothek.gd")
const TURM_OPTIK := preload("res://skripte/turm_optik.gd")
# Between two shots it is enough to re-evaluate the target only every 0.1 s.
# Right before every shot the target is always searched again.
const ZIELSUCHE_INTERVALL := 0.1

@export var reichweite: float = 170.0
@export var feuerrate: float = 0.6
@export var schaden: float = 20.0

const ZIELMODI := ["Automatik", "N\u00e4chster", "St\u00e4rkster", "Gruppe", "Sprinter"]
const SPEZIALISIERUNGEN := {
	"MG-Nest": {
		"unterdrueckung": {
			"name": "Unterdr\u00fcckung",
			"beschreibung": "Treffer verlangsamen Gegner kurz.",
			"verlangsamung_faktor": 0.68,
			"verlangsamung_dauer": 0.65,
			"schaden_faktor": 0.94
		},
		"gurtfeuer": {
			"name": "Gurtfeuer",
			"beschreibung": "H\u00f6here Feuerrate, etwas weniger Reichweite.",
			"feuerrate_faktor": 0.76,
			"reichweite_bonus": -10.0,
			"krit_chance_bonus": 0.03
		}
	},
	"Scharfschuetze": {
		"panzerbrecher": {
			"name": "Panzerbrecher",
			"beschreibung": "Mehr Schaden gegen Panzer und Kolosse.",
			"bonus_gegen_schwere": 1.7,
			"krit_schaden_bonus": 0.7
		},
		"aufklaerung": {
			"name": "Aufkl\u00e4rung",
			"beschreibung": "Mehr Reichweite und schnellere Zielerfassung.",
			"reichweite_bonus": 46.0,
			"feuerrate_faktor": 0.88,
			"krit_chance_bonus": 0.06
		}
	},
	"Granatwerfer": {
		"splitter": {
			"name": "Splitterladung",
			"beschreibung": "Gr\u00f6\u00dferer Sprengradius mit breiterem Schaden.",
			"radius_bonus": 22.0,
			"minimum_faktor": 0.48,
			"krit_chance_bonus": 0.04
		},
		"hohlladung": {
			"name": "Hohlladung",
			"beschreibung": "Mehr Einschlagsschaden, kleinerer Radius.",
			"schaden_faktor": 1.22,
			"radius_bonus": -14.0,
			"bonus_gegen_schwere": 1.3,
			"krit_schaden_bonus": 0.35
		}
	},
	"Flammenwerfer": {
		"brandgel": {
			"name": "Brandgel",
			"beschreibung": "L\u00e4ngere Branddauer und starker Fl\u00e4chendruck.",
			"radius_bonus": 10.0,
			"brand_schaden": 3.8,
			"brand_dauer_bonus": 1.0,
			"krit_chance_bonus": 0.02
		},
		"druckstoss": {
			"name": "Drucksto\u00df",
			"beschreibung": "Mehr Direktschaden und st\u00e4rkere Verlangsamung.",
			"schaden_faktor": 1.24,
			"verlangsamung_faktor": 0.58,
			"verlangsamung_dauer": 0.55,
			"brand_schaden": 2.2
		}
	},
	"Flakpanzer": {
		"spurfeuer": {
			"name": "Spurfeuer",
			"beschreibung": "Mehr Feuerrate gegen schnelle Flugziele.",
			"feuerrate_faktor": 0.78,
			"krit_chance_bonus": 0.04
		},
		"zielrechner": {
			"name": "Zielrechner",
			"beschreibung": "Mehr Reichweite und bessere Priorisierung schwerer Luftziele.",
			"reichweite_bonus": 26.0,
			"bonus_gegen_schwere": 1.25
		}
	},
	"Raketenwerfer": {
		"radarlink": {
			"name": "Radarlink",
			"beschreibung": "Größere Reichweite und schnellere Zielerfassung.",
			"reichweite_bonus": 58.0,
			"feuerrate_faktor": 0.84
		},
		"sprengkopf": {
			"name": "Sprengkopf",
			"beschreibung": "Mehr Schaden gegen schwere Luftziele.",
			"schaden_faktor": 1.18,
			"bonus_gegen_schwere": 1.55,
			"krit_schaden_bonus": 0.35
		}
	},
	"Abwehrdrohne": {
		"abfangkurs": {
			"name": "Abfangkurs",
			"beschreibung": "Mehr Reichweite und schneller gegen nahe Richtungswechsel.",
			"reichweite_bonus": 18.0,
			"feuerrate_faktor": 0.86
		},
		"mikroraketen": {
			"name": "Mikroraketen",
			"beschreibung": "Kleiner Flächeneffekt gegen enge Fluggruppen.",
			"radius_bonus": 18.0,
			"minimum_faktor": 0.62
		}
	}
}

var typ_name: String = "MG-Nest"
var stufe: int = 1
var upgrade_kosten: int = 25
var max_stufe: int = 6
var zielmodus_index: int = 0
var spezialisierung_id: String = ""
var spezialisierung_name: String = ""
var basis_kosten: int = 0
var investierte_vorraete: int = 0
var splash_radius: float = 0.0
var splash_minimum_faktor: float = 1.0
var bonus_gegen_schwere: float = 1.0
var verlangsamung_faktor: float = 1.0
var verlangsamung_dauer: float = 0.0
var krit_chance: float = 0.08
var krit_schaden_faktor: float = 1.7
var brand_schaden: float = 0.0
var brand_dauer: float = 0.0
var verursachter_schaden: float = 0.0
var getoetete_zombies: int = 0
var temporaerer_reichweiten_bonus: float = 0.0
var temporaere_krit_chance_bonus: float = 0.0
var _abklingzeit: float = 0.0
var _ausgewaehlt: bool = false
var _blitz_farbe: Color = Color(1.0, 0.95, 0.78, 1.0)
var _reichweiten_farbe: Color = Color(0.96, 0.74, 0.34, 0.38)
var _waffenklangprofil: String = "standard"
var _ziel = null
var _zielsuche_timer: float = randf() * ZIELSUCHE_INTERVALL


func richte_ein(neuer_typ_name: String, daten: Dictionary) -> void:
	add_to_group("tuerme")
	typ_name = neuer_typ_name
	basis_kosten = int(daten["kosten"])
	investierte_vorraete = basis_kosten
	reichweite = float(daten["reichweite"])
	feuerrate = float(daten["feuerrate"])
	schaden = float(daten["schaden"])
	upgrade_kosten = int(daten["kosten"]) + 20
	splash_radius = 50.0 if typ_name.contains("Granat") else 0.0
	splash_minimum_faktor = 0.32 if typ_name.contains("Granat") else 1.0
	bonus_gegen_schwere = 1.0
	verlangsamung_faktor = 1.0
	verlangsamung_dauer = 0.0
	brand_schaden = 0.0
	brand_dauer = 0.0
	krit_chance = 0.05 if typ_name.contains("MG") else 0.04
	krit_schaden_faktor = 1.7
	if typ_name.contains("Scharf"):
		krit_chance = 0.09
		krit_schaden_faktor = 2.05
		bonus_gegen_schwere = 1.25
	elif typ_name.contains("Granat"):
		krit_chance = 0.04
		krit_schaden_faktor = 1.8
	elif typ_name.contains("Flammen"):
		splash_radius = 44.0
		splash_minimum_faktor = 0.72
		verlangsamung_faktor = 0.82
		verlangsamung_dauer = 0.30
		brand_schaden = 3.1
		brand_dauer = 1.8
		krit_chance = 0.03
		krit_schaden_faktor = 1.55
	elif typ_name.contains("Flakpanzer"):
		krit_chance = 0.05
		krit_schaden_faktor = 1.75
	elif typ_name.contains("Raketenwerfer"):
		bonus_gegen_schwere = 1.35
		krit_chance = 0.08
		krit_schaden_faktor = 2.1
	elif typ_name.contains("Abwehrdrohne"):
		splash_radius = 28.0
		splash_minimum_faktor = 0.66
		krit_chance = 0.04
		krit_schaden_faktor = 1.65
	$Sockel.color = daten["farbe"]
	$LaufDrehpunkt/Lauf.color = daten["lauf_farbe"]
	_optik_einrichten(daten["farbe"], daten["lauf_farbe"])
	$AuswahlRing.visible = false
	_schussprofil_anwenden()
	_level_anzeige_aktualisieren()
	_turmform_aktualisieren()
	_reichweitenfarbe_aktualisieren()
	queue_redraw()


func _ready() -> void:
	# richte_ein() runs before add_child(); the level's sound profile is only reachable here.
	_waffenklangprofil = _hole_waffenklangprofil()
	_schussprofil_anwenden()


func _process(delta: float) -> void:
	_abklingzeit = max(_abklingzeit - delta, 0.0)
	_zielsuche_timer -= delta
	var schussbereit := _abklingzeit <= 0.0
	if schussbereit or _zielsuche_timer <= 0.0 or not _ziel_gueltig(_ziel):
		_zielsuche_timer = ZIELSUCHE_INTERVALL
		_ziel = _naechsten_zombie_finden()
	if _ziel == null:
		return
	$LaufDrehpunkt.rotation = global_position.angle_to_point(_ziel.global_position) + PI / 2.0
	if not schussbereit:
		return
	_abklingzeit = feuerrate
	_schiesse_auf(_ziel)


func _ziel_gueltig(ziel) -> bool:
	if ziel == null or not is_instance_valid(ziel) or ziel.is_queued_for_deletion():
		return false
	return global_position.distance_to(ziel.global_position) <= _effektive_reichweite()


func _naechsten_zombie_finden() -> Node2D:
	var kandidaten := get_tree().get_nodes_in_group("zombies")
	var bestes_ziel: Node2D = null
	var bester_wert: float = -INF
	var effektive_reichweite := _effektive_reichweite()
	for kandidat: Node2D in kandidaten:
		var distanz := global_position.distance_to(kandidat.global_position)
		if distanz > effektive_reichweite:
			continue
		var wert := _ziel_wert(kandidat, kandidaten, distanz)
		if wert > bester_wert:
			bester_wert = wert
			bestes_ziel = kandidat
	return bestes_ziel


func _ziel_wert(kandidat: Node2D, kandidaten: Array, distanz: float) -> float:
	var fortschritt: float = kandidat.fortschritt_wert() if kandidat.has_method("fortschritt_wert") else float(kandidat.get("aktueller_wegpunkt"))
	var leben_wert := float(kandidat.get("leben"))
	var typ_name_ziel := String(kandidat.get("typ_name"))
	var zielmodus := zielmodus()
	var cluster_wert := _cluster_wert(kandidat, kandidaten)
	if zielmodus == "N\u00e4chster":
		# Fix 2026-12-09: "Nearest" really meant "furthest along the road" (40 points per waypoint
		# against 0.35 per pixel), the same as Automatic. Now distance decides, progress only breaks ties.
		return -distanz + fortschritt * 0.01
	if zielmodus == "St\u00e4rkster":
		return leben_wert * 2.2 + _typ_gewicht(typ_name_ziel) * 80.0 - distanz * 0.03
	if zielmodus == "Gruppe":
		return cluster_wert * 1.25 + fortschritt * 10.0 - distanz * 0.018
	if zielmodus == "Sprinter":
		# Fix 2026-12-09: the sprinter bonus (80) was smaller than the progress gap of a few waypoints,
		# so sprinters further back were ignored. Sprinters first, then the usual order.
		var vorrang := 10000.0 if typ_name_ziel == "Sprinter" else 0.0
		return vorrang + fortschritt * 26.0 + (_effektive_reichweite() - distanz) * 0.2
	if typ_name.contains("Scharf"):
		return leben_wert * 1.6 + _typ_gewicht(typ_name_ziel) * 120.0 + fortschritt * 18.0 - distanz * 0.04
	if typ_name.contains("Granat"):
		return cluster_wert + fortschritt * 12.0 + _typ_gewicht(typ_name_ziel) * 24.0 - distanz * 0.02
	if typ_name.contains("Flammen"):
		return cluster_wert * 0.95 + fortschritt * 22.0 + _sprinter_bonus(typ_name_ziel) * 0.7 - distanz * 0.015
	if typ_name.contains("Flakpanzer"):
		return _sprinter_bonus(typ_name_ziel) * 1.8 + fortschritt * 32.0 + (_effektive_reichweite() - distanz) * 0.26
	if typ_name.contains("Raketenwerfer"):
		return leben_wert * 1.8 + _typ_gewicht(typ_name_ziel) * 132.0 + fortschritt * 16.0 - distanz * 0.03
	if typ_name.contains("Abwehrdrohne"):
		return cluster_wert * 0.42 + fortschritt * 28.0 + (_effektive_reichweite() - distanz) * 0.28
	return fortschritt * 30.0 + (_effektive_reichweite() - distanz) * 0.35 + _sprinter_bonus(typ_name_ziel)


func _typ_gewicht(ziel_typ_name: String) -> float:
	if ziel_typ_name == "Koloss":
		return 3.5
	if ziel_typ_name == "Panzer":
		return 2.4
	if ziel_typ_name == "Sprinter":
		return 1.4
	return 1.0


func _sprinter_bonus(ziel_typ_name: String) -> float:
	if ziel_typ_name == "Sprinter":
		return 40.0
	if ziel_typ_name == "Koloss":
		return 12.0
	return 0.0


func _cluster_groesse(kandidat: Node2D, kandidaten: Array) -> int:
	var radius := 72.0
	var treffer := 0
	for anderer in kandidaten:
		if anderer == null or not is_instance_valid(anderer):
			continue
		if kandidat.global_position.distance_to(anderer.global_position) <= radius:
			treffer += 1
	return treffer


func _cluster_wert(kandidat: Node2D, kandidaten: Array) -> float:
	var radius := maxf(splash_radius, 72.0)
	var gewichtung := 0.0
	for anderer in kandidaten:
		if anderer == null or not is_instance_valid(anderer):
			continue
		var distanz := kandidat.global_position.distance_to(anderer.global_position)
		if distanz > radius:
			continue
		var naehe := 1.0 - clampf(distanz / radius, 0.0, 1.0)
		var leben_wert := float(anderer.get("leben"))
		gewichtung += 48.0 + naehe * 72.0 + minf(leben_wert, 180.0) * 0.22
	return gewichtung


func _schiesse_auf(ziel: Node2D) -> void:
	var projektil = PROJEKTIL_SZENE.instantiate()
	if not projektil.has_method("richte_ein"):
		projektil.set_script(PROJEKTIL_SKRIPT)
		if not projektil.has_method("richte_ein"):
			return
	projektil.global_position = $LaufDrehpunkt/ProjektilStart.global_position
	# Fix 2026-12-09: without this the shot was drawn pointing up (rotation 0) for its first frame,
	# the long sniper tracer visibly came out sideways before turning towards the target.
	projektil.global_rotation = global_position.angle_to_point(ziel.global_position) + PI / 2.0
	projektil.richte_ein(ziel, schaden, $Sockel.color, typ_name, _projektil_daten())
	get_tree().current_scene.add_child(projektil)
	_spiele_schussklang()
	_muendungsblitz_zeigen()
	var muendung := create_tween()
	muendung.tween_property($LaufDrehpunkt, "scale", Vector2(1.08, 1.08), 0.04)
	muendung.tween_property($LaufDrehpunkt, "scale", Vector2.ONE, 0.06)


func kann_aufwerten() -> bool:
	return stufe < max_stufe


func kann_spezialisieren() -> bool:
	return stufe >= 3 and spezialisierung_id == "" and SPEZIALISIERUNGEN.has(_spezialisierungs_schluessel())


func hole_spezialisierungen() -> Array:
	var schluessel := _spezialisierungs_schluessel()
	if not SPEZIALISIERUNGEN.has(schluessel):
		return []
	var eintraege: Dictionary = SPEZIALISIERUNGEN[schluessel]
	var ids: Array = []
	for id in eintraege.keys():
		ids.append(id)
	return [
		{"id": ids[0], "daten": eintraege[ids[0]]},
		{"id": ids[1], "daten": eintraege[ids[1]]}
	]


func spezialisiere(neue_id: String) -> bool:
	var schluessel := _spezialisierungs_schluessel()
	if not kann_spezialisieren():
		return false
	if not SPEZIALISIERUNGEN.has(schluessel):
		return false
	if not SPEZIALISIERUNGEN[schluessel].has(neue_id):
		return false
	var daten: Dictionary = SPEZIALISIERUNGEN[schluessel][neue_id]
	spezialisierung_id = neue_id
	spezialisierung_name = String(daten["name"])
	schaden *= float(daten.get("schaden_faktor", 1.0))
	feuerrate *= float(daten.get("feuerrate_faktor", 1.0))
	reichweite += float(daten.get("reichweite_bonus", 0.0))
	splash_radius = maxf(0.0, splash_radius + float(daten.get("radius_bonus", 0.0)))
	splash_minimum_faktor = float(daten.get("minimum_faktor", splash_minimum_faktor))
	bonus_gegen_schwere = float(daten.get("bonus_gegen_schwere", bonus_gegen_schwere))
	verlangsamung_faktor = float(daten.get("verlangsamung_faktor", verlangsamung_faktor))
	verlangsamung_dauer = float(daten.get("verlangsamung_dauer", verlangsamung_dauer))
	brand_schaden = float(daten.get("brand_schaden", brand_schaden))
	brand_dauer += float(daten.get("brand_dauer_bonus", 0.0))
	krit_chance += float(daten.get("krit_chance_bonus", 0.0))
	krit_schaden_faktor += float(daten.get("krit_schaden_bonus", 0.0))
	queue_redraw()
	return true


func _spezialisierungs_schluessel() -> String:
	if typ_name.contains("Scharf"):
		return "Scharfschuetze"
	if typ_name.contains("Granat"):
		return "Granatwerfer"
	if typ_name.contains("Flammen"):
		return "Flammenwerfer"
	if typ_name.contains("Flakpanzer"):
		return "Flakpanzer"
	if typ_name.contains("Raketenwerfer"):
		return "Raketenwerfer"
	if typ_name.contains("Abwehrdrohne"):
		return "Abwehrdrohne"
	return "MG-Nest"


func zielmodus() -> String:
	return ZIELMODI[clampi(zielmodus_index, 0, ZIELMODI.size() - 1)]


func zyklus_zielmodus() -> String:
	zielmodus_index = (zielmodus_index + 1) % ZIELMODI.size()
	return zielmodus()


func aufwerten() -> bool:
	if not kann_aufwerten():
		return false
	investierte_vorraete += upgrade_kosten
	stufe += 1
	reichweite += 12.0
	schaden *= 1.18
	feuerrate = max(feuerrate * 0.95, 0.16)
	upgrade_kosten += 18 + stufe * 6
	scale = Vector2.ONE * (1.0 + 0.08 * float(stufe - 1))
	_level_anzeige_aktualisieren()
	queue_redraw()
	return true


func lese_status() -> Dictionary:
	return {
		"typ": typ_name,
		"stufe": stufe,
		"reichweite": _effektive_reichweite(),
		"schaden": schaden,
		"upgrade_kosten": upgrade_kosten,
		"max_stufe": max_stufe,
		"kann_aufwerten": kann_aufwerten(),
		"zielmodus": zielmodus(),
		"kann_spezialisieren": kann_spezialisieren(),
		"spezialisierung_name": spezialisierung_name,
		"spezialisierungen": hole_spezialisierungen(),
		"krit_chance": _effektive_krit_chance(),
		"krit_schaden_faktor": krit_schaden_faktor,
		"verursachter_schaden": verursachter_schaden,
		"getoetete_zombies": getoetete_zombies,
		"rueckbau_vorraete": int(round(investierte_vorraete * 0.6))
	}


func setze_ausgewaehlt(aktiv: bool) -> void:
	_ausgewaehlt = aktiv
	$AuswahlRing.visible = aktiv
	# Fix 2026-12-09: the ring grows with the tower (parent scale); scaling it again made it 1.96x at level 6.
	queue_redraw()


func _draw() -> void:
	if not _ausgewaehlt:
		return
	# Fix 2026-12-09: the tower grows with its level (scale), _draw() is in local coordinates.
	# Without dividing, the circle at level 6 was 40 % bigger than the real range.
	var massstab := maxf(scale.x, 0.01)
	var radius := _effektive_reichweite() / massstab
	var ring_farbe := _reichweiten_farbe
	var fuellung := Color(ring_farbe.r, ring_farbe.g, ring_farbe.b, 0.04)
	draw_circle(Vector2.ZERO, radius, fuellung)
	var segmente := 64
	var strich_laenge := 2
	var luecken_laenge := 1
	for index in range(segmente):
		var zyklus := strich_laenge + luecken_laenge
		if index % zyklus >= strich_laenge:
			continue
		var start_winkel := TAU * float(index) / float(segmente)
		var ende_winkel := TAU * float(index + 1) / float(segmente)
		draw_arc(Vector2.ZERO, radius, start_winkel, ende_winkel, 3, ring_farbe, 2.2 / massstab, true)


func _reichweitenfarbe_aktualisieren() -> void:
	if typ_name.contains("Granat"):
		_reichweiten_farbe = Color(0.98, 0.68, 0.34, 0.42)
	elif typ_name.contains("Flammen"):
		_reichweiten_farbe = Color(0.96, 0.52, 0.22, 0.42)
	elif typ_name.contains("Scharf"):
		_reichweiten_farbe = Color(0.56, 0.82, 0.98, 0.38)
	elif typ_name.contains("Raketenwerfer") or typ_name.contains("Flakpanzer") or typ_name.contains("Abwehrdrohne"):
		_reichweiten_farbe = Color(0.70, 0.86, 0.78, 0.40)
	else:
		_reichweiten_farbe = Color(0.96, 0.74, 0.34, 0.38)


func registriere_trefferschaden(schaden_wert: float) -> void:
	verursachter_schaden += maxf(schaden_wert, 0.0)
	statistik_geaendert.emit(self)


func registriere_abschuss() -> void:
	getoetete_zombies += 1
	statistik_geaendert.emit(self)


func setze_tempo_boni(reichweiten_bonus: float, krit_bonus: float) -> void:
	temporaerer_reichweiten_bonus = reichweiten_bonus
	temporaere_krit_chance_bonus = krit_bonus
	queue_redraw()
	statistik_geaendert.emit(self)


func _effektive_reichweite() -> float:
	return reichweite + temporaerer_reichweiten_bonus


func _effektive_krit_chance() -> float:
	return krit_chance + temporaere_krit_chance_bonus


func _level_anzeige_aktualisieren() -> void:
	$StufenBadge/Wert.text = str(stufe)


func _turmform_aktualisieren() -> void:
	if typ_name.contains("MG"):
		$LaufDrehpunkt/Lauf.polygon = PackedVector2Array([
			Vector2(-6, -8), Vector2(6, -8), Vector2(8, -30), Vector2(-8, -30)
		])
		$Kopf.visible = false
	elif typ_name.contains("Scharf"):
		$LaufDrehpunkt/Lauf.polygon = PackedVector2Array([
			Vector2(-4, -6), Vector2(4, -6), Vector2(6, -40), Vector2(-6, -40)
		])
		$Kopf.visible = true
		$Kopf.polygon = PackedVector2Array([
			Vector2(0, -10), Vector2(10, 0), Vector2(0, 10), Vector2(-10, 0)
		])
		$Kopf.color = Color(0.93, 0.97, 1.0, 1.0)
	elif typ_name.contains("Granat"):
		$LaufDrehpunkt/Lauf.polygon = PackedVector2Array([
			Vector2(-10, -10), Vector2(10, -10), Vector2(12, -22), Vector2(-12, -22)
		])
		$Kopf.visible = true
		$Kopf.polygon = PackedVector2Array([
			Vector2(-12, -12), Vector2(12, -12), Vector2(12, 12), Vector2(-12, 12)
		])
		$Kopf.color = Color(0.98, 0.85, 0.64, 1.0)
	elif typ_name.contains("Flammen"):
		$LaufDrehpunkt/Lauf.polygon = PackedVector2Array([
			Vector2(-8, -10), Vector2(8, -10), Vector2(11, -26), Vector2(-11, -26)
		])
		$Kopf.visible = true
		$Kopf.polygon = PackedVector2Array([
			Vector2(-11, -7), Vector2(11, -7), Vector2(14, 0), Vector2(11, 7), Vector2(-11, 7), Vector2(-14, 0)
		])
		$Kopf.color = Color(0.98, 0.58, 0.24, 1.0)
	elif typ_name.contains("Flakpanzer"):
		$LaufDrehpunkt/Lauf.polygon = PackedVector2Array([
			Vector2(-10, -10), Vector2(-2, -10), Vector2(-1, -34), Vector2(-9, -34)
		])
		$Kopf.visible = true
		$Kopf.polygon = PackedVector2Array([
			Vector2(-12, -10), Vector2(12, -10), Vector2(14, 0), Vector2(12, 10), Vector2(-12, 10), Vector2(-14, 0)
		])
		$Kopf.color = Color(0.84, 0.90, 0.78, 1.0)
	elif typ_name.contains("Raketenwerfer"):
		$LaufDrehpunkt/Lauf.polygon = PackedVector2Array([
			Vector2(-6, -8), Vector2(6, -8), Vector2(8, -36), Vector2(-8, -36)
		])
		$Kopf.visible = true
		$Kopf.polygon = PackedVector2Array([
			Vector2(-10, -16), Vector2(10, -16), Vector2(16, 0), Vector2(10, 16), Vector2(-10, 16), Vector2(-16, 0)
		])
		$Kopf.color = Color(0.90, 0.92, 0.82, 1.0)
	elif typ_name.contains("Abwehrdrohne"):
		$LaufDrehpunkt/Lauf.polygon = PackedVector2Array([
			Vector2(-4, -8), Vector2(4, -8), Vector2(6, -20), Vector2(-6, -20)
		])
		$Kopf.visible = true
		$Kopf.polygon = PackedVector2Array([
			Vector2(0, -14), Vector2(14, 0), Vector2(0, 14), Vector2(-14, 0)
		])
		$Kopf.color = Color(0.74, 0.86, 0.98, 1.0)
	else:
		$Kopf.visible = false


## 2026-12-09: drawn look (sandbags, soldiers, vehicles) instead of the plain octagons.
## Sockel keeps its colour (projectiles use it), the old polygons are only hidden.
func _optik_einrichten(farbe: Color, lauf_farbe: Color) -> void:
	var sockel: Node2D = get_node_or_null("OptikSockel")
	if sockel == null:
		sockel = TURM_OPTIK.new()
		sockel.name = "OptikSockel"
		add_child(sockel)
		move_child(sockel, $Sockel.get_index() + 1)
	var waffe: Node2D = get_node_or_null("LaufDrehpunkt/OptikWaffe")
	if waffe == null:
		waffe = TURM_OPTIK.new()
		waffe.name = "OptikWaffe"
		$LaufDrehpunkt.add_child(waffe)
		$LaufDrehpunkt.move_child(waffe, 0)
	sockel.richte_ein("sockel", typ_name, farbe, lauf_farbe)
	waffe.richte_ein("waffe", typ_name, farbe, lauf_farbe)
	for alt in [$Sockel, $Kern, $Kopf, $LaufDrehpunkt/Lauf]:
		alt.self_modulate.a = 0.0
	var muendung: float = TURM_OPTIK.MUENDUNG[TURM_OPTIK.art_von(typ_name)]
	$LaufDrehpunkt/ProjektilStart.position = Vector2(0, muendung)
	$LaufDrehpunkt/Muendungsblitz.position = Vector2(0, muendung - 1.0)


func _schussprofil_anwenden() -> void:
	if typ_name.contains("MG"):
		$Schussspieler.stream = KLANG.schuss("MG-Nest", _waffenklangprofil)
		$Schussspieler.volume_db = AUDIO_EINSTELLUNGEN.effekt_db(-8.0)
		$Schussspieler.pitch_scale = 1.15
		_blitz_farbe = Color(1.0, 0.93, 0.74, 0.95)
	elif typ_name.contains("Scharf"):
		$Schussspieler.stream = KLANG.schuss("Scharfschuetze", _waffenklangprofil)
		$Schussspieler.volume_db = AUDIO_EINSTELLUNGEN.effekt_db(-6.5)
		$Schussspieler.pitch_scale = 1.0
		_blitz_farbe = Color(0.80, 0.92, 1.0, 0.95)
	elif typ_name.contains("Granat"):
		$Schussspieler.stream = KLANG.schuss("Granatwerfer", _waffenklangprofil)
		$Schussspieler.volume_db = AUDIO_EINSTELLUNGEN.effekt_db(-5.0)
		$Schussspieler.pitch_scale = 0.92
		_blitz_farbe = Color(1.0, 0.76, 0.34, 0.95)
	elif typ_name.contains("Flammen"):
		$Schussspieler.stream = KLANG.schuss("Flammenwerfer", _waffenklangprofil)
		$Schussspieler.volume_db = AUDIO_EINSTELLUNGEN.effekt_db(-7.0)
		$Schussspieler.pitch_scale = 1.04
		_blitz_farbe = Color(1.0, 0.52, 0.18, 0.92)
	elif typ_name.contains("Flakpanzer"):
		$Schussspieler.stream = KLANG.schuss("Flakpanzer", _waffenklangprofil)
		$Schussspieler.volume_db = AUDIO_EINSTELLUNGEN.effekt_db(-7.0)
		$Schussspieler.pitch_scale = 1.12
		_blitz_farbe = Color(0.96, 0.94, 0.66, 0.92)
	elif typ_name.contains("Raketenwerfer"):
		$Schussspieler.stream = KLANG.schuss("Raketenwerfer", _waffenklangprofil)
		$Schussspieler.volume_db = AUDIO_EINSTELLUNGEN.effekt_db(-4.0)
		$Schussspieler.pitch_scale = 0.94
		_blitz_farbe = Color(1.0, 0.82, 0.44, 0.96)
	elif typ_name.contains("Abwehrdrohne"):
		$Schussspieler.stream = KLANG.schuss("Abwehrdrohne", _waffenklangprofil)
		$Schussspieler.volume_db = AUDIO_EINSTELLUNGEN.effekt_db(-6.0)
		$Schussspieler.pitch_scale = 1.08
		_blitz_farbe = Color(0.68, 0.88, 1.0, 0.92)
	else:
		$Schussspieler.stream = KLANG.schuss("MG-Nest", _waffenklangprofil)
		$Schussspieler.volume_db = AUDIO_EINSTELLUNGEN.effekt_db(-8.0)
		$Schussspieler.pitch_scale = 1.0
		_blitz_farbe = Color(1.0, 0.93, 0.74, 0.95)


func _spiele_schussklang() -> void:
	if $Schussspieler.stream == null or not AUDIO_EINSTELLUNGEN.effekte_aktiv():
		return
	if $Schussspieler.playing:
		$Schussspieler.stop()
	$Schussspieler.play()


func _muendungsblitz_zeigen() -> void:
	$LaufDrehpunkt/Muendungsblitz.color = _blitz_farbe
	$LaufDrehpunkt/Muendungsblitz.visible = true
	$LaufDrehpunkt/Muendungsblitz.scale = Vector2.ONE
	$LaufDrehpunkt/Muendungsblitz.modulate.a = 1.0
	var blitz := create_tween()
	blitz.tween_property($LaufDrehpunkt/Muendungsblitz, "scale", Vector2(1.35, 1.35), 0.04)
	blitz.parallel().tween_property($LaufDrehpunkt/Muendungsblitz, "modulate:a", 0.0, 0.07)
	blitz.tween_callback(func() -> void:
		$LaufDrehpunkt/Muendungsblitz.visible = false
		$LaufDrehpunkt/Muendungsblitz.modulate.a = 1.0
	)


func _hole_waffenklangprofil() -> String:
	if not is_inside_tree():
		return "standard"
	var baum := get_tree()
	if baum == null or baum.current_scene == null:
		return "standard"
	if baum.current_scene.has_meta("waffenklangprofil"):
		return String(baum.current_scene.get_meta("waffenklangprofil", "standard"))
	var spielfeld := baum.current_scene.get_node_or_null("Spielfeld")
	if spielfeld != null and spielfeld.has_meta("waffenklangprofil"):
		return String(spielfeld.get_meta("waffenklangprofil", "standard"))
	return "standard"


func _projektil_daten() -> Dictionary:
	return {
		"quelle": self,
		"radius": splash_radius,
		"minimum_faktor": splash_minimum_faktor,
		"bonus_gegen_schwere": bonus_gegen_schwere,
		"verlangsamung_faktor": verlangsamung_faktor,
		"verlangsamung_dauer": verlangsamung_dauer,
		"brand_schaden": brand_schaden,
		"brand_dauer": brand_dauer,
		"krit_chance": _effektive_krit_chance(),
		"krit_schaden_faktor": krit_schaden_faktor
	}
