// Dirt road on a Line2D (texture mode tile, so UV.y runs across the road and UV.x along it).
// The colour comes from the line's default_color (set per map by the level scripts).
// spuren = 1: road surface with wheel ruts, tread marks, middle strip and gravel.
// spuren = 0: the darker verge under it, only with an irregular edge.
shader_type canvas_item;

uniform float spuren = 1.0;
uniform float breite = 78.0;

varying vec2 welt;

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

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
	for (int i = 0; i < 4; i++) {
		wert += amplitude * rauschen(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + vec2(17.3, 9.1);
		amplitude *= 0.5;
	}
	return wert;
}

void fragment() {
	vec4 basis = COLOR;
	// -1 at one edge, 0 in the middle, 1 at the other edge.
	float quer = UV.y * 2.0 - 1.0;
	vec3 farbe = basis.rgb * (0.92 + 0.16 * fbm(welt * 0.03));

	// Irregular edge: the road frays into the grass instead of a sharp line.
	float rand = abs(quer) + (rauschen(welt * 0.045) - 0.5) * 0.10 + (rauschen(welt * 0.16) - 0.5) * 0.04;
	float alpha = basis.a * (1.0 - smoothstep(0.90, 1.0, rand));

	if (spuren > 0.5) {
		// Two soft wheel ruts that wander a little, with faint tread marks inside.
		float schlenker = (rauschen(welt * 0.006) - 0.5) * 0.12;
		float abstand = abs(abs(quer + schlenker) - 0.42);
		float spur = smoothstep(0.17, 0.0, abstand);
		float laenge = UV.x * breite;
		float profil = smoothstep(0.3, 0.7, fract(laenge / 6.0)) * smoothstep(0.08, 0.0, abstand);
		farbe *= 1.0 - spur * 0.08 - profil * 0.04;
		// Lighter strip between the ruts.
		float mitte = smoothstep(0.24, 0.0, abs(quer + schlenker));
		farbe = mix(farbe, farbe * 1.05 + vec3(0.0, 0.01, 0.0), mitte);
		// A few pebbles.
		farbe += vec3(0.05) * smoothstep(0.78, 0.86, rauschen(welt * 0.22));
		farbe -= vec3(0.04) * smoothstep(0.78, 0.86, rauschen(welt * 0.19 + vec2(31.0, 7.0)));
		// Slightly darker towards the edge, where the road is dug in.
		farbe *= mix(1.0, 0.92, smoothstep(0.70, 0.96, rand));
	}
	COLOR = vec4(farbe, alpha);
}
