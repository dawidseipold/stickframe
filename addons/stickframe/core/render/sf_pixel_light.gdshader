// Stickframe pixel look, pass 1 (docs/RENDERING.md §2): light written as a value, not a colour.
// Red = light (stored as pow(I, 2.2) so the post pass reads I back the same way the approved
// look tools did), green = part (0 body, 0.5 eye, 1 item). The post pass (sf_pixel_post) turns
// blocks of this into pixels of the character's ramp.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

// The light is fixed to the character, not to the world or the camera: it comes from in front of
// him, from above and a little from his right, so turning him shows the other side in shadow.
uniform vec3 character_forward = vec3(1.0, 0.0, 0.0);
uniform vec3 character_right = vec3(0.0, 0.0, 1.0);
uniform float part = 0.0;
uniform float fill = 0.12;
uniform float key_strength = 0.6;
uniform float key_up = 0.7;
uniform float key_side = 0.35;
uniform vec2 key_range = vec2(-0.45, 0.95);
// Soft form light from the viewer's upper left (view space), so volumes read from every angle.
uniform float form_strength = 0.28;
uniform vec3 form_direction = vec3(-0.4, 0.6, 0.7);

varying vec3 world_normal;

void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 key_direction = normalize(normalize(character_forward) + vec3(0.0, key_up, 0.0) + normalize(character_right) * key_side);
	float key = dot(n, key_direction);
	float form = max(0.0, dot(normalize(NORMAL), normalize(form_direction)));
	float light = clamp(fill + key_strength * smoothstep(key_range.x, key_range.y, key) + form_strength * form, 0.0, 1.0);
	ALBEDO = vec3(pow(light, 2.2), part, 0.0);
}
