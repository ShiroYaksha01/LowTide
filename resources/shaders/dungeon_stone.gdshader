shader_type canvas_item;
// Solid rock seen in section: bright dressed stone along every face the room can touch, and
// darkness further in. The nodes draw in room coordinates, so neighbours share one gradient.

const int MOST = 40;
// Each face as (from, to). Tops run right, right-hand faces down, undersides left, left-hand faces up.
uniform vec4 faces[MOST];
uniform int count = 0;
uniform vec4 deep : source_color = vec4(0.016, 0.027, 0.051, 1.0);
uniform vec4 rim : source_color = vec4(0.75, 0.85, 0.9, 1.0);
const float PIXEL = 2.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

float bayer(vec2 cell) {
	vec2 a = mod(cell, 2.0);
	vec2 b = mod(floor(cell / 2.0), 2.0);
	return (4.0 * mod(a.x + a.y * 2.0 - 2.0 * a.x * a.y + a.y, 4.0) + mod(b.x + b.y * 2.0 - 2.0 * b.x * b.y + b.y, 4.0)) / 16.0;
}

void fragment() {
	vec2 cell = floor(at / PIXEL);
	vec2 spot = (cell + 0.5) * PIXEL;
	float near = 10000.0;
	vec2 run = vec2(1.0, 0.0);
	for (int i = 0; i < count; i++) {
		vec2 a = faces[i].xy;
		vec2 b = faces[i].zw;
		float along = clamp(dot(spot - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		float d = distance(spot, a + (b - a) * along);
		if (d < near) {
			near = d;
			run = normalize(b - a);
		}
	}
	vec3 stone = COLOR.rgb;
	// The dressed band, then five dithered steps into the dark.
	float dark = clamp((near - 30.0) / 96.0, 0.0, 1.0);
	dark = clamp(floor(dark * 6.0 + bayer(cell)) / 6.0, 0.0, 1.0);
	stone = mix(stone * 1.4, deep.rgb, dark);
	bool side = abs(run.y) > 0.5;
	bool under = run.x < -0.5;
	if (near < PIXEL) {
		stone = side ? rim.rgb * 0.95 : (under ? vec3(0.03, 0.035, 0.06) : rim.rgb);
	} else if (near < PIXEL * 3.0) {
		stone *= side ? 1.5 : (under ? 0.45 : 1.0);
	} else if (near > 24.0 && near < 26.0) {
		stone *= 0.5;
	}
	COLOR.rgb = stone;
}
