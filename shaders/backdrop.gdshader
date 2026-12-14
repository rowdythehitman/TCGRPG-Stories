shader_type spatial;
// Reveal backdrop: a radial burst in the TCG's signature colour.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color_a : source_color = vec4(0.4, 0.2, 0.8, 1.0);
uniform vec4 color_b : source_color = vec4(0.05, 0.02, 0.1, 1.0);
uniform float alpha = 0.0;
uniform float rays = 14.0;
uniform float spin = 0.15;

void fragment() {
	vec2 p = UV - 0.5;
	p.y *= 1.6;
	float r = length(p);
	float a = atan(p.y, p.x);
	float burst = 0.5 + 0.5 * sin(a * rays + TIME * spin * 6.2831);
	vec3 c = mix(color_a.rgb * 1.25, color_b.rgb, smoothstep(0.0, 0.75, r));
	c += color_a.rgb * burst * 0.18 * (1.0 - smoothstep(0.1, 0.9, r));
	ALBEDO = c;
	ALPHA = alpha * (1.0 - smoothstep(0.85, 1.1, r));
}
