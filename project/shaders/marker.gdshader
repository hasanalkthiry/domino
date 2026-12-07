shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec2 size = vec2(2.0, 1.0);
void fragment() {
	vec2 p = (UV - 0.5) * size;
	vec2 d = abs(p) - (size * 0.5 - 0.12);
	float sd = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 0.12;
	float ring = 1.0 - smoothstep(0.0, 0.05, abs(sd + 0.04));
	float fill = (1.0 - smoothstep(0.0, 0.04, sd)) * 0.16;
	float pulse = 0.65 + 0.35 * sin(TIME * 5.5);
	ALBEDO = vec3(1.0, 0.76, 0.3);
	ALPHA = clamp((ring * 0.95 + fill) * pulse, 0.0, 1.0);
}
