shader_type canvas_item;
// Wet paint around the edge of the view, as seen from inside a tag, with a few runs at the bottom.

uniform vec4 colour : source_color = vec4(1.0);
uniform float aspect = 1.78;

float hash(float n) {
	return fract(sin(n * 91.7) * 4358.5);
}

void fragment() {
	vec2 at = (UV - 0.5) * vec2(aspect, 1.0);
	float angle = atan(at.y, at.x);
	float wobble = 0.018 * sin(angle * 5.0 + 1.0) + 0.012 * sin(angle * 11.0) + 0.006 * sin(angle * 23.0 + 2.0);
	float edge = length(at / vec2(aspect * 0.5, 0.5)) - 1.13 - wobble * 2.0;
	float column = floor(UV.x * 40.0);
	float run = step(0.72, hash(column)) * smoothstep(0.5, 0.2, abs(fract(UV.x * 40.0) - 0.5));
	edge = max(edge, (0.16 * hash(column + 7.0) * run - UV.y) * 6.0 * run - (1.0 - run));
	float paint = smoothstep(0.0, 0.03, edge);
	COLOR = vec4(colour.rgb * mix(0.75, 1.0, smoothstep(0.0, 0.25, edge)), paint * 0.92);
}
