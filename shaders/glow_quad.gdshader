shader_type spatial;
// Coloured light leaking from around a card's edges during the tease.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.9, 0.95, 1.0, 1.0);
uniform float intensity = 0.0;
uniform bool rainbow = false;
// Inner card size as a fraction of this quad.
uniform vec2 inner = vec2(0.68, 0.75);

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec2 p = UV - 0.5;
	vec2 q = abs(p) - inner * 0.5;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
	float g = exp(-max(d, 0.0) * 22.0) * smoothstep(-0.02, 0.0, d);
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	g *= smoothstep(0.0, 0.12, edge);
	float flicker = 0.85 + 0.15 * sin(TIME * 9.0 + atan(p.y, p.x) * 3.0);
	vec3 c = color.rgb;
	if (rainbow) {
		c = hsv2rgb(vec3(fract(atan(p.y, p.x) / 6.2831 + TIME * 0.25), 0.7, 1.0));
	}
	ALBEDO = c * g * intensity * flicker;
}
