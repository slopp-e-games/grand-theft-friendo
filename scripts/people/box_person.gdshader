shader_type spatial;
// One mesh, everyone's own clothes: the vertex colour says which part of the outfit a box is.

instance uniform vec3 shirt : source_color = vec3(0.6);
instance uniform vec3 trousers : source_color = vec3(0.3);
instance uniform vec3 skin : source_color = vec3(0.6);
uniform vec3 shoes : source_color = vec3(0.07);

void fragment() {
	float covered = clamp(COLOR.r + COLOR.g + COLOR.b, 0.0, 1.0);
	ALBEDO = shirt * COLOR.r + trousers * COLOR.g + skin * COLOR.b + shoes * (1.0 - covered);
	ROUGHNESS = 0.9;
}
