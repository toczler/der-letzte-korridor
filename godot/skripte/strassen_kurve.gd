extends RefCounted
## Turns a polyline (road or zombie route) into a smooth curve through the same points
## (centripetal Catmull-Rom: no loops or overshoot at sharp bends).
## Besides the points it returns for every new point the position in the original
## polyline (index + fraction), so tower targeting keeps measuring progress in waypoints.

const ABSTAND := 16.0


static func glaetten(punkte: PackedVector2Array, abstand: float = ABSTAND) -> Dictionary:
	var anzahl := punkte.size()
	if anzahl < 3:
		var stufen := PackedFloat32Array()
		for i in range(anzahl):
			stufen.append(float(i))
		return {"punkte": punkte, "stufen": stufen}
	var ergebnis := PackedVector2Array()
	var stufen := PackedFloat32Array()
	for i in range(anzahl - 1):
		var p1 := punkte[i]
		var p2 := punkte[i + 1]
		# Mirror the end points so the first and last piece run straight.
		var p0 := punkte[i - 1] if i > 0 else p1 * 2.0 - p2
		var p3 := punkte[i + 2] if i + 2 < anzahl else p2 * 2.0 - p1
		var schritte := maxi(1, ceili(p1.distance_to(p2) / abstand))
		for s in range(schritte):
			var t := float(s) / float(schritte)
			ergebnis.append(_punkt(p0, p1, p2, p3, t))
			stufen.append(float(i) + t)
	ergebnis.append(punkte[anzahl - 1])
	stufen.append(float(anzahl - 1))
	return {"punkte": ergebnis, "stufen": stufen}


## Closed outline (island, sandbank): smooth curve through the same corners.
static func rund(punkte: PackedVector2Array, abstand: float = ABSTAND) -> PackedVector2Array:
	var anzahl := punkte.size()
	if anzahl < 3:
		return punkte
	var ergebnis := PackedVector2Array()
	for i in range(anzahl):
		var p0 := punkte[(i - 1 + anzahl) % anzahl]
		var p1 := punkte[i]
		var p2 := punkte[(i + 1) % anzahl]
		var p3 := punkte[(i + 2) % anzahl]
		var schritte := maxi(1, ceili(p1.distance_to(p2) / abstand))
		for s in range(schritte):
			ergebnis.append(_punkt(p0, p1, p2, p3, float(s) / float(schritte)))
	return ergebnis


static func _punkt(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t0 := 0.0
	var t1 := t0 + maxf(sqrt(p0.distance_to(p1)), 0.001)
	var t2 := t1 + maxf(sqrt(p1.distance_to(p2)), 0.001)
	var t3 := t2 + maxf(sqrt(p2.distance_to(p3)), 0.001)
	var tt := lerpf(t1, t2, t)
	var a1 := p0 * (t1 - tt) / (t1 - t0) + p1 * (tt - t0) / (t1 - t0)
	var a2 := p1 * (t2 - tt) / (t2 - t1) + p2 * (tt - t1) / (t2 - t1)
	var a3 := p2 * (t3 - tt) / (t3 - t2) + p3 * (tt - t2) / (t3 - t2)
	var b1 := a1 * (t2 - tt) / (t2 - t0) + a2 * (tt - t0) / (t2 - t0)
	var b2 := a2 * (t3 - tt) / (t3 - t1) + a3 * (tt - t1) / (t3 - t1)
	return b1 * (t2 - tt) / (t2 - t1) + b2 * (tt - t1) / (t2 - t1)
