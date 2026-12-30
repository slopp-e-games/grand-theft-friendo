shader_type spatial;
render_mode cull_disabled;
// People who walk a straight stretch over and over, posed and moved by the graphics card. The pose is `BipedCrowd`'s
// bake: three texels a bone, a row a frame, the moves one under the other; bones and weights are in CUSTOM0 and 1.
// INSTANCE_CUSTOM: x where in the step they are, y move (whole part) and place on the stretch (the rest),
// z how fast they walk (1 is the move's own speed), w the stretch in metres.
// COLOR.a says what a vertex is: 0 skin and hair, 0.25 clothes, 0.5 shoes, 0.75 something that glows.

#include "night.gdshaderinc"

uniform sampler2D bone_texture : filter_nearest, repeat_disable;
uniform int frames;
uniform float clip_seconds[8];
uniform float crowd_time;
uniform float clock_offset = 0.0;  // makes crowd_time the shared clock
uniform float walk_speed = 1.2;
uniform sampler2DArray cloth : source_color, filter_linear_mipmap, repeat_enable;

varying flat float person;
varying flat float part;

void vertex() {
	int clip = int(INSTANCE_CUSTOM.y);
	float now = crowd_time + clock_offset;
	int frame = clip * frames + int(fract(now * max(INSTANCE_CUSTOM.z, 0.7) / clip_seconds[clip] + INSTANCE_CUSTOM.x) * float(frames));
	vec4 rows[3] = { vec4(0.0), vec4(0.0), vec4(0.0) };
	for (int i = 0; i < 4; i++) {
		int column = int(CUSTOM0[i]) * 3;
		for (int row = 0; row < 3; row++) {
			rows[row] += texelFetch(bone_texture, ivec2(column + row, frame), 0) * CUSTOM1[i];
		}
	}
	vec4 at = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(rows[0], at), dot(rows[1], at), dot(rows[2], at));
	NORMAL = normalize(vec3(dot(rows[0].xyz, NORMAL), dot(rows[1].xyz, NORMAL), dot(rows[2].xyz, NORMAL)));
	if (INSTANCE_CUSTOM.w > 0.0) {
		// whole rounds in ten minutes, so that the clock can start over without a jump
		float rounds = max(1.0, round(walk_speed * INSTANCE_CUSTOM.z * 600.0 / INSTANCE_CUSTOM.w));
		VERTEX.z += fract(fract(INSTANCE_CUSTOM.y) + fract(now / 600.0) * rounds) * INSTANCE_CUSTOM.w;
	}
	person = INSTANCE_CUSTOM.x;
	part = COLOR.a;
}

void fragment() {
	vec3 color = COLOR.rgb;
	int kind = int(part * 4.0 + 0.5);
	if (kind == 1 || kind == 2) {
		vec4 woven = texture(cloth, vec3(UV, float(kind - 1)));
		if (woven.a < 0.5) {
			discard;
		}
		float dye = hash_of(vec2(person * 91.7, 3.0));
		vec3 tint = mix(vec3(0.35), vec3(hash_of(vec2(person * 31.0, 1.0)), hash_of(vec2(person * 57.0, 2.0)), hash_of(vec2(person * 77.0, 5.0))), 0.45);
		color = woven.rgb * mix(vec3(0.7), tint * 1.8, step(0.35, dye));
	}
	ALBEDO = kind == 3 ? vec3(0.02) : color;
	EMISSION = kind == 3 ? color * 5.0 : vec3(0.0);
	ROUGHNESS = kind == 0 ? 0.6 : 0.8;
	SPECULAR = 0.35;
}
