shader_type canvas_item;
// Darkness with holes in it. Each light is x, y and how far it reaches, in the world.

uniform vec3 spots[16];
uniform int count = 0;
uniform float depth = 0.94;
varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float shade = 1.0;
	vec2 at = floor(place) + 0.5;
	for (int i = 0; i < count; i++) {
		float near = distance(at, spots[i].xy) / spots[i].z;
		// In steps, to suit the pixel art.
		shade = min(shade, floor(smoothstep(0.55, 1.0, near) * 5.0 + 0.5) / 5.0);
	}
	COLOR = vec4(0.012, 0.02, 0.028, depth * shade);
}
