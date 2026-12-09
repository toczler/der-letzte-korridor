extends SceneTree

# Balance test with the real game (no window). Plays a match from wave 1
# following a fixed build plan and writes the result as a JSON file.
# This is not an AI: the plan fixes tower types and order, the rules
# for build spot and upgrades are simple and always the same.
#
# Usage (one run):
#   godot --headless --fixed-fps 60 --path godot -s res://werkzeuge/balance_test.gd -- level=1 plan=ausgewogen seed=1 maxwelle=50 datei=<run.json>
# Many runs in parallel plus report: balance_test.ps1

const LEVEL_SZENEN := {
	"1": "res://szenen/spielfeld.tscn",
	"2": "res://szenen/spielfeld_level2.tscn",
	"3": "res://szenen/spielfeld_level3.tscn",
	"4": "res://szenen/spielfeld_level4.tscn"
}

# Build plans: tower types in build order, one per build spot (7 spots).
const PLAENE := {
	"ausgewogen": ["MG-Nest", "Scharfschütze", "Granatwerfer", "MG-Nest", "Scharfschütze", "Granatwerfer", "Scharfschütze"],
	"nur_mg": ["MG-Nest", "MG-Nest", "MG-Nest", "MG-Nest", "MG-Nest", "MG-Nest", "MG-Nest"],
	"nur_scharfschuetze": ["Scharfschütze", "Scharfschütze", "Scharfschütze", "Scharfschütze", "Scharfschütze", "Scharfschütze", "Scharfschütze"],
	"praezision": ["MG-Nest", "Scharfschütze", "Scharfschütze", "MG-Nest", "Scharfschütze", "Scharfschütze", "Scharfschütze"],
	"sprengkraft": ["MG-Nest", "Granatwerfer", "Scharfschütze", "Granatwerfer", "Granatwerfer", "Granatwerfer", "Granatwerfer"],
	"branddruck": ["MG-Nest", "Flammenwerfer", "Flammenwerfer", "Scharfschütze", "Flammenwerfer", "Granatwerfer", "Flammenwerfer"],
	"luft_ausgewogen": ["Flakpanzer", "Raketenwerfer", "Abwehrdrohne", "Flakpanzer", "Raketenwerfer", "Abwehrdrohne", "Flakpanzer"],
	"nur_flakpanzer": ["Flakpanzer", "Flakpanzer", "Flakpanzer", "Flakpanzer", "Flakpanzer", "Flakpanzer", "Flakpanzer"],
	"nur_raketenwerfer": ["Raketenwerfer", "Raketenwerfer", "Raketenwerfer", "Raketenwerfer", "Raketenwerfer", "Raketenwerfer", "Raketenwerfer"],
	"nur_abwehrdrohne": ["Abwehrdrohne", "Abwehrdrohne", "Abwehrdrohne", "Abwehrdrohne", "Abwehrdrohne", "Abwehrdrohne", "Abwehrdrohne"]
}
const ENTSCHEIDUNG_INTERVALL := 0.25

var _level := "1"
var _plan_name := "ausgewogen"
var _seed := 1
var _max_welle := 50
var _datei := "user://balance_lauf.json"
# Emergency brake in case a plan never loses. Must be well behind the wave limit,
# otherwise you only measure how fast waves pass (mistake in the first run).
var _max_spielminuten := 240.0
# Fast forward: Engine.time_scale. Physics then computes several steps per frame.
# Checked (nur_mg, map 1, 3 seeds): 1x and 2x both average 26.7 waves;
# 3x about 2 waves worse, 5x about 4 waves worse. Hence 2x.
var _zeitraffer := 2.0
var _spielfeld = null
var _plan: Array = []
var _bau_index := 0
var _upgrades := 0
var _warte_frames := 0
var _gestartet := false
var _spielzeit := 0.0
var _entscheidung_timer := 0.0
var _start_usec := 0
var _max_zombies := 0
var _streckenpunkte: Array[Vector2] = []


func _initialize() -> void:
	Engine.set_meta("werkzeuglauf", true)
	for argument in OS.get_cmdline_user_args():
		var teile := argument.split("=", true, 1)
		if teile.size() != 2:
			continue
		match teile[0]:
			"level":
				_level = teile[1]
			"plan":
				_plan_name = teile[1]
			"seed":
				_seed = int(teile[1])
			"maxwelle":
				_max_welle = int(teile[1])
			"datei":
				_datei = teile[1]
			"maxminuten":
				_max_spielminuten = float(teile[1])
			"zeitraffer":
				_zeitraffer = float(teile[1])
	seed(_seed)
	change_scene_to_file(LEVEL_SZENEN.get(_level, LEVEL_SZENEN["1"]))


func _process(delta: float) -> bool:
	if not _gestartet:
		_warte_frames += 1
		if _warte_frames < 5 or current_scene == null:
			return false
		return _starten()
	_spielzeit += delta
	_max_zombies = maxi(_max_zombies, _spielfeld.zombie_ebene.get_child_count())
	if _spielfeld._spiel_verloren or _spielfeld.basisleben <= 0:
		return _beenden("verloren", maxi(_spielfeld.aktuelle_welle - 1, 0))
	if _spielfeld.aktuelle_welle > _max_welle:
		return _beenden("wellenlimit", _max_welle)
	if _spielzeit > _max_spielminuten * 60.0:
		return _beenden("zeitlimit", maxi(_spielfeld.aktuelle_welle - 1, 0))
	_entscheidung_timer -= delta
	if _entscheidung_timer <= 0.0:
		_entscheidung_timer = ENTSCHEIDUNG_INTERVALL
		_entscheiden()
	return false


func _starten() -> bool:
	_spielfeld = current_scene if current_scene.has_method("platziere_turm") else current_scene.get_node_or_null("Spielfeld")
	if _spielfeld == null or not PLAENE.has(_plan_name):
		return _beenden("fehler", 0)
	_plan = PLAENE[_plan_name]
	for typ in _plan:
		if not _spielfeld._verfuegbare_turmtypen.has(String(typ)):
			return _beenden("plan_passt_nicht", 0)
	_streckenpunkte = _strecke_abtasten(_spielfeld._wegpunkte_als_array(), 16.0)
	_spielfeld.hud.auto_drops_knopf.button_pressed = true
	_spielfeld.hud.auto_wellen_knopf.button_pressed = true
	Engine.time_scale = _zeitraffer
	Engine.max_physics_steps_per_frame = maxi(8, int(ceil(_zeitraffer)) + 2)
	_gestartet = true
	_start_usec = Time.get_ticks_usec()
	_entscheiden()
	return false


# One action per decision: first specialisation (free), then build out the plan
# (saving up for it), after that buy the cheapest upgrade.
func _entscheiden() -> void:
	for turm in _spielfeld.turm_ebene.get_children():
		if bool(turm.lese_status().get("kann_spezialisieren", false)):
			_spielfeld._auswahl_setzen(turm)
			_spielfeld._spezialisieren(0)
			return
	if _bau_index < _plan.size():
		var typ := String(_plan[_bau_index])
		if _spielfeld.vorrate < int(_spielfeld._hole_turmdaten(typ)["kosten"]):
			return
		var feld = _bestes_feld(typ)
		if feld == null:
			_bau_index = _plan.size()
			return
		_spielfeld._bei_turmtyp_gewaehlt(typ)
		_spielfeld.platziere_turm(String(feld.name), feld.global_position)
		_bau_index += 1
		return
	var bester_turm = null
	var beste_kosten := 1 << 30
	for turm in _spielfeld.turm_ebene.get_children():
		var status: Dictionary = turm.lese_status()
		if bool(status.get("kann_aufwerten", false)) and int(status["upgrade_kosten"]) < beste_kosten:
			beste_kosten = int(status["upgrade_kosten"])
			bester_turm = turm
	if bester_turm != null and _spielfeld.vorrate >= beste_kosten:
		_spielfeld._auswahl_setzen(bester_turm)
		_spielfeld._turm_aufwerten()
		_upgrades += 1


# Free build spot from which the tower covers most of the road.
# The air map has no road; there the order is fixed.
func _bestes_feld(typ: String):
	var reichweite := float(_spielfeld._hole_turmdaten(typ)["reichweite"])
	var bestes = null
	var beste_abdeckung := -1
	for feld in _spielfeld.bau_felder.get_children():
		if _spielfeld._ist_feld_belegt(String(feld.name)):
			continue
		var abdeckung := 0
		if _spielfeld._wellenprofil() != "luftabwehr":
			for punkt in _streckenpunkte:
				if feld.global_position.distance_to(punkt) <= reichweite:
					abdeckung += 1
		if abdeckung > beste_abdeckung:
			beste_abdeckung = abdeckung
			bestes = feld
	return bestes


func _strecke_abtasten(punkte: Array[Vector2], abstand: float) -> Array[Vector2]:
	var ergebnis: Array[Vector2] = []
	for index in range(punkte.size() - 1):
		var laenge := punkte[index].distance_to(punkte[index + 1])
		var schritte := maxi(int(laenge / abstand), 1)
		for schritt in range(schritte):
			ergebnis.append(punkte[index].lerp(punkte[index + 1], float(schritt) / float(schritte)))
	return ergebnis


func _beenden(ende: String, ueberlebte_wellen: int) -> bool:
	var turmtypen := {}
	var turm_anzahl := 0
	if _spielfeld != null:
		for turm in _spielfeld.turm_ebene.get_children():
			var status: Dictionary = turm.lese_status()
			var typ := String(status["typ"])
			if not turmtypen.has(typ):
				turmtypen[typ] = {"anzahl": 0, "schaden": 0.0, "abschuesse": 0, "stufen": 0}
			turmtypen[typ]["anzahl"] += 1
			turmtypen[typ]["schaden"] += float(status["verursachter_schaden"])
			turmtypen[typ]["abschuesse"] += int(status["getoetete_zombies"])
			turmtypen[typ]["stufen"] += int(status["stufe"])
			turm_anzahl += 1
	var ergebnis := {
		"level": _level,
		"plan": _plan_name,
		"seed": _seed,
		"ende": ende,
		"ueberlebte_wellen": ueberlebte_wellen,
		"max_welle": _max_welle,
		"zeitraffer": _zeitraffer,
		"spielzeit_s": snappedf(_spielzeit, 0.1),
		"wanduhr_s": snappedf(float(Time.get_ticks_usec() - _start_usec) / 1000000.0, 0.1),
		"tuerme": turm_anzahl,
		"upgrades": _upgrades,
		"vorrat_ende": _spielfeld.vorrate if _spielfeld != null else 0,
		"max_zombies": _max_zombies,
		"turmtypen": turmtypen
	}
	var datei := FileAccess.open(_datei, FileAccess.WRITE)
	if datei != null:
		datei.store_string(JSON.stringify(ergebnis, "  "))
		datei.close()
	print("BALANCE Level %s | %s | Seed %d | %s nach %d Wellen | Spielzeit %.0f s | Wanduhr %.1f s" % [
		_level, _plan_name, _seed, ende, ueberlebte_wellen, _spielzeit, ergebnis["wanduhr_s"]
	])
	Engine.time_scale = 1.0
	paused = false
	return true
