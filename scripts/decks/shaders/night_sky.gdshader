shader_type sky;
// Dusk over a big city: dark blue above, a dirty glow over the roofs, broken cloud that catches it.

#include "night.gdshaderinc"

uniform vec3 zenith : source_color = vec3(0.17, 0.24, 0.34);
uniform vec3 horizon : source_color = vec3(0.44, 0.47, 0.5);
uniform vec3 city_glow : source_color = vec3(0.5, 0.36, 0.28);

void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 color = mix(horizon, zenith, pow(up, 0.45));
	color += city_glow * pow(1.0 - up, 6.0) * 0.8;
	vec2 at = EYEDIR.xz / (up + 0.12);
	float cloud = smoothstep(0.45, 0.75, noise_at(at * 0.035 + 0.2) * 0.65 + noise_at(at * 0.11) * 0.35);
	color = mix(color, mix(city_glow * 0.4, horizon * 0.55, up), cloud * 0.5 * smoothstep(0.02, 0.2, up));
	COLOR = color * (EYEDIR.y < 0.0 ? 0.25 : 1.0);
}
