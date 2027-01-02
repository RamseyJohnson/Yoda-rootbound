shader_type canvas_item;
// A one-pixel outline round him, for power-ups that are in him and not in his weapon.

uniform vec4 colour : source_color = vec4(1.0);
uniform float strength = 1.0;
uniform float tint = 0.0;

void fragment() {
	vec2 size = TEXTURE_PIXEL_SIZE;
	vec4 own = texture(TEXTURE, UV);
	if (own.a < 0.5) {
		float near = max(max(texture(TEXTURE, UV + vec2(size.x, 0.0)).a, texture(TEXTURE, UV - vec2(size.x, 0.0)).a), max(texture(TEXTURE, UV + vec2(0.0, size.y)).a, texture(TEXTURE, UV - vec2(0.0, size.y)).a));
		own = vec4(colour.rgb, near > 0.5 ? strength : 0.0);
	} else {
		own.rgb = mix(own.rgb, colour.rgb * (0.35 + dot(own.rgb, vec3(0.33)) * 0.9), tint * strength);
	}
	COLOR = own * COLOR;
}
