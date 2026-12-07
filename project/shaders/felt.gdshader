shader_type spatial;
uniform vec3 felt : source_color = vec3(0.075, 0.30, 0.20);
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = wp.xz;
	float fine = vnoise(q * 110.0);
	float fine2 = vnoise(q * 230.0 + 9.0);
	float mid = vnoise(q * 12.0);
	float big = vnoise(q * 1.3);
	vec3 c = felt * (0.86 + 0.14 * fine + 0.06 * fine2 + 0.07 * mid);
	c *= 0.88 + 0.22 * big;
	float vig = smoothstep(15.0, 3.5, length(q * vec2(0.78, 1.25)));
	c *= mix(0.38, 1.1, vig);
	ALBEDO = c;
	ROUGHNESS = 0.96;
	SPECULAR = 0.04;
	RIM = 0.5;
	RIM_TINT = 0.7;
	NORMAL_MAP = vec3(0.5 + (fine - 0.5) * 0.5, 0.5 + (fine2 - 0.5) * 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.8;
}
