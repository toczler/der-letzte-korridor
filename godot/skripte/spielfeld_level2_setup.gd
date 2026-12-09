extends Node

const WEGPUNKTE := [
	Vector2(-252, 468),
	Vector2(-194, 458),
	Vector2(-132, 448),
	Vector2(-52, 440),
	Vector2(34, 432),
	Vector2(112, 432),
	Vector2(162, 438),
	Vector2(272, 462),
	Vector2(374, 504),
	Vector2(462, 558),
	Vector2(550, 592),
	Vector2(642, 574),
	Vector2(720, 520),
	Vector2(782, 440),
	Vector2(846, 350),
	Vector2(924, 280),
	Vector2(1014, 248),
	Vector2(1102, 274),
	Vector2(1168, 340),
	Vector2(1188, 430),
	Vector2(1158, 518),
	Vector2(1088, 588),
	Vector2(1000, 614),
	Vector2(904, 592),
	Vector2(832, 532),
	Vector2(782, 458),
	Vector2(730, 392)
]

const BAUPLAETZE := {
	"Feld_A1": Vector2(204, 336),
	"Feld_A2": Vector2(330, 602),
	"Feld_B1": Vector2(526, 430),
	"Feld_B2": Vector2(654, 654),
	"Feld_C1": Vector2(886, 180),
	"Feld_C2": Vector2(1018, 468),
	"Feld_D1": Vector2(896, 402)
}


func _enter_tree() -> void:
	_setze_level_meta()


func _ready() -> void:
	_setze_level_meta()
	var spielfeld := $Spielfeld
	if spielfeld == null:
		return

	spielfeld.get_node("Hintergrund").color = Color(0.83, 0.85, 0.79, 1.0)
	spielfeld.get_node("RasterVertikalA").color = Color(0.68, 0.74, 0.64, 0.18)
	spielfeld.get_node("RasterVertikalB").color = Color(0.68, 0.74, 0.64, 0.14)
	spielfeld.get_node("RasterHorizontal").color = Color(0.68, 0.74, 0.64, 0.14)

	var schatten_points := PackedVector2Array(WEGPUNKTE)
	var glanz_points := PackedVector2Array([
		Vector2(-236, 452),
		Vector2(-178, 444),
		Vector2(-118, 436),
		Vector2(-40, 428),
		Vector2(42, 420),
		Vector2(118, 420),
		Vector2(172, 424),
		Vector2(282, 448),
		Vector2(384, 490),
		Vector2(470, 542),
		Vector2(554, 574),
		Vector2(634, 558),
		Vector2(708, 508),
		Vector2(772, 430),
		Vector2(834, 344),
		Vector2(914, 276),
		Vector2(1010, 244),
		Vector2(1092, 268),
		Vector2(1150, 330),
		Vector2(1168, 422),
		Vector2(1140, 506),
		Vector2(1072, 574),
		Vector2(998, 596),
		Vector2(916, 578),
		Vector2(852, 524),
		Vector2(804, 454)
	])

	spielfeld.get_node("StrasseSchatten").points = schatten_points
	spielfeld.get_node("Strasse").points = schatten_points
	spielfeld.get_node("StrasseKern").points = schatten_points
	spielfeld.get_node("StrasseGlanz").points = glanz_points
	spielfeld.get_node("StrasseSchatten").default_color = Color(0.20, 0.24, 0.18, 0.24)
	spielfeld.get_node("Strasse").default_color = Color(0.42, 0.31, 0.19, 1.0)
	spielfeld.get_node("StrasseKern").default_color = Color(0.59, 0.46, 0.28, 1.0)
	spielfeld.get_node("StrasseGlanz").default_color = Color(0.78, 0.66, 0.42, 0.14)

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
		var feld := bau_felder.get_node_or_null(feld_name)
		if feld != null:
			feld.position = BAUPLAETZE[feld_name]
			feld.setze_farbprofil(
				Color(0.86, 0.50, 0.25, 0.86),
				Color(0.95, 0.60, 0.30, 0.98),
				Color(1.0, 0.86, 0.58, 0.26),
				Color(1.0, 0.88, 0.66, 0.40),
				Color(1.0, 0.96, 0.82, 0.12),
				Color(1.0, 0.96, 0.82, 0.24),
				Color(0.55, 0.48, 0.42, 0.60),
				Color(0.62, 0.54, 0.47, 0.82),
				Color(0.82, 0.76, 0.70, 0.24),
				Color(0.95, 0.90, 0.84, 0.08)
			)

	spielfeld._bauplatz_standard_positionen = BAUPLAETZE.duplicate(true)
	_baue_umweltdetails(spielfeld)

	var basis := spielfeld.get_node("Basis")
	basis.position = WEGPUNKTE[WEGPUNKTE.size() - 1]
	basis.get_node("Fahne").color = Color(0.68, 0.38, 0.20, 0.90)
	basis.get_node("Gebaeude/Wand").color = Color(0.56, 0.55, 0.49, 1.0)
	basis.get_node("Gebaeude/Dach").color = Color(0.35, 0.24, 0.18, 1.0)
	basis.get_node("Gebaeude/Tor").color = Color(0.24, 0.16, 0.10, 1.0)
	basis.get_node("Gebaeude/FensterLinks").color = Color(0.92, 0.70, 0.44, 0.50)
	basis.get_node("Gebaeude/FensterRechts").color = Color(0.92, 0.70, 0.44, 0.50)
	spielfeld._basis_darstellung_aktualisieren()
	spielfeld.anwenden_level_meta()
	spielfeld.meldung_text.text = tr("Einsatzraum 2 aktiv. Flammenwerfer verfügbar.")


func _setze_level_meta() -> void:
	var spielfeld := get_node_or_null("Spielfeld")
	if spielfeld == null:
		return
	spielfeld.set_meta("level_name", "Einsatzraum 2")
	spielfeld.set_meta("wellenprofil", "sprinter_panzer")
	spielfeld.set_meta("musikprofil", "druck")
	spielfeld.set_meta("waffenklangprofil", "feldgrau")
	spielfeld.set_meta("zombie_farbprofil", "asche")
	spielfeld.set_meta("verfuegbare_turmtypen", ["MG-Nest", "Scharfschütze", "Granatwerfer", "Flammenwerfer"])
	# The loop reaches up to x=1188, so it stays visible left of the side column.
	spielfeld.set_meta("kamera_position", Vector2(661, 430))
	spielfeld.set_meta("kamera_zoom", Vector2(0.70, 0.70))
	spielfeld.set_meta("wegpunkte_array", WEGPUNKTE)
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

	# 2026-12-09: grey sand patch and two concrete slabs removed (they read as unexplained shadows).
	# 2026-12-09: crates with planks and a wooden fence instead of flat brown shapes.
	details.add_child(_kiste(Vector2(780, 616), 18.0, 0.12))
	details.add_child(_kiste(Vector2(818, 620), 14.0, -0.2))
	details.add_child(_zaun(PackedVector2Array([
		Vector2(920, 158), Vector2(958, 186), Vector2(998, 170), Vector2(1036, 196)
	])))


static func _kiste(ort: Vector2, halb: float, drehung: float) -> Node2D:
	var kiste := Node2D.new()
	kiste.position = ort
	kiste.rotation = drehung
	var schatten := Polygon2D.new()
	schatten.polygon = _quadrat(halb, Vector2(3, 4))
	schatten.color = Color(0.1, 0.12, 0.06, 0.16)
	kiste.add_child(schatten)
	var holz := Polygon2D.new()
	holz.polygon = _quadrat(halb, Vector2.ZERO)
	holz.color = Color(0.62, 0.46, 0.28)
	kiste.add_child(holz)
	var rand := Line2D.new()
	rand.points = _quadrat(halb - 1.5, Vector2.ZERO)
	rand.closed = true
	rand.width = 3.0
	rand.default_color = Color(0.40, 0.28, 0.16)
	kiste.add_child(rand)
	for diagonale in [[Vector2(-halb, -halb), Vector2(halb, halb)], [Vector2(-halb, 0), Vector2(halb, 0)]]:
		var brett := Line2D.new()
		brett.points = PackedVector2Array(diagonale)
		brett.width = 2.5
		brett.default_color = Color(0.46, 0.32, 0.18)
		kiste.add_child(brett)
	return kiste


static func _zaun(punkte: PackedVector2Array) -> Node2D:
	var zaun := Node2D.new()
	for versatz in [Vector2(2, 4), Vector2.ZERO]:
		var balken := Line2D.new()
		balken.points = punkte
		balken.position = versatz
		balken.width = 6.0
		balken.joint_mode = Line2D.LINE_JOINT_ROUND
		balken.begin_cap_mode = Line2D.LINE_CAP_ROUND
		balken.end_cap_mode = Line2D.LINE_CAP_ROUND
		balken.default_color = Color(0.1, 0.12, 0.06, 0.16) if versatz != Vector2.ZERO else Color(0.56, 0.41, 0.25)
		zaun.add_child(balken)
	for punkt in punkte:
		var pfosten := Polygon2D.new()
		pfosten.polygon = _quadrat(4.5, Vector2.ZERO)
		pfosten.position = punkt
		pfosten.color = Color(0.36, 0.25, 0.14)
		zaun.add_child(pfosten)
	return zaun


static func _quadrat(halb: float, versatz: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-halb, -halb) + versatz, Vector2(halb, -halb) + versatz,
		Vector2(halb, halb) + versatz, Vector2(-halb, halb) + versatz
	])
