shader_type spatial;
// Expanding ring for secret-rare reveals.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float progress = 0.0;
uniform vec4 color : source_color = vec4(1.0, 0.85, 1.0, 1.0);

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float ring = exp(-pow((r - progress) * 14.0, 2.0));
	ALBEDO = color.rgb * ring * (1.0 - progress) * 2.0;
}
