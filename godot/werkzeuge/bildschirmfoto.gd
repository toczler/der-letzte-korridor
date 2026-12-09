extends SceneTree

# Opens a scene in a window, sets up a typical game situation and
# saves a screenshot. For design checks without playing by hand.
# Usage:
#   godot --path godot -s res://werkzeuge/bildschirmfoto.gd -- szene=res://szenen/spielfeld.tscn datei=<image.png> modus=spiel
# modus: spiel (towers, selection, running wave), menue (mission menu open),
#        abriss (demolish dialog), ende (game over), start (unchanged)

var _szene := "res://szenen/hauptmenue.tscn"
var _datei := "user://bildschirmfoto.png"
var _modus := "start"
var _frames := 0
var _vorbereitet := false


func _initialize() -> void:
	Engine.set_meta("werkzeuglauf", true)
	for argument in OS.get_cmdline_user_args():
		var teile := argument.split("=", true, 1)
		if teile.size() != 2:
			continue
		match teile[0]:
			"szene":
				_szene = teile[1]
			"datei":
				_datei = teile[1]
			"modus":
				_modus = teile[1]
	seed(4711)
	change_scene_to_file(_szene)


func _process(_delta: float) -> bool:
	_frames += 1
	if not _vorbereitet and _frames >= 8 and current_scene != null:
		_vorbereitet = true
		_vorbereiten()
	if _frames < 150:
		return false
	var bild := root.get_texture().get_image()
	var fehler := bild.save_png(_datei)
	print("BILDSCHIRMFOTO %s (Fehlercode %d)" % [_datei, fehler])
	return true


func _vorbereiten() -> void:
	if _modus == "start":
		return
	var spielfeld = current_scene if current_scene.has_method("platziere_turm") else current_scene.get_node_or_null("Spielfeld")
	if spielfeld == null:
		return
	spielfeld.vorrate = 1000
	var typen: Array = spielfeld._verfuegbare_turmtypen
	var felder: Array = spielfeld.bau_felder.get_children()
	for index in range(mini(4, felder.size())):
		spielfeld._bei_turmtyp_gewaehlt(String(typen[index % typen.size()]))
		spielfeld.platziere_turm(String(felder[index].name), felder[index].global_position)
	var erster = spielfeld.turm_ebene.get_child(0)
	spielfeld._auswahl_setzen(erster)
	spielfeld._turm_aufwerten()
	spielfeld._turm_aufwerten()
	spielfeld._bei_turmtyp_gewaehlt(String(typen[0]))
	spielfeld.vorrate = 140
	spielfeld._runde_setzen(6)
	spielfeld.starte_welle()
	match _modus:
		"menue":
			spielfeld._systemmenue_oeffnen()
		"abriss":
			spielfeld._abriss_anfragen()
		"ende":
			spielfeld.basisleben = 0
			spielfeld._rang_gespeichert = true
			spielfeld._spiel_verloren_anzeigen("Die Stellung wurde überrannt.")
		"admin":
			spielfeld._admin_panel_umschalten()
