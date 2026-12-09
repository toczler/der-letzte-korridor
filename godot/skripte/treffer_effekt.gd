extends Node2D

const KLANG := preload("res://skripte/klang_bibliothek.gd")

# richte_ein() runs before add_child(), so the sound only starts in _ready().
var _explosion: bool = false


func richte_ein(farbe: Color, typ_name: String = "", war_kritisch: bool = false) -> void:
	$Ring.color = farbe
	$Kern.color = Color(1, 0.98, 0.90, 1.0)
	$KritText.visible = war_kritisch
	if typ_name.contains("Granat"):
		_explosion = true
		scale = Vector2.ONE * 1.2
		$Ring.color = Color(1.0, 0.66, 0.28, 1.0)
		$Kern.color = Color(1.0, 0.92, 0.74, 1.0)
	if war_kritisch:
		$Ring.color = Color(1.0, 0.82, 0.24, 1.0)
		$Kern.color = Color(1.0, 0.98, 0.68, 1.0)
		scale *= 1.18


func _ready() -> void:
	add_to_group("treffer_effekte")
	if _explosion:
		KLANG.spiele_effekt(get_parent(), KLANG.explosion(), global_position, -7.0)
	var tween := create_tween()
	tween.parallel().tween_property(self, "scale", Vector2.ONE * 2.05, 0.44)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.44)
	if $KritText.visible:
		tween.parallel().tween_property($KritText, "position:y", -64.0, 0.54)
	tween.finished.connect(queue_free)
