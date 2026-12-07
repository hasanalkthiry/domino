shader_type spatial;

uniform float pa = 0.0;
uniform float pb = 0.0;
uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ivory : source_color = vec3(0.93, 0.87, 0.74);
uniform float nsign = 1.0;

varying float vny;
varying vec3 vlocal;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
int mask_for(int v) {
	if (v == 1) return 16;
	if (v == 2) return 257;
	if (v == 3) return 273;
	if (v == 4) return 325;
	if (v == 5) return 341;
	if (v == 6) return 365;
	return 0;
}
// x = distance to nearest pip centre, yz = offset from it
vec3 nearest_pip(vec2 l, int v) {
	int m = mask_for(v);
	float best = 10.0;
	vec2 bd = vec2(0.0);
	for (int i = 0; i < 9; i++) {
		if (((m >> i) & 1) == 1) {
			vec2 c = vec2(float(i % 3 - 1), float(i / 3 - 1)) * 0.27;
			vec2 d = l - c;
			float dl = length(d);
			if (dl < best) { best = dl; bd = d; }
		}
	}
	return vec3(best, bd);
}

void vertex() {
	vny = NORMAL.y;
	vlocal = VERTEX;
}

void fragment() {
	vec2 p = vec2(vlocal.x, vlocal.z);
	float top = smoothstep(0.9, 0.985, vny);
	float bot = smoothstep(0.9, 0.985, -vny);

	// عاج: ضوضاء متعددة الأحجام + عروق دافئة
	float n = vnoise(p * 14.0) * 0.5 + vnoise(p * 41.0) * 0.3 + vnoise(vec2(p.x * 3.0, p.y * 30.0)) * 0.2;
	vec3 col = ivory * (0.95 + 0.075 * n);
	float vein = smoothstep(0.58, 0.82, vnoise(p * 5.5 + 3.0));
	col = mix(col, col * vec3(0.97, 0.92, 0.80), vein * 0.55);
	float rough = 0.34 + 0.10 * n;
	float metal = 0.0;
	vec2 nxy = vec2(0.0);
	vec3 emis = vec3(0.0);

	// الوجه العلوي
	if (top > 0.01) {
		bool left = p.x < 0.0;
		vec2 l = p - vec2(left ? -0.5 : 0.5, 0.0);
		vec3 A = nearest_pip(l, int((left ? pa : pb) + 0.5));
		float sd = A.x - 0.105;
		vec2 dir = A.yz / max(A.x, 1e-4);
		float inside = 1.0 - smoothstep(-0.004, 0.004, sd);
		float t = clamp(-sd / 0.105, 0.0, 1.0);
		// تجويف مقعّر
		vec2 bowl = -dir * (A.x / 0.105) * 0.9;
		vec2 chamfer = dir * 0.75 * (1.0 - smoothstep(0.0, 0.035, max(sd, 0.0))) * (1.0 - inside);
		vec2 tn = bowl * inside + chamfer;
		// ظل حافة التجويف الجهة المقابلة للضوء
		float crescent = clamp(dot(normalize(dir + 1e-5), normalize(vec2(-0.55, -0.75))), 0.0, 1.0);
		vec3 pipc = mix(vec3(0.20, 0.15, 0.10), vec3(0.015, 0.011, 0.008), smoothstep(0.0, 0.55, t));
		pipc *= 1.0 - 0.35 * crescent * (1.0 - t);
		// حلقة ظل ناعمة حول الحفرة
		float halo = (1.0 - smoothstep(0.0, 0.05, max(sd, 0.0))) * (1.0 - inside);
		col = mix(col, col * 0.78, halo * 0.6);
		col = mix(col, pipc, inside);
		rough = mix(rough, 0.16, inside);
		// الخط الفاصل المحفور
		float gx = abs(p.x);
		float gz = 1.0 - smoothstep(0.23, 0.32, abs(p.y));
		float gw = (1.0 - smoothstep(0.006, 0.026, gx)) * gz;
		float gl = (1.0 - smoothstep(0.0, 0.012, gx)) * gz;
		col = mix(col, vec3(0.16, 0.12, 0.08), gw * 0.85);
		tn += vec2(-sign(p.x) * 0.85 * (1.0 - smoothstep(0.0, 0.026, gx)) * smoothstep(0.0, 0.006, gx), 0.0) * gz;
		// دبوس نحاسي صغير
		float pin = 1.0 - smoothstep(0.036, 0.046, length(p));
		col = mix(col, vec3(0.80, 0.60, 0.22), pin);
		metal = pin;
		rough = mix(rough, 0.22, pin);
		tn *= 1.0 - pin;
		nxy = tn * top;
	}
	// الظهر: جوز داكن مع معين ذهبي وإطار
	vec3 backc = vec3(0.16, 0.105, 0.06) * (0.9 + 0.2 * vnoise(p * vec2(6.0, 30.0)));
	float diamond = 1.0 - smoothstep(0.0, 0.015, abs(p.x) * 1.0 + abs(p.y) * 2.0 - 0.28);
	float diamond_line = (1.0 - smoothstep(0.0, 0.012, abs(abs(p.x) + abs(p.y) * 2.0 - 0.46)));
	float frame = smoothstep(0.965, 1.0, max(abs(p.x) / 0.86, abs(p.y) / 0.40)) * (1.0 - smoothstep(1.0, 1.04, max(abs(p.x) / 0.86, abs(p.y) / 0.40)));
	vec3 gold = vec3(0.85, 0.62, 0.24);
	backc = mix(backc, gold, clamp(diamond + diamond_line * 0.7 + frame * 0.9, 0.0, 1.0));
	col = mix(col, backc, bot);
	rough = mix(rough, 0.42, bot);
	// الجوانب أغمق قليلاً (قِدم)
	float side = 1.0 - top - bot;
	col *= 1.0 - 0.14 * clamp(side, 0.0, 1.0);

	// توهج الذهب للأحجار القابلة للعب
	float ed = min(1.0 - abs(p.x), 0.5 - abs(p.y));
	float ring = 1.0 - smoothstep(0.0, 0.07, ed);
	emis = vec3(1.0, 0.74, 0.28) * glow * (ring * 1.4 + 0.10);
	col *= 1.0 - dim * 0.42;

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.55;
	EMISSION = emis;
	NORMAL_MAP = vec3(0.5 + nxy.x * 0.5, 0.5 + nxy.y * 0.5 * nsign, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
}
