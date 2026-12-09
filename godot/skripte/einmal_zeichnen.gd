## Draws layers that never change (ground, road) once into a texture.
## The noise shaders of these layers cost too much per frame on laptop GPUs
## (Intel UHD 620: 19 FPS instead of 60 at 1280x720), so they run only once,
## in an off-screen viewport, and a sprite shows the result afterwards.
extends RefCounted

## Largest scale of the stored picture compared to the world (texture memory).
const MAX_MASSSTAB := 1.5
## Largest texture side the weakest GPUs still accept.
const MAX_SEITE := 8192.0


## In headless runs (tests, balance) nothing is drawn, so there is nothing to store.
static func moeglich() -> bool:
	return DisplayServer.get_name() != "headless"


## Scale of the stored picture: as sharp as the layer appears on screen.
static func massstab_fuer(viewport: Viewport, kamera_zoom: float, bereich: Rect2) -> float:
	var bildschirm := viewport.get_final_transform().get_scale().x * kamera_zoom
	var massstab := clampf(bildschirm, 1.0, MAX_MASSSTAB)
	var seite := maxf(bereich.size.x, bereich.size.y)
	if seite * massstab > MAX_SEITE:
		massstab = MAX_SEITE / seite
	return massstab


## Copies `quellen` (siblings, drawn in this order) into an off-screen viewport that
## renders once, hides the originals and shows the picture in place of the first one.
## `bereich` is in the parent's coordinates. Returns the new sprite; `entfernen()` undoes it.
static func backen(quellen: Array, bereich: Rect2, massstab: float, name: String) -> Sprite2D:
	var erste: CanvasItem = quellen[0]
	var eltern := erste.get_parent()
	var ansicht := SubViewport.new()
	ansicht.name = name + "Ansicht"
	ansicht.transparent_bg = true
	ansicht.disable_3d = true
	ansicht.size = Vector2i(ceili(bereich.size.x * massstab), ceili(bereich.size.y * massstab))
	ansicht.render_target_update_mode = SubViewport.UPDATE_ONCE
	for quelle: CanvasItem in quellen:
		var kopie: CanvasItem = quelle.duplicate(0)
		kopie.visible = true
		if kopie is Control:
			# Anchors would refer to the off-screen viewport: keep the original rectangle.
			var rechteck: Control = kopie
			rechteck.set_anchors_preset(Control.PRESET_TOP_LEFT)
			rechteck.position = (quelle as Control).position
			rechteck.size = (quelle as Control).size
		ansicht.add_child(kopie)
		quelle.visible = false
	eltern.add_child(ansicht)
	# Only possible once the viewport has its canvas, i.e. is inside the tree.
	ansicht.canvas_transform = Transform2D(0.0, Vector2(massstab, massstab), 0.0, -bereich.position * massstab)
	var bild := Sprite2D.new()
	bild.name = name
	bild.texture = ansicht.get_texture()
	bild.centered = false
	bild.position = bereich.position
	bild.scale = Vector2.ONE / massstab
	bild.z_index = erste.z_index
	# The viewport stores colours already multiplied by alpha (soft road edge).
	var mischung := CanvasItemMaterial.new()
	mischung.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	bild.material = mischung
	bild.set_meta("ansicht", ansicht)
	bild.set_meta("quellen", quellen)
	eltern.add_child(bild)
	eltern.move_child(bild, erste.get_index())
	return bild


## Removes a baked picture and shows the original layers again.
static func entfernen(bild: Sprite2D) -> void:
	if bild == null or not is_instance_valid(bild):
		return
	for quelle in bild.get_meta("quellen", []):
		if is_instance_valid(quelle):
			quelle.visible = true
	var ansicht = bild.get_meta("ansicht", null)
	if ansicht != null and is_instance_valid(ansicht):
		ansicht.queue_free()
	bild.queue_free()


## Bounding box of several Line2Ds including their width, in the parent's coordinates.
static func linien_bereich(linien: Array) -> Rect2:
	var bereich := Rect2()
	var erster := true
	for linie: Line2D in linien:
		var rand := linie.width * 0.5 + 4.0
		for punkt in linie.points:
			var ort := linie.transform * punkt
			var stueck := Rect2(ort - Vector2(rand, rand), Vector2(rand, rand) * 2.0)
			bereich = stueck if erster else bereich.merge(stueck)
			erster = false
	return bereich
