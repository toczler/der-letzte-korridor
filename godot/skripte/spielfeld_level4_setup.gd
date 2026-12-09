extends Node

const STRASSEN_KURVE := preload("res://skripte/strassen_kurve.gd")

const WEGPUNKTE := [
	Vector2(-332, 446),
	Vector2(-266, 446),
	Vector2(-204, 446),
	Vector2(-142, 446),
	Vector2(-74, 448),
	Vector2(0, 452),
	Vector2(76, 460),
	Vector2(154, 474),
	Vector2(226, 492),
	Vector2(294, 514),
	Vector2(360, 530),
	Vector2(426, 540),
	Vector2(492, 540),
	Vector2(552, 526),
	Vector2(612, 494),
	Vector2(664, 450),
	Vector2(708, 404),
	Vector2(756, 372),
	Vector2(820, 362),
	Vector2(876, 382),
	Vector2(918, 426),
	Vector2(932, 486),
	Vector2(920, 544),
	Vector2(884, 590),
	Vector2(828, 616),
	Vector2(756, 620),
	Vector2(686, 614)
]

const BAUPLAETZE := {
	"Feld_A1": Vector2(126, 342),
	"Feld_A2": Vector2(276, 646),
	"Feld_B1": Vector2(446, 430),
	"Feld_B2": Vector2(540, 318),
	"Feld_C1": Vector2(648, 552),
	"Feld_C2": Vector2(734, 320),
	"Feld_D1": Vector2(844, 526)
}


func _enter_tree() -> void:
	_setze_level_meta()


func _ready() -> void:
	_setze_level_meta()
	var spielfeld := $Spielfeld
	if spielfeld == null:
		return

	var hintergrund := spielfeld.get_node("Hintergrund")
	hintergrund.color = Color(0.38, 0.64, 0.78, 1.0)
	hintergrund.offset_left = -420.0
	hintergrund.offset_top = -260.0
	hintergrund.offset_right = 1650.0
	hintergrund.offset_bottom = 1180.0

	spielfeld.get_node("RasterVertikalA").color = Color(0.88, 0.96, 1.0, 0.10)
	spielfeld.get_node("RasterVertikalB").color = Color(0.88, 0.96, 1.0, 0.08)
	spielfeld.get_node("RasterHorizontal").color = Color(0.88, 0.96, 1.0, 0.08)

	var strassen_punkte := PackedVector2Array(WEGPUNKTE)
	var glanz_punkte := PackedVector2Array([
		Vector2(-320, 436),
		Vector2(-256, 436),
		Vector2(-194, 436),
		Vector2(-132, 436),
		Vector2(-64, 438),
		Vector2(8, 442),
		Vector2(84, 450),
		Vector2(160, 464),
		Vector2(236, 482),
		Vector2(302, 504),
		Vector2(366, 524),
		Vector2(426, 532),
		Vector2(486, 532),
		Vector2(540, 520),
		Vector2(598, 492),
		Vector2(648, 446),
		Vector2(694, 396),
		Vector2(746, 360),
		Vector2(820, 350),
		Vector2(874, 368),
		Vector2(920, 412),
		Vector2(940, 480),
		Vector2(930, 548),
		Vector2(892, 596),
		Vector2(834, 622)
	])

	spielfeld.get_node("StrasseSchatten").points = strassen_punkte
	spielfeld.get_node("Strasse").points = strassen_punkte
	spielfeld.get_node("StrasseKern").points = strassen_punkte
	spielfeld.get_node("StrasseGlanz").points = glanz_punkte
	spielfeld.get_node("StrasseSchatten").default_color = Color(0.16, 0.23, 0.20, 0.20)
	spielfeld.get_node("Strasse").default_color = Color(0.66, 0.61, 0.48, 1.0)
	spielfeld.get_node("StrasseKern").default_color = Color(0.78, 0.73, 0.58, 1.0)
	spielfeld.get_node("StrasseGlanz").default_color = Color(0.95, 0.92, 0.76, 0.16)

	var pfad: Path2D = spielfeld.get_node("Pfad")
	pfad.curve.clear_points()
	for punkt in WEGPUNKTE:
		pfad.curve.add_point(punkt)

	spielfeld.get_node("SpawnPunkt").position = WEGPUNKTE[0]
	var wegpunkte_knoten := spielfeld.get_node("Wegpunkte")
	var index := 0
	for punkt in wegpunkte_knoten.get_children():
		if index < WEGPUNKTE.size():
			punkt.position = WEGPUNKTE[index]
		index += 1

	var bau_felder := spielfeld.get_node("BauFelder")
	for feld_name in BAUPLAETZE.keys():
		var feld = bau_felder.get_node_or_null(feld_name)
		if feld != null:
			feld.position = BAUPLAETZE[feld_name]
			feld.setze_farbprofil(
				Color(0.56, 0.78, 0.50, 0.86),
				Color(0.68, 0.88, 0.58, 0.98),
				Color(0.90, 0.98, 0.84, 0.20),
				Color(0.92, 1.0, 0.88, 0.34),
				Color(0.98, 1.0, 0.94, 0.12),
				Color(0.98, 1.0, 0.94, 0.24),
				Color(0.54, 0.62, 0.56, 0.58),
				Color(0.46, 0.56, 0.48, 0.82),
				Color(0.82, 0.90, 0.84, 0.22),
				Color(0.96, 1.0, 0.96, 0.08)
			)

	spielfeld._bauplatz_standard_positionen = BAUPLAETZE.duplicate(true)
	_baue_umweltdetails(spielfeld)

	var basis := spielfeld.get_node("Basis")
	basis.position = WEGPUNKTE[WEGPUNKTE.size() - 1]
	basis.get_node("Fahne").color = Color(0.32, 0.58, 0.36, 0.94)
	basis.get_node("Gebaeude/Wand").color = Color(0.72, 0.72, 0.64, 1.0)
	basis.get_node("Gebaeude/Dach").color = Color(0.26, 0.34, 0.28, 1.0)
	basis.get_node("Gebaeude/Tor").color = Color(0.18, 0.23, 0.19, 1.0)
	basis.get_node("Gebaeude/FensterLinks").color = Color(0.72, 0.96, 0.82, 0.46)
	basis.get_node("Gebaeude/FensterRechts").color = Color(0.72, 0.96, 0.82, 0.46)

	spielfeld._basis_darstellung_aktualisieren()
	spielfeld.anwenden_level_meta()
	spielfeld.meldung_text.text = tr("Einsatzraum 4 aktiv. Küstennebel, Brandwind und Treibgut-Drops sind aktiv.")


func _setze_level_meta() -> void:
	var spielfeld := get_node_or_null("Spielfeld")
	if spielfeld == null:
		return
	spielfeld.set_meta("level_name", "Einsatzraum 4")
	spielfeld.set_meta("wellenprofil", "insel")
	spielfeld.set_meta("musikprofil", "druck")
	spielfeld.set_meta("zombie_farbprofil", "kueste")
	spielfeld.set_meta("verfuegbare_turmtypen", ["MG-Nest", "Scharfschütze", "Granatwerfer", "Flammenwerfer"])
	spielfeld.set_meta("kamera_position", Vector2(474, 452))
	spielfeld.set_meta("kamera_zoom", Vector2(0.78, 0.78))
	spielfeld.set_meta("wegpunkte_array", WEGPUNKTE)
	spielfeld.set_meta("turm_reichweiten_faktor", 0.86)
	spielfeld.set_meta("drop_vorrat_chance", 0.05)
	spielfeld.set_meta("drop_basis_chance", 0.03)
	spielfeld.set_meta("drop_reichweite_chance", 0.015)
	spielfeld.set_meta("drop_krit_chance", 0.015)
	spielfeld.set_meta("drop_frost_chance", 0.015)


func _baue_umweltdetails(spielfeld: Node) -> void:
	var details := spielfeld.get_node_or_null("Umweltdetails")
	if details == null:
		details = Node2D.new()
		details.name = "Umweltdetails"
		spielfeld.add_child(details)
		spielfeld.move_child(details, 4)
	for kind in details.get_children():
		kind.queue_free()

	var insel_a := Polygon2D.new()
	insel_a.position = Vector2(164, 486)
	insel_a.polygon = PackedVector2Array([
		Vector2(-360, -108), Vector2(-254, -148), Vector2(-112, -160), Vector2(34, -142), Vector2(162, -88),
		Vector2(234, -8), Vector2(240, 84), Vector2(186, 144), Vector2(78, 182), Vector2(-54, 188),
		Vector2(-186, 158), Vector2(-302, 92), Vector2(-360, 12)
	])
	insel_a.color = Color(0.78, 0.74, 0.56, 1.0)
	insel_a.polygon = STRASSEN_KURVE.rund(insel_a.polygon)
	details.add_child(insel_a)

	var insel_b := Polygon2D.new()
	insel_b.position = Vector2(652, 500)
	insel_b.polygon = PackedVector2Array([
		Vector2(-208, -146), Vector2(-80, -186), Vector2(56, -174), Vector2(168, -120), Vector2(236, -30),
		Vector2(244, 96), Vector2(190, 186), Vector2(80, 238), Vector2(-48, 240), Vector2(-162, 188),
		Vector2(-240, 96), Vector2(-254, -24)
	])
	insel_b.color = Color(0.72, 0.79, 0.58, 1.0)
	insel_b.polygon = STRASSEN_KURVE.rund(insel_b.polygon)
	details.add_child(insel_b)

	var gruen_a := Polygon2D.new()
	gruen_a.position = Vector2(156, 494)
	gruen_a.polygon = PackedVector2Array([
		Vector2(-278, -56), Vector2(-174, -96), Vector2(-60, -102), Vector2(64, -76), Vector2(144, -24),
		Vector2(162, 56), Vector2(112, 122), Vector2(6, 144), Vector2(-112, 122), Vector2(-220, 74), Vector2(-280, 8)
	])
	gruen_a.color = Color(0.52, 0.68, 0.40, 0.90)
	gruen_a.polygon = STRASSEN_KURVE.rund(gruen_a.polygon)
	details.add_child(gruen_a)

	var gruen_b := Polygon2D.new()
	gruen_b.position = Vector2(676, 506)
	gruen_b.polygon = PackedVector2Array([
		Vector2(-168, -96), Vector2(-64, -128), Vector2(42, -118), Vector2(136, -76), Vector2(176, -4),
		Vector2(170, 94), Vector2(110, 162), Vector2(12, 192), Vector2(-92, 166), Vector2(-160, 94),
		Vector2(-182, 0)
	])
	gruen_b.color = Color(0.44, 0.62, 0.36, 0.92)
	gruen_b.polygon = STRASSEN_KURVE.rund(gruen_b.polygon)
	details.add_child(gruen_b)

	var sandbank := Polygon2D.new()
	sandbank.position = Vector2(430, 512)
	sandbank.polygon = PackedVector2Array([
		Vector2(-112, -48), Vector2(-34, -70), Vector2(54, -66), Vector2(126, -32), Vector2(154, 20),
		Vector2(120, 60), Vector2(42, 80), Vector2(-48, 72), Vector2(-122, 34), Vector2(-146, -12)
	])
	sandbank.color = Color(0.84, 0.80, 0.60, 0.88)
	sandbank.polygon = STRASSEN_KURVE.rund(sandbank.polygon)
	details.add_child(sandbank)

	var wasser_schaum := Line2D.new()
	wasser_schaum.width = 14.0
	wasser_schaum.default_color = Color(0.88, 0.98, 1.0, 0.18)
	wasser_schaum.points = PackedVector2Array([
		Vector2(-152, 404), Vector2(-40, 376), Vector2(88, 388), Vector2(210, 444), Vector2(296, 526),
		Vector2(360, 598), Vector2(442, 630)
	])
	wasser_schaum.points = STRASSEN_KURVE.glaetten(wasser_schaum.points)["punkte"]
	wasser_schaum.joint_mode = Line2D.LINE_JOINT_ROUND
	wasser_schaum.begin_cap_mode = Line2D.LINE_CAP_ROUND
	wasser_schaum.end_cap_mode = Line2D.LINE_CAP_ROUND
	details.add_child(wasser_schaum)

	var wasser_schaum_b := Line2D.new()
	wasser_schaum_b.width = 12.0
	wasser_schaum_b.default_color = Color(0.96, 1.0, 1.0, 0.14)
	wasser_schaum_b.points = PackedVector2Array([
		Vector2(462, 302), Vector2(584, 266), Vector2(706, 272), Vector2(814, 330), Vector2(892, 432),
		Vector2(906, 548), Vector2(870, 644)
	])
	wasser_schaum_b.points = STRASSEN_KURVE.glaetten(wasser_schaum_b.points)["punkte"]
	wasser_schaum_b.joint_mode = Line2D.LINE_JOINT_ROUND
	wasser_schaum_b.begin_cap_mode = Line2D.LINE_CAP_ROUND
	wasser_schaum_b.end_cap_mode = Line2D.LINE_CAP_ROUND
	details.add_child(wasser_schaum_b)
