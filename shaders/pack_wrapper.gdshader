shader_type spatial;
// Crinkled foil booster wrapper with a moving specular sheen, crimped ends
// and a vertex-shader curl for the tear strip.
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

uniform sampler2D art_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 tilt = vec2(0.0);
uniform vec2 size = vec2(0.72, 1.18);
// Which part of the wrapper this mesh draws, in UV y (top strip vs body).
uniform float uv_y_start = 0.0;
uniform float uv_y_end = 1.0;
// 0..1 tear progress; tear_dir 1 = torn from the left, -1 = from the right.
uniform float tear = 0.0;
uniform float tear_dir = 1.0;
uniform bool is_strip = false;
uniform float pillow = 0.035;
uniform vec4 glow_color = vec4(1.0, 0.3, 0.9, 0.0);
uniform float fade = 1.0;

varying vec2 pack_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
			mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	pack_uv = vec2(UV.x, mix(uv_y_start, uv_y_end, UV.y));
	// Pillow bulge: sealed packs puff out in the middle.
	vec2 c = pack_uv * 2.0 - 1.0;
	VERTEX.z += pillow * (1.0 - c.x * c.x) * (1.0 - c.y * c.y);
	if (is_strip && tear > 0.0) {
		float x = tear_dir > 0.0 ? UV.x : 1.0 - UV.x;
		float lift = max(0.0, tear * 1.15 - x);
		VERTEX.z += lift * lift * 0.9 + lift * 0.12;
		VERTEX.y += lift * 0.18;
		VERTEX.x -= tear_dir * lift * lift * 0.25;
	}
}

void fragment() {
	vec2 uv = pack_uv;
	vec3 c = texture(art_tex, uv).rgb;
	// Crinkles: a bumpy normal from noise lights up as the pack tilts.
	float n1 = vnoise(uv * vec2(18.0, 30.0));
	float n2 = vnoise(uv * vec2(18.0, 30.0) + vec2(0.07, 0.0));
	float n3 = vnoise(uv * vec2(18.0, 30.0) + vec2(0.0, 0.07));
	vec3 n = normalize(vec3((n1 - n2) * 3.0, (n1 - n3) * 3.0, 1.0));
	vec3 l = normalize(vec3(tilt.x * 1.2 + 0.3, -tilt.y * 1.2 + 0.4, 1.0));
	float spec = pow(clamp(dot(n, l), 0.0, 1.0), 40.0);
	float sheen = pow(max(0.0, 1.0 - abs(uv.x * 0.8 + uv.y * 0.5 - 0.65 - tilt.x * 0.7 + tilt.y * 0.4) * 2.0), 4.0);
	// Crimped ends.
	float crimp = 0.0;
	if (uv.y < 0.07 || uv.y > 0.95) {
		crimp = 0.5 + 0.5 * sin(uv.x * 260.0);
		c = mix(c, c * 0.7 + vec3(0.25), 0.5);
	}
	vec3 col = c * (0.92 + crimp * 0.2) + vec3(spec * 0.35 + sheen * 0.12);
	// Faint rainbow in the foil, scaled by the colour so dark wrappers stay dark.
	vec3 rainbow = 0.5 + 0.5 * vec3(sin(uv.y * 9.0 + tilt.x * 4.0), sin(uv.y * 9.0 + 2.0 + tilt.x * 4.0), sin(uv.y * 9.0 + 4.0 + tilt.x * 4.0));
	col += c * rainbow * 0.18;
	col += glow_color.rgb * glow_color.a * (0.35 + 0.65 * (1.0 - abs(c.x - 0.5)));
	ALBEDO = col * fade;
}
