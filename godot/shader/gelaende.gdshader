// Background of a map: the base colour comes from the ColorRect (set by the level scripts),
// the shader adds soft terrain. art 0 = land (grass and soil patches), 1 = water (depth, waves),
// 2 = air defence (drifting cloud shadows). Works in world coordinates, so the pattern
// does not swim when the camera zooms.
shader_type canvas_item;

uniform int art = 0;
uniform vec4 flecken_farbe : source_color = vec4(0.55, 0.64, 0.46, 1.0);
uniform float flecken_staerke = 0.4;
uniform float koernung = 0.012;
// Below 1 darkens the result (main menu: dusk).
uniform float helligkeit = 1.0;

varying vec2 welt;

void vertex() {
	welt = VERTEX;
}

// Hash without sin(): GPUs compute sin() of large arguments imprecisely (Intel UHD 620 drew a
// light vertical seam across map 1 at one noise grid line). Arithmetic-only hash after Dave Hoskins.
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Gradient noise with quintic fade: no visible square facets (value noise showed them).
vec2 gradient(vec2 p) {
	float winkel = hash(p) * 6.2831853;
	return vec2(cos(winkel), sin(winkel));
}

float rauschen(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(gradient(i), f);
	float b = dot(gradient(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(gradient(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(gradient(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return clamp(0.5 + 0.75 * mix(mix(a, b, u.x), mix(c, d, u.x), u.y), 0.0, 1.0);
}

float fbm(vec2 p) {
	float wert = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 5; i++) {
		wert += amplitude * rauschen(p);
		// Rotate every octave so the square noise grid does not show.
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + vec2(17.3, 9.1);
		amplitude *= 0.5;
	}
	return wert;
}

// Sparse dots on a cell grid (tufts, flowers, stones): 0 outside, 1 in the middle of a dot.
float punkte(vec2 q, float dichte, float radius, float saat) {
	vec2 zelle = floor(q);
	if (hash(zelle + saat) > dichte) {
		return 0.0;
	}
	vec2 mitte = vec2(hash(zelle + saat + 3.1), hash(zelle + saat + 7.7)) * 0.6 + 0.2;
	return smoothstep(radius, radius * 0.4, length(fract(q) - mitte));
}

// Meadow: richer green with darker and drier patches, grass streaks, tufts, flowers and stones.
vec3 wiese(vec3 basis, vec2 p, vec2 w) {
	vec3 farbe = mix(basis, vec3(0.60, 0.71, 0.45), 0.5);
	float flecken = smoothstep(0.40, 0.75, fbm(p));
	farbe = mix(farbe, mix(farbe, flecken_farbe.rgb, 0.6) * 0.93, flecken * flecken_staerke * 1.4);
	float trocken = smoothstep(0.58, 0.82, fbm(p * 1.3 + vec2(40.0, 13.0)));
	farbe = mix(farbe, vec3(0.74, 0.73, 0.52), trocken * 0.45);
	// Grass streaks: stretched noise whose direction drifts slowly over the map.
	float richtung = fbm(p * 0.8) * 3.0;
	mat2 dreh = mat2(vec2(cos(richtung), sin(richtung)), vec2(-sin(richtung), cos(richtung)));
	vec2 halm = dreh * w;
	float streifen = rauschen(halm * vec2(0.55, 0.08));
	farbe *= 0.94 + streifen * 0.11;
	// Darker tufts.
	float buesche = punkte(w / 34.0, 0.14, 0.38, 1.0) * (0.6 + 0.4 * rauschen(w * 0.2));
	farbe = mix(farbe, farbe * vec3(0.84, 0.90, 0.78), buesche * 0.55);
	// Small flowers (white and yellow) and a few stones.
	vec2 blumen_zelle = w / 19.0;
	float blume = punkte(blumen_zelle, 0.06, 0.12, 11.0);
	vec3 blumen_farbe = hash(floor(blumen_zelle) + 5.0) > 0.5 ? vec3(0.98, 0.96, 0.88) : vec3(0.98, 0.84, 0.36);
	farbe = mix(farbe, blumen_farbe, blume * (1.0 - trocken * 0.6));
	float stein = punkte(w / 61.0, 0.05, 0.13, 23.0);
	farbe = mix(farbe, vec3(0.66, 0.66, 0.62), stein * 0.85);
	return farbe;
}

void fragment() {
	vec3 farbe = COLOR.rgb;
	vec2 p = welt / 300.0;
	if (art == 1) {
		// Water: darker deep areas, soft light ripples that drift slowly.
		float tiefe = smoothstep(0.35, 0.8, fbm(p * 0.8));
		farbe = mix(farbe, farbe * vec3(0.80, 0.88, 0.93), tiefe);
		float verzerrung = fbm(p * 1.5 + TIME * 0.02) * 3.0;
		float welle = sin(welt.x * 0.03 + welt.y * 0.012 + verzerrung + TIME * 0.6);
		float flecken_maske = smoothstep(0.5, 0.75, fbm(p * 3.0 + vec2(TIME * 0.01, 0.0)));
		farbe += vec3(0.05, 0.06, 0.06) * smoothstep(0.7, 1.0, welle) * flecken_maske;
	} else if (art == 2) {
		// Air defence: meadow with soft cloud shadows drifting across.
		farbe = wiese(farbe, p, welt);
		float wolken = smoothstep(0.45, 0.85, fbm(p * 0.7 + vec2(TIME * 0.012, TIME * 0.005)));
		farbe = mix(farbe, farbe * 0.84, wolken * 0.7);
	} else {
		farbe = wiese(farbe, p, welt);
	}
	farbe += (hash(floor(welt / 3.0)) - 0.5) * koernung;
	COLOR = vec4(farbe * helligkeit, COLOR.a);
}
