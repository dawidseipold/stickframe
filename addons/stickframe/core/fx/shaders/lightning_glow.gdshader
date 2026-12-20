shader_type spatial;
// Lightning channels (#213): additive HDR emission, no lighting. Vertex colour = layer colour,
// UV.x = emission strength (Fulgur's values), UV.y = edge softness (0 = solid core; higher fades
// the tube towards its silhouette like Fulgur's corona materials).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge = UV.y > 0.0 ? pow(facing, UV.y) : 1.0;
	ALBEDO = COLOR.rgb * UV.x * edge;
}
