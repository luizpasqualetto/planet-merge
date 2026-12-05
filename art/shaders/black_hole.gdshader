shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// The black hole at the centre: a swirling accretion disk, a photon ring and
// the shadow. The horizon has radius 1; the quad reaches out to pad.
#include "res://art/shaders/noise.gdshaderinc"

uniform int style = 0;
uniform float pad = 3.4;
uniform float quad_px = 240.0;
uniform float pixel_size = 3.0;
uniform float detail = 1.0;

vec3 ramp(float x) {
	x = clamp(x, 0.0, 1.4);
	vec3 c = mix(vec3(0.35, 0.04, 0.01), vec3(1.0, 0.42, 0.08), smoothstep(0.0, 0.45, x));
	c = mix(c, vec3(1.0, 0.82, 0.45), smoothstep(0.45, 0.85, x));
	return mix(c, vec3(1.0, 0.97, 0.9), smoothstep(0.85, 1.3, x));
}

void fragment() {
	bool pix = style == 1;
	float cells_n = pix ? max(4.0, floor(quad_px / pixel_size)) : quad_px;
	vec2 uv = pix ? (floor(UV * cells_n) + 0.5) / cells_n : UV;
	vec2 p = (uv * 2.0 - 1.0) * pad;
	// Nudged off the exact axis: some WebGL drivers return a bad atan() there.
	p.y = -p.y + 0.0007;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME * detail;
	float u = a + 2.6 / max(r, 0.01) - t * 0.7;
	float st = fbm(vec3(cos(u) * 1.6 * r, sin(u) * 1.6 * r, r * 5.0), detail < 0.5 ? 3 : (pix ? 4 : 5));
	float fall = pow(clamp((3.3 - r) / 2.15, 0.0, 1.0), 1.5);
	float dop = 0.55 + 0.45 * cos(a - 2.45);
	float I = fall * (0.35 + st * 1.25) * dop * 1.25;
	vec4 o;
	if (!pix) {
		float ring = exp(-abs(r - 1.06) * 28.0);
		vec3 c = mix(ramp(I), vec3(1.0, 0.9, 0.7), ring);
		float al = clamp(clamp(I * 1.1, 0.0, 1.0) * step(1.0, r) + ring * 0.9, 0.0, 1.0);
		o = vec4(c * al, al);
	} else {
		float lv = floor(clamp(I, 0.0, 1.0) * 4.0 + bayer4(floor(UV * cells_n)) * 0.9) / 4.0;
		vec3 c = ramp(lv);
		float al = lv > 0.01 ? 1.0 : 0.0;
		if (r > 1.0 && r < 1.16) {
			c = vec3(1.0, 0.92, 0.7);
			al = 1.0;
		}
		o = vec4(c * al, al) * step(1.0, r);
	}
	o *= 1.0 - smoothstep(pad * 0.85, pad, r);
	if (r < 1.0) {
		o = vec4(0.0, 0.0, 0.0, 1.0);
	}
	COLOR = o;
}
