// Test street (proefstraat): waterfall sheets + fountain water. `cut` = how many gaps the falling sheet has (0 = still water).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx, shadows_disabled;

uniform float cut = 0.25;
uniform vec3 water : source_color = vec3(0.46, 0.80, 0.84);
uniform vec3 foam : source_color = vec3(0.96, 0.99, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	float speed = cut > 0.0 ? 2.6 : 0.25;
	float s = vn(vec2(UV.x * 5.0, UV.y * 0.7 - TIME * speed)) * 0.6 + vn(vec2(UV.x * 11.0, UV.y * 1.6 - TIME * speed * 1.6)) * 0.4;
	ALBEDO = mix(water, foam, smoothstep(0.42, 0.62, s));
	ALPHA = cut > 0.0 ? smoothstep(cut * 0.7, cut * 0.7 + 0.22, s) * 0.94 : 0.88;
	ROUGHNESS = 0.25;
	SPECULAR = 0.5;
}
