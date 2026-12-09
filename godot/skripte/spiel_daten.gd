extends RefCounted

# Game values: towers, zombie types, wave composition and colour profiles.
# Check the balance: balance_test.ps1 (plays with exactly these values, report in export/balance_report.md).
#
# Balance change 2026-09-24 (finding from the balance report before the change):
#   MG nest       damage 14 -> 18, range 184 -> 200         (dealt only 2-5 % of the damage)
#   Sniper        damage 76 -> 70, cost 52 -> 58            (better than the MG in everything)
#   Flamethrower  damage 9 -> 8                             (plan branddruck reached the limit everywhere)
#   Defence drone damage 19 -> 24                           (weakest air tower)
#   Enemy health from wave 25 an extra +1.2 % per wave     (fully upgraded, the position never fell)
# Round 2 (finding from the first balance report after the change):
#   Raketenwerfer damage 118 -> 100                         (nur_raketenwerfer was the only plan to hold wave 80)
#   Flamethrower  damage 8 -> 7                             (branddruck 10-12 waves ahead of all others)

const TURM_DATEN := {
	"MG-Nest": {
		"kosten": 35,
		"reichweite": 200.0,
		"feuerrate": 0.34,
		"schaden": 18.0,
		"farbe": Color(0.22, 0.31, 0.22, 1.0),
		"lauf_farbe": Color(0.09, 0.09, 0.09, 1.0),
		"beschreibung": "Günstig und verlässlich gegen frühe Wellen."
	},
	"Scharfschütze": {
		"kosten": 58,
		"reichweite": 310.0,
		"feuerrate": 0.80,
		"schaden": 70.0,
		"farbe": Color(0.27, 0.34, 0.25, 1.0),
		"lauf_farbe": Color(0.18, 0.18, 0.18, 1.0),
		"beschreibung": "Hohe Reichweite für starke Einzelziele."
	},
	"Granatwerfer": {
		"kosten": 84,
		"reichweite": 228.0,
		"feuerrate": 2.45,
		"schaden": 66.0,
		"farbe": Color(0.35, 0.29, 0.19, 1.0),
		"lauf_farbe": Color(0.14, 0.12, 0.08, 1.0),
		"beschreibung": "Guter Flächenschaden, aber träge und teuer."
	},
	"Flammenwerfer": {
		"kosten": 68,
		"reichweite": 140.0,
		"feuerrate": 0.17,
		"schaden": 7.0,
		"farbe": Color(0.36, 0.24, 0.18, 1.0),
		"lauf_farbe": Color(0.18, 0.12, 0.09, 1.0),
		"beschreibung": "Kurze Reichweite, hält Gruppen mit Branddruck nieder."
	},
	"Flakpanzer": {
		"kosten": 74,
		"reichweite": 246.0,
		"feuerrate": 0.22,
		"schaden": 13.0,
		"farbe": Color(0.28, 0.36, 0.28, 1.0),
		"lauf_farbe": Color(0.10, 0.11, 0.10, 1.0),
		"beschreibung": "Schnelle Flak gegen nahe Flugziele."
	},
	"Raketenwerfer": {
		"kosten": 108,
		"reichweite": 396.0,
		"feuerrate": 1.32,
		"schaden": 100.0,
		"farbe": Color(0.36, 0.34, 0.28, 1.0),
		"lauf_farbe": Color(0.18, 0.20, 0.18, 1.0),
		"beschreibung": "Lange Reichweite und harter Treffer gegen schwere Luftziele."
	},
	"Abwehrdrohne": {
		"kosten": 62,
		"reichweite": 188.0,
		"feuerrate": 0.44,
		"schaden": 24.0,
		"farbe": Color(0.25, 0.31, 0.39, 1.0),
		"lauf_farbe": Color(0.72, 0.84, 0.96, 1.0),
		"beschreibung": "Reagiert schnell auf wechselnde Anflugrichtungen."
	}
}

const STANDARD_TURMTYPEN: Array[String] = ["MG-Nest", "Scharfschütze", "Granatwerfer"]

const ZOMBIE_TYPEN := {
	"Laeufer": {
		"name": "Läufer",
		"leben_faktor": 1.0,
		"tempo_faktor": 1.0,
		"groesse": 1.0,
		"belohnung": 5,
		"farbe": Color(0.97, 0.46, 0.43, 1.0),
		"kernfarbe": Color(1.0, 0.86, 0.84, 1.0)
	},
	"Sprinter": {
		"name": "Sprinter",
		"leben_faktor": 0.82,
		"tempo_faktor": 1.48,
		"groesse": 0.92,
		"belohnung": 6,
		"farbe": Color(0.96, 0.63, 0.30, 1.0),
		"kernfarbe": Color(1.0, 0.93, 0.78, 1.0)
	},
	"Brandlaeufer": {
		"name": "Brandläufer",
		"leben_faktor": 1.12,
		"tempo_faktor": 1.18,
		"groesse": 1.02,
		"belohnung": 8,
		"farbe": Color(0.93, 0.40, 0.16, 1.0),
		"kernfarbe": Color(1.0, 0.82, 0.42, 1.0),
		"verlangsamungs_resistenz": 0.45,
		"basis_schaden": 2,
		"todesschub_radius": 86.0,
		"todesschub_faktor": 1.18,
		"todesschub_dauer": 1.1
	},
	"Panzer": {
		"name": "Panzer",
		"leben_faktor": 1.95,
		"tempo_faktor": 0.82,
		"groesse": 1.12,
		"belohnung": 10,
		"farbe": Color(0.45, 0.62, 0.36, 1.0),
		"kernfarbe": Color(0.89, 0.97, 0.83, 1.0)
	},
	"Koloss": {
		"name": "Koloss",
		"leben_faktor": 3.2,
		"tempo_faktor": 0.72,
		"groesse": 1.28,
		"belohnung": 14,
		"farbe": Color(0.45, 0.36, 0.58, 1.0),
		"kernfarbe": Color(0.92, 0.88, 0.99, 1.0)
	},
	# 2026-12-09: map 4 only. Rises from the sea next to the road, swims to it and walks on from there.
	"Schwimmer": {
		"name": "Schwimmer",
		"leben_faktor": 0.95,
		"tempo_faktor": 1.05,
		"groesse": 0.98,
		"belohnung": 7,
		"farbe": Color(0.34, 0.60, 0.60, 1.0),
		"kernfarbe": Color(0.82, 0.95, 0.90, 1.0),
		"schwimmer": true
	},
	"Drohne": {
		"name": "Drohne",
		"leben_faktor": 0.78,
		"tempo_faktor": 0.72,
		"groesse": 1.26,
		"belohnung": 6,
		"farbe": Color(0.66, 0.76, 0.82, 1.0),
		"kernfarbe": Color(0.90, 0.97, 1.0, 1.0),
		"fliegend": true,
		"basis_schaden": 1
	},
	"Stoerdrohne": {
		"name": "Stördrohne",
		"leben_faktor": 1.16,
		"tempo_faktor": 0.81,
		"groesse": 1.42,
		"belohnung": 8,
		"farbe": Color(0.86, 0.58, 0.24, 1.0),
		"kernfarbe": Color(1.0, 0.89, 0.68, 1.0),
		"fliegend": true,
		"basis_schaden": 1
	},
	"Bomberdrohne": {
		"name": "Bomberdrohne",
		"leben_faktor": 2.15,
		"tempo_faktor": 0.56,
		"groesse": 1.72,
		"belohnung": 11,
		"farbe": Color(0.54, 0.44, 0.34, 1.0),
		"kernfarbe": Color(0.95, 0.84, 0.72, 1.0),
		"fliegend": true,
		"basis_schaden": 2
	}
}

# Composition of the waves per wave profile. Each tier applies from its minimum wave
# (highest matching first). A random roll 0..1 is checked against the ascending
# thresholds; if it is above all of them, the remaining type comes.
const WELLEN_MIX := {
	"standard": [
		[12, [["Koloss", 0.18], ["Panzer", 0.48], ["Sprinter", 0.75]], "Laeufer"],
		[8, [["Koloss", 0.08], ["Panzer", 0.36], ["Sprinter", 0.60]], "Laeufer"],
		[4, [["Panzer", 0.18], ["Sprinter", 0.40]], "Laeufer"],
		[0, [], "Laeufer"]
	],
	"sprinter_panzer": [
		[12, [["Koloss", 0.12], ["Panzer", 0.33], ["Brandlaeufer", 0.56], ["Sprinter", 0.84]], "Laeufer"],
		[8, [["Koloss", 0.05], ["Panzer", 0.24], ["Brandlaeufer", 0.46], ["Sprinter", 0.78]], "Laeufer"],
		[4, [["Panzer", 0.16], ["Brandlaeufer", 0.34], ["Sprinter", 0.70]], "Laeufer"],
		[0, [["Brandlaeufer", 0.18], ["Sprinter", 0.43]], "Laeufer"]
	],
	"luftabwehr": [
		[12, [["Bomberdrohne", 0.22], ["Stoerdrohne", 0.58]], "Drohne"],
		[7, [["Bomberdrohne", 0.12], ["Stoerdrohne", 0.46]], "Drohne"],
		[3, [["Stoerdrohne", 0.28]], "Drohne"],
		[0, [], "Drohne"]
	],
	"insel": [
		[12, [["Koloss", 0.10], ["Schwimmer", 0.20], ["Panzer", 0.38], ["Brandlaeufer", 0.59], ["Sprinter", 0.80]], "Laeufer"],
		[7, [["Schwimmer", 0.10], ["Panzer", 0.30], ["Brandlaeufer", 0.48], ["Sprinter", 0.74]], "Laeufer"],
		[3, [["Schwimmer", 0.08], ["Brandlaeufer", 0.23], ["Sprinter", 0.50]], "Laeufer"],
		[0, [["Brandlaeufer", 0.16], ["Sprinter", 0.46]], "Laeufer"]
	]
}


static func waehle_zombie_typ(wellenstufe: int, profil: String, wurf: float) -> Dictionary:
	var stufen: Array = WELLEN_MIX.get(profil, WELLEN_MIX["standard"])
	for stufe in stufen:
		if wellenstufe < int(stufe[0]):
			continue
		for eintrag in stufe[1]:
			if wurf < float(eintrag[1]):
				return ZOMBIE_TYPEN[eintrag[0]]
		return ZOMBIE_TYPEN[stufe[2]]
	return ZOMBIE_TYPEN["Laeufer"]


static func zufallswelle(stufe: int, profil: String) -> Dictionary:
	var titel := "Spähtrupp"
	if stufe >= 4:
		titel = "Durchbruch"
	if stufe >= 8:
		titel = "Massenansturm"
	var anzahl := 5 + stufe * 2 + int(stufe / 3)
	var leben := 48.0 + stufe * 12.0
	var geschwindigkeit := 46.0
	if profil == "sprinter_panzer":
		if stufe >= 3:
			titel = "Stoßtrupp"
		if stufe >= 7:
			titel = "Kesseldruck"
		anzahl = 4 + stufe * 2 + int(stufe / 3)
		leben = 62.0 + stufe * 15.0
		geschwindigkeit = 48.0
	elif profil == "luftabwehr":
		titel = "Luftspäher"
		if stufe >= 4:
			titel = "Sättigungsangriff"
		if stufe >= 8:
			titel = "Schwarmkeil"
		anzahl = 6 + stufe * 2 + int(stufe / 2)
		# Balance 2026-12-09: was 44 + 14 per wave; every plan held all 60 waves.
		leben = 52.0 + stufe * 17.0
		geschwindigkeit = 29.0
	elif profil == "insel":
		titel = "Landungsstoß"
		if stufe >= 4:
			titel = "Nebelwelle"
		if stufe >= 8:
			titel = "Küstenbruch"
		anzahl = 6 + stufe * 3 + int(stufe / 2)
		leben = 62.0 + stufe * 18.0
		geschwindigkeit = 43.0
	leben *= spaetwellen_leben_faktor(stufe)
	if profil == "luftabwehr":
		# Air waves grow a little faster late on (x1.18 at wave 60 on top).
		leben *= 1.0 + 0.005 * float(maxi(stufe - SPAETWELLEN_AB, 0))
	return {
		"titel": titel,
		"anzahl": anzahl,
		"leben": leben,
		"geschwindigkeit": geschwindigkeit
	}


# Fully upgraded towers do not get stronger any more, but the enemies only grow linearly.
# So from wave 25 their health grows extra: wave 50 x1.30, wave 60 x1.42.
const SPAETWELLEN_AB := 25
const SPAETWELLEN_ZUWACHS := 0.012


static func spaetwellen_leben_faktor(stufe: int) -> float:
	return 1.0 + SPAETWELLEN_ZUWACHS * float(maxi(stufe - SPAETWELLEN_AB, 0))


static func spawn_fluss_abstand(welle: int, profil: String) -> float:
	var spaetwellen_bonus: float = 0.0
	if welle >= 20:
		spaetwellen_bonus += 2.0
	if welle >= 30:
		spaetwellen_bonus += 2.0
	if welle >= 40:
		spaetwellen_bonus += 3.0
	if welle >= 50:
		spaetwellen_bonus += 3.0
	match profil:
		"luftabwehr":
			return 16.0 + spaetwellen_bonus
		"sprinter_panzer":
			return 25.0 + spaetwellen_bonus
		"insel":
			return 24.0 + spaetwellen_bonus
	return 23.0 + spaetwellen_bonus


static func farbprofil_anwenden(typ_daten: Dictionary, profil: String) -> Dictionary:
	if profil == "standard":
		return typ_daten
	var angepasst := typ_daten.duplicate(true)
	var name := String(angepasst.get("name", ""))
	if profil == "asche":
		angepasst["farbe"] = Color(0.72, 0.58, 0.38, 1.0).lerp(Color(typ_daten.get("farbe", Color.WHITE)), 0.35)
		angepasst["kernfarbe"] = Color(0.98, 0.88, 0.62, 1.0).lerp(Color(typ_daten.get("kernfarbe", Color.WHITE)), 0.25)
		if name.contains("Sprinter"):
			angepasst["farbe"] = Color(0.88, 0.52, 0.22, 1.0)
			angepasst["kernfarbe"] = Color(1.0, 0.86, 0.58, 1.0)
		elif name.contains("Panzer"):
			angepasst["farbe"] = Color(0.56, 0.48, 0.30, 1.0)
			angepasst["kernfarbe"] = Color(0.90, 0.82, 0.62, 1.0)
		elif name.contains("Koloss"):
			angepasst["farbe"] = Color(0.40, 0.32, 0.22, 1.0)
			angepasst["kernfarbe"] = Color(0.82, 0.70, 0.48, 1.0)
	elif profil == "kueste":
		angepasst["farbe"] = Color(0.56, 0.70, 0.56, 1.0).lerp(Color(typ_daten.get("farbe", Color.WHITE)), 0.45)
		angepasst["kernfarbe"] = Color(0.88, 0.95, 0.82, 1.0).lerp(Color(typ_daten.get("kernfarbe", Color.WHITE)), 0.30)
		if name.contains("Brand"):
			angepasst["farbe"] = Color(0.90, 0.46, 0.22, 1.0)
			angepasst["kernfarbe"] = Color(1.0, 0.88, 0.54, 1.0)
		elif name.contains("Panzer"):
			angepasst["farbe"] = Color(0.38, 0.54, 0.42, 1.0)
			angepasst["kernfarbe"] = Color(0.84, 0.92, 0.82, 1.0)
	return angepasst
