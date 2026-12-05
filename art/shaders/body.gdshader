shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// One celestial body on a square quad. The sphere fills the middle 1/pad of
// the quad; the rest holds haze, corona and rings. Two looks:
//   style 0 (Nebula): soft light, atmosphere haze, clouds, warm rim from the hole.
//   style 1 (Pixel): the same surfaces drawn on a coarse grid, four dithered
//   light steps and a one-pixel outline.
#include "res://art/shaders/noise.gdshaderinc"

uniform int style = 0;
// 0 asteroid, 1 moon, 2 rocky, 3 desert, 4 lava, 5 ice, 6 ocean, 7 toxic, 8 gas giant, 9 red dwarf, 10 sun
uniform int look = 0;
uniform float seed = 0.0;
uniform float pad = 1.5;
uniform float quad_px = 100.0;
uniform float pixel_size = 3.0;
uniform vec3 base_color : source_color = vec3(0.5);
uniform vec3 dark_color : source_color = vec3(0.3);
uniform vec3 light_color : source_color = vec3(0.8);
uniform vec3 atmosphere : source_color = vec3(0.0);
uniform bool has_ring = false;
uniform bool is_star = false;
// Screen-space directions (y down): the key light, and towards the black hole (zero for none).
uniform vec2 light_dir = vec2(-0.55, -0.75);
uniform vec2 hole_dir = vec2(0.0);
// The body's physical rotation, so the surface rolls with it.
uniform float roll = 0.0;
uniform float spin = 0.3;
uniform float tilt = 0.35;
// 0 in performance mode: no clouds, haze or animated surfaces.
uniform float detail = 1.0;
uniform float time_offset = 0.0;

float ss(float a, float b, float x, bool hard) {
	return hard ? step((a + b) * 0.5, x) : smoothstep(a, b, x);
}

vec3 surface(vec3 q, float t, bool hard, out vec3 emit, out float spec, out float cloud) {
	emit = vec3(0.0);
	spec = 0.0;
	cloud = 0.0;
	vec3 s = q + vec3(seed);
	// Performance mode trades fine surface detail for speed.
	int oct = detail < 0.5 ? 3 : (hard ? 4 : 5);
	if (look <= 1) {
		float f = fbm(s * 3.0, oct);
		vec3 a = mix(dark_color, base_color, ss(0.32, 0.68, f, hard));
		if (look == 1) {
			a = mix(a, dark_color * 0.85, ss(0.5, 0.6, fbm(s * 1.3 + 5.0, oct), hard));
		}
		float d = cells(s * (look == 1 ? 5.0 : 4.0));
		a *= 0.7 + 0.3 * ss(0.08, 0.4, d, hard);
		a += light_color * 0.3 * ss(0.34, 0.4, d, hard) * (1.0 - ss(0.42, 0.5, d, hard));
		return a;
	}
	if (look == 2) {
		float f = fbm(s * 2.5, oct);
		float r = ridge(s * 3.0 + 3.0);
		vec3 a = mix(dark_color, base_color, ss(0.35, 0.65, f, hard));
		a = mix(a, light_color, ss(0.72, 0.9, r, hard) * 0.6);
		a *= 0.8 + 0.2 * ss(0.05, 0.35, cells(s * 3.5), hard);
		return mix(a, vec3(0.95, 0.93, 0.9), ss(0.8, 0.86, abs(q.y), hard));
	}
	if (look == 3) {
		float w = fbm(s * 2.0, oct);
		float dune = sin(q.y * 16.0 + w * 8.0 + q.x * 3.0) * 0.5 + 0.5;
		vec3 a = mix(dark_color, base_color, ss(0.3, 0.7, w, hard));
		return mix(a, light_color, ss(0.4, 0.8, dune, hard) * 0.4);
	}
	if (look == 4) {
		float r = ridge(s * 3.0);
		float f = fbm(s * 4.0, oct);
		vec3 a = mix(base_color, base_color * 1.7, ss(0.3, 0.7, f, hard));
		float g = ss(0.7, 0.86, r, hard);
		emit = mix(dark_color, light_color, ss(0.84, 0.97, r, hard)) * g * (1.15 + 0.25 * sin(t * 2.0 + f * 12.0));
		return a * (1.0 - g * 0.85);
	}
	if (look == 5) {
		float f = fbm(s * 2.5, oct);
		vec3 a = mix(dark_color, base_color, ss(0.3, 0.66, f, hard));
		spec = 0.3;
		return mix(a, dark_color * 0.75, ss(0.86, 0.94, ridge(s * 4.0), hard));
	}
	if (look == 6) {
		float f = fbm(s * 1.8, oct);
		float land = ss(0.5, 0.54, f, hard);
		vec3 water = mix(base_color * 0.65, base_color * 1.15, ss(0.25, 0.5, f, hard));
		vec3 ground = mix(dark_color, vec3(0.62, 0.52, 0.34), ss(0.58, 0.7, f, hard));
		vec3 a = mix(mix(water, ground, land), vec3(0.96), ss(0.84, 0.9, abs(q.y), hard));
		spec = (1.0 - land) * 0.7;
		vec3 cq = rot_y(q, t * 0.06) + vec3(seed + 11.0);
		if (detail > 0.5) {
			cloud = ss(0.52, 0.7, fbm(cq * 3.0 + vec3(0.0, q.y * 2.0, 0.0), oct), hard);
		}
		return a;
	}
	if (look <= 8) {
		float w = fbm(s * vec3(1.5, 4.0, 1.5), oct);
		float b = q.y * (look == 8 ? 7.0 : 5.0) + w * 2.2;
		float k = ss(0.25, 0.75, sin(b * 3.1416) * 0.5 + 0.5, hard);
		float k2 = ss(0.3, 0.7, sin(b * 1.7 + 1.0) * 0.5 + 0.5, hard);
		vec3 a = mix(mix(dark_color, base_color, k), light_color, k2 * 0.45);
		if (look == 8) {
			float sd = length(vec2(atan(q.x, q.z) - 0.6, (q.y + 0.3) * 2.2));
			a = mix(a, dark_color * 0.9, 1.0 - ss(0.17, 0.25, sd, hard));
			a = mix(a, light_color, (1.0 - ss(0.05, 0.12, sd, hard)) * 0.7);
		} else {
			a = mix(a, light_color, 0.12);
		}
		return a;
	}
	// Stars: churning plasma.
	float w = fbm(s * 2.0 + vec3(t * 0.06), oct);
	float f = fbm(s * 5.0 + vec3(w * 2.5, w * 1.5, t * 0.1), oct);
	vec3 a = mix(dark_color, base_color, ss(0.3, 0.55, f, hard));
	a = mix(a, light_color, ss(0.55, 0.75, f, hard));
	emit = a;
	return a;
}

vec4 ring_layer(vec2 p, bool front, float px, bool hard) {
	float rt = -0.38;
	vec2 rp = vec2(cos(rt) * p.x - sin(rt) * p.y, sin(rt) * p.x + cos(rt) * p.y);
	float e = length(vec2(rp.x, rp.y / 0.3));
	if (e < 1.35 || e > 2.1 || (front && rp.y > 0.0) || (!front && rp.y <= 0.0)) {
		return vec4(0.0);
	}
	float b = sin(e * 38.0) * 0.5 + 0.5;
	vec3 col = mix(dark_color, light_color, ss(0.3, 0.7, b, hard));
	float al = 0.8 * (1.0 - ss(1.72, 1.78, e, hard) * (1.0 - ss(1.8, 1.86, e, hard)) * 0.7);
	if (!hard) {
		al *= 0.85;
	}
	col *= rp.y > 0.0 ? 0.55 : 1.0;
	return vec4(col * al, al);
}

void fragment() {
	bool pix = style == 1;
	float cells_n = pix ? max(4.0, floor(quad_px / pixel_size)) : quad_px;
	vec2 uv = pix ? (floor(UV * cells_n) + 0.5) / cells_n : UV;
	vec2 grid = floor(UV * cells_n);
	float px = 2.0 * pad / cells_n;
	vec2 p = (uv * 2.0 - 1.0) * pad;
	p.y = -p.y;
	float d = length(p);
	float t = (TIME + time_offset) * detail;
	vec3 L = normalize(vec3(light_dir.x, -light_dir.y, 0.6));
	vec2 H = vec2(hole_dir.x, -hole_dir.y);
	vec4 o = vec4(0.0);
	if (has_ring) {
		o = over(o, ring_layer(p, false, px, pix));
	}
	if (d >= 1.0) {
		float x = d - 1.0;
		vec3 gc = atmosphere;
		float ga = 0.0;
		if (is_star) {
			if (pix) {
				ga = step(bayer4(grid), exp(-x * 3.0) * 0.9) * 0.9;
				gc = x < 0.2 ? light_color : base_color;
			} else {
				ga = exp(-x * 3.0) * 0.75;
				if (detail > 0.5) {
					float an = atan(p.y, p.x);
					float rays = fbm(vec3(cos(an) * 3.0, sin(an) * 3.0, t * 0.15), 4);
					ga += rays * exp(-x * 1.8) * 0.45;
				}
				gc = mix(base_color, light_color, exp(-x * 4.0));
			}
		} else if (!pix && length(atmosphere) > 0.0) {
			ga = exp(-x * 11.0) * 0.55 * detail * (0.3 + 0.7 * max(dot(normalize(p), normalize(L.xy + vec2(0.0001))), 0.0));
		}
		ga = clamp(ga, 0.0, 1.0) * (1.0 - smoothstep(pad * 0.8, pad, d));
		o = over(o, vec4(gc * ga, ga));
	}
	if (d < 1.0) {
		vec3 n = vec3(p, sqrt(1.0 - d * d));
		float c = cos(roll);
		float s = sin(roll);
		vec3 nr = vec3(c * n.x - s * n.y, s * n.x + c * n.y, n.z);
		vec3 q = rot_x(rot_y(nr, t * spin), tilt);
		vec3 emit;
		float spec;
		float cloud;
		vec3 a = surface(q, t, pix, emit, spec, cloud);
		float ndl = dot(n, L);
		float fr = 1.0 - n.z;
		float hole = length(H) > 0.0 ? pow(max(dot(normalize(n.xy + vec2(0.0001)), normalize(H)), 0.0), 3.0) : 0.0;
		vec3 col;
		float al = 1.0 - smoothstep(1.0 - px * 1.2, 1.0, d);
		if (!pix) {
			float dif = smoothstep(-0.25, 0.75, ndl);
			col = a * (vec3(0.09, 0.11, 0.2) + dif * vec3(1.0, 0.97, 0.92) * 1.05);
			col += spec * pow(max(reflect(-L, n).z, 0.0), 24.0) * dif * 0.9;
			col = mix(col, vec3(0.35 + dif * 0.75), cloud * 0.85);
			col += atmosphere * pow(fr, 2.5) * (0.2 + 0.8 * dif) * 0.9 * detail;
			col += vec3(1.0, 0.55, 0.2) * hole * pow(fr, 1.5) * 0.9;
			col += emit;
			if (is_star) {
				col = emit * (0.7 + 0.45 * pow(n.z, 0.5));
			}
		} else {
			float lv = clamp(smoothstep(-0.3, 0.8, ndl), 0.0, 1.0);
			lv = floor(lv * 3.0 + bayer4(grid)) / 3.0;
			col = a * mix(vec3(0.22, 0.18, 0.4), vec3(1.05), lv);
			col = mix(col, vec3(0.55 + 0.45 * lv), cloud);
			if (hole > 0.6 && fr > 0.55) {
				col = mix(col, vec3(1.0, 0.6, 0.25), 0.5);
			}
			col += emit;
			if (is_star) {
				col = emit * (n.z > 0.35 ? 1.0 : 0.8);
			}
			if (d > 1.0 - 1.01 * px) {
				col = dark_color * 0.3;
			}
			al = 1.0;
		}
		o = over(o, vec4(col * al, al));
	}
	if (has_ring) {
		o = over(o, ring_layer(p, true, px, pix));
	}
	COLOR = o;
}
