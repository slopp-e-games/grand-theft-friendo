shader_type spatial;
// Concrete, painted steel and cloth that stand in a wet, dirty city: rain streaks down, spots everywhere.
// COLOR.rgb is the tint; COLOR.a is how shiny it is.

#include "night.gdshaderinc"

uniform float metal = 0.0;

varying vec3 world_at;
varying vec3 world_normal;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float side = abs(world_normal.x) > abs(world_normal.z) ? world_at.z : world_at.x;
	float upright = 1.0 - smoothstep(0.4, 0.8, abs(world_normal.y));
	float streak = noise_at(vec2(side * 0.11, world_at.y * 0.012));
	float spots = noise_at((abs(world_normal.y) > 0.6 ? world_at.xz : vec2(side, world_at.y)) * 0.19);
	float fine = noise_at((abs(world_normal.y) > 0.6 ? world_at.xz : vec2(side, world_at.y)) * 1.3);
	float dirt = mix(0.75, smoothstep(0.2, 0.75, streak), upright);
	ALBEDO = COLOR.rgb * mix(0.4, 1.2, dirt) * mix(0.7, 1.2, spots) * mix(0.85, 1.12, fine);
	METALLIC = metal;
	ROUGHNESS = clamp(mix(0.85, 0.3, COLOR.a) + (spots - 0.5) * 0.25, 0.05, 1.0);
	SPECULAR = 0.4;
}
