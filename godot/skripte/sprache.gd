extends RefCounted
## German/English. The German texts are the message ids (scenes and tr() in the scripts);
## this table holds the English texts. Controls translate their texts automatically,
## formatted texts go through tr() before the % operator.

const AUDIO_EINSTELLUNGEN := preload("res://skripte/audio_einstellungen.gd")
const SPRACHEN := ["de", "en"]
const NAMEN := {"de": "Deutsch", "en": "English"}

static var _eingerichtet := false


## Registers the English table once and sets the saved language
## (or the system language on first start: German stays German, everything else English).
static func einrichten() -> void:
	if not _eingerichtet:
		var uebersetzung := Translation.new()
		uebersetzung.locale = "en"
		for de in EN:
			uebersetzung.add_message(de, EN[de])
		TranslationServer.add_translation(uebersetzung)
		_eingerichtet = true
	TranslationServer.set_locale(aktuelle())


static func aktuelle() -> String:
	var gespeichert := String(AUDIO_EINSTELLUNGEN.lade().get("sprache", ""))
	if gespeichert in SPRACHEN:
		return gespeichert
	return "de" if OS.get_locale_language() == "de" else "en"


static func setzen(code: String) -> void:
	var daten := AUDIO_EINSTELLUNGEN.lade()
	daten["sprache"] = code
	AUDIO_EINSTELLUNGEN.speichere(daten)
	einrichten()


static func ist_deutsch() -> bool:
	return TranslationServer.get_locale().begins_with("de")


## For static code without a node (tr() needs an object).
static func t(text: String) -> String:
	return String(TranslationServer.translate(text))


const EN := {
	# Main menu
	"EINSATZKOMMANDO EUROPA": "TASK FORCE EUROPE",
	"Verteidige die Stellung, halte den Korridor und stoppe die Infektionswellen.": "Defend the position, hold the corridor and stop the waves of infection.",
	"Einsatzraum wählen": "Choose a sector",
	"Einsatzraum": "Sector",
	"Einsatzraum 1": "Sector 1",
	"Einsatzraum 2": "Sector 2",
	"Einsatzraum 3": "Sector 3",
	"Einsatzraum 4": "Sector 4",
	"Korridor": "Corridor",
	"Schleife": "Loop",
	"Luftabwehr": "Air defence",
	"Insel": "Island",
	"Klassischer Korridor mit langem Außenbogen zum Bunker.": "Classic corridor with a long outer bend to the bunker.",
	"Weite Schleife mit Rückbogen, eigener Musik und Flammenwerfer-Unterstützung.": "Wide loop that bends back, with its own music and flamethrower support.",
	"Luftabwehr ohne feste Wege. Flugzombies greifen den Bunker aus zufälligen Richtungen an.": "Air defence without fixed routes. Flying zombies attack the bunker from random directions.",
	"Inselverteidigung mit Küstenstraße zum Bunker, Küstennebel und seltenen Versorgungsdrops.": "Island defence with a coast road to the bunker, coastal fog and rare supply drops.",
	"Läufer, Sprinter, Panzer, ab Welle 8 Kolosse": "Runners, sprinters, tanks, colossi from wave 8",
	"Sprinter, Brandläufer, Panzer, ab Welle 8 Kolosse": "Sprinters, burning runners, tanks, colossi from wave 8",
	"Drohnen, Stördrohnen, ab Welle 7 Bomberdrohnen": "Drones, jammer drones, bomber drones from wave 7",
	"Läufer, Sprinter, Brandläufer, Panzer, ab Welle 3 Schwimmer, ab Welle 12 Kolosse": "Runners, sprinters, burning runners, tanks, swimmers from wave 3, colossi from wave 12",
	"MG-Nester halten frühe Wellen günstig.": "MG nests hold early waves cheaply.",
	"Scharfschützen räumen Panzer und Kolosse weg.": "Snipers clear away tanks and colossi.",
	"Granatwerfer nur dort, wo Gruppen wirklich clustern.": "Grenade launchers only where groups really bunch up.",
	"Sprinter und Brandläufer kommen früh: Flammenwerfer an die Schleife.": "Sprinters and burning runners come early: put flamethrowers at the loop.",
	"Brandläufer treiben beim Tod ihre Nachbarn an. Nicht erst kurz vor dem Bunker ausschalten.": "Burning runners speed up their neighbours when they die. Do not wait until they reach the bunker.",
	"Die Straße kreuzt sich vor dem Bunker: dort wirkt Flächenschaden doppelt.": "The road crosses itself before the bunker: area damage counts twice there.",
	"Angriffe kommen von allen Seiten: den Ring um den Bunker gleichmäßig besetzen.": "Attacks come from all sides: cover the ring around the bunker evenly.",
	"Flakpanzer gegen schnelle Drohnen, Raketenwerfer gegen schwere Bomberdrohnen.": "AA tanks against fast drones, missile launchers against heavy bomber drones.",
	"Abwehrdrohnen schließen Lücken zwischen den Sektoren.": "Defence drones close the gaps between the sectors.",
	"Küstennebel: alle Türme haben 14 % weniger Reichweite.": "Coastal fog: all towers have 14 % less range.",
	"Die Wellen sind größer als anderswo. Früh in Flächenschaden investieren.": "The waves are bigger than elsewhere. Invest in area damage early.",
	"Schwimmer steigen neben der Straße aus dem Meer: nicht nur den Anfang der Straße besetzen.": "Swimmers rise from the sea beside the road: do not only guard the start of the road.",
	"Treibgut-Drops bringen Vorräte, also einsammeln.": "Flotsam drops bring supplies, so collect them.",
	"Bereit. Einsatzraum wählen (1–4), Enter startet.": "Ready. Choose a sector (1–4), Enter starts.",
	"Bestwert Welle %d": "Best: wave %d",
	"noch nicht gespielt": "not played yet",
	"[color=%s]Türme:[/color] %s\n[color=%s]Gegner:[/color] %s": "[color=%s]Towers:[/color] %s\n[color=%s]Enemies:[/color] %s",
	"Welle %d": "Wave %d",
	"Operation startet.": "Operation starting.",
	"Einstellungen gespeichert.": "Settings saved.",
	"Bestwerte": "Best waves",
	"Einstellungen": "Settings",
	"Musik": "Music",
	"Effekte": "Effects",
	"Vollbild": "Fullscreen",
	"Sprache": "Language",
	"Musik ein/aus": "Music on/off",
	"Soundeffekte ein/aus": "Sound effects on/off",
	"Fenstergröße (nur ohne Vollbild)": "Window size (only without fullscreen)",
	"Operation beginnen": "Begin operation",
	"Spiel beenden": "Quit game",

	# Towers
	"MG-Nest": "MG nest",
	"Scharfschütze": "Sniper",
	"Granatwerfer": "Grenade launcher",
	"Flammenwerfer": "Flamethrower",
	"Abwehrdrohne": "Defence drone",
	"Flakpanzer": "AA Tank",
	"Raketenwerfer": "Missile Launcher",
	"Günstig und verlässlich gegen frühe Wellen.": "Cheap and reliable against early waves.",
	"Hohe Reichweite für starke Einzelziele.": "Long range for strong single targets.",
	"Guter Flächenschaden, aber träge und teuer.": "Good area damage, but slow and expensive.",
	"Kurze Reichweite, hält Gruppen mit Branddruck nieder.": "Short range, keeps groups down with fire.",
	"Schnelle Flak gegen nahe Flugziele.": "Fast flak against nearby air targets.",
	"Lange Reichweite und harter Treffer gegen schwere Luftziele.": "Long range and hard hits against heavy air targets.",
	"Reagiert schnell auf wechselnde Anflugrichtungen.": "Reacts quickly to changing attack directions.",
	# Target modes
	"Automatik": "Automatic",
	"Nächster": "Nearest",
	"Stärkster": "Strongest",
	"Gruppe": "Group",
	"Sprinter": "Sprinter",
	# Specialisations
	"Unterdrückung": "Suppression",
	"Treffer verlangsamen Gegner kurz.": "Hits slow enemies down briefly.",
	"Gurtfeuer": "Belt fire",
	"Höhere Feuerrate, etwas weniger Reichweite.": "Higher rate of fire, a bit less range.",
	"Panzerbrecher": "Armour breaker",
	"Mehr Schaden gegen Panzer und Kolosse.": "More damage against tanks and colossi.",
	"Aufklärung": "Recon",
	"Mehr Reichweite und schnellere Zielerfassung.": "More range and faster targeting.",
	"Splitterladung": "Fragmentation",
	"Größerer Sprengradius mit breiterem Schaden.": "Bigger blast radius with wider damage.",
	"Hohlladung": "Shaped charge",
	"Mehr Einschlagsschaden, kleinerer Radius.": "More impact damage, smaller radius.",
	"Brandgel": "Fire gel",
	"Längere Branddauer und starker Flächendruck.": "Longer burning and strong area pressure.",
	"Druckstoß": "Pressure blast",
	"Mehr Direktschaden und stärkere Verlangsamung.": "More direct damage and stronger slowdown.",
	"Spurfeuer": "Tracer fire",
	"Mehr Feuerrate gegen schnelle Flugziele.": "Higher rate of fire against fast air targets.",
	"Zielrechner": "Fire computer",
	"Mehr Reichweite und bessere Priorisierung schwerer Luftziele.": "More range and better priority for heavy air targets.",
	"Radarlink": "Radar link",
	"Größere Reichweite und schnellere Zielerfassung.": "Longer range and faster targeting.",
	"Sprengkopf": "Warhead",
	"Mehr Schaden gegen schwere Luftziele.": "More damage against heavy air targets.",
	"Abfangkurs": "Intercept course",
	"Mehr Reichweite und schneller gegen nahe Richtungswechsel.": "More range and quicker against close changes of direction.",
	"Mikroraketen": "Micro missiles",
	"Kleiner Flächeneffekt gegen enge Fluggruppen.": "Small area effect against tight groups of flyers.",
	# Wave names
	"Spähtrupp": "Scouts",
	"Durchbruch": "Breakthrough",
	"Massenansturm": "Mass assault",
	"Stoßtrupp": "Assault squad",
	"Kesseldruck": "Encirclement",
	"Luftspäher": "Air scouts",
	"Sättigungsangriff": "Saturation attack",
	"Schwarmkeil": "Swarm wedge",
	"Landungsstoß": "Landing assault",
	"Nebelwelle": "Fog wave",
	"Küstenbruch": "Coast breach",

	# HUD (scenes)
	"Bauen": "Build",
	"Turm": "Tower",
	"Boni": "Bonuses",
	"Beschreibung": "Description",
	"Admin": "Admin",
	"Admin (F1)": "Admin (F1)",
	"Menü": "Menu",
	"Aufwerten": "Upgrade",
	"Abreißen": "Demolish",
	"Abbrechen": "Cancel",
	"Abriss bestätigen": "Confirm demolition",
	"Ja, abreißen": "Yes, demolish",
	"Willst du den Turm wirklich abreißen?": "Do you really want to demolish the tower?",
	"Spezialisierung wählen:": "Choose a specialisation:",
	"Zielmodus: Automatik": "Target mode: Automatic",
	"Stufe 1/6": "Level 1/6",
	"Welle 1 starten": "Start wave 1",
	"Bereit.": "Ready.",
	"Einsatzmenü": "Mission menu",
	"Fortsetzen": "Resume",
	"Neustart": "Restart",
	"Hauptmenü": "Main menu",
	"Stellung verloren": "Position lost",
	"Die Stellung wurde überrannt.": "The position was overrun.",
	"+100 Vorräte": "+100 supplies",
	"+5 Bunker": "+5 bunker",
	"Wellen automatisch starten": "Start waves automatically",
	"Drops automatisch aufheben": "Pick up drops automatically",
	"Nächste Runde": "Next round",
	"Setzen": "Set",
	"Auto-Wellen aus · Auto-Drops aus": "Auto waves off · auto drops off",
	"KRIT": "CRIT",
	"Tasten: 1–7 Turmtyp · Leertaste nächste Welle · U aufwerten · T Zielmodus · Entf abreißen · Rechtsklick/Esc Auswahl aufheben · F1 Admin · F2 Menü": "Keys: 1–7 tower type · Space next wave · U upgrade · T target mode · Del demolish · Right click/Esc clear selection · F1 admin · F2 menu",
	"Admin-Menü (F1)": "Admin menu (F1)",
	"Aktuelle Welle": "Current wave",
	"Bunkerleben": "Bunker health",
	"Einsatzmenü (F2 oder Esc)": "Mission menu (F2 or Esc)",
	"Nächste Welle starten (Leertaste)": "Start the next wave (Space)",
	"Turm abreißen, 60 % der Kosten zurück (Entf)": "Demolish the tower, 60 % of the cost back (Del)",
	"Turm aufwerten (U)": "Upgrade the tower (U)",
	"Vorräte": "Supplies",
	"Zielmodus wechseln (T)": "Change target mode (T)",

	# HUD (code)
	"Welle läuft · %d": "Wave running · %d",
	"Welle %d starten": "Start wave %d",
	"Nächste Welle: %d Gegner (%s)": "Next wave: %d enemies (%s)",
	"%s (Taste %d)\n%s": "%s (key %d)\n%s",
	"%s\n[color=%s]Reichweite %.0f · Schaden %.0f\nSchuss alle %s s[/color]": "%s\n[color=%s]Range %.0f · damage %.0f\nShot every %s s[/color]",
	"Stufe %d/%d": "Level %d/%d",
	"[cell]Schaden   [/cell][cell]%.0f[/cell]": "[cell]Damage   [/cell][cell]%.0f[/cell]",
	"[cell]Reichweite   [/cell][cell]%.0f[/cell]": "[cell]Range   [/cell][cell]%.0f[/cell]",
	"[cell]Krit   [/cell][cell]%.0f %% · ×%s[/cell]": "[cell]Crit   [/cell][cell]%.0f %% · ×%s[/cell]",
	"[cell]Abschüsse   [/cell][cell]%d[/cell]": "[cell]Kills   [/cell][cell]%d[/cell]",
	"[cell]Gesamtschaden   [/cell][cell]%.0f[/cell]": "[cell]Total damage   [/cell][cell]%.0f[/cell]",
	"[color=%s]Spezialisierung:[/color] %s": "[color=%s]Specialisation:[/color] %s",
	"Zielmodus: %s": "Target mode: %s",
	"Aufwerten · %d": "Upgrade · %d",
	"Maximalstufe": "Maximum level",
	"Abreißen · +%d": "Demolish · +%d",
	"Willst du %s wirklich abreißen?": "Do you really want to demolish the %s?",
	"KRIT %s": "CRIT %s",

	# Battlefield messages
	"Bereit. Wähle einen Turmtyp und sichere die Strecke.": "Ready. Choose a tower type and secure the road.",
	"Reichweite +%.0f (%d)": "Range +%.0f (%d)",
	"Krit +%.0f%% (%d)": "Crit +%.0f%% (%d)",
	"Auto-Wellen %s · Auto-Drops %s": "Auto waves %s · auto drops %s",
	"an": "on",
	"aus": "off",
	"Ausgewählt: %s.": "Selected: %s.",
	"%s ist bereits belegt.": "%s is already taken.",
	"Nicht genug Vorräte für %s (%d nötig).": "Not enough supplies for %s (%d needed).",
	"Turm konnte nicht geladen werden.": "The tower could not be loaded.",
	"%s errichtet auf %s.": "%s built on %s.",
	"%s ist belegt. Klick auf den Turm zeigt Details.": "%s is taken. Click the tower for details.",
	"Bauen auf %s: %s für %d Vorräte.": "Build on %s: %s for %d supplies.",
	"Kein Turm ausgewählt.": "No tower selected.",
	"Dieser Turm hat die Maximalstufe erreicht.": "This tower has reached the maximum level.",
	"Nicht genug Vorräte für das Upgrade (%d nötig).": "Not enough supplies for the upgrade (%d needed).",
	"Upgrade konnte nicht ausgeführt werden.": "The upgrade could not be done.",
	"%s auf Stufe %d aufgewertet.": "%s upgraded to level %d.",
	"Zielmodus: %s.": "Target mode: %s.",
	"Spezialisierung aktiv: %s.": "Specialisation active: %s.",
	"Turm kann nicht abgerissen werden.": "The tower cannot be demolished.",
	"Turm abgerissen. Rückerstattung: %d Vorräte.": "Tower demolished. Refund: %d supplies.",
	"Bauplatz": "Build spot",
	"Bauplatz %d": "Build spot %d",
	"Welle läuft bereits.": "A wave is already running.",
	"Welle %d beginnt: %s": "Wave %d begins: %s",
	"Brandläufer durchgebrochen. Bunker erleidet %d Schaden.": "Burning runner broke through. The bunker takes %d damage.",
	"Bunker getroffen: -%d.": "Bunker hit: -%d.",
	"Welle %d abgewehrt.": "Wave %d repelled.",
	"Hängende Welle bereinigt.": "Stuck wave cleaned up.",
	"Sanitätskiste aufgenommen. +%d Bunker.": "Medical crate picked up. +%d bunker.",
	"Sanitätskiste umgewandelt. +5 Vorräte.": "Medical crate converted. +5 supplies.",
	"Signalboje geborgen. +Reichweite für %d Wellen.": "Signal buoy recovered. +range for %d waves.",
	"Zielrechner geborgen. Mehr Krit-Chance für die nächste Welle.": "Fire computer recovered. More crit chance for the next wave.",
	"EMP-Zünder geborgen. Alle Zombies kurz verlangsamt.": "EMP detonator recovered. All zombies briefly slowed down.",
	"Treibgut geborgen. +%d Vorräte.": "Flotsam recovered. +%d supplies.",
	"Vorratskiste geborgen. +%d Vorräte.": "Supply crate recovered. +%d supplies.",
	"Admin-Menü %s.": "Admin menu %s.",
	"geöffnet": "opened",
	"geschlossen": "closed",
	"Admin: 100 Vorräte hinzugefügt.": "Admin: 100 supplies added.",
	"Admin: Bunker repariert.": "Admin: bunker repaired.",
	"Auto-Wellen %s.": "Auto waves %s.",
	"Auto-Drops %s.": "Auto drops %s.",
	"aktiv": "on",
	"deaktiviert": "off",
	"Runde kann nur zwischen Wellen gesetzt werden.": "The round can only be set between waves.",
	"Nächste Welle auf Runde %d gesetzt.": "Next wave set to round %d.",
	"FPS %d · %.1f ms\nZombies %d · Türme %d\nProjektile %d · Drops %d\nPopups %d · Treffer %d\nOffene Spawns %d": "FPS %d · %.1f ms\nZombies %d · towers %d\nProjectiles %d · drops %d\nPopups %d · hits %d\nPending spawns %d",
	"Einsatzmenü geöffnet.": "Mission menu opened.",
	"Einsatz fortgesetzt.": "Mission resumed.",
	"Neuer Bestwert auf dieser Karte!": "New best on this map!",
	"Bestwert auf dieser Karte: Welle %d.": "Best on this map: wave %d.",
	"%s\nErreicht: Welle %d. %s": "%s\nReached: wave %d. %s",
	"Spiel verloren.": "Game lost.",
	"Einsatzraum 2 aktiv. Flammenwerfer verfügbar.": "Sector 2 active. Flamethrower available.",
	"Einsatzraum 3 aktiv. Luftabwehr um den Bunker aufbauen.": "Sector 3 active. Build air defence around the bunker.",
	"Einsatzraum 4 aktiv. Küstennebel, Brandwind und Treibgut-Drops sind aktiv.": "Sector 4 active. Coastal fog, fire wind and flotsam drops are active.",
}
