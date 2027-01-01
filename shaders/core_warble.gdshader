shader_type canvas_item;
render_mode unshaded;
// Bends whatever is behind it, like hot air. A ring travels outwards, and the inside can shimmer.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
// Radius in pixels.
uniform float reach = 64.0;
// How far out the ring is, from 0 to 1, and how thick.
uniform float ring = 0.0;
uniform float width = 0.25;
// Pixels the ring bends things by.
uniform float strength = 0.0;
// Pixels the inside shimmers by.
uniform float wobble = 0.0;
uniform float age = 0.0;
// The way it points, and half its spread in radians. Above 3.2 it goes all the way round.
uniform vec2 aim = vec2(1.0, 0.0);
uniform float spread = 4.0;
uniform float glow = 0.0;

void fragment() {
	vec2 pixel = floor((UV - 0.5) * 2.0 * reach);
	vec2 p = pixel / reach;
	float d = length(p);
	vec2 away = d > 0.001 ? p / d : vec2(0.0);
	float side = spread > 3.2 ? 1.0 : smoothstep(cos(spread), cos(spread * 0.55), dot(away, aim));
	float band = (1.0 - smoothstep(0.0, width, abs(d - ring))) * step(d, 1.0) * side;
	float inside = (1.0 - smoothstep(0.55, 1.0, d)) * side;
	vec2 bend = away * band * strength;
	bend += vec2(sin(pixel.y * 0.34 + age * 11.0) + 0.5 * sin(pixel.y * 0.13 - age * 7.0),
			0.7 * cos(pixel.x * 0.29 - age * 9.0)) * wobble * inside;
	vec2 shift = round(bend);
	vec3 colour = texture(screen, SCREEN_UV - shift * SCREEN_PIXEL_SIZE).rgb + vec3(1.0, 0.82, 0.5) * band * glow;
	COLOR = vec4(colour, (abs(shift.x) + abs(shift.y) > 0.0 || band * glow > 0.01) ? 1.0 : 0.0);
}
