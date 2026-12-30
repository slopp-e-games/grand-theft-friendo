shader_type spatial;
render_mode unshaded;
// A lit sign: its picture from the sheet that `SignSheet` draws. COLOR.a is its strength; UV2.y above 0 makes it
// one with a bad tube, that flickers.

#include "night.gdshaderinc"

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform float energy = 3.2;

void fragment() {
	float steady = 1.0;
	if (UV2.y > 0.5) {
		float beat = floor(TIME * 11.0);
		steady = mix(1.0, 0.25, step(0.86, hash_of(vec2(beat, UV2.y))) * step(0.5, hash_of(vec2(floor(TIME * 0.7), UV2.y))));
	}
	ALBEDO = texture(sheet, UV).rgb * COLOR.rgb * COLOR.a * energy * steady;
}
