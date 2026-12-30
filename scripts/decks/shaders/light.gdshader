shader_type spatial;
render_mode unshaded;
// A thing that is a light: a tube, a lamp, a lit edge. COLOR.rgb is its colour, COLOR.a its strength in tens.

void fragment() {
	ALBEDO = COLOR.rgb * COLOR.a * 10.0;
}
