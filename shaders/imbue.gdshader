shader_type canvas_item;
// Energy burning along his weapon. It works on any weapon sheet, and colours the smears of his swings too.

// 0 fire, 1 electricity, 2 plasma, 3 growth.
uniform int style = 0;
uniform vec4 colour : source_color = vec4(1.0, 0.5, 0.14, 1.0);
uniform vec4 bright : source_color = vec4(1.0, 0.86, 0.42, 1.0);
// 0 to 1. It gutters as it runs out.
uniform float strength = 1.0;
uniform float age = 0.0;

float noise(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

#define SOLID(nudge) (texture(TEXTURE, UV + (nudge) * size).a > 0.5)

void fragment() {
	vec2 size = TEXTURE_PIXEL_SIZE;
	vec2 pixel = floor(UV / size);
	vec4 own = texture(TEXTURE, UV);
	float beat = floor(age * 15.0);
	vec4 result = own;
	if (own.a > 0.5) {
		float light = dot(own.rgb, vec3(0.34));
		// The smears are pale, so they take the bright colour. The wood glows from inside.
		float flicker = noise(pixel + beat);
		vec3 lit = light > 0.68 ? mix(bright.rgb, colour.rgb, 0.25 + 0.35 * flicker) : mix(colour.rgb, bright.rgb, step(0.55, flicker) * 0.8);
		result.rgb = mix(own.rgb, lit, (light > 0.68 ? 0.95 : 0.78) * strength);
	} else if (style == 0) {
		// Tongues of flame rise off whatever is below.
		for (int i = 1; i <= 5; i++) {
			if (SOLID(vec2(0.0, float(i)))) {
				if (noise(vec2(pixel.x, beat)) * strength > float(i) * 0.17) {
					result = vec4(i <= 2 ? bright.rgb : colour.rgb, i <= 3 ? 1.0 : 0.75);
				}
				break;
			}
		}
	} else if (style == 3) {
		// Leaves sprout along it.
		for (int i = 1; i <= 2; i++) {
			if ((SOLID(vec2(0.0, float(i))) || SOLID(vec2(0.0, -float(i)))) && noise(vec2(floor(pixel.x / 2.0), 7.0)) > 0.66 + float(i) * 0.1) {
				result = vec4(noise(pixel) > 0.5 ? bright.rgb : colour.rgb, strength);
				break;
			}
		}
	} else {
		bool close = SOLID(vec2(1.0, 0.0)) || SOLID(vec2(-1.0, 0.0)) || SOLID(vec2(0.0, 1.0)) || SOLID(vec2(0.0, -1.0));
		if (close) {
			float alpha = style == 2 ? 0.85 : 0.4;
			result = vec4(colour.rgb, alpha * strength);
		} else {
			// Sparks that jump off it.
			vec2 jump = floor((vec2(noise(pixel + beat), noise(pixel.yx - beat)) - 0.5) * 9.0);
			if (SOLID(jump) && noise(pixel * 1.7 + beat) > (style == 1 ? 0.8 : 0.86)) {
				result = vec4(noise(pixel - beat) > 0.5 ? bright.rgb : colour.rgb, strength);
			}
		}
	}
	COLOR = result;
}
