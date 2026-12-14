shader_type canvas_item;
// The card face in 2D (binder pockets, pull summary, inspect view).

#include "res://shaders/foil_common.gdshaderinc"

void fragment() {
	vec4 c = shade_card(UV, TIME);
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
