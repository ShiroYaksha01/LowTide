shader_type canvas_item;
render_mode unshaded;
// Low sea mist drifting through a room, in art pixels. Thin at the node's edges.

uniform vec4 tint : source_color = vec4(0.45, 0.66, 0.74, 1.0);
uniform float strength = 0.13;
uniform float drift = 9.0;
uniform vec2 extent = vec2(100.0);
const float PIXEL = 2.0;

varying vec2 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float field(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 cell = floor(at / PIXEL) * PIXEL;
	vec2 p = vec2(cell.x - floor(TIME * drift / PIXEL) * PIXEL, cell.y * 2.2) / 150.0;
	float cloud = field(p) * 0.6 + field(p * 2.3 + 7.0) * 0.4;
	float down = cell.y / extent.y;
	float shape = smoothstep(0.0, 0.6, down) * smoothstep(1.0, 0.7, down) * smoothstep(0.0, 160.0, min(cell.x, extent.x - cell.x));
	float amount = smoothstep(0.32, 0.85, cloud) * shape;
	float pattern = mod(floor(at.x / PIXEL) + 2.0 * mod(floor(at.y / PIXEL), 2.0), 4.0) / 4.0;
	COLOR = vec4(tint.rgb, floor(amount * 9.0 + pattern) / 9.0 * strength);
}
