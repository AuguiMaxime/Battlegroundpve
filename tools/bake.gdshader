shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Dessine les textures du jeu. Utilisé seulement par tools/bake_textures.gd : le jeu charge
// les images obtenues, ce qui ne coûte presque rien sur téléphone.

uniform int mode = 0;
uniform vec2 px = vec2(400.0, 600.0);
uniform vec3 tint = vec3(0.8, 0.4, 0.1);
uniform vec3 tint2 = vec3(0.3, 0.1, 0.02);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += a * noise(p);
		p = p * 2.03 + 17.1;
		a *= 0.5;
	}
	return s;
}

float rbox(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float aa(float d) {
	return clamp(0.5 - d, 0.0, 1.0);
}

vec4 over(vec4 under, vec4 top) {
	float a = top.a + under.a * (1.0 - top.a);
	if (a < 0.001) {
		return vec4(0.0);
	}
	return vec4((top.rgb * top.a + under.rgb * under.a * (1.0 - top.a)) / a, a);
}

// Éclairage d'un bourrelet de métal. u : 0 au bord extérieur, 1 au bord intérieur.
vec3 metal(vec3 base, vec2 g, float u, vec2 p) {
	float slope = cos(3.14159 * clamp(u, 0.0, 1.0));
	vec3 n = normalize(vec3(g * slope, 0.55));
	vec3 l = normalize(vec3(-0.45, -0.8, 0.6));
	float lit = max(dot(n, l), 0.0);
	float spec = pow(max(dot(reflect(-l, n), vec3(0, 0, 1)), 0.0), 14.0);
	float grain = fbm(p * vec2(0.05, 0.05)) * 0.35 + 0.8;
	vec3 c = base * (0.22 + 1.05 * lit) * grain + spec * 0.55 * mix(vec3(1.0), base, 0.4);
	float edge = smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.88, u);
	return c * mix(0.25, 1.0, edge);
}

vec3 wood(vec2 p, float plank_h, vec3 light, vec3 dark) {
	float row = floor(p.y / plank_h);
	float y = fract(p.y / plank_h);
	float off = hash(vec2(row, 3.0)) * 900.0;
	float len = 620.0;
	float col = floor((p.x + off) / len);
	float x = fract((p.x + off) / len) * len;
	float seed = hash(vec2(row, col));
	vec2 q = vec2(p.x * 0.006 + seed * 40.0, p.y * 0.06 + seed * 70.0);
	float warp = fbm(q * vec2(1.0, 0.5)) * 3.0;
	float grain = fbm(vec2(p.x * 0.012 + seed * 9.0, p.y * 0.28 + warp * 2.0));
	float ring = 0.5 + 0.5 * sin((p.y * 0.14 + warp * 4.0 + seed * 20.0));
	vec3 c = mix(dark, light, clamp(grain * 0.95 + ring * 0.2 - 0.05, 0.0, 1.0)) * (0.78 + seed * 0.4);
	float py = y * plank_h;
	c *= smoothstep(0.0, 5.0, py) * 0.75 + 0.25;
	c *= smoothstep(0.0, 7.0, plank_h - py) * 0.7 + 0.3;
	c += vec3(0.16, 0.1, 0.05) * smoothstep(4.0, 6.0, py) * smoothstep(11.0, 7.0, py);
	c *= smoothstep(0.0, 4.0, x) * 0.7 + 0.3;
	for (int i = 0; i < 2; i++) {
		vec2 nail = vec2(14.0, plank_h * (0.28 + 0.44 * float(i)));
		float d = length(vec2(x, py) - nail);
		c = mix(c, vec3(0.1, 0.08, 0.07), aa(d - 4.5));
		c += vec3(0.4, 0.35, 0.28) * aa(length(vec2(x, py) - nail + 1.5) - 1.6);
	}
	return c;
}

// Dalles irrégulières : x = distance au joint, yz = identifiant de la dalle.
vec3 slabs(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = g + 0.5 + 0.36 * (vec2(hash(i + g), hash(i + g + 41.0)) * 2.0 - 1.0) - f;
			float d = max(abs(o.x) * 0.9, abs(o.y)) * 0.6 + length(o) * 0.4;
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = i + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(d2 - d1, id);
}

vec3 stone(vec2 p, vec3 base) {
	vec3 s = slabs(p / 118.0 + fbm(p * 0.012) * 0.22);
	float tone = 0.72 + 0.5 * hash(s.yz);
	float rough = fbm(p * 0.05) * 0.6 + fbm(p * 0.19) * 0.4;
	vec3 c = base * tone * (0.55 + rough * 0.9);
	float joint = smoothstep(0.0, 0.085, s.x);
	c *= mix(0.14, 1.0, joint);
	c += base * 0.5 * smoothstep(0.07, 0.11, s.x) * smoothstep(0.17, 0.11, s.x);
	return c;
}

vec4 card_frame(vec2 uv) {
	vec2 p = uv * px;
	vec2 c = p - px * 0.5;
	vec4 col = vec4(0.0);
	float outer = rbox(c, px * 0.5 - 1.0, 34.0);
	// Tranche de papier crème, comme une vraie carte à jouer
	float fiber = 0.9 + 0.14 * noise(p * 0.6);
	vec3 paper = vec3(0.95, 0.88, 0.74) * fiber * (0.86 + 0.2 * smoothstep(px.y, 0.0, p.y));
	paper *= 0.72 + 0.28 * smoothstep(0.0, 4.0, -outer);
	float window = rbox(c, px * 0.5 - 37.0, 18.0);
	vec4 sheet = vec4(paper, aa(outer));
	sheet.a *= 1.0 - aa(window);
	col = over(col, sheet);
	// Cadre de métal
	float m = rbox(c, px * 0.5 - 12.0, 26.0);
	float w = 26.0;
	float e = 0.5;
	vec2 g = vec2(rbox(c + vec2(e, 0), px * 0.5 - 12.0, 26.0) - rbox(c - vec2(e, 0), px * 0.5 - 12.0, 26.0),
		rbox(c + vec2(0, e), px * 0.5 - 12.0, 26.0) - rbox(c - vec2(0, e), px * 0.5 - 12.0, 26.0));
	col = over(col, vec4(metal(tint, g, -m / w, p), aa(m) * aa(-(m + w))));
	// Ombre portée du cadre sur l'illustration
	float inner = -(m + w);
	if (m + w < 0.0) {
		col = over(col, vec4(0.0, 0.0, 0.0, 0.6 * exp(-inner / 7.0)));
	}
	// Bandeau du nom
	vec2 bp = c - vec2(0.0, 134.0);
	bp.y -= 7.0 * (1.0 - pow(bp.x / 170.0, 2.0)) - 3.0;
	float b = rbox(bp, vec2(180.0, 31.0), 15.0);
	col = over(col, vec4(0.0, 0.0, 0.0, 0.65 * exp(-max(rbox(bp - vec2(0, 7), vec2(178.0, 30.0), 15.0), 0.0) / 8.0) * aa(m)));
	vec2 bg = normalize(vec2(bp.x * 0.02, bp.y) + 0.001);
	vec3 plate = mix(tint2 * 1.5, tint2 * 0.6, clamp(bp.y / 60.0 + 0.5, 0.0, 1.0)) * (0.8 + 0.4 * fbm(p * vec2(0.02, 0.15)));
	col = over(col, vec4(plate, aa(b)));
	col = over(col, vec4(metal(tint, bg, -b / 8.0, p), aa(b) * aa(-(b + 8.0))));
	// Clous dans les coins
	for (int i = 0; i < 2; i++) {
		vec2 s = vec2(i == 0 ? -1.0 : 1.0, -1.0);
		vec2 q = c - s * (px * 0.5 - 27.0);
		float r = length(q) - 11.0;
		col = over(col, vec4(metal(tint * 1.25, normalize(q + 0.01), -r / 13.0, p), aa(r)));
	}
	return col;
}

vec4 gem(vec2 uv) {
	vec2 c = (uv - 0.5) * px;
	float r = px.x * 0.46;
	float d = length(c) - r;
	vec4 col = vec4(0.0, 0.0, 0.0, 0.55 * smoothstep(px.x * 0.5, r * 0.9, length(c - vec2(0, 3))));
	col = over(col, vec4(metal(vec3(0.95, 0.68, 0.25), normalize(c + 0.01), -d / (r * 0.24), c), aa(d)));
	float ri = r * 0.78;
	float k = length(c) / ri;
	vec3 n = vec3(c / ri, sqrt(max(0.0, 1.0 - k * k)));
	vec3 body = tint * (0.28 + 0.95 * max(dot(n, normalize(vec3(-0.3, -0.7, 0.7))), 0.0));
	body += tint * 0.7 * smoothstep(0.35, 1.0, c.y / ri) * smoothstep(1.0, 0.7, k);
	body *= smoothstep(1.02, 0.8, k) * 0.5 + 0.5;
	col = over(col, vec4(body, aa(length(c) - ri)));
	vec2 h = (c - vec2(-0.1, -0.5) * ri) / (ri * vec2(0.62, 0.3));
	col = over(col, vec4(1.0, 1.0, 1.0, 0.5 * smoothstep(1.0, 0.2, length(h))));
	return col;
}

vec4 button(vec2 uv) {
	vec2 p = uv * px;
	vec2 c = p - px * 0.5;
	vec2 h = px * 0.5 - vec2(6.0, 9.0);
	vec4 col = vec4(0.0, 0.0, 0.0, 0.6 * smoothstep(7.0, -2.0, rbox(c - vec2(0, 5), h, 22.0)));
	// Tranche basse : donne l'épaisseur du bouton
	col = over(col, vec4(tint * 0.28, aa(rbox(c - vec2(0, 6), h, 22.0))));
	float d = rbox(c, h, 22.0);
	vec2 g = vec2(rbox(c + vec2(0.5, 0), h, 22.0) - rbox(c - vec2(0.5, 0), h, 22.0), rbox(c + vec2(0, 0.5), h, 22.0) - rbox(c - vec2(0, 0.5), h, 22.0));
	col = over(col, vec4(metal(vec3(0.98, 0.72, 0.3), g, -d / 9.0, p), aa(d)));
	float i = rbox(c, h - 8.0, 15.0);
	float t = clamp(c.y / h.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 body = mix(tint * 1.25, tint * 0.55, t);
	body += 0.22 * smoothstep(0.02, -0.02, t - 0.47) * (1.0 - t);
	body *= 0.7 + 0.3 * smoothstep(0.0, 6.0, -i);
	col = over(col, vec4(body, aa(i)));
	return col;
}

vec4 panel(vec2 uv) {
	vec2 p = uv * px;
	vec2 c = p - px * 0.5;
	vec2 h = px * 0.5 - 10.0;
	vec4 col = vec4(0.0, 0.0, 0.0, 0.7 * smoothstep(10.0, -4.0, rbox(c - vec2(0, 4), h, 20.0)));
	float d = rbox(c, h, 20.0);
	vec2 g = vec2(rbox(c + vec2(0.5, 0), h, 20.0) - rbox(c - vec2(0.5, 0), h, 20.0), rbox(c + vec2(0, 0.5), h, 20.0) - rbox(c - vec2(0, 0.5), h, 20.0));
	col = over(col, vec4(metal(tint, g, -d / 13.0, p), aa(d)));
	float i = rbox(c, h - 12.0, 10.0);
	vec3 body = tint2 * (0.75 + 0.5 * fbm(p * 0.03)) * (0.55 + 0.45 * smoothstep(0.0, 34.0, -i));
	col = over(col, vec4(body, aa(i) * 0.97));
	for (int k = 0; k < 4; k++) {
		vec2 s = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
		vec2 q = c - s * (h - 12.0);
		float r = length(q) - 11.0;
		col = over(col, vec4(metal(tint * 1.25, normalize(q + 0.01), -r / 14.0, p), aa(r)));
	}
	return col;
}

vec4 awning(vec2 uv) {
	vec2 p = uv * px;
	float n = 16.0;
	float s = p.x / px.x * n;
	float f = fract(s);
	float lip = px.y - 34.0 + 26.0 * sqrt(max(0.0, 1.0 - pow(f * 2.0 - 1.0, 2.0)));
	float d = p.y - lip;
	bool red = mod(floor(s), 2.0) < 0.5;
	vec3 c = red ? vec3(0.72, 0.1, 0.06) : vec3(0.95, 0.85, 0.66);
	float fold = 0.72 + 0.34 * sin(f * 3.14159);
	float weave = 0.93 + 0.12 * noise(p * vec2(0.9, 0.35));
	c *= fold * weave * (0.55 + 0.55 * smoothstep(0.0, px.y * 0.55, p.y));
	float valance = px.y - 44.0;
	c *= 1.0 - 0.45 * smoothstep(9.0, 0.0, p.y - valance) * step(valance, p.y);
	c = mix(c, vec3(0.95, 0.7, 0.25) * (0.7 + 0.4 * fold), aa(abs(d + 5.0) - 2.6));
	vec4 col = vec4(0.0, 0.0, 0.0, 0.55 * smoothstep(12.0, -4.0, p.y - 9.0 - lip));
	return over(col, vec4(c, aa(d)));
}

vec4 slash(vec2 uv) {
	vec2 c = (uv - 0.5) * 2.0;
	float o = length(c - vec2(0.0, 0.25)) - 0.95;
	float i = length(c - vec2(0.0, 0.72)) - 1.03;
	float w = min(-o, i);
	float taper = smoothstep(0.98, 0.45, abs(c.x));
	float a = smoothstep(0.0, 0.09, w) * taper;
	float core = smoothstep(0.035, 0.0, abs(o + 0.06)) * taper * step(c.y, 0.3) * smoothstep(0.0, 0.05, i);
	float streak = 0.55 + 0.45 * noise(vec2(atan(c.y - 0.25, c.x) * 9.0, length(c) * 60.0));
	return vec4(vec3(1.0), clamp(a * streak * smoothstep(0.6, 0.0, w) + core, 0.0, 1.0));
}

vec4 claws(vec2 uv) {
	vec2 c = (uv - 0.5) * 2.0;
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float x = c.x + (float(i) - 1.0) * 0.5 + c.y * 0.35 + 0.12 * c.y * c.y;
		float w = 0.085 * (1.0 - pow(abs(c.y) / 0.92, 2.0)) * (0.8 + 0.4 * noise(vec2(c.y * 9.0, float(i) * 7.0)));
		a = max(a, smoothstep(0.02, -0.02, abs(x) - w) * step(abs(c.y), 0.92));
	}
	return vec4(vec3(1.0), a);
}

vec4 impact(vec2 uv) {
	vec2 c = (uv - 0.5) * 2.0;
	float ang = atan(c.y, c.x) / 6.28318 + 0.5;
	float n = 13.0;
	float k = floor(ang * n);
	float f = abs(fract(ang * n) - 0.5) * 2.0;
	float len = 0.55 + 0.42 * hash(vec2(k, 5.0));
	float r = length(c);
	float edge = mix(len, 0.3, pow(f, 0.7));
	float a = smoothstep(edge, edge - 0.05, r);
	return vec4(vec3(1.0), a * (0.75 + 0.25 * smoothstep(0.6, 0.0, r)));
}

vec4 smoke(vec2 uv) {
	vec2 c = (uv - 0.5) * 2.0;
	float r = length(c) + (fbm(uv * 5.0) - 0.5) * 0.75;
	return vec4(vec3(0.75 + 0.5 * fbm(uv * 8.0 + 4.0)), smoothstep(0.85, 0.15, r) * 0.9);
}

vec4 rune(vec2 uv) {
	vec2 c = (uv - 0.5) * 2.0;
	float r = length(c);
	float ang = atan(c.y, c.x);
	float a = smoothstep(0.02, 0.0, abs(r - 0.93)) + smoothstep(0.012, 0.0, abs(r - 0.72)) + smoothstep(0.014, 0.0, abs(r - 0.4));
	for (int t = 0; t < 2; t++) {
		float o = float(t) * 3.14159;
		float s = cos(floor(0.5 + (ang + o) / 2.0944) * 2.0944 - ang - o) * r;
		a += smoothstep(0.016, 0.0, abs(s - 0.36)) * step(r, 0.74);
	}
	float seg = floor((ang / 6.28318 + 0.5) * 24.0);
	vec2 g = vec2(fract((ang / 6.28318 + 0.5) * 24.0) - 0.5, (r - 0.825) / 0.14);
	float glyph = step(0.45, hash(floor(vec2(g.x * 4.0, g.y * 5.0)) + seg * 13.0));
	a += glyph * step(abs(g.x), 0.34) * step(abs(g.y), 0.42) * 0.85;
	return vec4(vec3(1.0), clamp(a, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * px;
	vec4 c = vec4(0.0);
	if (mode == 0) {
		c = card_frame(UV);
	} else if (mode == 1) {
		c = gem(UV);
	} else if (mode == 2) {
		c = button(UV);
	} else if (mode == 3) {
		c = panel(UV);
	} else if (mode == 4) {
		c = awning(UV);
	} else if (mode == 5) {
		// Mur de la taverne, éclairé par deux lanternes
		vec3 w = wood(p, 58.0, vec3(0.62, 0.34, 0.14), vec3(0.2, 0.085, 0.03));
		float l = exp(-length((UV - vec2(0.2, 0.3)) * vec2(3.2, 1.3)) * 1.7) + exp(-length((UV - vec2(0.8, 0.3)) * vec2(3.2, 1.3)) * 1.7);
		c = vec4(w * (0.5 + 1.35 * l) * mix(vec3(1.0), vec3(1.25, 1.0, 0.72), l), 1.0);
	} else if (mode == 6) {
		// Étagère : dessus éclairé, tranche sombre
		vec3 w = wood(p + vec2(0.0, 200.0), px.y + 50.0, vec3(0.78, 0.46, 0.2), vec3(0.36, 0.17, 0.06));
		float top = px.y * 0.3;
		w *= p.y < top ? 1.35 : 0.8 - 0.4 * (p.y - top) / (px.y - top);
		w += vec3(0.3, 0.2, 0.1) * aa(abs(p.y - top) - 1.5);
		c = vec4(w, 1.0);
	} else if (mode == 7) {
		// Sol de l'arène : dalles, fissures de lave et halo central
		vec3 s = stone(p, tint);
		vec2 q = (UV - 0.5) * vec2(px.x / px.y, 1.0);
		float crack = abs(fbm(p * 0.0052 + 3.0) - 0.5);
		float far = smoothstep(0.28, 0.75, length(q));
		float lava = smoothstep(0.024, 0.0, crack) * far;
		s = mix(s, vec3(1.0, 0.45, 0.08), lava);
		s += vec3(0.75, 0.2, 0.02) * smoothstep(0.1, 0.0, crack) * 0.45 * far;
		s *= 1.2 - 0.85 * smoothstep(0.25, 1.05, length(q));
		c = vec4(s, 1.0);
	} else if (mode == 8) {
		// Tapis de jeu : pierre bleutée, froide, pour trancher avec le bois de la taverne
		vec3 s = stone(p * 1.15, tint);
		s *= 0.75 + 0.5 * exp(-length((UV - 0.5) * vec2(2.2, 1.6)) * 1.2);
		c = vec4(s, 1.0);
	} else if (mode == 9) {
		// Bord de table, sous la main du joueur
		vec3 w = wood(p, 92.0, vec3(0.3, 0.13, 0.07), vec3(0.09, 0.03, 0.015));
		c = vec4(w * (0.95 - 0.35 * UV.y), 1.0);
	} else if (mode == 10) {
		c = slash(UV);
	} else if (mode == 11) {
		c = claws(UV);
	} else if (mode == 12) {
		c = impact(UV);
	} else if (mode == 13) {
		c = smoke(UV);
	} else if (mode == 14) {
		c = rune(UV);
	} else if (mode == 15) {
		// Ombre douce de carte
		c = vec4(0.0, 0.0, 0.0, 0.85 * smoothstep(26.0, -26.0, rbox(p - px * 0.5, px * 0.5 - 34.0, 22.0)));
	} else if (mode == 16) {
		// Dos de carte
		vec2 q = p - px * 0.5;
		vec4 f = card_frame(UV);
		float d = rbox(q, px * 0.5 - 1.0, 34.0);
		vec2 z = abs(fract((vec2(q.x + q.y, q.x - q.y)) / 46.0) - 0.5);
		float net = smoothstep(0.46, 0.49, max(z.x, z.y));
		vec3 back = mix(tint2 * 1.3, tint * 0.8, net) * (0.6 + 0.7 * exp(-length(q / px) * 2.6));
		c = vec4(back, aa(d));
		float m = rbox(q, px * 0.5 - 37.0, 18.0);
		if (m > -8.0) {
			c = over(c, f);
		}
		float k = length(q) - 92.0;
		c = over(c, vec4(metal(tint, normalize(q + 0.01), -k / 16.0, p), aa(k)));
		c = over(c, vec4(tint2 * 0.8, aa(k + 16.0)));
		vec4 r = rune(q / 150.0 + 0.5);
		c = over(c, vec4(vec3(1.0, 0.62, 0.2), r.a * aa(k + 16.0)));
	} else if (mode == 17) {
		// Emplacement gravé dans la pierre
		vec2 q = p - px * 0.5;
		float d = rbox(q, px * 0.5 - 8.0, 30.0);
		c = vec4(0.0, 0.0, 0.0, 0.5 * aa(d) + 0.45 * aa(d) * smoothstep(-46.0, 0.0, d));
		float rim = aa(abs(d + 4.0) - 3.0);
		c = over(c, vec4(mix(vec3(0.1, 0.13, 0.17), vec3(0.6, 0.72, 0.82), smoothstep(-0.5, 0.5, q.y / px.y)), rim * 0.8));
		vec4 r = rune((q / px.x) * 1.5 + 0.5);
		if (length(q) < px.x * 0.34) {
			c = over(c, vec4(0.55, 0.7, 0.85, r.a * 0.2));
		}
	} else if (mode == 18) {
		// Parchemin aux bords déchirés et brûlés
		vec2 q = p - px * 0.5;
		float tear = (fbm(p / 26.0) - 0.5) * 34.0 + (fbm(p / 7.0) - 0.5) * 9.0;
		float d = rbox(q, px * 0.5 - 34.0, 22.0) + tear;
		float shadow = rbox(q - vec2(0.0, 10.0), px * 0.5 - 34.0, 22.0) + tear;
		c = vec4(0.0, 0.0, 0.0, 0.6 * smoothstep(22.0, -8.0, shadow));
		float n = fbm(p / 180.0) * 0.6 + fbm(p / 34.0) * 0.4;
		vec3 paper = mix(vec3(0.66, 0.49, 0.28), vec3(0.93, 0.8, 0.56), smoothstep(0.25, 0.72, n));
		paper *= 0.93 + 0.14 * noise(p * vec2(0.5, 0.08));
		paper = mix(paper, vec3(0.5, 0.31, 0.13), smoothstep(0.62, 0.75, fbm(p / 95.0 + 20.0)) * 0.35);
		paper = mix(paper, vec3(0.2, 0.09, 0.03), smoothstep(-70.0, 0.0, d) * 0.85);
		c = over(c, vec4(paper, aa(d)));
	}
	COLOR = c;
}
