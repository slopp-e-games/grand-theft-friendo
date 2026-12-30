shader_type spatial;
// The practice yard's ground and walls: a plain colour with a line every four metres and a fainter one every metre,
// so that speed and distance can be seen.

uniform vec3 colour : source_color = vec3(0.3);
uniform vec3 lines : source_color = vec3(0.55);
varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
}

// How much of a line there is, `every` metres and `wide` metres across, at these two coordinates.
float grid(vec2 at, float every, float wide) {
	vec2 off = abs(fract(at / every - 0.5) - 0.5) * every;
	vec2 soft = fwidth(at) + 0.001;
	vec2 on = (1.0 - smoothstep(vec2(wide), vec2(wide) + soft, off)) * clamp(wide * 2.0 / soft, 0.0, 1.0);
	return max(on.x, on.y);
}

void fragment() {
	vec2 at = facing.y > 0.6 ? place.xz : (facing.x > facing.z ? place.zy : place.xy);
	float line = max(grid(at, 4.0, 0.035), grid(at, 1.0, 0.012) * 0.35);
	ALBEDO = mix(colour, lines, line * 0.8);
	ROUGHNESS = 0.85;
}
