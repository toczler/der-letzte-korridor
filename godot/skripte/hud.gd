extends CanvasLayer

# User interface of the battlefield. Shows values and reports input via signals;
# the game logic stays in spielfeld.gd. Also runs while paused, so that
# dialogs and shortcuts (F2, Esc) keep working then.

signal turmtyp_gewaehlt(typ_name: String)
signal welle_angefordert
signal admin_umschalten_angefordert
signal menue_umschalten_angefordert
signal abbrechen_angefordert
signal aufwerten_angefordert
signal abriss_angefordert
signal zielmodus_angefordert
signal spezialisierung_gewaehlt(index: int)
signal abriss_bestaetigt
signal abriss_abgebrochen
signal fortsetzen_angefordert
signal neustart_angefordert
signal hauptmenue_angefordert
signal beenden_angefordert
signal admin_vorraete_angefordert
signal admin_basis_angefordert
signal auto_wellen_geaendert(aktiv: bool)
signal auto_drops_geaendert(aktiv: bool)
signal runde_setzen_angefordert(runde: int)

const TURM_OPTIK := preload("res://skripte/turm_optik.gd")
const GEDIMMT := "#a4b09e"
const BALKEN_FARBEN := [Color(0.80, 0.30, 0.26), Color(0.90, 0.66, 0.26), Color(0.47, 0.68, 0.38)]

@onready var meldung_text: Label = %MeldungText
@onready var debug_text: Label = %DebugText
@onready var debug_overlay: Control = %DebugOverlay
@onready var admin_panel: PanelContainer = %AdminPanel
@onready var auto_wellen_knopf: CheckBox = %AutoWellenKnopf
@onready var auto_drops_knopf: CheckBox = %AutoDropsKnopf
@onready var _vorrat_text: Label = %VorratText
@onready var _basis_text: Label = %BasisText
@onready var _basis_balken: ProgressBar = %BasisBalken
@onready var _wellen_text: Label = %WellenText
@onready var _naechste_welle_text: Label = %NaechsteWelleText
@onready var _buff_text: Label = %BuffText
@onready var _wellen_knopf: Button = %WellenKnopf
@onready var _turm_knopfleiste: VBoxContainer = %TurmKnopfleiste
@onready var _inventar_text: RichTextLabel = %InventarText
@onready var _auswahl_panel: PanelContainer = %Auswahlpanel
@onready var _auswahl_titel: Label = %AuswahlTitel
@onready var _stufe_text: Label = %StufeText
@onready var _auswahl_text: RichTextLabel = %AuswahlText
@onready var _zielmodus_knopf: Button = %ZielmodusKnopf
@onready var _aufwerten_knopf: Button = %AufwertenKnopf
@onready var _abriss_knopf: Button = %AbrissKnopf
@onready var _spezial_titel: Label = %SpezialTitel
@onready var _spezial_knopf_a: Button = %SpezialKnopfA
@onready var _spezial_knopf_b: Button = %SpezialKnopfB
@onready var _admin_info_text: Label = %AdminInfoText
@onready var _admin_leistung_text: Label = %AdminLeistungText
@onready var _runden_eingabe: SpinBox = %RundenEingabe
@onready var _gameover_schleier: ColorRect = %GameoverSchleier
@onready var _gameover_panel: PanelContainer = %GameoverPanel
@onready var _gameover_titel: Label = %GameoverTitel
@onready var _gameover_text: Label = %GameoverText
@onready var _system_schleier: ColorRect = %SystemSchleier
@onready var _system_panel: PanelContainer = %SystemPanel
@onready var _abriss_schleier: ColorRect = %AbrissSchleier
@onready var _abriss_panel: PanelContainer = %AbrissPanel
@onready var _abriss_text: Label = %AbrissText

var _turm_knoepfe: Dictionary = {}
var _turm_reihenfolge: Array[String] = []
var _turm_gruppe := ButtonGroup.new()
var _balken_stile: Array[StyleBoxFlat] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# In the browser the game cannot be quit, only left.
	if OS.has_feature("web"):
		%BeendenKnopf.visible = false
	for knoten in [_gameover_schleier, _gameover_panel, _system_schleier, _system_panel, _abriss_schleier, _abriss_panel, admin_panel, _auswahl_panel, _buff_text, debug_text]:
		knoten.visible = false
	var fuellung := _basis_balken.get_theme_stylebox("fill")
	for farbe in BALKEN_FARBEN:
		var stil: StyleBoxFlat = fuellung.duplicate() if fuellung is StyleBoxFlat else StyleBoxFlat.new()
		stil.bg_color = farbe
		_balken_stile.append(stil)
	_knoepfe_verbinden()
	_fokus_abschalten(self)


func _knoepfe_verbinden() -> void:
	_wellen_knopf.pressed.connect(welle_angefordert.emit)
	%AdminKnopf.pressed.connect(admin_umschalten_angefordert.emit)
	%MenuKnopf.pressed.connect(menue_umschalten_angefordert.emit)
	_zielmodus_knopf.pressed.connect(zielmodus_angefordert.emit)
	_aufwerten_knopf.pressed.connect(aufwerten_angefordert.emit)
	_abriss_knopf.pressed.connect(abriss_angefordert.emit)
	_spezial_knopf_a.pressed.connect(spezialisierung_gewaehlt.emit.bind(0))
	_spezial_knopf_b.pressed.connect(spezialisierung_gewaehlt.emit.bind(1))
	%VorraeteKnopf.pressed.connect(admin_vorraete_angefordert.emit)
	%BasisKnopf.pressed.connect(admin_basis_angefordert.emit)
	auto_wellen_knopf.toggled.connect(auto_wellen_geaendert.emit)
	auto_drops_knopf.toggled.connect(auto_drops_geaendert.emit)
	%RundenSetzenKnopf.pressed.connect(func() -> void: runde_setzen_angefordert.emit(int(round(_runden_eingabe.value))))
	%AbrissAbbrechenKnopf.pressed.connect(abriss_abgebrochen.emit)
	%AbrissBestaetigenKnopf.pressed.connect(abriss_bestaetigt.emit)
	%NeustartKnopf.pressed.connect(neustart_angefordert.emit)
	%HauptmenueKnopf.pressed.connect(hauptmenue_angefordert.emit)
	%FortsetzenKnopf.pressed.connect(fortsetzen_angefordert.emit)
	%SystemNeustartKnopf.pressed.connect(neustart_angefordert.emit)
	%SystemHauptmenueKnopf.pressed.connect(hauptmenue_angefordert.emit)
	%BeendenKnopf.pressed.connect(beenden_angefordert.emit)


# Buttons must not keep keyboard focus, otherwise the space bar triggers
# the last clicked button instead of the next wave.
func _fokus_abschalten(knoten: Node) -> void:
	for kind in knoten.get_children():
		if kind is BaseButton:
			kind.focus_mode = Control.FOCUS_NONE
		_fokus_abschalten(kind)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var taste: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	match taste:
		KEY_F1:
			admin_umschalten_angefordert.emit()
		KEY_F2:
			menue_umschalten_angefordert.emit()
		KEY_ESCAPE:
			abbrechen_angefordert.emit()
		KEY_SPACE:
			welle_angefordert.emit()
		KEY_U:
			aufwerten_angefordert.emit()
		KEY_T:
			zielmodus_angefordert.emit()
		KEY_DELETE:
			abriss_angefordert.emit()
		_:
			var index := taste - KEY_1
			if index < 0 or index >= mini(_turm_reihenfolge.size(), 9):
				return
			turmtyp_gewaehlt.emit(_turm_reihenfolge[index])
	get_viewport().set_input_as_handled()


static func _komma(wert: float, stellen: int) -> String:
	var text := String.num(wert, stellen).pad_decimals(stellen)
	return text.replace(".", ",") if TranslationServer.get_locale().begins_with("de") else text


func maus_ueber_oberflaeche() -> bool:
	return get_viewport().gui_get_hovered_control() != null


func melde(text: String) -> void:
	meldung_text.text = text


func zeige_ressourcen(vorrate: int, basisleben: int, basis_max: int, welle: int) -> void:
	_vorrat_text.text = str(vorrate)
	_basis_text.text = str(basisleben)
	_basis_balken.max_value = basis_max
	_basis_balken.value = clampi(basisleben, 0, basis_max)
	var anteil := float(basisleben) / float(maxi(basis_max, 1))
	var stufe := 2 if anteil > 0.6 else (1 if anteil > 0.3 else 0)
	if not _balken_stile.is_empty():
		_basis_balken.add_theme_stylebox_override("fill", _balken_stile[stufe])
	_wellen_text.text = str(welle)


func zeige_welle(laeuft: bool, verbleibend: int, naechste_nummer: int, naechste_anzahl: int, naechster_titel: String) -> void:
	_wellen_knopf.disabled = laeuft
	_wellen_knopf.text = (tr("Welle läuft · %d") % verbleibend) if laeuft else (tr("Welle %d starten") % naechste_nummer)
	_naechste_welle_text.text = str(naechste_anzahl)
	_naechste_welle_text.tooltip_text = tr("Nächste Welle: %d Gegner (%s)") % [naechste_anzahl, tr(naechster_titel)]


func zeige_buffs(text: String) -> void:
	_buff_text.visible = text != ""
	_buff_text.text = text


func setze_turmtypen(eintraege: Array) -> void:
	for kind in _turm_knopfleiste.get_children():
		kind.queue_free()
	_turm_knoepfe.clear()
	_turm_reihenfolge.clear()
	for index in range(eintraege.size()):
		var eintrag: Dictionary = eintraege[index]
		var typ := String(eintrag["typ"])
		var knopf := Button.new()
		knopf.theme_type_variation = &"TurmKnopf"
		knopf.toggle_mode = true
		knopf.button_group = _turm_gruppe
		knopf.focus_mode = Control.FOCUS_NONE
		knopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
		knopf.custom_minimum_size = Vector2(0, 40)
		knopf.text = "%d   %s" % [index + 1, tr(typ)]
		_turmsymbol_anfuegen(knopf, typ, eintrag)
		knopf.tooltip_text = tr("%s (Taste %d)\n%s") % [tr(typ), index + 1, tr(String(eintrag["beschreibung"]))]
		var kosten := Label.new()
		kosten.theme_type_variation = &"KennungLabel"
		kosten.text = str(int(eintrag["kosten"]))
		kosten.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		kosten.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		kosten.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kosten.set_anchors_preset(Control.PRESET_FULL_RECT)
		kosten.offset_right = -12.0
		knopf.add_child(kosten)
		knopf.pressed.connect(turmtyp_gewaehlt.emit.bind(typ))
		_turm_knopfleiste.add_child(knopf)
		_turm_knoepfe[typ] = {"knopf": knopf, "kosten": int(eintrag["kosten"])}
		_turm_reihenfolge.append(typ)


## 2026-12-09: small drawing of the tower (same look as on the map) in front of its name.
## A transparent placeholder icon keeps the space free; the drawing sits on top of it.
func _turmsymbol_anfuegen(knopf: Button, typ: String, daten: Dictionary) -> void:
	var platz := Image.create(30, 30, false, Image.FORMAT_RGBA8)
	knopf.icon = ImageTexture.create_from_image(platz)
	knopf.add_theme_constant_override("h_separation", 12)
	var symbol := Node2D.new()
	symbol.scale = Vector2.ONE * 0.46
	var farbe: Color = daten.get("farbe", Color(0.3, 0.36, 0.28))
	var lauf_farbe: Color = daten.get("lauf_farbe", Color(0.1, 0.1, 0.1))
	for ebene in ["sockel", "waffe"]:
		var teil: Node2D = TURM_OPTIK.new()
		teil.richte_ein(ebene, typ, farbe, lauf_farbe)
		symbol.add_child(teil)
	knopf.add_child(symbol)
	var stil := knopf.get_theme_stylebox("normal")
	var links := stil.content_margin_left if stil != null and stil.content_margin_left >= 0.0 else 8.0
	var setzen := func() -> void:
		symbol.position = Vector2(links + 15.0, knopf.size.y * 0.5)
	knopf.resized.connect(setzen)
	setzen.call()


func zeige_turmwahl(aktiver_typ: String, vorrate: int, daten: Dictionary) -> void:
	for typ in _turm_knoepfe.keys():
		var knopf: Button = _turm_knoepfe[typ]["knopf"]
		knopf.set_pressed_no_signal(typ == aktiver_typ)
		knopf.modulate = Color.WHITE if vorrate >= int(_turm_knoepfe[typ]["kosten"]) else Color(1, 1, 1, 0.5)
	if daten.is_empty():
		_inventar_text.text = ""
		return
	_inventar_text.text = tr("%s\n[color=%s]Reichweite %.0f · Schaden %.0f\nSchuss alle %s s[/color]") % [
		tr(String(daten.get("beschreibung", ""))),
		GEDIMMT,
		float(daten.get("reichweite", 0.0)),
		float(daten.get("schaden", 0.0)),
		_komma(float(daten.get("feuerrate", 0.0)), 2)
	]


func zeige_auswahl(daten: Dictionary, vorrate: int) -> void:
	_auswahl_panel.visible = not daten.is_empty()
	if daten.is_empty():
		return
	_auswahl_titel.text = tr(String(daten.get("typ", "Turm")))
	_stufe_text.text = tr("Stufe %d/%d") % [int(daten.get("stufe", 1)), int(daten.get("max_stufe", 6))]
	var zeilen: Array[String] = [
		"[table=2]",
		tr("[cell]Schaden   [/cell][cell]%.0f[/cell]") % float(daten.get("schaden", 0.0)),
		tr("[cell]Reichweite   [/cell][cell]%.0f[/cell]") % float(daten.get("reichweite", 0.0)),
		tr("[cell]Krit   [/cell][cell]%.0f %% · ×%s[/cell]") % [float(daten.get("krit_chance", 0.0)) * 100.0, _komma(float(daten.get("krit_schaden_faktor", 1.7)), 2)],
		tr("[cell]Abschüsse   [/cell][cell]%d[/cell]") % int(daten.get("getoetete_zombies", 0)),
		tr("[cell]Gesamtschaden   [/cell][cell]%.0f[/cell]") % float(daten.get("verursachter_schaden", 0.0)),
		"[/table]"
	]
	if String(daten.get("spezialisierung_name", "")) != "":
		zeilen.append(tr("[color=%s]Spezialisierung:[/color] %s") % [GEDIMMT, tr(String(daten["spezialisierung_name"]))])
	_auswahl_text.text = "\n".join(zeilen)
	_zielmodus_knopf.text = tr("Zielmodus: %s") % tr(String(daten.get("zielmodus", "Automatik")))
	if bool(daten.get("kann_aufwerten", false)):
		var kosten := int(daten.get("upgrade_kosten", 0))
		_aufwerten_knopf.text = tr("Aufwerten · %d") % kosten
		_aufwerten_knopf.disabled = vorrate < kosten
	else:
		_aufwerten_knopf.text = tr("Maximalstufe")
		_aufwerten_knopf.disabled = true
	_abriss_knopf.text = tr("Abreißen · +%d") % int(daten.get("rueckbau_vorraete", 0))
	var spezialisierungen: Array = daten.get("spezialisierungen", [])
	var kann_spezialisieren := bool(daten.get("kann_spezialisieren", false))
	_spezial_titel.visible = kann_spezialisieren
	var knoepfe := [_spezial_knopf_a, _spezial_knopf_b]
	for index in range(knoepfe.size()):
		var knopf: Button = knoepfe[index]
		knopf.visible = kann_spezialisieren and index < spezialisierungen.size()
		if index < spezialisierungen.size():
			knopf.text = tr(String(spezialisierungen[index]["daten"]["name"]))
			knopf.tooltip_text = tr(String(spezialisierungen[index]["daten"]["beschreibung"]))


func admin_sichtbar() -> bool:
	return admin_panel.visible


func setze_admin_sichtbar(sichtbar: bool) -> void:
	admin_panel.visible = sichtbar


func zeige_admin_info(text: String) -> void:
	_admin_info_text.text = text


func zeige_leistung(text: String) -> void:
	_admin_leistung_text.text = text


func setze_rundenvorschlag(runde: int) -> void:
	_runden_eingabe.value = runde


func zeige_abriss_dialog(sichtbar: bool, turmtyp: String = "") -> void:
	_abriss_schleier.visible = sichtbar
	_abriss_panel.visible = sichtbar
	if sichtbar:
		_abriss_text.text = tr("Willst du %s wirklich abreißen?") % tr(turmtyp)


func zeige_systemmenue(sichtbar: bool) -> void:
	_system_schleier.visible = sichtbar
	_system_panel.visible = sichtbar


func zeige_gameover(titel: String, text: String) -> void:
	_gameover_titel.text = titel
	_gameover_text.text = text
	_gameover_schleier.visible = true
	_gameover_panel.visible = true
