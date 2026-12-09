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


func _ready() -> void:
	add_to_group("baufelder")
	input_pickable = true
	collision_layer = 1
	collision_mask = 1
	mouse_entered.connect(_bei_mausstatus.bind(true))
	mouse_exited.connect(_bei_mausstatus.bind(false))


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
	if _ist_belegt:
		rahmen.color = _belegt_rahmen_hover if hover_aktiv else _belegt_rahmen
		kern.color = _belegt_kern
		glanz.color = _belegt_glanz
		return
	rahmen.color = _freier_rahmen_hover if hover_aktiv else _freier_rahmen
	kern.color = _freier_kern_hover if hover_aktiv else _freier_kern
	glanz.color = _freier_glanz_hover if hover_aktiv else _freier_glanz
