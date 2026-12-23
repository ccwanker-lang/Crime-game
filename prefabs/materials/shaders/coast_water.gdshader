// Test street (proefstraat): sea + river in one plane. See-through and turquoise where it is shallow, deep blue further out,
// foam lines rolling onto the shore (from the depth behind the water) and moving light ripples.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, diffuse_lambert_wrap, specular_schlick_ggx;

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 shallow : source_color = vec3(0.36, 0.78, 0.76);
uniform vec3 deep : source_color = vec3(0.07, 0.33, 0.50);
uniform vec3 foam : source_color = vec3(0.96, 0.99, 1.0);

varying vec3 wp;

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

float ripple(vec2 p) {
	return vn(p * 0.55 + vec2(TIME * 0.22, TIME * 0.15)) + 0.5 * vn(p * 1.3 - vec2(TIME * 0.31, -TIME * 0.2));
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += 0.05 * sin(wp.x * 0.18 + TIME * 0.8) + 0.05 * sin(wp.z * 0.26 - TIME * 1.0);
}

void fragment() {
	float raw = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float behind = -v.z / v.w + VERTEX.z;                 // metres of water along the view ray
	vec3 view_w = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float depth = max(behind, 0.0) * clamp(abs(view_w.y), 0.12, 1.0);  // ~ metres straight down
	float k = smoothstep(0.0, 3.4, depth);
	float e = 0.25;
	float h0 = ripple(wp.xz);
	float dist_fade = clamp(1.0 - length(VERTEX) / 140.0, 0.0, 1.0);
	vec3 n = normalize(vec3((h0 - ripple(wp.xz + vec2(e, 0.0))) * 0.55 * dist_fade, 1.0, (h0 - ripple(wp.xz + vec2(0.0, e))) * 0.55 * dist_fade));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 c = mix(shallow, deep, k);
	c *= 0.93 + 0.12 * smoothstep(0.7, 1.1, h0);
	// Foam: a fringe at the very edge and two lines that roll in.
	float nn = vn(wp.xz * 1.1 + TIME * 0.12) * 0.6 + vn(wp.xz * 3.1 - TIME * 0.2) * 0.4;
	float edge = 1.0 - smoothstep(0.03, 0.16 + 0.14 * nn, depth);
	float phase = fract(depth * 1.55 + TIME * 0.11 + nn * 0.22);
	float line = smoothstep(0.80, 0.90, phase) * (1.0 - smoothstep(0.94, 1.0, phase)) * (1.0 - smoothstep(0.35, 1.25, depth)) * step(0.36, nn);
	float f = clamp(edge + line, 0.0, 1.0);
	ALBEDO = mix(c, foam, f);
	ALPHA = clamp(mix(0.42, 0.97, smoothstep(0.0, 2.2, depth)) + f, 0.0, 1.0) * smoothstep(0.0, 0.03, depth);
	ROUGHNESS = mix(0.10, 0.7, f);
	SPECULAR = 0.6;
}
