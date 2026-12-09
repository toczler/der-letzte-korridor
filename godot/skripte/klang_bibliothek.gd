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
		_cache["treffer"] = _erstelle_abklington(0.08, 12.0, [[820.0, 0.55], [1260.0, 0.14]], 0.0, 97)
	return _cache["treffer"]


static func explosion() -> AudioStreamWAV:
	if not _cache.has("explosion"):
		_cache["explosion"] = _erstelle_abklington(0.34, 6.0, [[82.0, 0.58], [41.0, 0.25]], 0.22, 97)
	return _cache["explosion"]


static func zombie_tod() -> AudioStreamWAV:
	if not _cache.has("zombie_tod"):
		_cache["zombie_tod"] = _erstelle_abklington(0.22, 7.0, [[140.0, 0.48], [70.0, 0.18]], 0.1, 211)
	return _cache["zombie_tod"]


static func musik(musikprofil: String) -> AudioStreamWAV:
	var schluessel := "musik|%s" % musikprofil
	if not _cache.has(schluessel):
		_cache[schluessel] = _erstelle_musik_stream(musikprofil)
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


static func _erstelle_abklington(dauer: float, abklingen: float, toene: Array, rauschen: float, rausch_basis: int) -> AudioStreamWAV:
	var sample_rate := 32000
	var samples := PackedFloat32Array()
	samples.resize(int(dauer * sample_rate))
	for index in range(samples.size()):
		var t := float(index) / float(sample_rate)
		var wert := 0.0
		for ton in toene:
			wert += sin(TAU * float(ton[0]) * t) * float(ton[1])
		wert += _rauschen(index, rausch_basis) * rauschen
		samples[index] = wert * exp(-abklingen * t / dauer)
	return wav_stream(samples, sample_rate, false)


static func _erstelle_schuss_stream(lokaler_typ_name: String, klangprofil: String) -> AudioStreamWAV:
	var dauer: float = 0.12
	var grundfrequenz: float = 190.0
	var oberton: float = 380.0
	var lautstaerke: float = 0.55
	if lokaler_typ_name.contains("Scharf"):
		dauer = 0.18
		grundfrequenz = 520.0
		oberton = 1040.0
		lautstaerke = 0.38
	elif lokaler_typ_name.contains("Granat"):
		dauer = 0.32
		grundfrequenz = 90.0
		oberton = 45.0
		lautstaerke = 0.62
	elif lokaler_typ_name.contains("Flammen"):
		dauer = 0.24
		grundfrequenz = 150.0
		oberton = 210.0
		lautstaerke = 0.48
	elif lokaler_typ_name.contains("Flakpanzer"):
		dauer = 0.10
		grundfrequenz = 230.0
		oberton = 460.0
		lautstaerke = 0.58
	elif lokaler_typ_name.contains("Raketenwerfer"):
		dauer = 0.28
		grundfrequenz = 120.0
		oberton = 240.0
		lautstaerke = 0.68
	elif lokaler_typ_name.contains("Abwehrdrohne"):
		dauer = 0.16
		grundfrequenz = 360.0
		oberton = 720.0
		lautstaerke = 0.42
	if klangprofil == "feldgrau":
		grundfrequenz *= 0.88
		oberton *= 0.82
		lautstaerke *= 1.08
		if lokaler_typ_name.contains("MG"):
			oberton = 260.0
		elif lokaler_typ_name.contains("Scharf"):
			grundfrequenz = 410.0
			oberton = 760.0
		elif lokaler_typ_name.contains("Granat"):
			dauer = 0.36
			oberton = 32.0
		elif lokaler_typ_name.contains("Flammen"):
			dauer = 0.28
			oberton = 120.0
	if klangprofil == "luftabwehr":
		if lokaler_typ_name.contains("Flakpanzer"):
			dauer = 0.09
			grundfrequenz = 280.0
			oberton = 620.0
		elif lokaler_typ_name.contains("Raketenwerfer"):
			dauer = 0.34
			grundfrequenz = 150.0
			oberton = 82.0
			lautstaerke *= 1.12
		elif lokaler_typ_name.contains("Abwehrdrohne"):
			dauer = 0.14
			grundfrequenz = 440.0
			oberton = 920.0
		elif lokaler_typ_name.contains("MG"):
			grundfrequenz = 240.0
			oberton = 520.0
	var rauschen_stark := 0.32 if lokaler_typ_name.contains("Flammen") else 0.18
	if klangprofil == "feldgrau":
		rauschen_stark += 0.06
	var rausch_basis := int(lokaler_typ_name.hash())
	var sample_rate := 44100
	var samples := PackedFloat32Array()
	samples.resize(int(dauer * sample_rate))
	for index in range(samples.size()):
		var t := float(index) / float(sample_rate)
		var huelle := exp(-7.0 * t / dauer)
		var signal_wert := sin(TAU * grundfrequenz * t) * 0.7
		signal_wert += sin(TAU * oberton * t) * 0.25
		signal_wert += _rauschen(index, rausch_basis) * rauschen_stark
		samples[index] = signal_wert * huelle * lautstaerke
	return wav_stream(samples, sample_rate, false)


static func _erstelle_musik_stream(musikprofil: String) -> AudioStreamWAV:
	var sample_rate := 32000
	var dauer := 8.0
	var sample_anzahl := int(dauer * sample_rate)
	var samples := PackedFloat32Array()
	samples.resize(sample_anzahl)
	var melodie := [392.0, 440.0, 523.25, 440.0, 349.23, 392.0, 440.0, 392.0, 329.63, 392.0, 440.0, 523.25, 587.33, 523.25, 440.0, 392.0]
	var bass := [98.0, 98.0, 87.31, 87.31, 73.42, 73.42, 82.41, 82.41]
	var nebenstimme := [0.18, 0.06]
	if musikprofil == "druck":
		melodie = [329.63, 392.0, 415.30, 466.16, 523.25, 466.16, 415.30, 392.0, 311.13, 349.23, 392.0, 440.0, 523.25, 440.0, 392.0, 349.23]
		bass = [82.41, 82.41, 77.78, 77.78, 69.30, 69.30, 77.78, 77.78]
		nebenstimme = [0.15, 0.05]
	elif musikprofil == "alarm":
		melodie = [523.25, 659.25, 523.25, 659.25, 493.88, 622.25, 493.88, 622.25, 466.16, 587.33, 466.16, 587.33, 440.0, 554.37, 440.0, 554.37]
		bass = [130.81, 130.81, 130.81, 146.83, 146.83, 130.81, 130.81, 123.47]
		nebenstimme = [0.13, 0.04]
	for schritt in range(melodie.size()):
		_add_ton(samples, sample_rate, float(schritt) * 0.5, 0.34, melodie[schritt], nebenstimme[0])
		_add_ton(samples, sample_rate, float(schritt) * 0.5 + 0.08, 0.18, melodie[schritt] * 1.5, nebenstimme[1])
	var bass_lautstaerke: float = 0.14 if musikprofil == "standard" else 0.16
	if musikprofil == "alarm":
		bass_lautstaerke = 0.18
	for schritt in range(bass.size()):
		_add_ton(samples, sample_rate, float(schritt), 0.78, bass[schritt], bass_lautstaerke)
	var grundrauschen: float = 0.01 if musikprofil == "standard" else 0.014
	if musikprofil == "alarm":
		grundrauschen = 0.018
	for index in range(sample_anzahl):
		var t := float(index) / float(sample_rate)
		if musikprofil == "alarm":
			samples[index] += sin(TAU * 4.0 * t) * 0.012
		samples[index] += sin(TAU * 0.25 * t) * grundrauschen
	return wav_stream(samples, sample_rate, true)


static func _add_ton(samples: PackedFloat32Array, sample_rate: int, start: float, dauer: float, frequenz: float, amplitude: float) -> void:
	var start_index := int(start * sample_rate)
	var sample_anzahl := int(dauer * sample_rate)
	var divisor := maxf(float(sample_anzahl - 1), 1.0)
	for index in range(sample_anzahl):
		var ziel_index := start_index + index
		if ziel_index >= samples.size():
			return
		var t := float(index) / float(sample_rate)
		var huelle := 0.5 - 0.5 * cos(TAU * float(index) / divisor)
		samples[ziel_index] += sin(TAU * frequenz * t) * amplitude * huelle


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


static func _rauschen(index: int, basis: int) -> float:
	return float(((index * 1103515245 + basis) & 2047) - 1024) / 1024.0
