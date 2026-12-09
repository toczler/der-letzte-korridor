extends Node

const BUNKER_POSITION := Vector2(536, 392)
const BAUPLAETZE := {
	"Feld_A1": Vector2(488, 252),
	"Feld_A2": Vector2(644, 252),
	"Feld_B1": Vector2(766, 370),
	"Feld_B2": Vector2(716, 516),
	"Feld_C1": Vector2(536, 576),
	"Feld_C2": Vector2(356, 514),
	"Feld_D1": Vector2(306, 366)
}


func _enter_tree() -> void:
	_setze_level_meta()


func _ready() -> void:
	_setze_level_meta()
	var spielfeld := $Spielfeld
	if spielfeld == null:
		return

	var hintergrund := spielfeld.get_node("Hintergrund")
	hintergrund.color = Color(0.74, 0.78, 0.82, 1.0)
	hintergrund.offset_left = -420.0
	hintergrund.offset_top = -320.0
	hintergrund.offset_right = 1700.0
	hintergrund.offset_bottom = 1260.0

	var raster_vertikal_a := spielfeld.get_node("RasterVertikalA")
	raster_vertikal_a.color = Color(0.44, 0.54, 0.64, 0.14)
	raster_vertikal_a.offset_left = 104.0
	raster_vertikal_a.offset_top = -320.0
	raster_vertikal_a.offset_right = 132.0
	raster_vertikal_a.offset_bottom = 1260.0

	var raster_vertikal_b := spielfeld.get_node("RasterVertikalB")
	raster_vertikal_b.color = Color(0.44, 0.54, 0.64, 0.10)
	raster_vertikal_b.offset_left = 952.0
	raster_vertikal_b.offset_top = -320.0
	raster_vertikal_b.offset_right = 980.0
	raster_vertikal_b.offset_bottom = 1260.0

	var raster_horizontal := spielfeld.get_node("RasterHorizontal")
	raster_horizontal.color = Color(0.44, 0.54, 0.64, 0.10)
	raster_horizontal.offset_left = -420.0
	raster_horizontal.offset_top = 614.0
	raster_horizontal.offset_right = 1700.0
	raster_horizontal.offset_bottom = 642.0
	spielfeld.get_node("StrasseSchatten").default_color = Color(0.0, 0.0, 0.0, 0.0)
	spielfeld.get_node("Strasse").default_color = Color(0.0, 0.0, 0.0, 0.0)
	spielfeld.get_node("StrasseKern").default_color = Color(0.0, 0.0, 0.0, 0.0)
	spielfeld.get_node("StrasseGlanz").default_color = Color(0.0, 0.0, 0.0, 0.0)

	var basis := spielfeld.get_node("Basis")
	basis.position = BUNKER_POSITION
	basis.scale = Vector2.ONE * 1.24
	basis.z_as_relative = false
	basis.z_index = 10
	basis.get_node("Fahne").color = Color(0.28, 0.46, 0.66, 0.92)
	basis.get_node("Gebaeude/Wand").color = Color(0.54, 0.60, 0.68, 1.0)
	basis.get_node("Gebaeude/Dach").color = Color(0.22, 0.28, 0.34, 1.0)
	basis.get_node("Gebaeude/Tor").color = Color(0.14, 0.18, 0.24, 1.0)
	basis.get_node("Gebaeude/FensterLinks").color = Color(0.62, 0.84, 1.0, 0.55)
	basis.get_node("Gebaeude/FensterRechts").color = Color(0.62, 0.84, 1.0, 0.55)

	var zombie_ebene := spielfeld.get_node("Zombies")
	zombie_ebene.z_as_relative = false
	zombie_ebene.z_index = 24

	var turm_ebene := spielfeld.get_node("Tuerme")
	turm_ebene.z_as_relative = false
	turm_ebene.z_index = 18

	spielfeld.get_node("SpawnPunkt").position = BUNKER_POSITION + Vector2(-300, -230)
	var wegpunkte_knoten := spielfeld.get_node("Wegpunkte")
	for punkt in wegpunkte_knoten.get_children():
		punkt.position = BUNKER_POSITION

	var bau_felder := spielfeld.get_node("BauFelder")
	for feld_name in BAUPLAETZE.keys():
		var feld = bau_felder.get_node_or_null(feld_name)
		if feld != null:
			feld.position = BAUPLAETZE[feld_name]
			feld.setze_farbprofil(
				Color(0.42, 0.74, 0.98, 0.86),
				Color(0.58, 0.86, 1.0, 0.98),
				Color(0.82, 0.94, 1.0, 0.24),
				Color(0.90, 0.97, 1.0, 0.38),
				Color(1.0, 1.0, 1.0, 0.14),
				Color(1.0, 1.0, 1.0, 0.24),
				Color(0.44, 0.50, 0.58, 0.60),
				Color(0.50, 0.57, 0.66, 0.82),
				Color(0.78, 0.84, 0.90, 0.20),
				Color(0.92, 0.96, 1.0, 0.08)
			)
	spielfeld._bauplatz_standard_positionen = BAUPLAETZE.duplicate(true)
	_baue_umweltdetails(spielfeld)
	spielfeld._basis_darstellung_aktualisieren()
	spielfeld.anwenden_level_meta()
	spielfeld.meldung_text.text = tr("Einsatzraum 3 aktiv. Luftabwehr um den Bunker aufbauen.")


func _setze_level_meta() -> void:
	var spielfeld := get_node_or_null("Spielfeld")
	if spielfeld == null:
		return
	spielfeld.set_meta("level_name", "Einsatzraum 3")
	spielfeld.set_meta("wellenprofil", "luftabwehr")
	spielfeld.set_meta("musikprofil", "alarm")
	spielfeld.set_meta("waffenklangprofil", "luftabwehr")
	spielfeld.set_meta("verfuegbare_turmtypen", ["Flakpanzer", "Raketenwerfer", "Abwehrdrohne"])
	spielfeld.set_meta("kamera_position", BUNKER_POSITION)
	spielfeld.set_meta("kamera_zoom", Vector2(0.78, 0.78))
	spielfeld.set_meta("luftspawn_radius", 640.0)
	spielfeld.set_meta("luftziel_radius", 0.0)
	spielfeld.set_meta("debug_luftmarkierung", false)


func _baue_umweltdetails(spielfeld: Node) -> void:
	var details := spielfeld.get_node_or_null("Umweltdetails")
	if details == null:
		details = Node2D.new()
		details.name = "Umweltdetails"
		spielfeld.add_child(details)
		spielfeld.move_child(details, 4)
	details.z_as_relative = false
	details.z_index = -12
	for kind in details.get_children():
		kind.queue_free()

	var aussenring := Line2D.new()
	aussenring.width = 10.0
	aussenring.default_color = Color(0.40, 0.58, 0.76, 0.18)
	aussenring.closed = true
	aussenring.points = _kreis_punkte(296.0, 32)
	aussenring.position = BUNKER_POSITION
	details.add_child(aussenring)

	var innenring := Line2D.new()
	innenring.width = 6.0
	innenring.default_color = Color(0.58, 0.78, 0.96, 0.16)
	innenring.closed = true
	innenring.points = _kreis_punkte(182.0, 28)
	innenring.position = BUNKER_POSITION
	details.add_child(innenring)

	var sektor_ring := Line2D.new()
	sektor_ring.width = 22.0
	sektor_ring.default_color = Color(0.30, 0.40, 0.52, 0.10)
	sektor_ring.closed = true
	sektor_ring.points = _kreis_punkte(396.0, 36)
	sektor_ring.position = BUNKER_POSITION
	details.add_child(sektor_ring)

	var plattform := Polygon2D.new()
	plattform.position = BUNKER_POSITION
	plattform.polygon = PackedVector2Array([
		Vector2(0, -88), Vector2(72, -42), Vector2(72, 42), Vector2(0, 88), Vector2(-72, 42), Vector2(-72, -42)
	])
	plattform.color = Color(0.42, 0.47, 0.55, 0.34)
	details.add_child(plattform)

	var radarbalken := Polygon2D.new()
	radarbalken.position = BUNKER_POSITION + Vector2(0, -148)
	radarbalken.polygon = PackedVector2Array([
		Vector2(-96, -8), Vector2(96, -8), Vector2(96, 8), Vector2(-96, 8)
	])
	radarbalken.color = Color(0.34, 0.42, 0.50, 0.40)
	details.add_child(radarbalken)

	var mast := Polygon2D.new()
	mast.position = BUNKER_POSITION + Vector2(0, -124)
	mast.polygon = PackedVector2Array([
		Vector2(-8, -54), Vector2(8, -54), Vector2(18, 54), Vector2(-18, 54)
	])
	mast.color = Color(0.24, 0.30, 0.36, 0.52)
	details.add_child(mast)


func _kreis_punkte(radius: float, segmente: int) -> PackedVector2Array:
	var punkte := PackedVector2Array()
	for index in range(segmente):
		var winkel := TAU * float(index) / float(segmente)
		punkte.append(Vector2.RIGHT.rotated(winkel) * radius)
	return punkte
