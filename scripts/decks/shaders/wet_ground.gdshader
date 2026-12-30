shader_type spatial;
// Old asphalt and paving after rain: dark, with puddles that mirror the signs. COLOR.rgb is the tint, COLOR.a how
// much of it is under water, UV2.x the paving (0 asphalt, 1 slabs). Works from world places, so pieces meet.

#include "night.gdshaderinc"

varying vec3 world_at;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_at.xz;
	float low = noise_at(at * 0.021);
	float mid = noise_at(at * 0.13 + 0.3);
	float grain = noise_at(at * 1.7);
	float fine = noise_at(at * 5.3 + 0.7);
	float water = smoothstep(0.62 - COLOR.a * 0.36, 0.7 - COLOR.a * 0.3, low * 0.7 + mid * 0.3);
	float joints = 0.0;
	if (UV2.x > 0.5) {
		vec2 slab = at / vec2(1.2, 0.8);
		slab.x += 0.5 * mod(floor(slab.y), 2.0);
		vec2 rim = min(fract(slab), 1.0 - fract(slab)) * vec2(1.2, 0.8);
		joints = 1.0 - smoothstep(0.012, 0.012 + fwidth(at.x) + 0.01, min(rim.x, rim.y));
		joints *= 1.0 - smoothstep(20.0, 45.0, length(VERTEX));
		grain = mix(grain, hash_of(floor(slab)), 0.4);
	}
	vec3 stone = COLOR.rgb * mix(0.82, 1.14, grain) * mix(0.72, 1.25, fine) * mix(0.6, 1.2, low) * mix(0.8, 1.1, mid);
	ALBEDO = stone * mix(1.0, 0.45, water) * (1.0 - joints * 0.6);
	ROUGHNESS = mix(mix(0.3, 0.55, grain), 0.04, water) + joints * 0.2;
	SPECULAR = mix(0.45, 0.6, water);
	// a rough skin where it is only damp, a slow swell in the puddles
	float reach = 1.0 - smoothstep(12.0, 40.0, length(VERTEX));
	vec2 tilt = vec2(noise_at(at * 1.7 + vec2(0.013, 0.0)) - grain, noise_at(at * 1.7 + vec2(0.0, 0.013)) - grain) * (1.0 - water) * 0.5 * reach;
	vec2 drift = vec2(TIME * 0.006, -TIME * 0.004);
	tilt += (vec2(noise_at(at * 0.35 + drift), noise_at(at * 0.35 + 0.5 - drift)) - 0.5) * 0.016;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(tilt.x, 1.0, tilt.y)), 0.0)).xyz);
}
