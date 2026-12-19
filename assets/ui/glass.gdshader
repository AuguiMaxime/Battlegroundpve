shader_type canvas_item;
render_mode blend_premul_alpha;
// Bouclier : une plaque de verre doré posée sur la carte. Bord épais qui accroche la lumière,
// reflets fixes en biais, et un éclat qui traverse la plaque.
// Le rouge de la couleur décale l'éclat d'une carte à l'autre : toutes partagent ce matériau.

const vec2 RATIO = vec2(1.0, 1.5);
const float RADIUS = 0.11;

varying float phase;

void vertex() {
	phase = COLOR.r;
}

float streak(float x, float at, float width) {
	return smoothstep(width, width * 0.55, abs(x - at));
}

void fragment() {
	vec2 p = UV * RATIO;
	vec2 q = abs(p - RATIO * 0.5) - (RATIO * 0.5 - RADIUS);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - RADIUS;
	float inside = 1.0 - smoothstep(-0.008, 0.0, d);
	float beat = 0.5 + 0.5 * sin(TIME * 2.4 + phase * 6.28);

	vec3 gold = vec3(1.0, 0.60, 0.08);
	vec3 pale = vec3(1.0, 0.87, 0.55);
	float slant = UV.x + UV.y * 0.55;

	// Teinte du verre, plus dense vers les bords.
	float depth = smoothstep(-0.30, 0.0, d);
	float tint = 0.13 + 0.30 * depth * depth;
	// Reflets fixes, plus forts en haut.
	float still = (streak(slant, 0.42, 0.085) + streak(slant, 0.60, 0.028)) * mix(0.26, 0.05, UV.y);
	// L'éclat : il traverse en une seconde environ, puis laisse la carte lisible.
	float sweep = fract(TIME * 0.36 + phase) * 4.2 - 0.6;
	float shine = streak(slant, sweep, 0.17) * 0.45 + streak(slant, sweep + 0.25, 0.04) * 0.35;
	// Le biseau : un liseré clair, un filet d'or, et le coin haut gauche en pleine lumière.
	float rim = smoothstep(-0.040, -0.022, d);
	float line = streak(d, -0.052, 0.010);
	float corner = smoothstep(0.9, 0.0, length(UV * vec2(1.0, 1.3)));

	vec3 light = gold * tint + pale * (still + shine * (0.75 + 0.25 * beat));
	light += mix(gold, pale, 0.25 + 0.45 * corner + 0.3 * min(shine * 2.0, 1.0)) * rim * (0.85 + 0.15 * beat);
	light += pale * line * (0.25 + 0.45 * corner);
	float cover = clamp(tint * 0.75 + rim * 0.9 + (still + shine) * 0.35, 0.0, 1.0);
	COLOR = vec4(light, cover) * inside;
}
