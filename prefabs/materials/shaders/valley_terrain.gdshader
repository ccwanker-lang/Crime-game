// Test street (proefstraat): one soft, painted terrain. Colour from height, slope and noise per pixel, so the borders
// between sand, grass, rock and snow run smoothly (no triangles in the snow line).
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

uniform vec3 grass_a : source_color = vec3(0.45, 0.66, 0.29);
uniform vec3 grass_b : source_color = vec3(0.60, 0.76, 0.35);
uniform vec3 grass_high : source_color = vec3(0.36, 0.55, 0.30);
uniform vec3 sand : source_color = vec3(0.95, 0.86, 0.65);
uniform vec3 sand_wet : source_color = vec3(0.74, 0.63, 0.46);
uniform vec3 rock_a : source_color = vec3(0.56, 0.54, 0.51);
uniform vec3 rock_b : source_color = vec3(0.45, 0.43, 0.42);
uniform vec3 snow : source_color = vec3(0.95, 0.97, 1.0);
uniform float snow_line = 74.0;

varying vec3 wp;
varying vec3 wn;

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

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	vec2 p = wp.xz;
	float n = vn(p * 0.07) * 0.6 + vn(p * 0.21) * 0.4;
	float fine = vn(p * 1.3);
	float up = normalize(wn).y;
	vec3 c = mix(grass_a, grass_b, smoothstep(0.35, 0.68, n));
	c = mix(c, grass_high, smoothstep(12.0, 42.0, wp.y));
	c *= 0.96 + 0.08 * fine;
	// Rock on steep ground, in soft horizontal bands.
	float band = vn(vec2(wp.y * 0.9 + n * 2.0, 3.0));
	vec3 rock = mix(rock_a, rock_b, smoothstep(0.35, 0.65, band));
	float steep = smoothstep(0.80, 0.68, up + (n - 0.5) * 0.10);
	c = mix(c, rock, steep);
	// Snow.
	float s = smoothstep(snow_line - 9.0, snow_line + 9.0, wp.y + (n - 0.5) * 26.0) * smoothstep(0.45, 0.72, up);
	c = mix(c, snow, s);
	// Beach + wet sand at the waterline.
	float beach = 1.0 - smoothstep(1.35, 1.75, wp.y + (n - 0.5) * 0.5);
	vec3 sc = sand * (0.95 + 0.07 * fine);
	float wet = 1.0 - smoothstep(0.12, 0.42, wp.y + (vn(p * 0.35) - 0.5) * 0.18);
	sc = mix(sc, sand_wet, wet);
	c = mix(c, sc, beach * (1.0 - steep));
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.45, wet * beach);
	SPECULAR = 0.2;
}
