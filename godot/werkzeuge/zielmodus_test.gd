extends SceneTree

# Checks that every target mode of a tower picks the expected enemy.
# Usage: godot --headless --path godot -s res://werkzeuge/zielmodus_test.gd
# Prints ZIELMODUS lines and exits with code 1 if a mode picks the wrong enemy.

const SPIEL_DATEN := preload("res://skripte/spiel_daten.gd")


class Attrappe:
	extends Node2D
	var leben := 100.0
	var typ_name := "Laeufer"
	var fortschritt := 0.0

	func fortschritt_wert() -> float:
		return fortschritt


func _initialize() -> void:
	Engine.set_meta("werkzeuglauf", true)
	var wurzel := Node2D.new()
	root.add_child(wurzel)
	current_scene = wurzel
	var turm = load("res://szenen/turm.tscn").instantiate()
	turm.richte_ein("MG-Nest", SPIEL_DATEN.TURM_DATEN["MG-Nest"])
	wurzel.add_child(turm)

	# name: [position, type, health, progress]
	var feinde := {
		"vorne": [Vector2(150, 0), "Laeufer", 100.0, 10.0],
		"nah": [Vector2(40, 10), "Laeufer", 100.0, 2.0],
		"sprinter": [Vector2(120, 60), "Sprinter", 60.0, 4.0],
		"koloss": [Vector2(100, -80), "Koloss", 900.0, 3.0],
		"gruppe": [Vector2(-110, 90), "Laeufer", 100.0, 1.0],
		"gruppe2": [Vector2(-95, 100), "Laeufer", 100.0, 1.0],
		"gruppe3": [Vector2(-120, 110), "Laeufer", 100.0, 1.0],
		"ausser_reichweite": [Vector2(900, 0), "Laeufer", 100.0, 30.0],
	}
	for name in feinde:
		var daten: Array = feinde[name]
		var feind := Attrappe.new()
		feind.name = name
		feind.position = daten[0]
		feind.typ_name = daten[1]
		feind.leben = daten[2]
		feind.fortschritt = daten[3]
		feind.add_to_group("zombies")
		wurzel.add_child(feind)

	await process_frame
	var erwartet := {
		"Automatik": ["vorne"],
		"Nächster": ["nah"],
		"Stärkster": ["koloss"],
		"Gruppe": ["gruppe", "gruppe2", "gruppe3"],
		"Sprinter": ["sprinter"],
	}
	var fehler := 0
	for i in range(turm.ZIELMODI.size()):
		turm.zielmodus_index = i
		var modus: String = turm.zielmodus()
		var ziel = turm._naechsten_zombie_finden()
		var ziel_name := String(ziel.name) if ziel != null else "-"
		var ok: bool = ziel_name in erwartet.get(modus, [])
		if not ok:
			fehler += 1
		print("ZIELMODUS %s -> %s (%s)" % [modus, ziel_name, "ok" if ok else "FALSCH"])
	print("ZIELMODUS fertig, Fehler: %d" % fehler)
	quit(1 if fehler > 0 else 0)
