shader_type spatial;
uniform vec3 dark : source_color = vec3(0.10, 0.058, 0.030);
uniform vec3 light : source_color = vec3(0.30, 0.18, 0.085);
uniform vec2 gdir = vec2(1.0, 0.0);
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float along = dot(wp.xz, gdir) + wp.y * 0.5;
	float across = dot(wp.xz, vec2(-gdir.y, gdir.x)) + wp.y * 2.0;
	float warp = vnoise(vec2(along * 0.5, across * 2.5)) * 5.0;
	float ring = sin(across * 26.0 + warp * 2.0) * 0.5 + 0.5;
	float fine = vnoise(vec2(along * 4.0, across * 90.0));
	float pores = vnoise(vec2(along * 40.0, across * 140.0));
	vec3 c = mix(dark, light, ring * 0.55 + fine * 0.3);
	c *= 0.85 + 0.3 * pores;
	ALBEDO = c;
	ROUGHNESS = 0.38 + 0.15 * fine;
	SPECULAR = 0.65;
}
