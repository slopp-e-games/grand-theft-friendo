shader_type spatial;
// Walls with windows. No textures of rooms: each lit window looks into a box with a lamp, worked out per pixel, and
// far away it fades into a plain glow. UV is metres along and up the wall, COLOR.rgb the wall's tint, COLOR.a the
// share of windows that are lit, UV2 (kind of facade, seed).

#include "night.gdshaderinc"
#include "res://addons/city_gen/facade/facade_atlas.gdshaderinc"

uniform float window_energy = 1.5;
uniform float room_distance = 70.0;  // beyond this a window is a plain glow

// Per kind: window grid in metres, and how much of a cell is wall at the sides and above and below.
const vec4 GRIDS[5] = { vec4(3.2, 3.5, 0.2, 0.24), vec4(9.6, 3.5, 0.05, 0.3), vec4(2.0, 3.5, 0.28, 0.2),
		vec4(4.8, 7.0, 0.12, 0.3), vec4(2.7, 3.1, 0.24, 0.23) };
const int LAYERS[5] = { 4, 4, 4, 4, 2 };

varying vec3 world_at;
varying vec3 world_normal;
varying flat vec2 kind_seed;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	kind_seed = UV2;
}

// The colour a lit window has.
vec3 lamp_of(float pick) {
	if (pick < 0.5) return vec3(1.0, 0.45, 0.14);
	if (pick < 0.76) return vec3(1.0, 0.62, 0.3);
	if (pick < 0.84) return vec3(1.0, 0.84, 0.62);
	if (pick < 0.94) return vec3(0.25, 0.7, 0.95);
	return vec3(1.0, 0.2, 0.5);
}

void fragment() {
	int kind = int(kind_seed.x + 0.5);
	int style = kind % 8;
	int layer = kind >= 8 ? kind / 8 - 1 : LAYERS[style];
	float seed = kind_seed.y;
	vec4 grid = GRIDS[style];
	float upright = 1.0 - step(0.5, abs(world_normal.y));

	vec2 at = vec2(UV.x, UV.y);
	vec2 cells = at / grid.xy;
	vec2 cell = floor(cells);
	vec2 in_cell = fract(cells);
	vec2 soft = max(fwidth(cells), vec2(0.0001));
	vec2 low = smoothstep(grid.zw - soft, grid.zw + soft, in_cell);
	vec2 high = 1.0 - smoothstep(1.0 - grid.zw - soft, 1.0 - grid.zw + soft, in_cell);
	float window = low.x * low.y * high.x * high.y * upright;
	// smaller than two pixels a window: an even wash instead of a flicker
	float far = smoothstep(0.35, 0.9, max(soft.x, soft.y));

	// the wall
	vec3 brick = texture(facade_atlas, vec3(vec2(UV.x, UV.y) / facade_tile_m[layer], float(layer))).rgb;
	float grime = noise_at(vec2(world_at.x + world_at.z, world_at.y * 0.12) * 0.045 + seed * 0.37);
	float spots = noise_at(vec2(world_at.x + world_at.z, world_at.y) * 0.16);
	vec3 wall = COLOR.rgb * brick * 1.7 * mix(0.35, 1.25, smoothstep(0.25, 0.75, grime)) * mix(0.75, 1.15, spots);

	// the frame around a window, and the pane's bars
	vec2 edge = min(in_cell - grid.zw, 1.0 - grid.zw - in_cell) * grid.xy;
	float frame = window * (1.0 - smoothstep(0.05, 0.05 + soft.y * grid.y, min(edge.x, edge.y)));
	vec2 pane = (in_cell - grid.zw) / (1.0 - 2.0 * grid.zw);
	float bar_at = abs(fract(pane.x * max(1.0, floor(grid.x / 1.6))) - 0.5) * grid.x / max(1.0, floor(grid.x / 1.6));
	frame = max(frame, window * smoothstep(0.5 * grid.x / max(1.0, floor(grid.x / 1.6)) - 0.04, 0.5 * grid.x / max(1.0, floor(grid.x / 1.6)) - 0.02, bar_at) * (1.0 - far));

	// what is behind it
	float floor_busy = hash_of(vec2(cell.y + seed * 3.1, floor(cell.x / 12.0) + seed));
	float share = COLOR.a * (0.35 + 1.6 * floor_busy * floor_busy);
	float lit = step(hash_of(cell + seed * 7.3 + 0.5), share);
	vec3 lamp = lamp_of(hash_of(cell + seed * 1.7 + 17.3));
	float bright = 0.24 + 0.95 * pow(hash_of(cell + seed + 7.7), 2.0);

	vec3 to_wall = normalize(world_at - CAMERA_POSITION_WORLD);
	float away = distance(world_at, CAMERA_POSITION_WORLD);
	vec3 out_of = world_normal;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), out_of) + vec3(0.00001, 0.0, 0.0));
	vec3 ray = vec3(dot(to_wall, right), -to_wall.y, max(-dot(to_wall, out_of), 0.02));
	vec3 room = vec3(grid.xy, 3.2);
	vec3 from = vec3(in_cell * grid.xy, 0.0);
	vec3 walls = (step(vec3(0.0), ray) * room - from) / (ray + sign(ray) * 0.0001 + vec3(0.00001));
	float hit = min(min(walls.x, walls.y), walls.z);
	vec3 spot = from + ray * hit;
	float back = step(walls.z, hit + 0.001);
	float ceiling = step(walls.y, hit + 0.001) * step(ray.y, 0.0);
	float ground = step(walls.y, hit + 0.001) * step(0.0, ray.y);
	float lamp_near = 1.0 / (1.0 + 0.9 * dot(spot - vec3(room.x * 0.5, 0.35, 1.6), spot - vec3(room.x * 0.5, 0.35, 1.6)));
	// things in the room, dark against its light: cupboards at the back, somebody's plant or chair before them
	float unit = floor(spot.x * 1.6);
	float thing = step(hash_of(vec2(unit, cell.x + cell.y * 3.0) + seed), 0.55) * step(room.y * (0.3 + 0.5 * hash_of(vec2(unit, cell.y + seed))), spot.y);
	vec3 half_way = from + ray * (1.1 / ray.z);
	float near_unit = floor(half_way.x * 1.1 + 0.4);
	float near_thing = step(hash_of(vec2(near_unit, cell.x * 7.0 + cell.y) + seed), 0.3) * step(room.y * (0.55 + 0.25 * hash_of(vec2(near_unit, cell.y * 5.0 + seed))), half_way.y);
	float shade = (0.12 + 1.7 * lamp_near) * mix(1.0, 0.3, back * thing) * mix(1.0, 0.35, ground) * mix(1.0, 0.16, near_thing) + ceiling * 0.35;
	// a third have curtains drawn, some a blind, and most a curtain to either side
	float dress = hash_of(cell + seed * 5.9);
	float folds = 0.75 + 0.25 * sin(pane.x * grid.x * 26.0 + 3.0 * hash_of(cell)) * (1.0 - far);
	float slats = 0.35 + 0.65 * smoothstep(0.25, 0.5, abs(fract(pane.y * grid.y * 9.0) - 0.5)) * (1.0 - far) + 0.4 * far;
	if (dress > 0.7) {
		shade = 0.42 * folds * (0.7 + 0.5 * pane.y);
	} else if (dress > 0.52) {
		shade *= slats;
	} else if (min(pane.x, 1.0 - pane.x) < 0.16) {
		shade = 0.3 * folds;
	}
	float close = 1.0 - smoothstep(room_distance * 0.5, room_distance, away);
	shade = mix(0.4 + 0.3 * (1.0 - pane.y), shade, close);
	vec3 glow = lamp * bright * lit * shade * window_energy * (1.0 - frame);
	// the wash: what the windows add up to
	float open = (1.0 - 2.0 * grid.z) * (1.0 - 2.0 * grid.w);
	vec3 wash = vec3(1.0, 0.62, 0.36) * COLOR.a * open * 0.32 * window_energy * upright;

	float glass = window * (1.0 - frame) * (1.0 - far);
	ALBEDO = mix(wall, vec3(0.012, 0.015, 0.02), glass);
	ALBEDO = mix(ALBEDO, COLOR.rgb * 0.25, frame * (1.0 - far));
	ROUGHNESS = mix(0.82, 0.08, glass);
	SPECULAR = mix(0.35, 0.6, glass);
	EMISSION = mix(glow * window, wash, far);
}
