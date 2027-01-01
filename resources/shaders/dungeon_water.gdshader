shader_type canvas_item;
render_mode unshaded;
// Harbour water: it mirrors what stands above it, broken by ripples that move in whole art
// pixels. The node is a rectangle whose top edge is the surface.

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec4 shallow : source_color = vec4(0.03, 0.09, 0.125, 1.0);
uniform vec4 deep : source_color = vec4(0.006, 0.02, 0.036, 1.0);
uniform vec4 glint : source_color = vec4(0.55, 0.82, 0.84, 1.0);
uniform float mirror = 0.62;
uniform float body = 0.86;
// How solid it is well below the surface. A pool is clear enough to see who swims in it.
uniform float clear_body = 0.86;
const float PIXEL = 2.0;

varying vec2 at;
varying vec2 to_screen;

void vertex() {
	at = VERTEX;
	mat4 view = SCREEN_MATRIX * CANVAS_MATRIX;
	to_screen = vec2(view[0][0], abs(view[1][1])) * 0.5;
}

void fragment() {
	vec2 cell = floor(at / PIXEL);
	float down = cell.y * PIXEL;
	float beat = floor(TIME * 8.0) / 8.0;
	float sway = sin(cell.y * 0.55 - beat * 2.6) + 0.6 * sin(cell.y * 0.21 + beat * 1.7);
	vec2 look = SCREEN_UV + vec2(floor(sway * 1.6) * PIXEL * to_screen.x, -(down * 1.7 + 4.0) * to_screen.y);
	vec3 seen = texture(screen, vec2(look.x, max(look.y, 0.0))).rgb;
	float fade = clamp(down / 150.0, 0.0, 1.0);
	vec3 water = mix(shallow.rgb, deep.rgb, fade);
	water = mix(water, seen, mirror * (1.0 - fade));
	// broken highlights, sparser with depth
	float wave = sin(cell.x * 0.13 + beat * 1.2 + cell.y * 1.9) + sin(cell.x * 0.047 - beat * 0.8 + cell.y * 3.1);
	float mark = step(1.62 + fade * 0.4, wave) * step(1.0, mod(cell.y, 3.0));
	water += glint.rgb * mark * 0.12 * (1.0 - fade);
	if (cell.y < 1.0) {
		water = glint.rgb * (0.52 + 0.16 * sin(cell.x * 0.2 + beat * 2.0));
	}
	COLOR = vec4(water, cell.y < 1.0 ? 1.0 : mix(body, clear_body, smoothstep(0.0, 26.0, down)));
}
