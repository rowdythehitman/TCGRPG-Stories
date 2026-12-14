shader_type spatial;
// The card face in the 3D pack opening. Unshaded: the foil computes its own
// view-dependent light from the gyro/drag tilt, so it shines the same on the
// Mobile and Compatibility renderers.
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;

#include "res://shaders/foil_common.gdshaderinc"

void fragment() {
	vec4 c = shade_card(UV, TIME);
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb;
}
