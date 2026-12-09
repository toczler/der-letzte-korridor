extends Node2D

var _flug_dauer: float = 1.24
var _ziel_versatz: Vector2 = Vector2.ZERO
var _start_skala: Vector2 = Vector2.ONE
var _end_skala: Vector2 = Vector2.ONE
var _typ_name: String = ""
var _war_kritisch: bool = false


func richte_ein(schaden: float, war_kritisch: bool, typ_name: String = "") -> void:
	_typ_name = typ_name
	_war_kritisch = war_kritisch
	$Text.text = str(int(round(schaden)))
	$Text.add_theme_color_override("font_outline_color", Color(0.12, 0.16, 0.20, 0.95))
	$Text.add_theme_constant_override("outline_size", 4)
	_flug_dauer = 1.20
	_ziel_versatz = Vector2(randf_range(-14.0, 14.0), randf_range(-72.0, -50.0))
	_start_skala = Vector2.ONE
	_end_skala = Vector2.ONE
	if typ_name.contains("MG"):
		_flug_dauer = 1.28
		_ziel_versatz = Vector2(randf_range(-16.0, 16.0), randf_range(-82.0, -56.0))
	elif typ_name.contains("Scharf"):
		_flug_dauer = 1.18
		_ziel_versatz = Vector2(randf_range(-8.0, 8.0), randf_range(-90.0, -64.0))
	if war_kritisch:
		$Text.text = tr("KRIT %s") % $Text.text
		$Text.add_theme_color_override("font_color", Color(1.0, 0.82, 0.24, 1.0))
		$Text.add_theme_font_size_override("font_size", 22)
		_flug_dauer = 1.65
		_ziel_versatz = Vector2(randf_range(-22.0, 22.0), randf_range(-98.0, -62.0))
		_start_skala = Vector2.ONE * 1.08
		_end_skala = Vector2.ONE * 1.02
	else:
		$Text.add_theme_color_override("font_color", _farbe_fuer_typ(typ_name))
		$Text.add_theme_font_size_override("font_size", _groesse_fuer_typ(typ_name))
		if typ_name.contains("Granat"):
			_flug_dauer = 1.38
			_ziel_versatz = Vector2(randf_range(-26.0, 26.0), randf_range(-106.0, -70.0))
			_start_skala = Vector2.ONE * 1.20
			_end_skala = Vector2.ONE * 0.98


func _ready() -> void:
	add_to_group("schaden_popups")
	scale = _start_skala
	var tween := create_tween()
	tween.parallel().tween_property(self, "position", _ziel_versatz, _flug_dauer).as_relative()
	tween.parallel().tween_property(self, "modulate:a", 0.0, _flug_dauer)
	tween.parallel().tween_property(self, "scale", _end_skala, _flug_dauer)
	tween.finished.connect(queue_free)
	if _typ_name.contains("Granat"):
		var impuls := create_tween()
		impuls.tween_property(self, "scale", _start_skala * 1.14, 0.10)
		impuls.tween_property(self, "scale", _end_skala, _flug_dauer - 0.10)


func _farbe_fuer_typ(typ_name: String) -> Color:
	if typ_name.contains("Granat"):
		return Color(0.96, 0.60, 0.22, 1.0)
	if typ_name.contains("Scharf"):
		return Color(0.48, 0.78, 0.98, 1.0)
	return Color(0.90, 0.95, 1.0, 1.0)


func _groesse_fuer_typ(typ_name: String) -> int:
	if typ_name.contains("Granat"):
		return 22
	if typ_name.contains("Scharf"):
		return 19
	return 18
