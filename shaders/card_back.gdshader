shader_type spatial;
// Card back: a pre-rendered texture with rounded corners and a faint sheen.
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;

uniform sampler2D back_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 tilt = vec2(0.0);
uniform float corner_radius = 0.045;
uniform float brightness = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(0.716, 1.0);
	vec2 q = abs(p) - (vec2(0.358, 0.5) - corner_radius);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner_radius;
	if (d > 0.0) {
		discard;
	}
	vec3 c = texture(back_tex, UV).rgb;
	float g = pow(max(0.0, 1.0 - abs((UV.x - 0.5) * 0.8 + (UV.y - 0.5) * 0.6 + tilt.x * 0.5) * 2.6), 5.0);
	ALBEDO = (c + vec3(g * 0.05)) * brightness;
}
