extends SceneTree

# Smoke test without a window: starts a level, builds towers on all build spots,
# runs waves automatically and measures the script time per frame.
# Usage:
#   godot --headless --fixed-fps 60 --path godot -s res://werkzeuge/rauchtest.gd -- level=1 sekunden=60 runde=12

const LEVEL_SZENEN := {
	"1": "res://szenen/spielfeld.tscn",
	"2": "res://szenen/spielfeld_level2.tscn",
	"3": "res://szenen/spielfeld_level3.tscn",
	"4": "res://szenen/spielfeld_level4.tscn"
}

var _level := "1"
var _spielsekunden := 60.0
var _startrunde := 12
var _zeitraffer := 1.0
var _spielfeld = null
var _vorbereitet := false
var _warte_frames := 0
var _spielzeit := 0.0
var _frames := 0
var _summe_ms := 0.0
var _max_ms := 0.0
var _max_zombies := 0
var _start_usec := 0
var _letzter_frame_usec := 0


func _initialize() -> void:
	Engine.set_meta("werkzeuglauf", true)
	for argument in OS.get_cmdline_user_args():
		var teile := argument.split("=")
		if teile.size() != 2:
			continue
		match teile[0]:
			"level":
				_level = teile[1]
			"sekunden":
				_spielsekunden = float(teile[1])
			"runde":
				_startrunde = int(teile[1])
			"zeitraffer":
				_zeitraffer = float(teile[1])
	seed(12345)
	change_scene_to_file(LEVEL_SZENEN.get(_level, LEVEL_SZENEN["1"]))


func _process(delta: float) -> bool:
	if not _vorbereitet:
		_warte_frames += 1
		if _warte_frames < 5 or current_scene == null:
			return false
		_spielfeld = current_scene if current_scene.has_method("platziere_turm") else current_scene.get_node_or_null("Spielfeld")
		if _spielfeld == null:
			print("RAUCHTEST FEHLER: Spielfeld nicht gefunden")
			return true
		_vorbereiten()
		_vorbereitet = true
		_start_usec = Time.get_ticks_usec()
		_letzter_frame_usec = _start_usec
		return false
	var jetzt := Time.get_ticks_usec()
	var frame_ms := float(jetzt - _letzter_frame_usec) / 1000.0
	_letzter_frame_usec = jetzt
	_frames += 1
	_summe_ms += frame_ms
	_max_ms = maxf(_max_ms, frame_ms)
	_max_zombies = maxi(_max_zombies, _spielfeld.zombie_ebene.get_child_count())
	_spielzeit += delta
	if _spielzeit < _spielsekunden:
		return false
	var wand_s := float(Time.get_ticks_usec() - _start_usec) / 1000000.0
	print("RAUCHTEST Level %s | Spielzeit %.0f s | Welle %d | Bunker %d | Türme %d | max Zombies %d | Frames %d | Rechenzeit/Frame Ø %.2f ms, max %.2f ms | Wanduhr %.1f s" % [
		_level, _spielzeit, _spielfeld.aktuelle_welle, _spielfeld.basisleben,
		_spielfeld.turm_ebene.get_child_count(), _max_zombies, _frames,
		_summe_ms / maxf(float(_frames), 1.0), _max_ms, wand_s
	])
	Engine.time_scale = 1.0
	return true


func _taste(taste: Key) -> void:
	var ereignis := InputEventKey.new()
	ereignis.keycode = taste
	ereignis.physical_keycode = taste
	ereignis.pressed = true
	root.push_input(ereignis)


func _tastatur_pruefen() -> void:
	var typen: Array = _spielfeld._verfuegbare_turmtypen
	_taste(KEY_2)
	var wahl_ok: bool = _spielfeld.aktiver_turm_typ == String(typen[1])
	_taste(KEY_SPACE)
	var welle_ok: bool = _spielfeld.aktuelle_welle == _startrunde and _spielfeld.laufende_zombies > 0
	print("RAUCHTEST Tastatur: Taste 2 -> %s (%s), Leertaste -> Welle %d (%s)" % [
		_spielfeld.aktiver_turm_typ, "ok" if wahl_ok else "FEHLER",
		_spielfeld.aktuelle_welle, "ok" if welle_ok else "FEHLER"
	])


func _klick(welt_position: Vector2) -> void:
	# Inverse of make_input_local() in the battlefield (including camera and window scaling).
	var bildschirm: Vector2 = _spielfeld.get_global_transform_with_canvas() * _spielfeld.to_local(welt_position)
	for gedrueckt in [true, false]:
		var ereignis := InputEventMouseButton.new()
		ereignis.button_index = MOUSE_BUTTON_LEFT
		ereignis.pressed = gedrueckt
		ereignis.position = bildschirm
		ereignis.global_position = bildschirm
		# true = position is already in viewport coordinates (without window scaling,
		# which in headless mode does not match the real window size).
		root.push_input(ereignis, true)


# Real mouse click through the input chain (do not call the build function directly).
func _klick_pruefen() -> void:
	var feld: Node2D = _spielfeld.bau_felder.get_child(0)
	var kosten := int(_spielfeld._hole_turmdaten(_spielfeld.aktiver_turm_typ)["kosten"])
	var vorher: int = _spielfeld.vorrate
	_klick(feld.global_position)
	var gebaut: bool = _spielfeld._ist_feld_belegt(String(feld.name))
	if not gebaut:
		var ueber = root.gui_get_hovered_control()
		print("RAUCHTEST Klick abgefangen von: %s" % (ueber.get_path() if ueber != null else "keinem Steuerelement"))
	var einmal_bezahlt: bool = _spielfeld.vorrate == vorher - kosten
	_klick(feld.global_position)
	var kein_doppelbau: bool = _spielfeld.turm_ebene.get_child_count() == 1 and _spielfeld.vorrate == vorher - kosten
	print("RAUCHTEST Klick: Bauplatz %s gebaut (%s), einmal bezahlt (%s), kein Doppelbau (%s)" % [
		feld.name, "ok" if gebaut else "FEHLER", "ok" if einmal_bezahlt else "FEHLER", "ok" if kein_doppelbau else "FEHLER"
	])


func _vorbereiten() -> void:
	Engine.time_scale = _zeitraffer
	_spielfeld.basisleben = 100000
	_spielfeld.vorrate = 100000
	_klick_pruefen()
	var typen: Array = _spielfeld._verfuegbare_turmtypen
	var index := 0
	for feld in _spielfeld.bau_felder.get_children():
		if _spielfeld._ist_feld_belegt(String(feld.name)):
			index += 1
			continue
		_spielfeld._bei_turmtyp_gewaehlt(String(typen[index % typen.size()]))
		_spielfeld.platziere_turm(String(feld.name), feld.global_position)
		index += 1
	for turm in _spielfeld.turm_ebene.get_children():
		_spielfeld._auswahl_setzen(turm)
		for _stufe in range(3):
			_spielfeld._turm_aufwerten()
	_spielfeld._runde_setzen(_startrunde)
	_spielfeld.hud.auto_drops_knopf.button_pressed = true
	_spielfeld.hud.auto_wellen_knopf.button_pressed = true
	print("RAUCHTEST vorbereitet: %d Türme, Startrunde %d, Zeitraffer %.0fx" % [_spielfeld.turm_ebene.get_child_count(), _startrunde, _zeitraffer])
	_tastatur_pruefen()
