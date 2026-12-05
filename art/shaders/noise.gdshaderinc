// Shared noise for the body, black hole and backdrop shaders.
// Value noise on a 3D lattice, so surfaces wrap a sphere without seams.

float h31(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Five octaves, roughly 0..1 around 0.5. Fewer octaves give bigger, calmer shapes.
float fbm(vec3 p, int octaves) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 5; i++) {
		if (i >= octaves) {
			s += a * 0.5;
		} else {
			s += a * noise3(p);
		}
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return s / 0.97;
}

// Sharp creases: lava cracks, ice fractures, canyons.
float ridge(vec3 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * (1.0 - abs(noise3(p) * 2.0 - 1.0));
		p = p * 2.1 + vec3(3.3);
		a *= 0.5;
	}
	return s / 0.94;
}

// Distance to the nearest random point: craters and cells.
float cells(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float m = 8.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 o = vec3(h31(i + g), h31(i + g + 17.3), h31(i + g + 41.1));
				vec3 r = g + o - f;
				m = min(m, dot(r, r));
			}
		}
	}
	return sqrt(m);
}

// 4x4 ordered dither threshold, 0..1, for the pixel look.
float bayer2(vec2 a) {
	a = floor(a);
	return fract(dot(a, vec2(0.5, a.y * 0.75)));
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

vec4 over(vec4 d, vec4 s) {
	return s + d * (1.0 - s.a);
}

vec3 rot_y(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(c * p.x + s * p.z, p.y, -s * p.x + c * p.z);
}

vec3 rot_x(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x, c * p.y - s * p.z, s * p.y + c * p.z);
}
