extends Control

const AUDIO_EINSTELLUNGEN := preload("res://skripte/audio_einstellungen.gd")
const SPRACHE := preload("res://skripte/sprache.gd")
const EINMAL_ZEICHNEN := preload("res://skripte/einmal_zeichnen.gd")
const GEDIMMT := "#a4b09e"
const AKZENT := "#edb854"
const LEVELS := [
	{
		"name": "Einsatzraum 1",
		"kurzname": "Korridor",
		"beschreibung": "Klassischer Korridor mit langem Außenbogen zum Bunker.",
		"szene": "res://szenen/spielfeld.tscn",
		"tuerme": ["MG-Nest", "Scharfschütze", "Granatwerfer"],
		"gegner": "Läufer, Sprinter, Panzer, ab Welle 8 Kolosse",
		"tipps": [
			"MG-Nester halten frühe Wellen günstig.",
			"Scharfschützen räumen Panzer und Kolosse weg.",
			"Granatwerfer nur dort, wo Gruppen wirklich clustern."
		]
	},
	{
		"name": "Einsatzraum 2",
		"kurzname": "Schleife",
		"beschreibung": "Weite Schleife mit Rückbogen, eigener Musik und Flammenwerfer-Unterstützung.",
		"szene": "res://szenen/spielfeld_level2.tscn",
		"tuerme": ["MG-Nest", "Scharfschütze", "Granatwerfer", "Flammenwerfer"],
		"gegner": "Sprinter, Brandläufer, Panzer, ab Welle 8 Kolosse",
		"tipps": [
			"Sprinter und Brandläufer kommen früh: Flammenwerfer an die Schleife.",
			"Brandläufer treiben beim Tod ihre Nachbarn an. Nicht erst kurz vor dem Bunker ausschalten.",
			"Die Straße kreuzt sich vor dem Bunker: dort wirkt Flächenschaden doppelt."
		]
	},
	{
		"name": "Einsatzraum 3",
		"kurzname": "Luftabwehr",
		"beschreibung": "Luftabwehr ohne feste Wege. Flugzombies greifen den Bunker aus zufälligen Richtungen an.",
		"szene": "res://szenen/spielfeld_level3.tscn",
		"tuerme": ["Flakpanzer", "Raketenwerfer", "Abwehrdrohne"],
		"gegner": "Drohnen, Stördrohnen, ab Welle 7 Bomberdrohnen",
		"tipps": [
			"Angriffe kommen von allen Seiten: den Ring um den Bunker gleichmäßig besetzen.",
			"Flakpanzer gegen schnelle Drohnen, Raketenwerfer gegen schwere Bomberdrohnen.",
			"Abwehrdrohnen schließen Lücken zwischen den Sektoren."
		]
	},
	{
		"name": "Einsatzraum 4",
		"kurzname": "Insel",
		"beschreibung": "Inselverteidigung mit Küstenstraße zum Bunker, Küstennebel und seltenen Versorgungsdrops.",
		"szene": "res://szenen/spielfeld_level4.tscn",
		"tuerme": ["MG-Nest", "Scharfschütze", "Granatwerfer", "Flammenwerfer"],
		"gegner": "Läufer, Sprinter, Brandläufer, Panzer, ab Welle 3 Schwimmer, ab Welle 12 Kolosse",
		"tipps": [
			"Küstennebel: alle Türme haben 14 % weniger Reichweite.",
			"Die Wellen sind größer als anderswo. Früh in Flächenschaden investieren.",
			"Schwimmer steigen neben der Straße aus dem Meer: nicht nur den Anfang der Straße besetzen.",
			"Treibgut-Drops bringen Vorräte, also einsammeln."
		]
	}
]

@onready var _level_liste: VBoxContainer = %LevelListe
@onready var _start_knopf: Button = %StartKnopf
@onready var _status_text: Label = %StatusText
@onready var _detail_titel: Label = %DetailTitel
@onready var _detail_text: Label = %DetailText
@onready var _turm_text: RichTextLabel = %TurmText
@onready var _tipp_text: RichTextLabel = %TippText
@onready var _rangliste_text: RichTextLabel = %RanglisteText
@onready var _musik_knopf: CheckButton = %MusikKnopf
@onready var _musik_regler: HSlider = %MusikRegler
@onready var _effekt_knopf: CheckButton = %EffektKnopf
@onready var _effekt_regler: HSlider = %EffektRegler
@onready var _vollbild_knopf: CheckButton = %VollbildKnopf
@onready var _aufloesung_auswahl: OptionButton = %AufloesungAuswahl

var _daten: Dictionary = {}
var _gewaehlt: int = 0
var _level_knoepfe: Array[Button] = []
var _level_gruppe := ButtonGroup.new()
var _laedt: bool = true
# Menu ground drawn once into a picture (see _hintergrund_backen).
var _hintergrund_bild: Sprite2D = null
var _backen_geplant := false


func _ready() -> void:
	SPRACHE.einrichten()
	_hintergrund_einrichten()
	_daten = AUDIO_EINSTELLUNGEN.lade()
	_sprache_zeile_anlegen()
	AUDIO_EINSTELLUNGEN.anwenden_anzeige()
	_aufloesungen_fuellen()
	_levels_fuellen()
	_einstellungen_anzeigen()
	_gewaehlt = clampi(int(_daten.get("letzter_einsatzraum", 0)), 0, LEVELS.size() - 1)
	_level_waehlen(_gewaehlt)
	_start_knopf.pressed.connect(_starten)
	%BeendenKnopf.pressed.connect(get_tree().quit)
	_musik_knopf.toggled.connect(_bei_einstellung.bind("musik_aktiv"))
	_effekt_knopf.toggled.connect(_bei_einstellung.bind("effekte_aktiv"))
	_vollbild_knopf.toggled.connect(_bei_einstellung.bind("vollbild"))
	_musik_regler.value_changed.connect(_bei_einstellung.bind("musik_lautstaerke"))
	_effekt_regler.value_changed.connect(_bei_einstellung.bind("effekt_lautstaerke"))
	_aufloesung_auswahl.item_selected.connect(_bei_einstellung.bind("aufloesung_index"))
	# In the browser there is no window to close and no window size.
	if OS.has_feature("web"):
		%BeendenKnopf.visible = false
		_aufloesung_auswahl.visible = false
	_start_knopf.grab_focus()
	_laedt = false
	_status_text.text = tr("Bereit. Einsatzraum wählen (1–4), Enter startet.")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var taste: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	var index := taste - KEY_1
	if index >= 0 and index < LEVELS.size():
		_level_waehlen(index)
		get_viewport().set_input_as_handled()


func _levels_fuellen() -> void:
	for index in range(LEVELS.size()):
		var level: Dictionary = LEVELS[index]
		var knopf := Button.new()
		knopf.theme_type_variation = &"TurmKnopf"
		knopf.toggle_mode = true
		knopf.button_group = _level_gruppe
		knopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
		knopf.custom_minimum_size = Vector2(0, 46)
		knopf.text = "%d   %s · %s" % [index + 1, tr(String(level["name"])), tr(String(level["kurzname"]))]
		var bestwert := Label.new()
		bestwert.theme_type_variation = &"KennungLabel"
		bestwert.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bestwert.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bestwert.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bestwert.set_anchors_preset(Control.PRESET_FULL_RECT)
		bestwert.offset_right = -14.0
		var rangliste: Array = AUDIO_EINSTELLUNGEN.hole_rangliste_fuer_karte(String(level["name"]))
		var beste := int(rangliste[0]) if not rangliste.is_empty() else 0
		bestwert.text = tr("Bestwert Welle %d") % beste if beste > 0 else tr("noch nicht gespielt")
		knopf.add_child(bestwert)
		knopf.pressed.connect(_level_waehlen.bind(index))
		_level_liste.add_child(knopf)
		_level_knoepfe.append(knopf)


func _level_waehlen(index: int) -> void:
	_gewaehlt = clampi(index, 0, LEVELS.size() - 1)
	_level_knoepfe[_gewaehlt].set_pressed_no_signal(true)
	var level: Dictionary = LEVELS[_gewaehlt]
	_detail_titel.text = "%s · %s" % [tr(String(level["name"])), tr(String(level["kurzname"]))]
	_detail_text.text = tr(String(level["beschreibung"]))
	var turmnamen := PackedStringArray()
	for turm in level["tuerme"]:
		turmnamen.append(tr(String(turm)))
	_turm_text.text = tr("[color=%s]Türme:[/color] %s\n[color=%s]Gegner:[/color] %s") % [GEDIMMT, ", ".join(turmnamen), GEDIMMT, tr(String(level["gegner"]))]
	var tipps: Array[String] = []
	for tipp in level["tipps"]:
		# "•" instead of "▸": the fallback font in the browser has no "▸".
		tipps.append("[color=%s]•[/color] %s" % [AKZENT, tr(String(tipp))])
	_tipp_text.text = "\n".join(tipps)
	var rangliste: Array = AUDIO_EINSTELLUNGEN.hole_rangliste_fuer_karte(String(level["name"]))
	var zeilen: Array[String] = []
	for platz in range(5):
		var welle := int(rangliste[platz]) if platz < rangliste.size() else 0
		zeilen.append("%d.  %s" % [platz + 1, (tr("Welle %d") % welle) if welle > 0 else "–"])
	_rangliste_text.text = "\n".join(zeilen)
	if not _laedt:
		_daten["letzter_einsatzraum"] = _gewaehlt
		AUDIO_EINSTELLUNGEN.speichere(_daten)


## Adds "Language" with a selection to the settings grid (3 columns: label, empty, selection).
func _sprache_zeile_anlegen() -> void:
	var raster := _vollbild_knopf.get_parent()
	var titel := Label.new()
	titel.text = "Sprache"
	raster.add_child(titel)
	raster.add_child(Control.new())
	var auswahl := OptionButton.new()
	auswahl.focus_mode = Control.FOCUS_NONE
	for code in SPRACHE.SPRACHEN:
		auswahl.add_item(SPRACHE.NAMEN[code])
	auswahl.select(SPRACHE.SPRACHEN.find(SPRACHE.aktuelle()))
	auswahl.item_selected.connect(_bei_sprache)
	raster.add_child(auswahl)


func _bei_sprache(index: int) -> void:
	SPRACHE.setzen(SPRACHE.SPRACHEN[index])
	# Texts built in code are only set in _ready(), so build the menu again.
	get_tree().reload_current_scene()


func _starten() -> void:
	_status_text.text = tr("Operation startet.")
	get_tree().change_scene_to_file(String(LEVELS[_gewaehlt]["szene"]))


func _aufloesungen_fuellen() -> void:
	_aufloesung_auswahl.clear()
	var index := 0
	for aufloesung in AUDIO_EINSTELLUNGEN.hole_aufloesungen():
		_aufloesung_auswahl.add_item("%d × %d" % [aufloesung.x, aufloesung.y], index)
		index += 1


func _einstellungen_anzeigen() -> void:
	_musik_knopf.set_pressed_no_signal(bool(_daten.get("musik_aktiv", true)))
	_effekt_knopf.set_pressed_no_signal(bool(_daten.get("effekte_aktiv", true)))
	_vollbild_knopf.set_pressed_no_signal(bool(_daten.get("vollbild", false)))
	_musik_regler.set_value_no_signal(float(_daten.get("musik_lautstaerke", 70.0)))
	_effekt_regler.set_value_no_signal(float(_daten.get("effekt_lautstaerke", 85.0)))
	_musik_regler.editable = _musik_knopf.button_pressed
	_effekt_regler.editable = _effekt_knopf.button_pressed
	if _aufloesung_auswahl.item_count > 0:
		_aufloesung_auswahl.select(clampi(int(_daten.get("aufloesung_index", 0)), 0, _aufloesung_auswahl.item_count - 1))
	_aufloesung_auswahl.disabled = _vollbild_knopf.button_pressed


func _bei_einstellung(wert, schluessel: String) -> void:
	_daten[schluessel] = wert
	AUDIO_EINSTELLUNGEN.speichere(_daten)
	if schluessel == "vollbild" or schluessel == "aufloesung_index":
		AUDIO_EINSTELLUNGEN.anwenden_anzeige()
	_einstellungen_anzeigen()
	_status_text.text = tr("Einstellungen gespeichert.")


## 2026-12-09: the game's meadow and dirt road, darkened like dusk, behind the menu
## (instead of the angular road, grid stripes and grey shapes).
func _hintergrund_einrichten() -> void:
	var flaeche: ColorRect = $Flaeche
	var boden := ShaderMaterial.new()
	boden.shader = preload("res://shader/gelaende.gdshader")
	boden.set_shader_parameter("helligkeit", 0.24)
	boden.set_shader_parameter("flecken_farbe", Color(0.42, 0.56, 0.34))
	flaeche.color = Color(0.62, 0.70, 0.55)
	flaeche.material = boden
	for alt in ["FeldlinieVertikal", "FeldlinieHorizontal", "ZonenFormA", "ZonenFormB", "KorridorMitte"]:
		get_node(alt).visible = false
	var bild := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	bild.fill(Color.WHITE)
	var weiss := ImageTexture.create_from_image(bild)
	var farben := {
		"KorridorSchatten": [Color(0.04, 0.06, 0.03, 0.35), 0.0],
		"Korridor": [Color(0.17, 0.13, 0.09, 1.0), 1.0],
	}
	for name: String in farben:
		var linie: Line2D = get_node(name)
		linie.points = preload("res://skripte/strassen_kurve.gd").glaetten(linie.points)["punkte"]
		linie.joint_mode = Line2D.LINE_JOINT_ROUND
		linie.begin_cap_mode = Line2D.LINE_CAP_ROUND
		linie.end_cap_mode = Line2D.LINE_CAP_ROUND
		linie.default_color = farben[name][0]
		linie.texture = weiss
		linie.texture_mode = Line2D.LINE_TEXTURE_TILE
		var material := ShaderMaterial.new()
		material.shader = preload("res://shader/strasse.gdshader")
		material.set_shader_parameter("spuren", farben[name][1])
		material.set_shader_parameter("breite", linie.width)
		linie.material = material
	# Soft vignette so the panels stand out.
	var vignette := ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var schatten := Shader.new()
	schatten.code = """shader_type canvas_item;
void fragment() {
	vec2 mitte = UV - vec2(0.5);
	float rand = smoothstep(0.35, 0.85, length(mitte * vec2(1.2, 1.0)));
	COLOR = vec4(0.0, 0.0, 0.0, rand * 0.55);
}
"""
	var vignetten_material := ShaderMaterial.new()
	vignetten_material.shader = schatten
	vignette.material = vignetten_material
	add_child(vignette)
	move_child(vignette, $Inhalt.get_index())
	# The noise shaders are slow on laptop GPUs: draw the ground once into a picture.
	resized.connect(_hintergrund_backen_planen)
	_hintergrund_backen.call_deferred()


func _hintergrund_backen_planen() -> void:
	if _hintergrund_bild != null and not _backen_geplant:
		_backen_geplant = true
		get_tree().create_timer(0.3).timeout.connect(_hintergrund_backen)


func _hintergrund_backen() -> void:
	_backen_geplant = false
	EINMAL_ZEICHNEN.entfernen(_hintergrund_bild)
	_hintergrund_bild = null
	if not EINMAL_ZEICHNEN.moeglich() or size.x < 2.0 or size.y < 2.0:
		return
	var bereich := Rect2(Vector2.ZERO, size)
	_hintergrund_bild = EINMAL_ZEICHNEN.backen([$Flaeche, $KorridorSchatten, $Korridor], bereich,
			EINMAL_ZEICHNEN.massstab_fuer(get_viewport(), 1.0, bereich), "HintergrundBild")
