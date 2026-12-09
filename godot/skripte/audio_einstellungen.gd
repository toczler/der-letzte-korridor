extends RefCounted

const PFAD := "user://einstellungen.cfg"
const MAX_LAUTSTAERKE := 150.0
const AUFLOESUNGEN := [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440)
]

const STANDARD := {
	"musik_aktiv": true,
	"effekte_aktiv": true,
	"musik_lautstaerke": 70.0,
	"effekt_lautstaerke": 85.0,
	"vollbild": false,
	"aufloesung_index": 0,
	"letzter_einsatzraum": 0,
	"sprache": "",
	"rangliste": [0, 0, 0, 0, 0],
	"ranglisten_pro_karte": {
		"Einsatzraum 1": [0, 0, 0, 0, 0],
		"Einsatzraum 2": [0, 0, 0, 0, 0]
	}
}


# The settings are read from disk only once and then kept in
# memory. Shots and hits ask for the volume very often.
static var _cache: Dictionary = {}


static func lade() -> Dictionary:
	if _cache.is_empty():
		_cache = _lade_von_platte()
	return _cache.duplicate(true)


static func _lade_von_platte() -> Dictionary:
	var config := ConfigFile.new()
	var daten := STANDARD.duplicate(true)
	if config.load(PFAD) != OK:
		return daten
	for schluessel in STANDARD.keys():
		daten[schluessel] = config.get_value("haupt", schluessel, STANDARD[schluessel])
	if not daten["ranglisten_pro_karte"] is Dictionary:
		daten["ranglisten_pro_karte"] = STANDARD["ranglisten_pro_karte"].duplicate(true)
	_migriere_alte_rangliste(daten)
	return daten


static func speichere(daten: Dictionary) -> void:
	var config := ConfigFile.new()
	for schluessel in STANDARD.keys():
		config.set_value("haupt", schluessel, daten.get(schluessel, STANDARD[schluessel]))
	config.save(PFAD)
	_cache = daten.duplicate(true)


static func _wert(schluessel: String):
	if _cache.is_empty():
		_cache = _lade_von_platte()
	return _cache.get(schluessel, STANDARD.get(schluessel))


static func musik_aktiv() -> bool:
	return bool(_wert("musik_aktiv"))


static func effekte_aktiv() -> bool:
	return bool(_wert("effekte_aktiv"))


static func musik_lautstaerke() -> float:
	return float(_wert("musik_lautstaerke"))


static func effekt_lautstaerke() -> float:
	return float(_wert("effekt_lautstaerke"))


static func misch_db(prozent: float) -> float:
	var normiert := clampf(prozent / MAX_LAUTSTAERKE, 0.0, 1.0)
	return lerpf(-24.0, 6.0, normiert)


static func musik_db(basis_db: float = 0.0) -> float:
	if not musik_aktiv():
		return -80.0
	return basis_db + misch_db(musik_lautstaerke())


static func effekt_db(basis_db: float = 0.0) -> float:
	if not effekte_aktiv():
		return -80.0
	return basis_db + misch_db(effekt_lautstaerke())


static func hole_aufloesungen() -> Array[Vector2i]:
	var kopie: Array[Vector2i] = []
	for aufloesung in AUFLOESUNGEN:
		kopie.append(aufloesung)
	return kopie


static func aktuelle_aufloesung() -> Vector2i:
	var daten := lade()
	var index := clampi(int(daten.get("aufloesung_index", 0)), 0, AUFLOESUNGEN.size() - 1)
	return AUFLOESUNGEN[index]


static func anwenden_anzeige() -> void:
	var daten := lade()
	if bool(daten.get("vollbild", false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(aktuelle_aufloesung())
		# Fix 2026-12-09: centre the window again, otherwise a bigger size runs off the screen.
		var bildschirm := DisplayServer.window_get_current_screen()
		var flaeche := DisplayServer.screen_get_usable_rect(bildschirm)
		DisplayServer.window_set_position(flaeche.position + (flaeche.size - DisplayServer.window_get_size()) / 2)


static func fuege_rang_hinzu(welle: int) -> void:
	fuege_rang_hinzu_fuer_karte("Einsatzraum 1", welle)


static func hole_rangliste_fuer_karte(kartenname: String) -> Array:
	var daten := lade()
	var ranglisten := _hole_ranglisten_map(daten)
	var eintraege: Array = Array(ranglisten.get(kartenname, [0, 0, 0, 0, 0]))
	while eintraege.size() < 5:
		eintraege.append(0)
	return eintraege.slice(0, 5)


static func fuege_rang_hinzu_fuer_karte(kartenname: String, welle: int) -> void:
	var daten := lade()
	var ranglisten := _hole_ranglisten_map(daten)
	var rangliste: Array = Array(ranglisten.get(kartenname, [0, 0, 0, 0, 0]))
	rangliste.append(max(welle, 0))
	rangliste.sort_custom(func(a, b): return int(a) > int(b))
	while rangliste.size() < 5:
		rangliste.append(0)
	rangliste = rangliste.slice(0, 5)
	ranglisten[kartenname] = rangliste
	daten["ranglisten_pro_karte"] = ranglisten
	if kartenname == "Einsatzraum 1":
		daten["rangliste"] = rangliste
	speichere(daten)


static func _hole_ranglisten_map(daten: Dictionary) -> Dictionary:
	var ranglisten: Dictionary = {}
	var quelle = daten.get("ranglisten_pro_karte", {})
	if quelle is Dictionary:
		ranglisten = (quelle as Dictionary).duplicate(true)
	for standard_name in STANDARD["ranglisten_pro_karte"].keys():
		if not ranglisten.has(standard_name):
			ranglisten[standard_name] = Array(STANDARD["ranglisten_pro_karte"][standard_name]).duplicate(true)
	return ranglisten


static func _migriere_alte_rangliste(daten: Dictionary) -> void:
	var alte_rangliste: Array = Array(daten.get("rangliste", [0, 0, 0, 0, 0]))
	var ranglisten: Dictionary = _hole_ranglisten_map(daten)
	var ziel: Array = Array(ranglisten.get("Einsatzraum 1", [0, 0, 0, 0, 0]))
	var hat_eintraege := false
	for wert in ziel:
		if int(wert) > 0:
			hat_eintraege = true
			break
	if not hat_eintraege:
		ranglisten["Einsatzraum 1"] = alte_rangliste.slice(0, 5)
	daten["ranglisten_pro_karte"] = ranglisten
