shader_type canvas_item;
render_mode unshaded;
// Bends whatever is behind it, like hot air. Used around things the core is moving.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
// Radius in pixels.
uniform float reach = 20.0;
// Share of the radius in the middle that stays still, so the thing itself keeps its shape.
uniform float still = 0.5;
// Pixels the air shifts by.
uniform float wobble = 0.0;
// Pixels the air is drawn in towards the middle.
uniform float pull = 0.0;
// Not zero cuts it off sharply, so it is only within a cone that points this way from its middle.
uniform vec2 only_way = vec2(0.0);
// Cosine of half the cone's angle.
uniform float cone = 0.0;
uniform float age = 0.0;

void fragment() {
	vec2 pixel = floor((UV - 0.5) * 2.0 * reach);
	float d = length(pixel) / reach;
	float amount = (still > 0.0 ? smoothstep(still, still + 0.1, d) : 1.0) * (1.0 - smoothstep(0.75, 1.0, d));
	if (only_way != vec2(0.0) && (d < 0.01 || dot(normalize(pixel), only_way) < cone)) {
		amount = 0.0;
	}
	vec2 bend = vec2(sin(pixel.y * 0.34 + age * 11.0) + 0.5 * sin(pixel.y * 0.13 - age * 7.0),
			0.7 * cos(pixel.x * 0.29 - age * 9.0)) * wobble * amount;
	bend -= (d > 0.01 ? normalize(pixel) : vec2(0.0)) * pull * amount * (0.55 + 0.45 * sin(d * 10.0 + age * 13.0));
	vec2 shift = round(bend);
	COLOR = vec4(texture(screen, SCREEN_UV - shift * SCREEN_PIXEL_SIZE).rgb, abs(shift.x) + abs(shift.y) > 0.0 ? 1.0 : 0.0);
}
