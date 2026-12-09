extends SceneTree

# Sums up the JSON results of balance_test.gd in a Markdown report.
# Usage: godot --headless --path godot -s res://werkzeuge/balance_bericht.gd -- ordner=<runs folder> datei=<report.md>

const KARTEN := {
	"1": "Einsatzraum 1 · Korridor",
	"2": "Einsatzraum 2 · Schleife",
	"3": "Einsatzraum 3 · Luftabwehr",
	"4": "Einsatzraum 4 · Insel"
}

var _ordner := ""
var _datei := "user://BALANCE_BERICHT.md"


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var teile := argument.split("=", true, 1)
		if teile.size() == 2 and teile[0] == "ordner":
			_ordner = teile[1]
		elif teile.size() == 2 and teile[0] == "datei":
			_datei = teile[1]
	var laeufe := _laeufe_lesen()
	var datei := FileAccess.open(_datei, FileAccess.WRITE)
	if datei == null:
		print("BERICHT FEHLER: %s nicht beschreibbar" % _datei)
		quit(1)
		return
	datei.store_string(_bericht(laeufe))
	datei.close()
	print("BERICHT geschrieben: %s (%d Läufe)" % [_datei, laeufe.size()])
	quit(0)


func _laeufe_lesen() -> Array:
	var ergebnis := []
	var verzeichnis := DirAccess.open(_ordner)
	if verzeichnis == null:
		return ergebnis
	for name in verzeichnis.get_files():
		if not name.ends_with(".json"):
			continue
		var daten = JSON.parse_string(FileAccess.get_file_as_string(_ordner.path_join(name)))
		if daten is Dictionary and String(daten.get("ende", "")) not in ["fehler", "plan_passt_nicht"]:
			ergebnis.append(daten)
	return ergebnis


static func _komma(wert: float, stellen: int = 1) -> String:
	return String.num(wert, stellen).pad_decimals(stellen).replace(".", ",")


func _bericht(laeufe: Array) -> String:
	var zeilen: Array[String] = []
	var max_welle := 0
	var seeds := {}
	for lauf in laeufe:
		max_welle = maxi(max_welle, int(lauf["max_welle"]))
		seeds[int(lauf["seed"])] = true
	zeilen.append("# Balance-Bericht")
	zeilen.append("")
	zeilen.append("Erstellt: %s · %d Läufe · %d Läufe je Plan · Wellenlimit %d" % [Time.get_datetime_string_from_system().replace("T", " "), laeufe.size(), seeds.size(), max_welle])
	zeilen.append("")
	zeilen.append("Gemessen mit dem echten Spiel (`werkzeuge/balance_test.gd`): Partie ab Welle 1 mit 180 Vorräten und 20 Bunkerleben.")
	zeilen.append("Türme werden in der Reihenfolge des Bauplans auf den Platz mit der größten Streckenabdeckung gebaut,")
	zeilen.append("danach wird immer das billigste Upgrade gekauft; Spezialisierung: jeweils die erste Option. Drops werden automatisch eingesammelt.")
	zeilen.append("„Wellen“ = überstandene Wellen. Steht ein Wert am Limit, hätte der Plan vermutlich noch länger gehalten.")
	zeilen.append("Zeitraffer 2× (geprüft: gleiche Ergebnisse wie ohne Zeitraffer). Zufallsstreuung: derselbe Plan schwankt um etwa ±2 Wellen,")
	zeilen.append("Unterschiede unter 3 Wellen sind also kein sicherer Befund.")
	zeilen.append("")
	for level in ["1", "2", "3", "4"]:
		var level_laeufe := laeufe.filter(func(lauf): return String(lauf["level"]) == level)
		if level_laeufe.is_empty():
			continue
		zeilen.append_array(_abschnitt_level(level, level_laeufe))
	return "\n".join(zeilen) + "\n"


func _abschnitt_level(level: String, laeufe: Array) -> Array[String]:
	var zeilen: Array[String] = ["## %s" % KARTEN.get(level, "Level " + level), ""]
	var plaene := {}
	for lauf in laeufe:
		var plan := String(lauf["plan"])
		if not plaene.has(plan):
			plaene[plan] = []
		plaene[plan].append(lauf)
	var zusammenfassung := []
	for plan in plaene.keys():
		var liste: Array = plaene[plan]
		var wellen := []
		var am_limit := 0
		var spielzeit := 0.0
		var upgrades := 0.0
		for lauf in liste:
			wellen.append(int(lauf["ueberlebte_wellen"]))
			if String(lauf["ende"]) != "verloren":
				am_limit += 1
			spielzeit += float(lauf["spielzeit_s"])
			upgrades += float(lauf["upgrades"])
		var summe := 0.0
		for welle in wellen:
			summe += welle
		zusammenfassung.append({
			"plan": plan, "anzahl": liste.size(), "schnitt": summe / liste.size(),
			"min": wellen.min(), "max": wellen.max(), "am_limit": am_limit,
			"spielzeit": spielzeit / liste.size(), "upgrades": upgrades / liste.size()
		})
	zusammenfassung.sort_custom(func(a, b): return a["schnitt"] > b["schnitt"])
	zeilen.append("| Plan | Läufe | Ø Wellen | Min–Max | am Limit | Ø Spieldauer | Ø Upgrades |")
	zeilen.append("|---|---|---|---|---|---|---|")
	for eintrag in zusammenfassung:
		zeilen.append("| %s | %d | **%s** | %d–%d | %d/%d | %s min | %s |" % [
			eintrag["plan"], eintrag["anzahl"], _komma(eintrag["schnitt"]), eintrag["min"], eintrag["max"],
			eintrag["am_limit"], eintrag["anzahl"], _komma(eintrag["spielzeit"] / 60.0), _komma(eintrag["upgrades"])
		])
	zeilen.append("")
	zeilen.append_array(_abschnitt_tuerme(laeufe))
	var bester: Dictionary = zusammenfassung[0]
	var schwaechster: Dictionary = zusammenfassung[zusammenfassung.size() - 1]
	zeilen.append("Stärkster Plan: **%s** (Ø %s Wellen), schwächster: **%s** (Ø %s Wellen)." % [
		bester["plan"], _komma(bester["schnitt"]), schwaechster["plan"], _komma(schwaechster["schnitt"])
	])
	zeilen.append("")
	return zeilen


func _abschnitt_tuerme(laeufe: Array) -> Array[String]:
	var typen := {}
	var gesamt_schaden := 0.0
	for lauf in laeufe:
		var turmtypen: Dictionary = lauf["turmtypen"]
		for typ in turmtypen.keys():
			if not typen.has(typ):
				typen[typ] = {"anzahl": 0, "schaden": 0.0, "abschuesse": 0}
			typen[typ]["anzahl"] += int(turmtypen[typ]["anzahl"])
			typen[typ]["schaden"] += float(turmtypen[typ]["schaden"])
			typen[typ]["abschuesse"] += int(turmtypen[typ]["abschuesse"])
			gesamt_schaden += float(turmtypen[typ]["schaden"])
	var zeilen: Array[String] = [
		"Türme über alle Pläne dieser Karte (Schaden und Abschüsse je gebautem Turm):",
		"",
		"| Turm | gebaut | Anteil Gesamtschaden | Schaden je Turm | Abschüsse je Turm |",
		"|---|---|---|---|---|"
	]
	var sortiert := typen.keys()
	sortiert.sort_custom(func(a, b): return typen[a]["schaden"] / maxf(typen[a]["anzahl"], 1) > typen[b]["schaden"] / maxf(typen[b]["anzahl"], 1))
	for typ in sortiert:
		var eintrag: Dictionary = typen[typ]
		var anzahl := maxi(int(eintrag["anzahl"]), 1)
		zeilen.append("| %s | %d | %s %% | %s | %s |" % [
			typ, eintrag["anzahl"], _komma(eintrag["schaden"] * 100.0 / maxf(gesamt_schaden, 1.0)),
			_tausender(eintrag["schaden"] / anzahl), _komma(float(eintrag["abschuesse"]) / anzahl)
		])
	zeilen.append("")
	return zeilen


static func _tausender(wert: float) -> String:
	var text := str(int(round(wert)))
	var ergebnis := ""
	while text.length() > 3:
		ergebnis = "." + text.substr(text.length() - 3) + ergebnis
		text = text.substr(0, text.length() - 3)
	return text + ergebnis
