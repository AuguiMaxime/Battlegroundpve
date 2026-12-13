shader_type canvas_item;
// Illustration de carte : coins arrondis, bas assombri pour lire le texte, flash et reflet doré.

uniform vec2 card_size = vec2(130.0, 195.0);
uniform float radius = 10.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform float gray = 0.0;
uniform float shine = 0.0;
uniform float fade_bottom = 1.0;

// COLOR contient déjà la texture dans fragment() : on garde la teinte seule à part.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float shade = smoothstep(0.58, 0.86, UV.y) * fade_bottom;
	c.rgb = mix(c.rgb, vec3(0.04, 0.015, 0.0), shade * 0.9);
	float sweep = fract(TIME * 0.28) * 3.4 - 0.9;
	float band = smoothstep(0.16, 0.0, abs(UV.x + UV.y * 0.6 - sweep));
	c.rgb += vec3(1.0, 0.78, 0.3) * band * 0.45 * shine;
	c.rgb = mix(c.rgb, vec3(dot(c.rgb, vec3(0.3, 0.59, 0.11))) * 0.6, gray);
	c.rgb = mix(c.rgb, flash_color.rgb, flash);
	vec2 q = abs(UV * card_size - card_size * 0.5) - (card_size * 0.5 - radius);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	c.a *= 1.0 - smoothstep(-0.7, 0.7, d);
	COLOR = c * tint;
}
