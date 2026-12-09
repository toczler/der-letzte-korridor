extends Node2D

# Game logic of one map ("Einsatzraum"): building, waves, drops, bunker, admin and pause.
# Display and input of the interface live in hud.gd, the game values in
# spiel_daten.gd, the sounds in klang_bibliothek.gd. The level scripts
# (spielfeld_levelN_setup.gd) set metadata and adjust the map.

const ZOMBIE_SZENE := preload("res://szenen/zombie.tscn")
const TURM_SZENE := preload("res://szenen/turm.tscn")
const DROP_OBJEKT_SZENE := preload("res://szenen/drop_objekt.tscn")
const AUDIO_EINSTELLUNGEN := preload("res://skripte/audio_einstellungen.gd")
const SPRACHE := preload("res://skripte/sprache.gd")
const STRASSEN_KURVE := preload("res://skripte/strassen_kurve.gd")
const GELAENDE_SHADER := preload("res://shader/gelaende.gdshader")
const STRASSEN_SHADER := preload("res://shader/strasse.gdshader")
const BUNKER_OPTIK := preload("res://skripte/bunker_optik.gd")
const EINMAL_ZEICHNEN := preload("res://skripte/einmal_zeichnen.gd")
const KLANG := preload("res://skripte/klang_bibliothek.gd")
const SPIEL_DATEN := preload("res://skripte/spiel_daten.gd")
const TURM_DATEN := SPIEL_DATEN.TURM_DATEN
const BASIS_MAX := 20
const BAUPLATZ_REIHENFOLGE := ["Feld_A1", "Feld_A2", "Feld_B1", "Feld_B2", "Feld_C1", "Feld_C2", "Feld_D1"]
# Screen area left free by the interface (header bar at the top, column on the right).
const HUD_OBEN := 80.0
const HUD_UNTEN := 60.0
const HUD_RECHTS := 272.0

@export var basisleben: int = BASIS_MAX
@export var start_vorraete: int = 180

@onready var hud = $Benutzeroberflaeche
@onready var meldung_text: Label = hud.meldung_text
@onready var debug_overlay: Control = hud.debug_overlay
@onready var bau_felder: Node2D = $BauFelder
@onready var zombie_ebene: Node2D = $Zombies
@onready var turm_ebene: Node2D = $Tuerme
@onready var spawn_punkt: Marker2D = $SpawnPunkt
@onready var wegpunkte_knoten: Node2D = $Wegpunkte
@onready var musikspieler: AudioStreamPlayer = $Musikspieler
@onready var spielkamera: Camera2D = $Spielkamera
@onready var strasse_schatten: Line2D = $StrasseSchatten
@onready var strasse: Line2D = $Strasse
@onready var strasse_kern: Line2D = $StrasseKern
@onready var strasse_glanz: Line2D = $StrasseGlanz

var vorrate: int
var aktuelle_welle: int = 0
var laufende_zombies: int = 0
var belegte_felder: Dictionary = {}
var aktiver_turm_typ: String = "MG-Nest"
var ausgewaehlter_turm = null
var geplante_wellen: Array[Dictionary] = []
var _hover_feld = null
var _bauvorschau: Node2D = null
var _wellenleerlauf_zeit: float = 0.0
var _spiel_verloren: bool = false
var _rang_gespeichert: bool = false
var _systemmenue_offen: bool = false
var _abrissdialog_offen: bool = false
var _auto_wellen_aktiv: bool = false
var _auto_welle_geplant: bool = false
var _auto_drops_aktiv: bool = false
var _leistungs_update_zeit: float = 0.0
# Set by the level scripts; kept for their compatibility.
var _bauplatz_standard_positionen: Dictionary = {}
var _verfuegbare_turmtypen: Array[String] = SPIEL_DATEN.STANDARD_TURMTYPEN.duplicate()
var _kamera_standard_position: Vector2 = Vector2(640, 360)
var _kamera_standard_zoom: Vector2 = Vector2.ONE
var _debug_overlay_marker: Dictionary = {}
var _bonus_reichweite_wellen: int = 0
var _bonus_krit_wellen: int = 0
var _bonus_reichweite_wert: float = 26.0
var _bonus_krit_wert: float = 0.12
var _perf_log_pfad: String = "user://performance_framedrops.log"
var _perf_log_schwellwert_ms: float = 45.0
var _perf_log_sperre: float = 0.0
var _perf_max_zombies_welle: int = 0
var _perf_max_projektile_welle: int = 0
var _perf_max_drops_welle: int = 0
var _wellen_spawn_ausstehend: int = 0
var _wellen_spawn_index: int = 0
var _wellen_spawn_timer: float = 0.0
var _wellen_spawn_luftabwehr: bool = false
var _wellen_spawn_bunker_ziel: Vector2 = Vector2.ZERO
var _wellen_spawn_plan: Dictionary = {}
var _wellen_spawn_typen: Array[Dictionary] = []
var _wellen_spawn_zielabstand: float = 38.0
# Ground and road drawn once into pictures (see _gelaende_und_strasse_backen).
var _gebacken_boden: Sprite2D = null
var _gebacken_strasse: Sprite2D = null
var _backen_geplant := false
# Smoothed zombie route and its position in the original waypoints (see _strassen_glaetten).
var _route_glatt: Array[Vector2] = []
var _musik_in_arbeit := ""
var _musik_aufgabe := -1
var _route_stufen := PackedFloat32Array()
# Island outlines (map 4) for swimmers: where they climb out of the water.
var _schwimm_land: Array = []


func _ready() -> void:
	SPRACHE.einrichten()
	# Test and balance tools set this flag; they must change neither the
	# leaderboard nor the player's performance log.
	if Engine.has_meta("werkzeuglauf"):
		_rang_gespeichert = true
		_perf_log_pfad = ""
	vorrate = start_vorraete
	_hud_verbinden()
	get_viewport().size_changed.connect(_strassenbreite_anpassen)
	_strassenbreite_anpassen()
	for feld: Area2D in bau_felder.get_children():
		_bauplatz_standard_positionen[feld.name] = feld.position
		# Clicks and hover go through the battlefield centrally, not through physics picking.
		feld.input_pickable = false
		feld.mausstatus_geaendert.connect(_bei_baufeld_hover)
		feld.setze_markierung(false)
	_bauvorschau_erstellen()
	_welt_steuerelemente_durchlaessig_machen(self)
	_basis_darstellung_aktualisieren()
	_wellen_planen()
	_kamera_standard_position = spielkamera.position
	_kamera_standard_zoom = spielkamera.zoom
	_perf_log_initialisieren()
	anwenden_level_meta()
	# The level scripts (parent node) set road and route in their own _ready(), which runs after this one.
	_strassen_glaetten.call_deferred()
	_melde(tr("Bereit. Wähle einen Turmtyp und sichere die Strecke."))


func _hud_verbinden() -> void:
	hud.turmtyp_gewaehlt.connect(_bei_turmtyp_gewaehlt)
	hud.welle_angefordert.connect(_welle_anfordern)
	hud.admin_umschalten_angefordert.connect(_admin_panel_umschalten)
	hud.menue_umschalten_angefordert.connect(_systemmenue_umschalten)
	hud.abbrechen_angefordert.connect(_bei_abbrechen)
	hud.aufwerten_angefordert.connect(_turm_aufwerten)
	hud.abriss_angefordert.connect(_abriss_anfragen)
	hud.zielmodus_angefordert.connect(_zielmodus_wechseln)
	hud.spezialisierung_gewaehlt.connect(_spezialisieren)
	hud.abriss_bestaetigt.connect(_abriss_ausfuehren)
	hud.abriss_abgebrochen.connect(_abrissdialog_schliessen)
	hud.fortsetzen_angefordert.connect(_fortsetzen)
	hud.neustart_angefordert.connect(_neustart)
	hud.hauptmenue_angefordert.connect(_zum_hauptmenue)
	hud.beenden_angefordert.connect(_beenden)
	hud.admin_vorraete_angefordert.connect(_bei_admin_vorraete)
	hud.admin_basis_angefordert.connect(_bei_admin_basis)
	hud.auto_wellen_geaendert.connect(_auto_wellen_setzen)
	hud.auto_drops_geaendert.connect(_auto_drops_setzen)
	hud.runde_setzen_angefordert.connect(_runde_setzen)


# Background and grid lines of the map are ColorRects, i.e. controls.
# Without this setting they swallow every mouse click before it reaches the battlefield.
func _welt_steuerelemente_durchlaessig_machen(knoten: Node) -> void:
	for kind in knoten.get_children():
		if kind == hud:
			continue
		if kind is Control:
			kind.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_welt_steuerelemente_durchlaessig_machen(kind)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		_weltklick_verarbeiten(to_global(make_input_local(event).position))
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		_auswahl_aufheben()
	else:
		return
	# Prevents the same click from also arriving through physics picking.
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_wellen_spawn_aktualisieren(delta)
	_hover_pruefen(get_global_mouse_position())
	_debug_luftoverlay_aktualisieren()
	_wellenzustand_pruefen(delta)
	_leistungsanzeige_aktualisieren(delta)


func _melde(text: String) -> void:
	hud.melde(text)


func _kann_handeln() -> bool:
	return not _spiel_verloren and not get_tree().paused


func _hole_turmdaten(typ_name: String) -> Dictionary:
	var daten: Dictionary = TURM_DATEN.get(typ_name, {}).duplicate(true)
	var reichweiten_faktor: float = float(get_meta("turm_reichweiten_faktor", 1.0))
	var kosten_faktor: float = float(get_meta("turm_kosten_faktor", 1.0))
	if absf(reichweiten_faktor - 1.0) > 0.001 and daten.has("reichweite"):
		daten["reichweite"] = float(daten["reichweite"]) * reichweiten_faktor
	if absf(kosten_faktor - 1.0) > 0.001 and daten.has("kosten"):
		daten["kosten"] = int(round(float(daten["kosten"]) * kosten_faktor))
	return daten


# --- Display -----------------------------------------------------------------

func _anzeige_aktualisieren() -> void:
	hud.zeige_ressourcen(vorrate, basisleben, BASIS_MAX, aktuelle_welle)
	var naechste: Dictionary = geplante_wellen[0] if not geplante_wellen.is_empty() else {}
	hud.zeige_welle(laufende_zombies > 0, laufende_zombies, aktuelle_welle + 1, int(naechste.get("anzahl", 0)), String(naechste.get("titel", "")))
	hud.zeige_turmwahl(aktiver_turm_typ, vorrate, _hole_turmdaten(aktiver_turm_typ))
	_auswahl_aktualisieren()
	_admin_info_aktualisieren()
	_buffanzeige_aktualisieren()
	_auto_welle_pruefen()


func _auswahl_aktualisieren() -> void:
	if not _turm_gueltig(ausgewaehlter_turm):
		hud.zeige_auswahl({}, vorrate)
		return
	hud.zeige_auswahl(ausgewaehlter_turm.lese_status(), vorrate)


func _buffanzeige_aktualisieren() -> void:
	var teile: Array[String] = []
	if _bonus_reichweite_wellen > 0:
		teile.append(tr("Reichweite +%.0f (%d)") % [_bonus_reichweite_wert, _bonus_reichweite_wellen])
	if _bonus_krit_wellen > 0:
		teile.append(tr("Krit +%.0f%% (%d)") % [_bonus_krit_wert * 100.0, _bonus_krit_wellen])
	hud.zeige_buffs(" · ".join(teile))


func _admin_info_aktualisieren() -> void:
	hud.zeige_admin_info(tr("Auto-Wellen %s · Auto-Drops %s") % [tr("an") if _auto_wellen_aktiv else tr("aus"), tr("an") if _auto_drops_aktiv else tr("aus")])


func _basis_darstellung_aktualisieren() -> void:
	var schaden := 1.0 - clampf(float(basisleben) / float(BASIS_MAX), 0.0, 1.0)
	$Basis/Gebaeude/Wand.color = Color(0.61 - schaden * 0.16, 0.62 - schaden * 0.18, 0.56 - schaden * 0.14, 1.0)
	$Basis/Gebaeude/Dach.color = Color(0.30 + schaden * 0.08, 0.34 - schaden * 0.10, 0.28 - schaden * 0.10, 1.0)
	$Basis/Gebaeude/SchadenA.visible = schaden > 0.22
	$Basis/Gebaeude/SchadenB.visible = schaden > 0.5


func _strassenbreite_anpassen() -> void:
	var breit := get_viewport_rect().size.x > 1500.0
	strasse_schatten.width = 106.0 if breit else 98.0
	strasse.width = 90.0 if breit else 84.0
	strasse_kern.width = 78.0 if breit else 72.0
	strasse_glanz.width = 6.0 if breit else 5.0
	# A new window size changes road width and sharpness: draw the pictures again.
	if _gebacken_boden != null and not _backen_geplant:
		_backen_geplant = true
		get_tree().create_timer(0.3).timeout.connect(_gelaende_und_strasse_backen)


# --- Building and selection -------------------------------------------------

func _bei_turmtyp_gewaehlt(typ_name: String) -> void:
	if _spiel_verloren or not _verfuegbare_turmtypen.has(typ_name):
		return
	aktiver_turm_typ = typ_name
	_anzeige_aktualisieren()
	_bauvorschau.queue_redraw()
	_melde(tr("Ausgewählt: %s.") % tr(typ_name))


func _bei_baufeld_geklickt(feld: Area2D) -> void:
	var feld_id := String(feld.name)
	if _ist_feld_belegt(feld_id):
		_melde(tr("%s ist bereits belegt.") % _bauplatz_name(feld_id))
		return
	var daten: Dictionary = _hole_turmdaten(aktiver_turm_typ)
	if vorrate < int(daten["kosten"]):
		_melde(tr("Nicht genug Vorräte für %s (%d nötig).") % [tr(aktiver_turm_typ), int(daten["kosten"])])
		return
	platziere_turm(feld_id, feld.global_position)


func platziere_turm(feld_id: String, position: Vector2) -> void:
	var daten: Dictionary = _hole_turmdaten(aktiver_turm_typ)
	var turm = TURM_SZENE.instantiate()
	if not turm.has_method("richte_ein"):
		_melde(tr("Turm konnte nicht geladen werden."))
		return
	turm.global_position = position
	turm.richte_ein(aktiver_turm_typ, daten)
	turm.set_meta("feld_id", feld_id)
	turm.input_pickable = false
	turm.setze_tempo_boni(_bonus_reichweite_wert if _bonus_reichweite_wellen > 0 else 0.0, _bonus_krit_wert if _bonus_krit_wellen > 0 else 0.0)
	turm.statistik_geaendert.connect(_bei_turm_statistik_geaendert)
	belegte_felder[feld_id] = true
	vorrate -= int(daten["kosten"])
	turm_ebene.add_child(turm)
	var feld = bau_felder.get_node_or_null(feld_id)
	if feld != null:
		feld.setze_markierung(true)
	_bauvorschau.queue_redraw()
	_melde(tr("%s errichtet auf %s.") % [tr(aktiver_turm_typ), _bauplatz_name(feld_id)])
	_auswahl_setzen(turm)


func _bei_baufeld_hover(feld: Area2D, aktiv: bool) -> void:
	if not aktiv or _spiel_verloren:
		return
	if _ist_feld_belegt(feld.name):
		_melde(tr("%s ist belegt. Klick auf den Turm zeigt Details.") % _bauplatz_name(feld.name))
		return
	var daten: Dictionary = _hole_turmdaten(aktiver_turm_typ)
	_melde(tr("Bauen auf %s: %s für %d Vorräte.") % [_bauplatz_name(feld.name), tr(aktiver_turm_typ), int(daten["kosten"])])


func _bei_turm_statistik_geaendert(turm) -> void:
	if turm == ausgewaehlter_turm and _turm_gueltig(turm):
		_auswahl_aktualisieren()


func _turm_gueltig(turm) -> bool:
	return turm != null and is_instance_valid(turm) and not turm.is_queued_for_deletion()


func _auswahl_setzen(turm) -> void:
	if _turm_gueltig(ausgewaehlter_turm):
		ausgewaehlter_turm.setze_ausgewaehlt(false)
	ausgewaehlter_turm = turm
	if _turm_gueltig(ausgewaehlter_turm):
		ausgewaehlter_turm.setze_ausgewaehlt(true)
	_anzeige_aktualisieren()


func _auswahl_aufheben() -> void:
	if ausgewaehlter_turm == null:
		return
	_auswahl_setzen(null)


func _turm_aufwerten() -> void:
	if not _kann_handeln():
		return
	if not _turm_gueltig(ausgewaehlter_turm):
		_melde(tr("Kein Turm ausgewählt."))
		return
	var daten: Dictionary = ausgewaehlter_turm.lese_status()
	if not bool(daten.get("kann_aufwerten", true)):
		_melde(tr("Dieser Turm hat die Maximalstufe erreicht."))
		return
	var kosten: int = int(daten["upgrade_kosten"])
	if vorrate < kosten:
		_melde(tr("Nicht genug Vorräte für das Upgrade (%d nötig).") % kosten)
		return
	vorrate -= kosten
	if not ausgewaehlter_turm.aufwerten():
		vorrate += kosten
		_melde(tr("Upgrade konnte nicht ausgeführt werden."))
		return
	ausgewaehlter_turm.setze_ausgewaehlt(true)
	_melde(tr("%s auf Stufe %d aufgewertet.") % [tr(String(daten["typ"])), int(daten["stufe"]) + 1])
	_anzeige_aktualisieren()


func _zielmodus_wechseln() -> void:
	if not _kann_handeln() or not _turm_gueltig(ausgewaehlter_turm):
		return
	_melde(tr("Zielmodus: %s.") % tr(ausgewaehlter_turm.zyklus_zielmodus()))
	_auswahl_aktualisieren()


func _spezialisieren(index: int) -> void:
	if not _kann_handeln() or not _turm_gueltig(ausgewaehlter_turm):
		return
	var spezialisierungen: Array = ausgewaehlter_turm.lese_status().get("spezialisierungen", [])
	if index >= spezialisierungen.size():
		return
	var eintrag: Dictionary = spezialisierungen[index]
	if ausgewaehlter_turm.spezialisiere(String(eintrag["id"])):
		_melde(tr("Spezialisierung aktiv: %s.") % tr(String(eintrag["daten"]["name"])))
		_auswahl_aktualisieren()


func _abriss_anfragen() -> void:
	if not _kann_handeln():
		return
	if not _turm_gueltig(ausgewaehlter_turm):
		_melde(tr("Kein Turm ausgewählt."))
		return
	_abrissdialog_offen = true
	hud.zeige_abriss_dialog(true, String(ausgewaehlter_turm.lese_status().get("typ", "Turm")))
	get_tree().paused = true


func _abrissdialog_schliessen() -> void:
	_abrissdialog_offen = false
	hud.zeige_abriss_dialog(false)
	if not _spiel_verloren and not _systemmenue_offen:
		get_tree().paused = false


func _abriss_ausfuehren() -> void:
	if not _turm_gueltig(ausgewaehlter_turm):
		_abrissdialog_schliessen()
		return
	var daten: Dictionary = ausgewaehlter_turm.lese_status()
	var feld_id := String(ausgewaehlter_turm.get_meta("feld_id", ""))
	if feld_id == "":
		_abrissdialog_schliessen()
		_melde(tr("Turm kann nicht abgerissen werden."))
		return
	var erstattung := int(daten.get("rueckbau_vorraete", 0))
	vorrate += erstattung
	belegte_felder.erase(feld_id)
	var feld = bau_felder.get_node_or_null(NodePath(feld_id))
	if feld != null:
		feld.setze_markierung(false)
	ausgewaehlter_turm.queue_free()
	ausgewaehlter_turm = null
	_abrissdialog_schliessen()
	_bauvorschau.queue_redraw()
	_melde(tr("Turm abgerissen. Rückerstattung: %d Vorräte.") % erstattung)
	_anzeige_aktualisieren()


func _weltklick_verarbeiten(position: Vector2) -> void:
	if _spiel_verloren:
		return
	var drop = _drop_bei_position(position)
	if drop != null:
		drop.einsammeln()
		return
	for turm in turm_ebene.get_children():
		if turm.global_position.distance_to(position) <= 30.0:
			_auswahl_setzen(turm)
			return
	var feld = _feld_bei_position(position)
	if feld != null:
		_bei_baufeld_geklickt(feld)
		return
	_auswahl_aufheben()


func _drop_bei_position(position: Vector2):
	for drop in get_tree().get_nodes_in_group("drops"):
		if drop != null and is_instance_valid(drop) and drop.global_position.distance_to(position) <= 30.0:
			return drop
	return null


func _hover_pruefen(position: Vector2) -> void:
	var neues_hover_feld = null if hud.maus_ueber_oberflaeche() else _feld_bei_position(position)
	if neues_hover_feld == _hover_feld:
		return
	if _hover_feld != null:
		_hover_feld._bei_mausstatus(false)
	_hover_feld = neues_hover_feld
	if _hover_feld != null:
		_hover_feld._bei_mausstatus(true)
	_bauvorschau.queue_redraw()


func _feld_bei_position(position: Vector2):
	for feld in bau_felder.get_children():
		if abs(position.x - feld.global_position.x) <= 44.0 and abs(position.y - feld.global_position.y) <= 44.0:
			return feld
	return null


func _ist_feld_belegt(feld_id: String) -> bool:
	return bool(belegte_felder.get(feld_id, false))


func _bauplatz_name(feld_id: String) -> String:
	var index := BAUPLATZ_REIHENFOLGE.find(feld_id)
	return tr("Bauplatz") if index == -1 else tr("Bauplatz %d") % (index + 1)


# Shows the range of the selected tower type while hovering over a free build spot.
func _bauvorschau_erstellen() -> void:
	_bauvorschau = Node2D.new()
	_bauvorschau.name = "Bauvorschau"
	add_child(_bauvorschau)
	move_child(_bauvorschau, turm_ebene.get_index())
	_bauvorschau.draw.connect(_bauvorschau_zeichnen)


func _bauvorschau_zeichnen() -> void:
	if _hover_feld == null or _spiel_verloren or _ist_feld_belegt(_hover_feld.name):
		return
	var daten := _hole_turmdaten(aktiver_turm_typ)
	var radius := float(daten.get("reichweite", 0.0)) + (_bonus_reichweite_wert if _bonus_reichweite_wellen > 0 else 0.0)
	var farbe := Color(0.95, 0.74, 0.34) if vorrate >= int(daten.get("kosten", 0)) else Color(0.86, 0.34, 0.30)
	var mitte := _bauvorschau.to_local(_hover_feld.global_position)
	_bauvorschau.draw_circle(mitte, radius, Color(farbe, 0.07))
	_bauvorschau.draw_arc(mitte, radius, 0.0, TAU, 96, Color(farbe, 0.7), 2.0, true)


# --- Waves -------------------------------------------------------------------

func _welle_anfordern() -> void:
	if not _kann_handeln():
		return
	if laufende_zombies > 0:
		_melde(tr("Welle läuft bereits."))
		return
	starte_welle()


func _wellenprofil() -> String:
	return String(get_meta("wellenprofil", "standard"))


func _wellen_planen() -> void:
	geplante_wellen.clear()
	for index in range(3):
		geplante_wellen.append(SPIEL_DATEN.zufallswelle(index + 1, _wellenprofil()))


func _planung_auffuellen() -> void:
	while geplante_wellen.size() < 3:
		geplante_wellen.append(SPIEL_DATEN.zufallswelle(aktuelle_welle + geplante_wellen.size() + 1, _wellenprofil()))


func starte_welle() -> void:
	aktuelle_welle += 1
	_wellenleerlauf_zeit = 0.0
	_perf_max_zombies_welle = 0
	_perf_max_projektile_welle = 0
	_perf_max_drops_welle = 0
	var plan: Dictionary = geplante_wellen.pop_front() if not geplante_wellen.is_empty() else SPIEL_DATEN.zufallswelle(aktuelle_welle + 2, _wellenprofil())
	var anzahl: int = int(plan["anzahl"])
	var luftabwehr_modus: bool = _wellenprofil() == "luftabwehr"
	laufende_zombies = anzahl
	_wellen_spawn_plan = plan.duplicate(true)
	_wellen_spawn_ausstehend = anzahl
	_wellen_spawn_index = 0
	_wellen_spawn_timer = 0.0
	_wellen_spawn_luftabwehr = luftabwehr_modus
	_wellen_spawn_bunker_ziel = $Basis.global_position
	_wellen_spawn_typen.clear()
	_wellen_spawn_zielabstand = _hole_spawn_fluss_abstand()
	var farbprofil := String(get_meta("zombie_farbprofil", "standard"))
	for _index in range(anzahl):
		var zombie_typ: Dictionary = SPIEL_DATEN.farbprofil_anwenden(SPIEL_DATEN.waehle_zombie_typ(aktuelle_welle, _wellenprofil(), randf()), farbprofil)
		_wellen_spawn_typen.append({
			"typ_daten": zombie_typ.duplicate(true),
			"geschwindigkeit": float(plan["geschwindigkeit"]) * float(zombie_typ["tempo_faktor"])
		})
	_melde(tr("Welle %d beginnt: %s") % [aktuelle_welle, tr(String(plan["titel"]))])
	_planung_auffuellen()
	_anzeige_aktualisieren()
	if _wellen_spawn_ausstehend > 0:
		_wellen_spawn_naechstes_intervall_setzen(_einzelnen_wellen_zombie_spawnen())


func _hole_spawn_fluss_abstand() -> float:
	if has_meta("spawn_fluss_abstand"):
		return maxf(float(get_meta("spawn_fluss_abstand")), 20.0)
	return SPIEL_DATEN.spawn_fluss_abstand(aktuelle_welle, _wellenprofil())


func _wellen_spawn_aktualisieren(delta: float) -> void:
	if _wellen_spawn_ausstehend <= 0 or get_tree().paused:
		return
	_wellen_spawn_timer -= delta
	while _wellen_spawn_timer <= 0.0 and _wellen_spawn_ausstehend > 0:
		_wellen_spawn_naechstes_intervall_setzen(_einzelnen_wellen_zombie_spawnen())


func _einzelnen_wellen_zombie_spawnen() -> float:
	if _wellen_spawn_ausstehend <= 0:
		return 0.0
	var spawn_daten: Dictionary = _wellen_spawn_typen[_wellen_spawn_index]
	var zombie: Node2D = ZOMBIE_SZENE.instantiate()
	var zombie_typ: Dictionary = spawn_daten.get("typ_daten", {})
	var zombie_geschwindigkeit: float = float(spawn_daten.get("geschwindigkeit", float(_wellen_spawn_plan["geschwindigkeit"])))
	var route: Array[Vector2] = []
	if _wellen_spawn_luftabwehr:
		zombie.global_position = _luftspawn_position(_wellen_spawn_index)
		route = [zombie.global_position, _luftziel_position(zombie.global_position, _wellen_spawn_bunker_ziel)]
	else:
		zombie.global_position = spawn_punkt.global_position
		route = _wegpunkte_als_array()
	var stufen := _route_stufen
	var schwimmt := false
	if bool(zombie_typ.get("schwimmer", false)) and not _wellen_spawn_luftabwehr:
		var einstieg := _schwimm_einstieg(route)
		if not einstieg.is_empty():
			var index: int = einstieg["index"]
			zombie.global_position = einstieg["start"]
			route = route.slice(index)
			route.insert(0, einstieg["start"])
			stufen = _route_stufen.slice(index)
			stufen.insert(0, _route_stufen[index] - 0.5)
			schwimmt = true
			_schwimm_land = einstieg["land"]
	zombie.richte_ein(route, zombie_geschwindigkeit, float(_wellen_spawn_plan["leben"]) * float(zombie_typ["leben_faktor"]), zombie_typ)
	if schwimmt:
		zombie.starte_schwimmstrecke(_schwimm_land)
	if not _wellen_spawn_luftabwehr and route.size() == stufen.size():
		zombie.wegpunkt_stufen = stufen
	zombie.zombie_beseitigt.connect(_bei_zombie_beseitigt)
	zombie_ebene.add_child(zombie)
	_wellen_spawn_index += 1
	_wellen_spawn_ausstehend -= 1
	return zombie_geschwindigkeit


## Swimmers (map 4) start in open water beside the first half of the road and swim to it.
## Returns {index, start} or {} if no water spot was found (then they walk like everyone else).
func _schwimm_einstieg(route: Array[Vector2]) -> Dictionary:
	if route.size() < 8:
		return {}
	var land: Array = []
	var details := get_node_or_null("Umweltdetails")
	if details != null:
		for teil in details.get_children():
			if teil is Polygon2D:
				land.append((teil as Polygon2D).global_transform * (teil as Polygon2D).polygon)
	var boden: ColorRect = $Hintergrund
	var feld := Rect2(boden.position, boden.size).grow(-40.0)
	for versuch in range(30):
		var index := randi_range(int(route.size() * 0.12), int(route.size() * 0.55))
		var richtung: Vector2 = route[mini(index + 1, route.size() - 1)] - route[maxi(index - 1, 0)]
		var seite := 1.0 if randf() < 0.5 else -1.0
		var start: Vector2 = route[index] + richtung.normalized().orthogonal() * seite * randf_range(110.0, 160.0)
		if not feld.has_point(start):
			continue
		# Start and the first stretch must be water; from the shore they walk (see zombie.gd).
		var nass := true
		for k in range(3):
			var probe := start.lerp(route[index], float(k) / 6.0)
			for umriss: PackedVector2Array in land:
				if Geometry2D.is_point_in_polygon(probe, umriss):
					nass = false
					break
			if not nass:
				break
		if nass:
			return {"index": index, "start": start, "land": land}
	return {}


func _wellen_spawn_naechstes_intervall_setzen(letzte_geschwindigkeit: float) -> void:
	if _wellen_spawn_ausstehend <= 0:
		_wellen_spawn_timer = 0.0
		return
	var naechste_daten: Dictionary = _wellen_spawn_typen[_wellen_spawn_index]
	var naechste_geschwindigkeit: float = float(naechste_daten.get("geschwindigkeit", letzte_geschwindigkeit))
	var referenz_geschwindigkeit: float = maxf(letzte_geschwindigkeit, naechste_geschwindigkeit)
	_wellen_spawn_timer = maxf(_wellen_spawn_zielabstand / maxf(referenz_geschwindigkeit, 1.0), 0.04)


func _wegpunkte_als_array() -> Array[Vector2]:
	if not _route_glatt.is_empty():
		return _route_glatt.duplicate()
	return _wegpunkte_roh()


## The road as the maps define it: straight pieces with corners.
## Road lines and zombie route become smooth curves through the same points.
func _strassen_glaetten() -> void:
	_gelaende_einrichten()
	for linie: Line2D in [strasse_schatten, strasse, strasse_kern, strasse_glanz]:
		linie.points = STRASSEN_KURVE.glaetten(linie.points)["punkte"]
		linie.joint_mode = Line2D.LINE_JOINT_ROUND
		linie.begin_cap_mode = Line2D.LINE_CAP_ROUND
		linie.end_cap_mode = Line2D.LINE_CAP_ROUND
	_strassen_material_setzen()
	var kurve: Dictionary = STRASSEN_KURVE.glaetten(PackedVector2Array(_wegpunkte_roh()))
	_route_glatt.assign(Array(kurve["punkte"]))
	_route_stufen = kurve["stufen"]
	if not $Basis.has_node("Optik"):
		var bunker := BUNKER_OPTIK.new()
		bunker.name = "Optik"
		$Basis.add_child(bunker)
	var bunker_optik: Node2D = $Basis.get_node("Optik")
	if _route_glatt.size() >= 2:
		# Where the last stretch of road comes from, seen from the bunker.
		var basis_ort: Vector2 = $Basis.global_position
		var herkunft := _route_glatt[_route_glatt.size() - 1]
		for k in range(_route_glatt.size() - 1, -1, -1):
			herkunft = _route_glatt[k]
			if herkunft.distance_to(basis_ort) > 60.0:
				break
		bunker_optik.eingang = (herkunft - basis_ort).angle() - $Basis.global_rotation
	_gelaende_und_strasse_backen()


## The ground and road shaders never change, but cost most of the frame on laptop
## GPUs. They are drawn once into two pictures (two, because level 4 puts its
## islands between ground and road).
func _gelaende_und_strasse_backen() -> void:
	_backen_geplant = false
	EINMAL_ZEICHNEN.entfernen(_gebacken_boden)
	EINMAL_ZEICHNEN.entfernen(_gebacken_strasse)
	_gebacken_boden = null
	_gebacken_strasse = null
	if not EINMAL_ZEICHNEN.moeglich():
		return
	var hintergrund: ColorRect = $Hintergrund
	var boden_bereich := Rect2(hintergrund.position, hintergrund.size)
	var zoom := spielkamera.zoom.x
	_gebacken_boden = EINMAL_ZEICHNEN.backen([hintergrund], boden_bereich,
			EINMAL_ZEICHNEN.massstab_fuer(get_viewport(), zoom, boden_bereich), "BodenBild")
	var linien := [strasse_schatten, strasse, strasse_kern]
	var strassen_bereich := EINMAL_ZEICHNEN.linien_bereich(linien)
	if strassen_bereich.has_area():
		_gebacken_strasse = EINMAL_ZEICHNEN.backen(linien, strassen_bereich,
				EINMAL_ZEICHNEN.massstab_fuer(get_viewport(), zoom, strassen_bereich), "StrassenBild")


## Dirt-road shader (ruts, gravel, frayed edges) on the road surface and its verge.
## The shader needs UVs across the line, which Line2D only makes in a texture mode.
func _strassen_material_setzen() -> void:
	var bild := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	bild.fill(Color.WHITE)
	var weiss := ImageTexture.create_from_image(bild)
	# The pale grey halo read as a stray shadow: now a faint darker-grass fringe with the same frayed edge.
	var halo := strasse_schatten.default_color
	strasse_schatten.default_color = Color(0.20, 0.30, 0.14, halo.a * 0.55)
	for eintrag in [[strasse_schatten, 0.0], [strasse, 0.0], [strasse_kern, 1.0]]:
		var linie: Line2D = eintrag[0]
		var material := ShaderMaterial.new()
		material.shader = STRASSEN_SHADER
		material.set_shader_parameter("spuren", eintrag[1])
		material.set_shader_parameter("breite", linie.width)
		linie.texture = weiss
		linie.texture_mode = Line2D.LINE_TEXTURE_TILE
		linie.material = material
	# The thin highlight line ended halfway along the road; the ruts replace it.
	strasse_glanz.visible = false


## Terrain shader on the background; the level scripts have set its base colour by now.
func _gelaende_einrichten() -> void:
	var hintergrund: ColorRect = $Hintergrund
	var material := ShaderMaterial.new()
	material.shader = GELAENDE_SHADER
	var basis := hintergrund.color
	match _wellenprofil():
		"insel":
			material.set_shader_parameter("art", 1)
		"luftabwehr":
			material.set_shader_parameter("art", 2)
			material.set_shader_parameter("flecken_farbe", basis.lerp(Color(0.62, 0.70, 0.62), 0.5))
		_:
			material.set_shader_parameter("art", 0)
			material.set_shader_parameter("flecken_farbe", basis.lerp(Color(0.50, 0.62, 0.40), 0.45).darkened(0.04))
	hintergrund.material = material
	# The old light grid stripes only looked like stray shadows on the textured ground.
	for streifen in ["RasterVertikalA", "RasterVertikalB", "RasterHorizontal"]:
		get_node(streifen).visible = false


func _wegpunkte_roh() -> Array[Vector2]:
	var punkte: Array[Vector2] = []
	var meta_punkte = get_meta("wegpunkte_array", [])
	if meta_punkte is Array and not meta_punkte.is_empty():
		for punkt in meta_punkte:
			punkte.append(Vector2(punkt))
		return punkte
	for punkt: Marker2D in wegpunkte_knoten.get_children():
		punkte.append(punkt.global_position)
	return punkte


func _bei_zombie_beseitigt(basis_getroffen: bool, belohnung: int = 0, daten: Dictionary = {}) -> void:
	laufende_zombies = max(laufende_zombies - 1, 0)
	var typ_name_beseitigt: String = String(daten.get("typ_name", ""))
	if basis_getroffen:
		var basis_schaden: int = max(int(daten.get("basis_schaden", 1)), 1)
		if bool(get_meta("debug_luftmarkierung", false)):
			print("LUFT_DEBUG Treffer ", typ_name_beseitigt, " bei ", daten.get("position", Vector2.ZERO))
		basisleben -= basis_schaden
		_melde((tr("Brandläufer durchgebrochen. Bunker erleidet %d Schaden.") % basis_schaden) if typ_name_beseitigt == "Brandläufer" else (tr("Bunker getroffen: -%d.") % basis_schaden))
	else:
		vorrate += belohnung
		_verarbeite_zombie_drop(daten)
	if laufende_zombies == 0 and basisleben > 0:
		_wellenboni_nach_welle_abbauen()
		_melde(tr("Welle %d abgewehrt.") % aktuelle_welle)
	_basis_darstellung_aktualisieren()
	_anzeige_aktualisieren()
	if basisleben <= 0:
		_spiel_verloren_anzeigen(tr("Die Stellung wurde überrannt."))


func _wellenzustand_pruefen(delta: float) -> void:
	if _spiel_verloren:
		return
	if laufende_zombies <= 0:
		_wellenleerlauf_zeit = 0.0
		return
	if zombie_ebene.get_child_count() == 0 and _wellen_spawn_ausstehend <= 0:
		laufende_zombies = 0
		_wellenleerlauf_zeit = 0.0
		# Fix 2026-12-09: a wave that ends here also counts down the wave bonuses.
		_wellenboni_nach_welle_abbauen()
		_melde(tr("Welle %d abgewehrt.") % aktuelle_welle)
		_anzeige_aktualisieren()
		return
	if _wellen_spawn_ausstehend > 0:
		_wellenleerlauf_zeit = 0.0
		return
	var sichtbereich := (_luft_sichtraum_welt() if _wellenprofil() == "luftabwehr" else _sichtbereich_welt()).grow(220.0)
	var sichtbare_aktive := 0
	for zombie in zombie_ebene.get_children():
		if zombie != null and is_instance_valid(zombie) and sichtbereich.has_point(zombie.global_position):
			sichtbare_aktive += 1
	_wellenleerlauf_zeit = _wellenleerlauf_zeit + delta if sichtbare_aktive == 0 else 0.0
	if _wellenleerlauf_zeit > 2.0:
		for zombie in zombie_ebene.get_children():
			if zombie != null and is_instance_valid(zombie):
				zombie.queue_free()
		laufende_zombies = 0
		_wellenleerlauf_zeit = 0.0
		_wellenboni_nach_welle_abbauen()
		_melde(tr("Hängende Welle bereinigt."))
		_anzeige_aktualisieren()


func _auto_welle_pruefen() -> void:
	if not _auto_wellen_aktiv:
		_auto_welle_geplant = false
		return
	if _auto_welle_geplant or not _auto_welle_moeglich():
		return
	_auto_welle_geplant = true
	call_deferred("_starte_auto_welle")


func _auto_welle_moeglich() -> bool:
	return not _spiel_verloren and not _systemmenue_offen and not _abrissdialog_offen and basisleben > 0 and laufende_zombies <= 0


func _starte_auto_welle() -> void:
	_auto_welle_geplant = false
	if _auto_wellen_aktiv and _auto_welle_moeglich():
		starte_welle()


# --- Air defence -------------------------------------------------------------

func _luftspawn_position(index: int) -> Vector2:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = int(Time.get_ticks_usec()) + index * 971
	var spawn_radius: float = float(get_meta("luftspawn_radius", 0.0))
	if spawn_radius > 0.0:
		var winkel: float = zufall.randf_range(0.0, TAU)
		var radius_jitter: float = zufall.randf_range(-28.0, 28.0)
		return $Basis.global_position + Vector2.RIGHT.rotated(winkel) * (spawn_radius + radius_jitter)
	var sichtbereich := _luft_sichtraum_welt()
	var links := sichtbereich.position.x
	var oben := sichtbereich.position.y
	var rechts := sichtbereich.end.x
	var unten := sichtbereich.end.y
	var randkante: int = zufall.randi_range(0, 3)
	var randx: float = zufall.randf_range(links - 160.0, rechts + 160.0)
	var randy: float = zufall.randf_range(oben - 160.0, unten + 160.0)
	match randkante:
		0:
			return Vector2(randx, oben - 180.0)
		1:
			return Vector2(rechts + 180.0, randy)
		2:
			return Vector2(randx, unten + 180.0)
	return Vector2(links - 180.0, randy)


func _luftziel_position(spawn_position: Vector2, bunker_position: Vector2) -> Vector2:
	var radius: float = float(get_meta("luftziel_radius", 0.0))
	if radius <= 0.0:
		return bunker_position
	var richtung: Vector2 = bunker_position.direction_to(spawn_position)
	if richtung.length_squared() <= 0.001:
		return bunker_position
	return bunker_position + richtung.normalized() * radius


func _luft_sichtraum_welt() -> Rect2:
	var sicht := get_viewport_rect().size
	var frei := Rect2(Vector2(24.0, HUD_OBEN), Vector2(maxf(sicht.x - HUD_RECHTS - 24.0, 320.0), maxf(sicht.y - HUD_OBEN - HUD_UNTEN, 220.0)))
	var inverse_transform := get_viewport().get_canvas_transform().affine_inverse()
	var oben_links: Vector2 = inverse_transform * frei.position
	var unten_rechts: Vector2 = inverse_transform * frei.end
	return Rect2(oben_links, unten_rechts - oben_links)


func _sichtbereich_welt() -> Rect2:
	var bildschirm := get_viewport_rect()
	var inverse_transform := get_viewport().get_canvas_transform().affine_inverse()
	var oben_links: Vector2 = inverse_transform * bildschirm.position
	var unten_rechts: Vector2 = inverse_transform * bildschirm.end
	return Rect2(oben_links, unten_rechts - oben_links)


func _debug_luftoverlay_aktualisieren() -> void:
	if not bool(get_meta("debug_luftmarkierung", false)):
		if not _debug_overlay_marker.is_empty():
			for marker in _debug_overlay_marker.values():
				if marker != null and is_instance_valid(marker):
					marker.queue_free()
			_debug_overlay_marker.clear()
		return
	var aktive_ids: Dictionary = {}
	var canvas_transform := get_viewport().get_canvas_transform()
	for zombie in zombie_ebene.get_children():
		if zombie == null or not is_instance_valid(zombie):
			continue
		var schluessel: int = zombie.get_instance_id()
		aktive_ids[schluessel] = true
		var marker = _debug_overlay_marker.get(schluessel, null)
		if marker == null or not is_instance_valid(marker):
			marker = _debug_overlay_marker_erstellen()
			_debug_overlay_marker[schluessel] = marker
		marker.position = canvas_transform * zombie.global_position + Vector2(-14, -14)
		marker.visible = true
	for schluessel in _debug_overlay_marker.keys():
		if aktive_ids.has(schluessel):
			continue
		var alter_marker = _debug_overlay_marker[schluessel]
		if alter_marker != null and is_instance_valid(alter_marker):
			alter_marker.queue_free()
		_debug_overlay_marker.erase(schluessel)


func _debug_overlay_marker_erstellen() -> Label:
	var marker := Label.new()
	marker.text = "+"
	marker.size = Vector2(28, 28)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_theme_font_size_override("font_size", 28)
	marker.add_theme_color_override("font_color", Color(1.0, 0.12, 0.82, 1.0))
	marker.add_theme_constant_override("outline_size", 4)
	debug_overlay.add_child(marker)
	return marker


# --- Drops and bonuses -------------------------------------------------------

func _verarbeite_zombie_drop(daten: Dictionary) -> void:
	var drop_vorrat_chance: float = float(get_meta("drop_vorrat_chance", 0.0))
	var drop_basis_chance: float = float(get_meta("drop_basis_chance", 0.0))
	var drop_reichweite_chance: float = float(get_meta("drop_reichweite_chance", 0.0))
	var drop_krit_chance: float = float(get_meta("drop_krit_chance", 0.0))
	var drop_frost_chance: float = float(get_meta("drop_frost_chance", 0.0))
	if drop_vorrat_chance <= 0.0 and drop_basis_chance <= 0.0 and drop_reichweite_chance <= 0.0 and drop_krit_chance <= 0.0 and drop_frost_chance <= 0.0:
		return
	var position := Vector2(daten.get("position", Vector2.ZERO))
	var wurf := randf()
	if drop_basis_chance > 0.0 and wurf < drop_basis_chance:
		_spawn_drop_objekt(position, "basis", 1)
		return
	wurf -= drop_basis_chance
	if _bonus_reichweite_wellen <= 0 and drop_reichweite_chance > 0.0 and wurf < drop_reichweite_chance:
		_spawn_drop_objekt(position, "reichweite", 2)
		return
	wurf -= drop_reichweite_chance
	if _bonus_krit_wellen <= 0 and drop_krit_chance > 0.0 and wurf < drop_krit_chance:
		_spawn_drop_objekt(position, "krit", 1)
		return
	wurf -= drop_krit_chance
	if drop_frost_chance > 0.0 and wurf < drop_frost_chance:
		_spawn_drop_objekt(position, "frost", 1)
		return
	wurf -= drop_frost_chance
	if drop_vorrat_chance > 0.0 and wurf < drop_vorrat_chance:
		_spawn_drop_objekt(position, "vorrat", randi_range(6, 10))


func _spawn_drop_objekt(position: Vector2, art: String, wert: int) -> void:
	var drop = DROP_OBJEKT_SZENE.instantiate()
	drop.global_position = position + Vector2(randf_range(-10.0, 10.0), randf_range(-8.0, 8.0))
	drop.richte_ein(art, wert)
	drop.eingesammelt.connect(_on_drop_eingesammelt)
	add_child(drop)
	if _auto_drops_aktiv:
		drop.call_deferred("einsammeln")


func _on_drop_eingesammelt(art: String, wert: int, _position: Vector2) -> void:
	# Fix 2026-12-09: bonuses count down when a wave ends. Picked up during a wave, the running
	# wave does not count, otherwise "for the next wave" would already end with this one.
	var bonus_wellen := wert + 1 if laufende_zombies > 0 else wert
	match art:
		"basis":
			if basisleben < BASIS_MAX:
				basisleben = min(basisleben + wert, BASIS_MAX)
				_melde(tr("Sanitätskiste aufgenommen. +%d Bunker.") % wert)
				_basis_darstellung_aktualisieren()
			else:
				vorrate += 5
				_melde(tr("Sanitätskiste umgewandelt. +5 Vorräte."))
		"reichweite":
			_bonus_reichweite_wellen = max(_bonus_reichweite_wellen, bonus_wellen)
			_melde(tr("Signalboje geborgen. +Reichweite für %d Wellen.") % wert)
			_wende_turm_boni_an()
		"krit":
			_bonus_krit_wellen = max(_bonus_krit_wellen, bonus_wellen)
			_melde(tr("Zielrechner geborgen. Mehr Krit-Chance für die nächste Welle."))
			_wende_turm_boni_an()
		"frost":
			_melde(tr("EMP-Zünder geborgen. Alle Zombies kurz verlangsamt."))
			_verlangsame_aktive_zombies(0.54, 2.4)
		_:
			vorrate += wert
			# Flotsam only exists on the island map; elsewhere it is a supply crate.
			var text := "Treibgut geborgen. +%d Vorräte." if _wellenprofil() == "insel" else "Vorratskiste geborgen. +%d Vorräte."
			_melde(tr(text) % wert)
	_anzeige_aktualisieren()


func _wende_turm_boni_an() -> void:
	var reichweite_wert := _bonus_reichweite_wert if _bonus_reichweite_wellen > 0 else 0.0
	var krit_wert := _bonus_krit_wert if _bonus_krit_wellen > 0 else 0.0
	for turm in turm_ebene.get_children():
		if _turm_gueltig(turm):
			turm.setze_tempo_boni(reichweite_wert, krit_wert)
	_buffanzeige_aktualisieren()
	_bauvorschau.queue_redraw()


func _verlangsame_aktive_zombies(faktor: float, dauer: float) -> void:
	for zombie in zombie_ebene.get_children():
		if zombie != null and is_instance_valid(zombie) and zombie.has_method("verlangsame"):
			zombie.verlangsame(faktor, dauer)


func _wellenboni_nach_welle_abbauen() -> void:
	if _bonus_reichweite_wellen > 0:
		_bonus_reichweite_wellen -= 1
	if _bonus_krit_wellen > 0:
		_bonus_krit_wellen -= 1
	_wende_turm_boni_an()


# --- Admin and performance --------------------------------------------------

func _admin_panel_umschalten() -> void:
	if _systemmenue_offen or _spiel_verloren:
		return
	hud.setze_admin_sichtbar(not hud.admin_sichtbar())
	_melde(tr("Admin-Menü %s.") % (tr("geöffnet") if hud.admin_sichtbar() else tr("geschlossen")))


func _bei_admin_vorraete() -> void:
	vorrate += 100
	_melde(tr("Admin: 100 Vorräte hinzugefügt."))
	_anzeige_aktualisieren()


func _bei_admin_basis() -> void:
	basisleben = min(basisleben + 5, BASIS_MAX)
	_melde(tr("Admin: Bunker repariert."))
	_basis_darstellung_aktualisieren()
	_anzeige_aktualisieren()


func _auto_wellen_setzen(aktiv: bool) -> void:
	_auto_wellen_aktiv = aktiv
	_melde(tr("Auto-Wellen %s.") % (tr("aktiv") if aktiv else tr("deaktiviert")))
	_admin_info_aktualisieren()
	_auto_welle_pruefen()


func _auto_drops_setzen(aktiv: bool) -> void:
	_auto_drops_aktiv = aktiv
	_melde(tr("Auto-Drops %s.") % (tr("aktiv") if aktiv else tr("deaktiviert")))
	_admin_info_aktualisieren()
	if _auto_drops_aktiv:
		for drop in get_tree().get_nodes_in_group("drops"):
			if drop != null and is_instance_valid(drop):
				drop.call_deferred("einsammeln")


func _runde_setzen(zielrunde: int) -> void:
	if laufende_zombies > 0 or _wellen_spawn_ausstehend > 0:
		_melde(tr("Runde kann nur zwischen Wellen gesetzt werden."))
		return
	zielrunde = maxi(1, zielrunde)
	aktuelle_welle = zielrunde - 1
	geplante_wellen.clear()
	for index in range(3):
		geplante_wellen.append(SPIEL_DATEN.zufallswelle(zielrunde + index, _wellenprofil()))
	_melde(tr("Nächste Welle auf Runde %d gesetzt.") % zielrunde)
	_anzeige_aktualisieren()


func _leistungsanzeige_aktualisieren(delta: float) -> void:
	_perf_log_sperre = maxf(_perf_log_sperre - delta, 0.0)
	_leistungs_update_zeit += delta
	if _leistungs_update_zeit < 0.2:
		return
	_leistungs_update_zeit = 0.0
	var fps := int(Performance.get_monitor(Performance.TIME_FPS))
	var frame_ms := 1000.0 / float(fps) if fps > 0 else 0.0
	var zombie_anzahl := _aktive_knoten_in_gruppe("zombies")
	var projektil_anzahl := _aktive_knoten_in_gruppe("projektile")
	var drop_anzahl := _aktive_knoten_in_gruppe("drops")
	var popup_anzahl := _aktive_knoten_in_gruppe("schaden_popups")
	var treffer_anzahl := _aktive_knoten_in_gruppe("treffer_effekte")
	var turm_anzahl := turm_ebene.get_child_count()
	_perf_max_zombies_welle = max(_perf_max_zombies_welle, zombie_anzahl)
	_perf_max_projektile_welle = max(_perf_max_projektile_welle, projektil_anzahl)
	_perf_max_drops_welle = max(_perf_max_drops_welle, drop_anzahl)
	if hud.admin_sichtbar():
		hud.zeige_leistung(tr("FPS %d · %.1f ms\nZombies %d · Türme %d\nProjektile %d · Drops %d\nPopups %d · Treffer %d\nOffene Spawns %d") % [fps, frame_ms, zombie_anzahl, turm_anzahl, projektil_anzahl, drop_anzahl, popup_anzahl, treffer_anzahl, _wellen_spawn_ausstehend])
	if frame_ms >= _perf_log_schwellwert_ms and _perf_log_sperre <= 0.0:
		_perf_log_sperre = 1.5
		_perf_log_schreiben(frame_ms, fps, zombie_anzahl, turm_anzahl, projektil_anzahl, drop_anzahl, popup_anzahl, treffer_anzahl)


func _aktive_knoten_in_gruppe(gruppe: StringName) -> int:
	var anzahl := 0
	for knoten in get_tree().get_nodes_in_group(gruppe):
		if knoten != null and is_instance_valid(knoten) and not knoten.is_queued_for_deletion():
			anzahl += 1
	return anzahl


func _perf_log_initialisieren() -> void:
	var datei := _perf_log_oeffnen()
	if datei == null:
		return
	datei.seek_end()
	datei.store_line("==== Sitzung %s | Level %s ====" % [Time.get_datetime_string_from_system(), _hole_level_name()])
	datei.close()


func _perf_log_schreiben(frame_ms: float, fps: int, zombie_anzahl: int, turm_anzahl: int, projektil_anzahl: int, drop_anzahl: int, popup_anzahl: int, treffer_anzahl: int) -> void:
	var datei := _perf_log_oeffnen()
	if datei == null:
		return
	datei.seek_end()
	datei.store_line("[%s] Welle %d | %.1f ms | FPS %d | laufend %d | Zombies %d | Türme %d | Projektile %d | Drops %d | Popups %d | Treffer %d | maxZ %d | maxP %d | maxD %d" % [
		Time.get_time_string_from_system(), aktuelle_welle, frame_ms, fps, laufende_zombies,
		zombie_anzahl, turm_anzahl, projektil_anzahl, drop_anzahl, popup_anzahl, treffer_anzahl,
		_perf_max_zombies_welle, _perf_max_projektile_welle, _perf_max_drops_welle
	])
	datei.close()


func _perf_log_oeffnen() -> FileAccess:
	if _perf_log_pfad == "":
		return null
	if FileAccess.file_exists(_perf_log_pfad):
		return FileAccess.open(_perf_log_pfad, FileAccess.READ_WRITE)
	return FileAccess.open(_perf_log_pfad, FileAccess.WRITE_READ)


# --- Menus, pause and game over ----------------------------------------------

func _bei_abbrechen() -> void:
	if _abrissdialog_offen:
		_abrissdialog_schliessen()
	elif _systemmenue_offen:
		_fortsetzen()
	elif _spiel_verloren:
		return
	elif _turm_gueltig(ausgewaehlter_turm):
		_auswahl_aufheben()
	else:
		_systemmenue_oeffnen()


func _systemmenue_umschalten() -> void:
	if _spiel_verloren or _abrissdialog_offen:
		return
	if _systemmenue_offen:
		_fortsetzen()
	else:
		_systemmenue_oeffnen()


func _systemmenue_oeffnen() -> void:
	if _spiel_verloren:
		return
	_systemmenue_offen = true
	hud.zeige_systemmenue(true)
	_melde(tr("Einsatzmenü geöffnet."))
	get_tree().paused = true


func _systemmenue_schliessen() -> void:
	_systemmenue_offen = false
	hud.zeige_systemmenue(false)
	if not _spiel_verloren and not _abrissdialog_offen:
		get_tree().paused = false


func _fortsetzen() -> void:
	_systemmenue_schliessen()
	_melde(tr("Einsatz fortgesetzt."))
	_auto_welle_pruefen()


func _spiel_verloren_anzeigen(text: String) -> void:
	if _spiel_verloren:
		return
	var rangliste: Array = AUDIO_EINSTELLUNGEN.hole_rangliste_fuer_karte(_hole_level_name())
	var alter_bestwert := int(rangliste[0]) if not rangliste.is_empty() else 0
	_spiel_verloren = true
	_systemmenue_schliessen()
	_fortschritt_sichern()
	laufende_zombies = 0
	var bestwert_text := tr("Neuer Bestwert auf dieser Karte!") if aktuelle_welle > alter_bestwert else tr("Bestwert auf dieser Karte: Welle %d.") % alter_bestwert
	hud.zeige_gameover(tr("Stellung verloren"), tr("%s\nErreicht: Welle %d. %s") % [text, aktuelle_welle, bestwert_text])
	_melde(tr("Spiel verloren."))
	get_tree().paused = true


func _fortschritt_sichern() -> void:
	if _rang_gespeichert:
		return
	_rang_gespeichert = true
	AUDIO_EINSTELLUNGEN.fuege_rang_hinzu_fuer_karte(_hole_level_name(), aktuelle_welle)


func _neustart() -> void:
	_fortschritt_sichern()
	get_tree().paused = false
	get_tree().reload_current_scene()


func _zum_hauptmenue() -> void:
	_fortschritt_sichern()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://szenen/hauptmenue.tscn")


func _beenden() -> void:
	_fortschritt_sichern()
	get_tree().paused = false
	get_tree().quit()


# --- Level metadata ---------------------------------------------------------

func _hole_level_name() -> String:
	return String(get_meta("level_name", "Einsatzraum 1"))


func _hole_verfuegbare_turmtypen() -> Array[String]:
	var ergebnis: Array[String] = []
	var quelle = get_meta("verfuegbare_turmtypen", SPIEL_DATEN.STANDARD_TURMTYPEN)
	if quelle is Array:
		for eintrag in quelle:
			if TURM_DATEN.has(String(eintrag)):
				ergebnis.append(String(eintrag))
	if ergebnis.is_empty():
		return SPIEL_DATEN.STANDARD_TURMTYPEN.duplicate()
	return ergebnis


## 2026-12-09: the 32 s music loop takes a few seconds to synthesize, so it is built on a worker
## thread and starts when ready instead of freezing the start of the map.
func _musik_laden(profil: String) -> void:
	# Effect sounds first (they are needed within seconds), then the music, in one worker task.
	var klangprofil := String(get_meta("waffenklangprofil", "standard"))
	var effekte_fehlen := not KLANG.effekte_bereit(klangprofil)
	if KLANG.musik_bereit(profil) and not effekte_fehlen:
		_musik_starten(profil)
		return
	if _musik_in_arbeit == profil:
		return
	_musik_in_arbeit = profil
	var musik_fehlt := not KLANG.musik_bereit(profil)
	_musik_aufgabe = WorkerThreadPool.add_task(func() -> void:
		if effekte_fehlen:
			KLANG.merke_effekte.call_deferred(KLANG.erzeuge_effekte(klangprofil))
		var stream: AudioStreamWAV = KLANG.erzeuge_musik(profil) if musik_fehlt else null
		_musik_fertig.call_deferred(profil, stream)
	)


func _musik_fertig(profil: String, stream: AudioStreamWAV) -> void:
	_musik_aufgabe_abschliessen()
	if stream != null:
		KLANG.merke_musik(profil, stream)
	_musik_in_arbeit = ""
	_musik_starten(profil)


## Every WorkerThreadPool task has to be collected, otherwise Godot crashes on exit.
func _musik_aufgabe_abschliessen() -> void:
	if _musik_aufgabe >= 0:
		WorkerThreadPool.wait_for_task_completion(_musik_aufgabe)
		_musik_aufgabe = -1


func _exit_tree() -> void:
	_musik_aufgabe_abschliessen()


func _musik_starten(profil: String) -> void:
	if not is_inside_tree() or String(get_meta("musikprofil", "standard")) != profil:
		return
	musikspieler.stream = KLANG.musik(profil)
	musikspieler.volume_db = AUDIO_EINSTELLUNGEN.musik_db(-17.0)
	musikspieler.bus = &"Master"
	if musikspieler.playing:
		musikspieler.stop()
	if AUDIO_EINSTELLUNGEN.musik_aktiv():
		musikspieler.play()


func anwenden_level_meta() -> void:
	if not has_meta("level_name"):
		set_meta("level_name", "Einsatzraum 1")
	if not has_meta("musikprofil"):
		set_meta("musikprofil", "standard")
	if _hole_level_name() == "Einsatzraum 1":
		for eintrag in [["drop_vorrat_chance", 0.05], ["drop_basis_chance", 0.03], ["drop_reichweite_chance", 0.015], ["drop_krit_chance", 0.015], ["drop_frost_chance", 0.015]]:
			if not has_meta(eintrag[0]):
				set_meta(eintrag[0], eintrag[1])
	_verfuegbare_turmtypen = _hole_verfuegbare_turmtypen()
	if not _verfuegbare_turmtypen.has(aktiver_turm_typ):
		aktiver_turm_typ = _verfuegbare_turmtypen[0]
	var kamera_position = get_meta("kamera_position", _kamera_standard_position)
	spielkamera.position = kamera_position if kamera_position is Vector2 else _kamera_standard_position
	var kamera_zoom = get_meta("kamera_zoom", _kamera_standard_zoom)
	spielkamera.zoom = kamera_zoom if kamera_zoom is Vector2 else _kamera_standard_zoom
	_musik_laden(String(get_meta("musikprofil", "standard")))
	var turmliste: Array = []
	for typ in _verfuegbare_turmtypen:
		var daten := _hole_turmdaten(typ)
		daten["typ"] = typ
		turmliste.append(daten)
	hud.setze_turmtypen(turmliste)
	if aktuelle_welle == 0 and laufende_zombies == 0:
		_wellen_planen()
	_anzeige_aktualisieren()
