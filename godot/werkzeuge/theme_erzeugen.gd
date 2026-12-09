extends SceneTree

# Creates res://ui/korridor_theme.tres, the project-wide theme (project setting
# gui/theme/custom). After that the theme can also be edited directly in the Godot editor;
# running this script again overwrites such changes.
# Usage:
#   godot --headless --path godot -s res://werkzeuge/theme_erzeugen.gd

const ZIEL := "res://ui/korridor_theme.tres"

const TEXT := Color(0.90, 0.93, 0.86, 1.0)
const TEXT_HELL := Color(1.0, 1.0, 0.96, 1.0)
const TEXT_GEDIMMT := Color(0.64, 0.70, 0.62, 1.0)
const TEXT_AUS := Color(0.45, 0.50, 0.44, 1.0)
const AKZENT := Color(0.93, 0.72, 0.33, 1.0)
const AKZENT_HELL := Color(0.99, 0.82, 0.46, 1.0)
const AKZENT_DUNKEL := Color(0.72, 0.53, 0.20, 1.0)
const AKZENT_TEXT := Color(0.13, 0.10, 0.04, 1.0)
const GEFAHR := Color(0.70, 0.30, 0.26, 1.0)
const GRUEN := Color(0.47, 0.68, 0.38, 1.0)
const FLAECHE := Color(0.075, 0.09, 0.08, 0.90)
const FLAECHE_FEST := Color(0.09, 0.11, 0.10, 0.98)
const RAND := Color(0.30, 0.36, 0.27, 1.0)
const RAND_HELL := Color(0.46, 0.55, 0.39, 1.0)
const KNOPF := Color(0.15, 0.18, 0.15, 1.0)
const KNOPF_HOVER := Color(0.21, 0.26, 0.20, 1.0)
const KNOPF_GEDRUECKT := Color(0.26, 0.31, 0.23, 1.0)
const KNOPF_AUS := Color(0.11, 0.13, 0.11, 0.85)


func _initialize() -> void:
	var theme := _erstelle_theme()
	var fehler := ResourceSaver.save(theme, ZIEL)
	print("Theme gespeichert: %s (Fehlercode %d)" % [ZIEL, fehler])
	quit(0 if fehler == OK else 1)


func _schatten(box: StyleBoxFlat, groesse: int = 8) -> StyleBoxFlat:
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	box.shadow_size = groesse
	box.shadow_offset = Vector2(0, 3)
	return box


func _box(hintergrund: Color, rand: Color = Color(0, 0, 0, 0), rand_breite: int = 0, radius: int = 6, rand_x: float = 10.0, rand_y: float = 6.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = hintergrund
	box.border_color = rand
	box.set_border_width_all(rand_breite)
	box.set_corner_radius_all(radius)
	box.content_margin_left = rand_x
	box.content_margin_right = rand_x
	box.content_margin_top = rand_y
	box.content_margin_bottom = rand_y
	box.anti_aliasing = true
	return box


func _schrift(gewicht: int) -> SystemFont:
	var schrift := SystemFont.new()
	schrift.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Noto Sans", "DejaVu Sans", "sans-serif"])
	schrift.font_weight = gewicht
	schrift.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return schrift


func _knopf_stile(theme: Theme, typ: String, normal: Color, hover: Color, gedrueckt: Color, aus: Color, rand: Color, rand_hover: Color, rand_gedrueckt: Color, rand_breite: int = 1) -> void:
	theme.set_stylebox("normal", typ, _box(normal, rand, rand_breite))
	theme.set_stylebox("hover", typ, _box(hover, rand_hover, rand_breite))
	theme.set_stylebox("pressed", typ, _box(gedrueckt, rand_gedrueckt, rand_breite))
	theme.set_stylebox("hover_pressed", typ, _box(gedrueckt.lightened(0.06), rand_gedrueckt, rand_breite))
	theme.set_stylebox("disabled", typ, _box(aus, rand.darkened(0.35), rand_breite))
	var fokus := _box(Color(0, 0, 0, 0), AKZENT.darkened(0.1), 1)
	fokus.draw_center = false
	theme.set_stylebox("focus", typ, fokus)


func _knopf_farben(theme: Theme, typ: String, normal: Color, hover: Color, gedrueckt: Color, aus: Color) -> void:
	theme.set_color("font_color", typ, normal)
	theme.set_color("font_hover_color", typ, hover)
	theme.set_color("font_pressed_color", typ, gedrueckt)
	theme.set_color("font_hover_pressed_color", typ, gedrueckt)
	theme.set_color("font_focus_color", typ, normal)
	theme.set_color("font_disabled_color", typ, aus)
	theme.set_color("icon_normal_color", typ, Color.WHITE)
	theme.set_color("icon_hover_color", typ, Color.WHITE)
	theme.set_color("icon_pressed_color", typ, Color.WHITE)
	theme.set_color("icon_disabled_color", typ, Color(1, 1, 1, 0.4))


func _erstelle_theme() -> Theme:
	var theme := Theme.new()
	var normal_schrift := _schrift(400)
	var fett := _schrift(700)
	theme.default_font = normal_schrift
	theme.default_font_size = 15

	# Panels
	theme.set_stylebox("panel", "PanelContainer", _box(FLAECHE, RAND, 1, 8, 12.0, 10.0))
	theme.set_stylebox("panel", "Panel", _box(FLAECHE, RAND, 1, 8, 12.0, 10.0))
	for variante in ["HudPanel", "DialogPanel", "GefahrPanel", "KartePanel", "MeldungPanel", "BadgePanel"]:
		theme.set_type_variation(variante, "PanelContainer")
	# 2026-12-09: a little more opaque and with a soft drop shadow, so the panels lift off the
	# brighter, textured map.
	theme.set_stylebox("panel", "HudPanel", _schatten(_box(Color(0.06, 0.075, 0.065, 0.91), RAND, 1, 10, 12.0, 8.0)))
	theme.set_stylebox("panel", "DialogPanel", _schatten(_box(FLAECHE_FEST, RAND_HELL, 2, 12, 24.0, 20.0), 14))
	theme.set_stylebox("panel", "GefahrPanel", _schatten(_box(Color(0.12, 0.075, 0.07, 0.98), GEFAHR, 2, 12, 24.0, 20.0), 14))
	theme.set_stylebox("panel", "KartePanel", _schatten(_box(FLAECHE, RAND, 1, 10, 18.0, 16.0)))
	var meldung := _schatten(_box(Color(0.05, 0.065, 0.055, 0.88), AKZENT, 0, 6, 14.0, 7.0))
	meldung.border_width_left = 3
	theme.set_stylebox("panel", "MeldungPanel", meldung)
	theme.set_stylebox("panel", "BadgePanel", _box(Color(0.17, 0.21, 0.15, 0.95), RAND_HELL, 1, 6, 10.0, 5.0))

	# Buttons
	_knopf_stile(theme, "Button", KNOPF, KNOPF_HOVER, KNOPF_GEDRUECKT, KNOPF_AUS, RAND, RAND_HELL, AKZENT_DUNKEL)
	_knopf_farben(theme, "Button", TEXT, TEXT_HELL, AKZENT_HELL, TEXT_AUS)
	theme.set_constant("h_separation", "Button", 8)
	theme.set_constant("icon_max_width", "Button", 20)
	_knopf_stile(theme, "OptionButton", KNOPF, KNOPF_HOVER, KNOPF_GEDRUECKT, KNOPF_AUS, RAND, RAND_HELL, AKZENT_DUNKEL)
	_knopf_farben(theme, "OptionButton", TEXT, TEXT_HELL, AKZENT_HELL, TEXT_AUS)

	theme.set_type_variation("AkzentKnopf", "Button")
	_knopf_stile(theme, "AkzentKnopf", Color(0.86, 0.64, 0.25), AKZENT, AKZENT_DUNKEL, Color(0.27, 0.23, 0.14), AKZENT_HELL, AKZENT_HELL, AKZENT_DUNKEL)
	_knopf_farben(theme, "AkzentKnopf", AKZENT_TEXT, AKZENT_TEXT, AKZENT_TEXT, Color(0.55, 0.50, 0.40))
	theme.set_font("font", "AkzentKnopf", fett)

	theme.set_type_variation("GefahrKnopf", "Button")
	_knopf_stile(theme, "GefahrKnopf", Color(0.40, 0.15, 0.13), Color(0.53, 0.19, 0.16), Color(0.32, 0.11, 0.10), Color(0.18, 0.11, 0.10), GEFAHR, Color(0.86, 0.40, 0.34), GEFAHR)
	_knopf_farben(theme, "GefahrKnopf", Color(0.98, 0.88, 0.86), TEXT_HELL, TEXT_HELL, Color(0.55, 0.42, 0.40))

	theme.set_type_variation("TurmKnopf", "Button")
	_knopf_stile(theme, "TurmKnopf", KNOPF, KNOPF_HOVER, Color(0.29, 0.24, 0.12), KNOPF_AUS, RAND, RAND_HELL, AKZENT, 1)
	theme.set_stylebox("pressed", "TurmKnopf", _box(Color(0.29, 0.24, 0.12), AKZENT, 2))
	theme.set_stylebox("hover_pressed", "TurmKnopf", _box(Color(0.33, 0.27, 0.13), AKZENT_HELL, 2))
	_knopf_farben(theme, "TurmKnopf", TEXT, TEXT_HELL, AKZENT_HELL, TEXT_AUS)

	theme.set_type_variation("SpezialKnopf", "Button")
	_knopf_stile(theme, "SpezialKnopf", Color(0.14, 0.22, 0.15), Color(0.18, 0.29, 0.19), Color(0.12, 0.18, 0.12), KNOPF_AUS, GRUEN.darkened(0.2), GRUEN, GRUEN.darkened(0.3))
	_knopf_farben(theme, "SpezialKnopf", Color(0.86, 0.96, 0.84), TEXT_HELL, TEXT_HELL, TEXT_AUS)

	theme.set_color("font_color", "CheckBox", TEXT)
	theme.set_color("font_hover_color", "CheckBox", TEXT_HELL)
	theme.set_color("font_pressed_color", "CheckBox", TEXT)
	theme.set_color("font_hover_pressed_color", "CheckBox", TEXT_HELL)
	theme.set_color("font_focus_color", "CheckBox", TEXT)
	theme.set_font_size("font_size", "CheckBox", 14)
	# Switches (CheckButton) without button frame, otherwise they inherit the button style.
	for zustand in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		theme.set_stylebox(zustand, "CheckButton", StyleBoxEmpty.new())
	# Own icons; the Godot defaults are meant for light themes.
	# The SVGs must be imported first (godot --headless --import).
	var icons := {
		"CheckButton": ["res://ui/icons/schalter_an.svg", "res://ui/icons/schalter_aus.svg"],
		"CheckBox": ["res://ui/icons/haken_an.svg", "res://ui/icons/haken_aus.svg"]
	}
	for typ in icons.keys():
		theme.set_constant("icon_max_width", typ, 0)
		var an: Texture2D = load(icons[typ][0])
		var aus: Texture2D = load(icons[typ][1])
		for name in ["checked", "checked_mirrored", "checked_disabled", "checked_disabled_mirrored"]:
			theme.set_icon(name, typ, an)
		for name in ["unchecked", "unchecked_mirrored", "unchecked_disabled", "unchecked_disabled_mirrored"]:
			theme.set_icon(name, typ, aus)

	# Texts
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_outline_color", "Label", Color(0.02, 0.03, 0.02, 1.0))
	var label_varianten := {
		"TitelLabel": [fett, 17, AKZENT],
		"GrossTitel": [fett, 46, TEXT_HELL],
		"UntertitelLabel": [normal_schrift, 18, TEXT_GEDIMMT],
		"WertLabel": [fett, 19, TEXT_HELL],
		"HinweisLabel": [normal_schrift, 13, TEXT_GEDIMMT],
		"KennungLabel": [fett, 13, AKZENT]
	}
	for variante in label_varianten.keys():
		theme.set_type_variation(variante, "Label")
		theme.set_font("font", variante, label_varianten[variante][0])
		theme.set_font_size("font_size", variante, label_varianten[variante][1])
		theme.set_color("font_color", variante, label_varianten[variante][2])
	theme.set_color("default_color", "RichTextLabel", TEXT)
	theme.set_font("bold_font", "RichTextLabel", fett)
	theme.set_font_size("normal_font_size", "RichTextLabel", 14)
	theme.set_font_size("bold_font_size", "RichTextLabel", 14)

	# Other controls
	var trenner := StyleBoxLine.new()
	trenner.color = Color(0.26, 0.31, 0.24, 1.0)
	trenner.thickness = 1
	theme.set_stylebox("separator", "HSeparator", trenner)
	theme.set_constant("separation", "HSeparator", 10)

	theme.set_stylebox("background", "ProgressBar", _box(Color(0.12, 0.14, 0.12, 1.0), RAND, 1, 4, 0.0, 0.0))
	theme.set_stylebox("fill", "ProgressBar", _box(GRUEN, Color(0, 0, 0, 0), 0, 4, 0.0, 0.0))
	theme.set_color("font_color", "ProgressBar", TEXT_HELL)
	theme.set_type_variation("BunkerBalken", "ProgressBar")
	theme.set_stylebox("fill", "BunkerBalken", _box(GRUEN, Color(0, 0, 0, 0), 0, 4, 0.0, 0.0))

	var popup := _box(FLAECHE_FEST, RAND_HELL, 1, 6, 6.0, 6.0)
	theme.set_stylebox("panel", "PopupMenu", popup)
	theme.set_stylebox("hover", "PopupMenu", _box(KNOPF_HOVER, Color(0, 0, 0, 0), 0, 4))
	theme.set_color("font_color", "PopupMenu", TEXT)
	theme.set_color("font_hover_color", "PopupMenu", AKZENT_HELL)

	var rille := _box(Color(0.18, 0.21, 0.17, 1.0), Color(0, 0, 0, 0), 0, 3, 0.0, 3.0)
	theme.set_stylebox("slider", "HSlider", rille)
	theme.set_stylebox("grabber_area", "HSlider", _box(AKZENT_DUNKEL, Color(0, 0, 0, 0), 0, 3, 0.0, 3.0))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _box(AKZENT, Color(0, 0, 0, 0), 0, 3, 0.0, 3.0))

	theme.set_stylebox("normal", "LineEdit", _box(Color(0.10, 0.12, 0.10, 1.0), RAND, 1, 5, 8.0, 4.0))
	theme.set_stylebox("focus", "LineEdit", _box(Color(0.10, 0.12, 0.10, 1.0), AKZENT, 1, 5, 8.0, 4.0))
	theme.set_color("font_color", "LineEdit", TEXT)

	theme.set_stylebox("panel", "TooltipPanel", _box(Color(0.05, 0.06, 0.05, 0.97), RAND_HELL, 1, 6, 10.0, 7.0))
	theme.set_color("font_color", "TooltipLabel", TEXT)
	theme.set_font_size("font_size", "TooltipLabel", 13)
	return theme
