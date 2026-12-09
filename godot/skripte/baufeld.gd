extends Area2D

signal mausstatus_geaendert(feld: Area2D, aktiv: bool)

@onready var rahmen: Polygon2D = $Rahmen
@onready var kern: Polygon2D = $Kern
@onready var glanz: Polygon2D = $Glanz
var _ist_belegt: bool = false
var _freier_rahmen: Color = Color(0.34, 0.71, 0.60, 0.78)
var _freier_rahmen_hover: Color = Color(0.24, 0.82, 0.66, 0.95)
var _freier_kern: Color = Color(0.76, 0.95, 0.86, 0.18)
var _freier_kern_hover: Color = Color(0.76, 0.95, 0.86, 0.34)
var _freier_glanz: Color = Color(0.97, 1.0, 0.99, 0.10)
var _freier_glanz_hover: Color = Color(0.97, 1.0, 0.99, 0.22)
var _belegt_rahmen: Color = Color(0.50, 0.55, 0.63, 0.58)
var _belegt_rahmen_hover: Color = Color(0.42, 0.48, 0.57, 0.80)
var _belegt_kern: Color = Color(0.72, 0.77, 0.84, 0.30)
var _belegt_glanz: Color = Color(0.92, 0.95, 1.0, 0.10)
var _hover := false
var _zeit := 0.0


func _ready() -> void:
	add_to_group("baufelder")
	input_pickable = true
	collision_layer = 1
	collision_mask = 1
	mouse_entered.connect(_bei_mausstatus.bind(true))
	mouse_exited.connect(_bei_mausstatus.bind(false))
	# 2026-12-09: drawn build spot (cleared pad, stakes, dashed outline) instead of flat hexagons.
	# The polygons only keep their colours (map profile, hover, occupied) for _draw().
	for teil in [rahmen, kern, glanz]:
		teil.self_modulate.a = 0.0
	set_process(false)


func _process(delta: float) -> void:
	_zeit += delta
	queue_redraw()


func _draw() -> void:
	var akzent := Color(rahmen.color, 1.0)
	# Cleared, trampled pad: earth tinted a little towards the map colour.
	var erde := Color(0.60, 0.51, 0.36).lerp(akzent, 0.12)
	draw_colored_polygon(_achteck(31.0, Vector2(2, 3)), Color(0.05, 0.08, 0.05, 0.10))
	draw_colored_polygon(_achteck(30.0, Vector2.ZERO), Color(erde, 0.55 if not _ist_belegt else 0.75))
	draw_colored_polygon(_achteck(22.0, Vector2.ZERO), Color(erde.lightened(0.08), 0.5))
	var zufall := RandomNumberGenerator.new()
	zufall.seed = hash(Vector2i(global_position))
	for i in range(9):
		var punkt := Vector2.RIGHT.rotated(zufall.randf() * TAU) * zufall.randf_range(4.0, 25.0)
		draw_circle(punkt, zufall.randf_range(1.0, 2.0), Color(erde.darkened(0.25), 0.6))
	if _ist_belegt:
		return
	# Dashed outline and four survey stakes with coloured tips; brighter and pulsing on hover.
	var puls := 0.5 + 0.5 * sin(_zeit * 6.0) if _hover else 0.0
	var linie := Color(akzent.lightened(0.1 + 0.2 * puls), 0.95 if _hover else 0.75)
	var umriss := _achteck(30.0 + puls * 2.0, Vector2.ZERO)
	for i in range(umriss.size()):
		var a := umriss[i]
		var b := umriss[(i + 1) % umriss.size()]
		draw_line(a.lerp(b, 0.18), a.lerp(b, 0.82), Color(0.08, 0.1, 0.06, 0.35), 4.4 if _hover else 3.6, true)
		draw_line(a.lerp(b, 0.18), a.lerp(b, 0.82), linie, 3.0 if _hover else 2.2, true)
	for ecke in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var pflock: Vector2 = ecke * 18.0
		draw_circle(pflock + Vector2(1, 2), 3.2, Color(0.05, 0.08, 0.05, 0.18))
		draw_circle(pflock, 3.0, Color(0.50, 0.36, 0.20))
		draw_circle(pflock, 1.8, akzent.lightened(0.15))
	# Small plus in the middle: "build here".
	var plus := Color(akzent.lightened(0.35), 0.55 + 0.4 * puls)
	draw_line(Vector2(-6, 0), Vector2(6, 0), plus, 2.4, true)
	draw_line(Vector2(0, -6), Vector2(0, 6), plus, 2.4, true)


static func _achteck(radius: float, versatz: Vector2) -> PackedVector2Array:
	var punkte := PackedVector2Array()
	for i in range(8):
		punkte.append(Vector2.RIGHT.rotated(PI / 8.0 + i * PI / 4.0) * radius + versatz)
	return punkte


func setze_markierung(ist_belegt: bool) -> void:
	_ist_belegt = ist_belegt
	_aktualisiere_farbe(false)


func setze_farbprofil(freier_rahmen: Color, freier_rahmen_hover: Color, freier_kern: Color, freier_kern_hover: Color, freier_glanz: Color, freier_glanz_hover: Color, belegt_rahmen: Color, belegt_rahmen_hover: Color, belegt_kern: Color, belegt_glanz: Color) -> void:
	_freier_rahmen = freier_rahmen
	_freier_rahmen_hover = freier_rahmen_hover
	_freier_kern = freier_kern
	_freier_kern_hover = freier_kern_hover
	_freier_glanz = freier_glanz
	_freier_glanz_hover = freier_glanz_hover
	_belegt_rahmen = belegt_rahmen
	_belegt_rahmen_hover = belegt_rahmen_hover
	_belegt_kern = belegt_kern
	_belegt_glanz = belegt_glanz
	_aktualisiere_farbe(false)


func _bei_mausstatus(aktiv: bool) -> void:
	_aktualisiere_farbe(aktiv)
	mausstatus_geaendert.emit(self, aktiv)


func _aktualisiere_farbe(hover_aktiv: bool) -> void:
	_hover = hover_aktiv
	set_process(hover_aktiv and not _ist_belegt)
	queue_redraw()
	if _ist_belegt:
		rahmen.color = _belegt_rahmen_hover if hover_aktiv else _belegt_rahmen
		kern.color = _belegt_kern
		glanz.color = _belegt_glanz
		return
	rahmen.color = _freier_rahmen_hover if hover_aktiv else _freier_rahmen
	kern.color = _freier_kern_hover if hover_aktiv else _freier_kern
	glanz.color = _freier_glanz_hover if hover_aktiv else _freier_glanz
