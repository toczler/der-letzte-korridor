extends Area2D

signal eingesammelt(art: String, wert: int, position: Vector2)

var _art: String = "vorrat"
var _wert: int = 0
var _lebensdauer: float = 10.0
var _eingesammelt: bool = false


func richte_ein(art: String, wert: int) -> void:
	_art = art
	_wert = wert
	if art == "basis":
		$Label.text = "+1"
		$Kern.color = Color(0.96, 0.42, 0.42, 0.96)
		$Aussenring.color = Color(1.0, 0.84, 0.84, 0.72)
		$Glanz.color = Color(1.0, 0.96, 0.96, 0.32)
	elif art == "reichweite":
		$Label.text = "R+"
		$Kern.color = Color(0.54, 0.82, 0.98, 0.96)
		$Aussenring.color = Color(0.78, 0.92, 1.0, 0.72)
		$Glanz.color = Color(0.94, 0.98, 1.0, 0.30)
	elif art == "krit":
		$Label.text = "K!"
		$Kern.color = Color(1.0, 0.78, 0.28, 0.96)
		$Aussenring.color = Color(1.0, 0.90, 0.62, 0.72)
		$Glanz.color = Color(1.0, 0.98, 0.88, 0.30)
	elif art == "frost":
		$Label.text = "SLOW"
		$Kern.color = Color(0.62, 0.88, 1.0, 0.96)
		$Aussenring.color = Color(0.86, 0.98, 1.0, 0.72)
		$Glanz.color = Color(0.98, 1.0, 1.0, 0.30)
	else:
		$Label.text = "+%d" % wert
		$Kern.color = Color(0.84, 0.94, 0.68, 0.96)
		$Aussenring.color = Color(0.66, 0.84, 0.54, 0.72)
		$Glanz.color = Color(0.96, 1.0, 0.88, 0.30)


func einsammeln() -> void:
	# Auto drops and a click can happen in the same frame.
	if _eingesammelt:
		return
	_eingesammelt = true
	eingesammelt.emit(_art, _wert, global_position)
	queue_free()


func _ready() -> void:
	add_to_group("drops")
	input_pickable = true
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	var tween := create_tween().set_loops()
	tween.tween_property(self, "position:y", position.y - 5.0, 0.72)
	tween.tween_property(self, "position:y", position.y, 0.72)


func _process(delta: float) -> void:
	_lebensdauer -= delta
	if _lebensdauer <= 0.0:
		queue_free()


func _on_mouse_entered() -> void:
	scale = Vector2.ONE * 1.08


func _on_mouse_exited() -> void:
	scale = Vector2.ONE
