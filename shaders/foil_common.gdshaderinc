// Shared card shading for TCGRPG Stories.
// Included by card_face.gdshader (3D pack opening) and card_face_2d.gdshader
// (binders, summaries), so a card's foil looks the same everywhere.
//
// Layers: face_tex is the composited card (frame + art + text). mask_tex holds
// the art subject mask in R (from segmentation, or the placeholder art), used
// for full-art foils and depth parallax.

const int FOIL_NONE = 0;
const int FOIL_RAINBOW = 1;
const int FOIL_COSMOS = 2;
const int FOIL_CRACKED_ICE = 3;
const int FOIL_ETCHED = 4;
const int FOIL_GOLD = 5;
const int FOIL_PRISM = 6;
const int FOIL_GALAXY = 7;
const int FOIL_SPARKLE = 8;

const int AREA_ART = 0;        // foil in the art window (holo rare)
const int AREA_REVERSE = 1;    // everything except the art (reverse holo)
const int AREA_FULL = 2;       // the whole card
const int AREA_FRAME = 3;      // frame only, through engraved lines (etched)
const int AREA_BACKGROUND = 4; // whole card except the art's subject (full art)

uniform sampler2D face_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform int foil_type = 0;
uniform int foil_area = 0;
uniform float foil_strength : hint_range(0.0, 2.0) = 1.0;
uniform bool sparkle_overlay = false;
uniform bool parallax = false;
// x, y, w, h of the art window in UV space.
uniform vec4 art_rect = vec4(0.066, 0.112, 0.868, 0.447);
// Gyro / drag tilt, roughly -1..1 on each axis.
uniform vec2 tilt = vec2(0.0);
// Shine sweep position (-1 = off). Used for rare reveals and page shimmer.
uniform float sweep = -1.0;
uniform float glare = 0.10;
uniform float brightness = 1.0;
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
uniform float corner_radius = 0.045;

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
	float n = hash21(p);
	return vec2(n, hash21(p + n + 17.0));
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
			mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

// Returns (distance to nearest edge-ish, cell hash, second cell hash).
vec3 voronoi(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 best = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				best = n + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(sqrt(d2) - sqrt(d1), hash21(best), hash21(best + 3.7));
}

bool in_rect(vec2 uv, vec4 r) {
	return uv.x >= r.x && uv.y >= r.y && uv.x <= r.x + r.z && uv.y <= r.y + r.w;
}

float rounded_card_alpha(vec2 uv) {
	// Card aspect is 63 x 88.
	vec2 p = (uv - 0.5) * vec2(0.716, 1.0);
	vec2 half_size = vec2(0.358, 0.5) - corner_radius;
	vec2 q = abs(p) - half_size;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner_radius;
	return 1.0 - smoothstep(-0.002, 0.002, d);
}

float glitter(vec2 uv, vec2 t, float time, float scale, float density) {
	vec2 g = uv * scale;
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float h = hash21(id);
	if (h < density) {
		return 0.0;
	}
	vec2 o = (hash22(id + 1.3) - 0.5) * 0.6;
	float d = length(f - o);
	float phase = h * 31.0 + time * (1.5 + h * 2.0) + t.x * 9.0 + t.y * 7.0;
	float tw = pow(max(0.0, sin(phase)), 14.0);
	return tw * smoothstep(0.22, 0.0, d);
}

// Returns rgb foil colour in .rgb and an extra specular/sparkle term in .a.
vec4 foil_pattern(int type, vec2 uv, vec2 t, float time) {
	if (type == FOIL_RAINBOW) {
		float hue = fract(dot(uv, vec2(0.9, 0.6)) * 1.15 + t.x * 0.75 - t.y * 0.5);
		float bands = 0.5 + 0.5 * sin((uv.x + uv.y) * 38.0 + t.x * 10.0 - t.y * 6.0);
		vec3 c = hsv2rgb(vec3(hue, 0.55, 1.0)) * (0.65 + 0.35 * bands);
		float spec = pow(max(0.0, 1.0 - abs(uv.x + uv.y * 0.4 - 0.7 - t.x * 0.6 + t.y * 0.3) * 2.2), 6.0);
		return vec4(c, spec * 0.6);
	}
	if (type == FOIL_COSMOS || type == FOIL_GALAXY) {
		float neb = fbm(uv * 3.0 + t * 0.6);
		float clusters = smoothstep(0.45, 0.75, fbm(uv * 4.0 + 7.0));
		float hue = fract((type == FOIL_GALAXY ? 0.68 : 0.55) + neb * 0.35 + t.x * 0.25);
		vec3 c = hsv2rgb(vec3(hue, 0.6, 0.9)) * (0.5 + neb);
		float stars = glitter(uv, t, time * 0.4, 46.0, 0.86) * (0.4 + clusters);
		stars += glitter(uv + 0.37, t * 1.3, time * 0.3, 90.0, 0.9) * 0.7;
		return vec4(c, stars * 1.4);
	}
	if (type == FOIL_CRACKED_ICE) {
		vec3 v = voronoi(uv * vec2(7.0, 9.5));
		vec2 n2 = (vec2(v.y, v.z) - 0.5) * 2.0;
		vec3 n = normalize(vec3(n2 * 0.9, 1.0));
		vec3 l = normalize(vec3(t * 1.6, 1.0));
		float facet = pow(clamp(dot(n, l), 0.0, 1.0), 14.0);
		float edge = smoothstep(0.05, 0.0, v.x);
		vec3 c = hsv2rgb(vec3(fract(0.52 + v.y * 0.25 + t.x * 0.3), 0.35, 1.0));
		return vec4(c * (0.3 + facet * 0.7), facet * 0.35 + edge * 0.18);
	}
	if (type == FOIL_ETCHED) {
		float lines = smoothstep(0.55, 1.0, sin((uv.x * 0.6 + uv.y) * 520.0));
		float metal = 0.5 + 0.5 * sin(uv.y * 6.0 + t.y * 5.0 - t.x * 3.0);
		vec3 c = mix(vec3(0.85, 0.72, 0.45), vec3(1.0, 0.96, 0.85), metal);
		float spec = pow(metal, 8.0) * lines;
		return vec4(c * (0.4 + lines * 0.8), spec);
	}
	if (type == FOIL_GOLD) {
		float h0 = fbm(uv * 26.0);
		float hx = fbm(uv * 26.0 + vec2(0.02, 0.0));
		float hy = fbm(uv * 26.0 + vec2(0.0, 0.02));
		vec3 n = normalize(vec3((h0 - hx) * 6.0, (h0 - hy) * 6.0, 1.0));
		vec3 l = normalize(vec3(t * 1.4 + vec2(0.2, 0.3), 1.0));
		float diff = clamp(dot(n, l), 0.0, 1.0);
		float spec = pow(diff, 28.0);
		vec3 c = mix(vec3(0.55, 0.36, 0.08), vec3(1.0, 0.84, 0.4), diff);
		return vec4(c, spec * 1.2);
	}
	if (type == FOIL_PRISM) {
		vec2 g = uv * vec2(10.0, 14.0);
		vec2 id = floor(g);
		vec2 f = fract(g);
		float tri = step(f.x, f.y);
		float h = hash21(id + tri * 0.5);
		float hue = fract(h * 0.4 + t.x * 0.7 + t.y * 0.5 + uv.y * 0.3);
		float bright = 0.6 + 0.4 * sin(h * 20.0 + t.x * 6.0);
		return vec4(hsv2rgb(vec3(hue, 0.5, 1.0)) * bright, pow(bright, 6.0) * 0.4);
	}
	if (type == FOIL_SPARKLE) {
		float s = glitter(uv, t, time, 60.0, 0.82) + glitter(uv + 0.5, t, time * 1.3, 110.0, 0.85);
		vec3 c = hsv2rgb(vec3(fract(uv.x * 2.0 + t.x), 0.25, 1.0));
		return vec4(c * 0.55, s * 1.5);
	}
	return vec4(0.0);
}

float foil_area_mask(int area, vec2 uv, float subject) {
	bool art = in_rect(uv, art_rect);
	if (area == AREA_ART) {
		return art ? 1.0 : 0.0;
	}
	if (area == AREA_REVERSE) {
		return art ? 0.0 : 1.0;
	}
	if (area == AREA_FULL) {
		return 1.0;
	}
	if (area == AREA_FRAME) {
		float border = 0.04;
		bool frame = uv.x < border || uv.x > 1.0 - border || uv.y < border || uv.y > 1.0 - border;
		return frame || (art && !in_rect(uv, art_rect + vec4(0.01, 0.01, -0.02, -0.02))) ? 1.0 : 0.25;
	}
	if (area == AREA_BACKGROUND) {
		return 1.0 - subject;
	}
	return 0.0;
}

vec4 shade_card(vec2 uv, float time) {
	float alpha = rounded_card_alpha(uv);
	vec2 suv = uv;
	float subject = texture(mask_tex, uv).r;
	vec3 base;
	if (parallax && in_rect(uv, art_rect)) {
		// Pop the subject forward and push the background back.
		vec2 fwd = uv - tilt * 0.022;
		float sub_fwd = texture(mask_tex, fwd).r;
		vec3 bg = texture(face_tex, uv + tilt * 0.012).rgb;
		vec3 fg = texture(face_tex, fwd).rgb;
		base = mix(bg, fg, sub_fwd);
		subject = sub_fwd;
	} else {
		base = texture(face_tex, suv).rgb;
	}

	vec3 col = base;
	if (foil_type != FOIL_NONE) {
		float m = foil_area_mask(foil_area, uv, subject) * foil_strength;
		vec4 f = foil_pattern(foil_type, uv, tilt, time);
		vec3 holo = base * (0.72 + 0.6 * f.rgb) + f.rgb * 0.1 + vec3(f.a) * 0.75;
		col = mix(base, holo, clamp(m, 0.0, 1.0));
	}
	if (sparkle_overlay) {
		float s = glitter(uv, tilt, time, 70.0, 0.9) + glitter(uv + 0.21, tilt, time * 1.2, 34.0, 0.94);
		col += vec3(1.0, 0.95, 0.8) * s;
	}

	// A soft sleeve glare that every card gets, moving with the tilt.
	float g = pow(max(0.0, 1.0 - abs((uv.x - 0.5) * 0.8 + (uv.y - 0.5) * 0.6 - tilt.x * 0.5 + tilt.y * 0.35) * 2.6), 5.0);
	col += vec3(g * glare);

	if (sweep > -0.5) {
		float band = (uv.x * 0.7 + uv.y * 0.3) - (sweep * 1.6 - 0.3);
		float shine = exp(-band * band * 180.0);
		col += vec3(1.0, 0.97, 0.9) * shine * 0.85;
	}

	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(lum), desaturate) * brightness;
	return vec4(col, alpha);
}
