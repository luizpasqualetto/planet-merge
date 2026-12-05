shader_type canvas_item;
render_mode unshaded;
// Deep-space backdrop: nebula haze and stars. The haze never moves, so
// game/background/starfield.gd renders it once into a texture (layer 1) and
// draws only the stars live on top of it (layer 2). Layer 0 draws everything.
#include "res://art/shaders/noise.gdshaderinc"

uniform int style = 0;
uniform vec2 size = vec2(720.0, 1280.0);
uniform float pixel_size = 3.0;
uniform float detail = 1.0;
uniform int layer = 0;
uniform sampler2D baked : filter_nearest;

vec2 h22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

void fragment() {
	bool pix = style == 1;
	vec2 px = UV * size;
	if (pix) {
		px = (floor(px / pixel_size) + 0.5) * pixel_size;
	}
	vec2 uv = px / size.y;
	vec3 c;
	if (layer == 2) {
		c = texture(baked, UV).rgb;
	} else {
		float n1 = fbm(vec3(uv * 2.3, 1.7), 5);
		float n2 = fbm(vec3(uv * 3.1 + 4.0, 8.2), 5);
		float neb = pow(smoothstep(0.35, 0.85, n1), 2.0);
		if (!pix) {
			c = vec3(0.016, 0.02, 0.047) + mix(vec3(0.18, 0.24, 0.6), vec3(0.55, 0.08, 0.12), smoothstep(0.4, 0.7, n2)) * neb * 0.32;
		} else {
			float l = floor(neb * 3.0 + bayer4(floor(px / pixel_size)) * 0.9) / 3.0;
			c = vec3(0.03, 0.03, 0.08) + mix(vec3(0.1, 0.12, 0.32), vec3(0.32, 0.07, 0.14), step(0.55, n2)) * l * 0.55;
		}
	}
	if (layer != 1 && !pix) {
		vec2 cell = floor(px / 26.0);
		vec2 h = h22(cell);
		vec2 sp = (cell + 0.2 + h * 0.6) * 26.0;
		float sd = length(px - sp);
		float tw = 0.75 + 0.25 * sin(TIME * detail * (1.0 + h.y * 2.0) + h.x * 40.0);
		c += vec3(0.9, 0.93, 1.0) * step(0.86, h.x) * exp(-sd * sd / (0.6 + h.y * 1.8)) * (0.5 + h.y * 0.6) * tw;
		vec2 c2 = floor(px / 9.0);
		vec2 hh = h22(c2 + 31.0);
		c += vec3(0.8) * step(0.97, hh.x) * exp(-length(px - (c2 + hh) * 9.0) * 1.6) * 0.5;
	} else if (layer != 1) {
		vec2 hh = h22(floor(px / 9.0));
		float blink = step(0.2, fract(TIME * detail * 0.3 + hh.y * 7.0));
		c = mix(c, vec3(1.0, 0.95, 0.85), step(0.965, hh.x) * step(length(fract(px / 9.0) * 9.0 - 4.5), 2.2) * mix(1.0, blink, detail));
	}
	COLOR = vec4(c, 1.0);
}
