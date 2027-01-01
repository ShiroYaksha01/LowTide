// Darkens the corners of the view, and its sides a little. It needs no look at the screen, which
// leaves the one copy of it to the water (see god_rays.gdshader).
shader_type canvas_item;
render_mode unshaded;

uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// How dark the corners get.
uniform float strength : hint_range(0.0, 1.0) = 0.5;
// Where it begins and where it is full, from the centre: 1 is the middle of a side, 1.41 a corner.
uniform float clear_to = 0.65;
uniform float full_at = 1.42;

void fragment() {
	float away = length(UV * 2.0 - 1.0);
	COLOR = vec4(tint.rgb, smoothstep(clear_to, full_at, away) * strength);
}
