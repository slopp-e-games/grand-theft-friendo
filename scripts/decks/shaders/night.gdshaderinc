// What the Decks' surfaces share: noise from one repeating picture, and hashes.

uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

float hash_of(vec2 at) {
	vec3 p = fract(vec3(at.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise_at(vec2 at) {
	return texture(noise_map, at).r;
}
