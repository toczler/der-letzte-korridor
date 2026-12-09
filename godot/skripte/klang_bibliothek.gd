extends RefCounted

# Synthesizes all sounds of the game and keeps them in memory.
# Earlier every hit and death sound was computed again for every event;
# now every sound is created exactly once per program start.

const AUDIO_EINSTELLUNGEN := preload("res://skripte/audio_einstellungen.gd")
const MAX_GLEICHZEITIGE_EFFEKTE := 14

static var _cache: Dictionary = {}
static var _aktive_effekte: int = 0


static func schuss(typ_name: String, klangprofil: String) -> AudioStreamWAV:
	var schluessel := "schuss|%s|%s" % [typ_name, klangprofil]
	if not _cache.has(schluessel):
		_cache[schluessel] = _erstelle_schuss_stream(typ_name, klangprofil)
	return _cache[schluessel]


static func treffer() -> AudioStreamWAV:
	if not _cache.has("treffer"):
		_cache["treffer"] = _erstelle_effekt("treffer")
	return _cache["treffer"]


static func explosion() -> AudioStreamWAV:
	if not _cache.has("explosion"):
		_cache["explosion"] = _erstelle_effekt("explosion")
	return _cache["explosion"]


static func zombie_tod() -> AudioStreamWAV:
	if not _cache.has("zombie_tod"):
		_cache["zombie_tod"] = _erstelle_effekt("zombie_tod")
	return _cache["zombie_tod"]


static func _erstelle_effekt(name: String) -> AudioStreamWAV:
	match name:
		"treffer":
			return _knall(0.09, 0.5, 0.55, 70.0, 260.0, 140.0, 0.35, 45.0, 0.0, 97)
		"explosion":
			return _knall(0.55, 0.6, 0.12, 9.0, 90.0, 34.0, 0.68, 7.0, 0.0, 41)
		_:
			return _knall(0.28, 0.35, 0.2, 14.0, 190.0, 80.0, 0.55, 11.0, 0.0, 211)


## 2026-12-09: every sound used to be built on first use, i.e. in the middle of a wave
## (10-190 ms each on a laptop CPU: the first explosion or a newly built tower type stuttered).
## erzeuge_effekte() builds all of a map's effects without touching the cache, so it can run
## on a worker thread; merke_effekte() stores them on the main thread.
const SCHUSS_TYPEN := ["MG-Nest", "Scharfschuetze", "Granatwerfer", "Flammenwerfer",
	"Flakpanzer", "Raketenwerfer", "Abwehrdrohne"]


static func effekte_bereit(klangprofil: String) -> bool:
	return _cache.has("explosion") and _cache.has("schuss|%s|%s" % [SCHUSS_TYPEN[-1], klangprofil])


static func erzeuge_effekte(klangprofil: String) -> Dictionary:
	var fertig := {}
	for name in ["treffer", "zombie_tod", "explosion"]:
		fertig[name] = _erstelle_effekt(name)
	for typ: String in SCHUSS_TYPEN:
		fertig["schuss|%s|%s" % [typ, klangprofil]] = _erstelle_schuss_stream(typ, klangprofil)
	return fertig


static func merke_effekte(fertig: Dictionary) -> void:
	for schluessel in fertig:
		if not _cache.has(schluessel):
			_cache[schluessel] = fertig[schluessel]


static func musik_bereit(musikprofil: String) -> bool:
	return _cache.has("musik|%s" % musikprofil)


## Builds a music loop without touching the shared cache (safe on a worker thread);
## hand the result to merke_musik() on the main thread.
static func erzeuge_musik(musikprofil: String) -> AudioStreamWAV:
	_musik_sperre.lock()
	var stream := _erstelle_musik_stream(musikprofil)
	_musik_sperre.unlock()
	return stream


static func merke_musik(musikprofil: String, stream: AudioStreamWAV) -> void:
	_cache["musik|%s" % musikprofil] = stream


static func musik(musikprofil: String) -> AudioStreamWAV:
	var schluessel := "musik|%s" % musikprofil
	if not _cache.has(schluessel):
		_cache[schluessel] = erzeuge_musik(musikprofil)
	return _cache[schluessel]


# Plays a short effect at a world position. Too many simultaneous
# effects (late waves) are dropped instead of creating hundreds of players.
static func spiele_effekt(elternknoten: Node, stream: AudioStream, position: Vector2, lautstaerke_db: float) -> void:
	if elternknoten == null or stream == null:
		return
	if not AUDIO_EINSTELLUNGEN.effekte_aktiv():
		return
	if _aktive_effekte >= MAX_GLEICHZEITIGE_EFFEKTE:
		return
	var spieler := AudioStreamPlayer2D.new()
	spieler.stream = stream
	spieler.global_position = position
	spieler.volume_db = AUDIO_EINSTELLUNGEN.effekt_db(lautstaerke_db)
	elternknoten.add_child(spieler)
	_aktive_effekte += 1
	spieler.finished.connect(_bei_effekt_fertig.bind(spieler))
	spieler.tree_exiting.connect(_bei_effekt_entfernt.bind(spieler))
	spieler.play()


static func _bei_effekt_fertig(spieler: AudioStreamPlayer2D) -> void:
	if is_instance_valid(spieler):
		spieler.queue_free()


static func _bei_effekt_entfernt(_spieler: AudioStreamPlayer2D) -> void:
	_aktive_effekte = maxi(_aktive_effekte - 1, 0)


## A shot or impact: a burst of low-passed noise (the crack) plus a sine thump whose pitch falls.
## filter: 0..1, how much of the noise's high end stays; decay values are per second.
static func _knall(dauer: float, knall: float, filter: float, knall_abklingen: float,
		tief_start: float, tief_ende: float, tief: float, tief_abklingen: float,
		anlauf: float, saat: int) -> AudioStreamWAV:
	var rate := 44100
	var samples := PackedFloat32Array()
	samples.resize(int(dauer * rate))
	var gefiltert := 0.0
	var phase := 0.0
	for index in range(samples.size()):
		var t := float(index) / float(rate)
		gefiltert += (_rauschen(index, saat) - gefiltert) * filter
		var einblenden := 1.0 if anlauf <= 0.0 else minf(t / anlauf, 1.0)
		var wert := gefiltert * knall * exp(-knall_abklingen * t) * einblenden
		var frequenz := lerpf(tief_ende, tief_start, exp(-t * 18.0))
		phase += TAU * frequenz / float(rate)
		wert += sin(phase) * tief * exp(-tief_abklingen * t)
		# Short fade at the very end so no sound stops with a click.
		var rest := float(samples.size() - index) / float(rate)
		samples[index] = wert * minf(rest / 0.01, 1.0)
	return wav_stream(samples, rate, false)


static func _erstelle_schuss_stream(lokaler_typ_name: String, klangprofil: String) -> AudioStreamWAV:
	var saat := int(lokaler_typ_name.hash()) & 0xffff
	var tiefer := 0.88 if klangprofil == "feldgrau" else 1.0
	var stream: AudioStreamWAV
	if lokaler_typ_name.contains("Scharf"):
		# Sharp crack with an echo from the surroundings.
		stream = _mit_echo(_knall(0.16, 0.62, 0.85, 55.0, 260.0 * tiefer, 90.0, 0.3, 30.0, 0.0, saat), [[0.11, 0.32], [0.24, 0.14]])
	elif lokaler_typ_name.contains("Granat"):
		stream = _knall(0.42, 0.5, 0.12, 11.0, 120.0 * tiefer, 42.0, 0.72, 8.0, 0.0, saat)
	elif lokaler_typ_name.contains("Flammen"):
		# Whoosh: soft, slowly fading noise without a thump.
		stream = _knall(0.32, 0.75, 0.22, 7.0, 90.0, 60.0, 0.12, 12.0, 0.04, saat)
	elif lokaler_typ_name.contains("Flakpanzer"):
		var hoeher := 1.15 if klangprofil == "luftabwehr" else 1.0
		stream = _knall(0.09, 0.55, 0.65, 50.0, 210.0 * hoeher, 110.0, 0.38, 38.0, 0.0, saat)
	elif lokaler_typ_name.contains("Raketenwerfer"):
		# Launch thump and the rocket's whoosh.
		stream = _knall(0.55, 0.6, 0.3, 4.5, 95.0, 48.0, 0.6, 13.0, 0.06, saat)
	elif lokaler_typ_name.contains("Abwehrdrohne"):
		stream = _zap(0.14, 1500.0, 520.0, 0.38, saat)
	else:
		# Machine gun: short dry crack.
		stream = _knall(0.11, 0.75, 0.5, 42.0, 170.0 * tiefer, 70.0, 0.45, 30.0, 0.0, saat)
	return stream


## Small energy weapon: falling tone with a little noise.
static func _zap(dauer: float, start: float, ende: float, lautstaerke: float, saat: int) -> AudioStreamWAV:
	var rate := 44100
	var samples := PackedFloat32Array()
	samples.resize(int(dauer * rate))
	var phase := 0.0
	for index in range(samples.size()):
		var t := float(index) / float(rate)
		phase += TAU * lerpf(ende, start, exp(-t * 30.0)) / float(rate)
		var wert := (sin(phase) + 0.3 * sin(phase * 2.0)) * lautstaerke + _rauschen(index, saat) * 0.08
		samples[index] = wert * exp(-22.0 * t) * minf(float(samples.size() - index) / float(rate) / 0.01, 1.0)
	return wav_stream(samples, rate, false)


## Adds quieter, delayed copies of a sound (echo); entries are [delay in s, volume].
static func _mit_echo(stream: AudioStreamWAV, echos: Array) -> AudioStreamWAV:
	var rate := stream.mix_rate
	var daten := stream.data
	var anzahl := daten.size() / 2
	var laenge := anzahl
	for echo in echos:
		laenge = maxi(laenge, anzahl + int(float(echo[0]) * rate))
	var samples := PackedFloat32Array()
	samples.resize(laenge)
	for index in range(anzahl):
		var wert := float(daten.decode_s16(index * 2)) / 32767.0
		samples[index] += wert
		for echo in echos:
			samples[index + int(float(echo[0]) * rate)] += wert * float(echo[1])
	return wav_stream(samples, rate, false)


# --- Music ------------------------------------------------------------------------
# 32 s loop (16 bars of 2 s at 120 bpm), written with wrap-around so it loops without a seam.
# Chord pad, plucked bass, an arpeggio that changes over the four sections, light drums and an echo.
# Every note shape is computed once and then only added, so creating it stays quick.

const MUSIK_RATE := 22050
const TAKT := 2.0
const TAKTE := 16

static var _noten_cache: Dictionary = {}
static var _musik_sperre := Mutex.new()


static func _erstelle_musik_stream(musikprofil: String) -> AudioStreamWAV:
	# Chords as frequencies of root, third, fifth; one chord per bar, the progression repeats.
	var akkorde := [[220.0, 261.63, 329.63], [174.61, 220.0, 261.63], [261.63, 329.63, 392.0], [196.0, 246.94, 293.66]]
	var schlagzeug := 0.8
	var achtel_bass := false
	var sechzehntel := false
	if musikprofil == "druck":
		akkorde = [[164.81, 196.0, 246.94], [130.81, 164.81, 196.0], [146.83, 185.0, 220.0], [123.47, 155.56, 185.0]]
		achtel_bass = true
		schlagzeug = 1.0
	elif musikprofil == "alarm":
		akkorde = [[130.81, 155.56, 196.0], [103.83, 130.81, 155.56], [116.54, 146.83, 174.61], [98.0, 123.47, 146.83]]
		achtel_bass = true
		sechzehntel = true
		schlagzeug = 1.1
	var anzahl := int(TAKT * TAKTE * MUSIK_RATE)
	# Notes are collected first and added below in one place: packed arrays are copied when
	# passed to a function, so a helper writing into the 32 s buffer per note was very slow.
	var ereignisse: Array = []
	var viertel := TAKT / 4.0
	for takt in range(TAKTE):
		var akkord: Array = akkorde[takt % akkorde.size()]
		var beginn := takt * TAKT
		var abschnitt := takt / 4
		# Pad: soft chord over the whole bar.
		for ton in akkord:
			_lege(ereignisse, 0, beginn, _note("pad", float(ton), TAKT * 1.05), 0.045)
		# Bass: root an octave down, on every beat or every eighth.
		var bass_ton := float(akkord[0]) * 0.5
		var schritte := 8 if achtel_bass else 4
		for s in range(schritte):
			var lauter := 1.0 if s % (schritte / 4) == 0 else 0.7
			_lege(ereignisse, 0, beginn + s * TAKT / schritte, _note("zupf", bass_ton, 0.45), 0.16 * lauter)
		# Arpeggio from section 2 on; section 3 an octave up, section 4 thinner.
		if abschnitt >= 1:
			var folge := [0, 1, 2, 1, 2, 0, 1, 2] if abschnitt != 2 else [0, 2, 1, 2, 0, 2, 1, 0]
			for s in range(8):
				if abschnitt == 3 and s % 2 == 1:
					continue
				var ton := float(akkord[folge[s]]) * (4.0 if abschnitt == 2 else 2.0)
				_lege(ereignisse, 1, beginn + s * TAKT / 8.0, _note("zupf", ton, 0.3), 0.06)
		# Drums: kick on 1 and 3, snare on 2 and 4 (from section 2), hi-hats.
		for schlag in range(4):
			var zeit := beginn + schlag * viertel
			if schlag % 2 == 0:
				_lege(ereignisse, 0, zeit, _note("kick", 0.0, 0.3), 0.5 * schlagzeug)
			elif abschnitt >= 1:
				_lege(ereignisse, 0, zeit, _note("snare", 0.0, 0.2), 0.22 * schlagzeug)
		var hats := 16 if sechzehntel else 8
		for h in range(hats):
			var betont := 1.0 if h % 2 == 0 else 0.6
			_lege(ereignisse, 0, beginn + h * TAKT / hats, _note("hat", 0.0, 0.05), 0.07 * schlagzeug * betont)
	var trocken := PackedFloat32Array()
	trocken.resize(anzahl)
	var melodie := PackedFloat32Array()
	melodie.resize(anzahl)
	for ereignis in ereignisse:
		var note: PackedFloat32Array = ereignis[2]
		var start := int(float(ereignis[1]) * MUSIK_RATE)
		var lautstaerke: float = ereignis[3]
		if int(ereignis[0]) == 0:
			for index in range(note.size()):
				trocken[(start + index) % anzahl] += note[index] * lautstaerke
		else:
			for index in range(note.size()):
				melodie[(start + index) % anzahl] += note[index] * lautstaerke
	# Echo on the melody (dotted eighth), wrapped around the loop.
	var verzoegerung := int(viertel * 0.75 * MUSIK_RATE)
	for runde in range(3):
		var faktor := pow(0.35, runde + 1)
		for index in range(anzahl):
			trocken[(index + verzoegerung * (runde + 1)) % anzahl] += melodie[index] * faktor
	for index in range(anzahl):
		trocken[index] = tanh((trocken[index] + melodie[index]) * 1.1) * 0.8
	return wav_stream(trocken, MUSIK_RATE, true)


## Remembers a note for the loop: target 0 = dry mix, 1 = melody (gets the echo).
static func _lege(ereignisse: Array, ziel: int, zeit: float, note: PackedFloat32Array, lautstaerke: float) -> void:
	ereignisse.append([ziel, zeit, note, lautstaerke])


static func _note(art: String, frequenz: float, dauer: float) -> PackedFloat32Array:
	var schluessel := "%s|%.2f|%.2f" % [art, frequenz, dauer]
	if _noten_cache.has(schluessel):
		return _noten_cache[schluessel]
	var samples := PackedFloat32Array()
	samples.resize(int(dauer * MUSIK_RATE))
	var phase := 0.0
	var gefiltert := 0.0
	for index in range(samples.size()):
		var t := float(index) / float(MUSIK_RATE)
		var ende := minf((dauer - t) / 0.03, 1.0)
		var wert := 0.0
		match art:
			"pad":
				# Warm tone (fundamental + soft overtones), slow swell in and out.
				var huelle := minf(t / 0.35, 1.0) * minf((dauer - t) / 0.5, 1.0)
				phase += TAU * frequenz / float(MUSIK_RATE)
				wert = (sin(phase) + 0.35 * sin(phase * 2.0) + 0.12 * sin(phase * 3.0)) * huelle
			"zupf":
				phase += TAU * frequenz / float(MUSIK_RATE)
				wert = (sin(phase) + 0.4 * sin(phase * 2.0) * exp(-t * 12.0)) * exp(-t * 7.0) * minf(t / 0.004, 1.0)
			"kick":
				phase += TAU * lerpf(45.0, 130.0, exp(-t * 30.0)) / float(MUSIK_RATE)
				wert = sin(phase) * exp(-t * 14.0)
			"snare":
				gefiltert += (_rauschen(index, 7) - gefiltert) * 0.6
				phase += TAU * 185.0 / float(MUSIK_RATE)
				wert = (gefiltert * 0.8 + sin(phase) * 0.3) * exp(-t * 22.0)
			"hat":
				# High-passed noise: noise minus its own smoothed version.
				var roh := _rauschen(index, 13)
				gefiltert += (roh - gefiltert) * 0.3
				wert = (roh - gefiltert) * exp(-t * 70.0)
		samples[index] = wert * maxf(ende, 0.0)
	_noten_cache[schluessel] = samples
	return samples


static func wav_stream(samples: PackedFloat32Array, sample_rate: int, loop_aktiv: bool) -> AudioStreamWAV:
	var daten := PackedByteArray()
	daten.resize(samples.size() * 2)
	for index in range(samples.size()):
		daten.encode_s16(index * 2, int(round(clampf(samples[index], -1.0, 1.0) * 32767.0)))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = daten
	if loop_aktiv:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream


## White noise from an integer hash (the old formula repeated every 2048 samples: a ~21 Hz buzz).
static func _rauschen(index: int, basis: int) -> float:
	var x := (index * 374761393 + basis * 668265263) & 0xffffffff
	x = ((x ^ (x >> 13)) * 1274126177) & 0xffffffff
	x = x ^ (x >> 16)
	return float(x & 0xffff) / 32768.0 - 1.0
