// Aetherforge shared shader helpers. Included by every af_*.gdshader.
// Cheap, loop-free, safe for gl_compatibility (GLES3 / WebGL2) on low-end GPUs.
// Palette defaults mirror art/palette.gd; pass real colours as uniforms.

// Integer-free hash (works on GPUs with weak int support). Input any vec2.
float af_hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Value noise, 4 hash taps, no texture sample.
float af_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = af_hash12(i);
	float b = af_hash12(i + vec2(1.0, 0.0));
	float c = af_hash12(i + vec2(0.0, 1.0));
	float d = af_hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// 4x4 ordered (Bayer) dither in [-0.5, 0.5), from a pixel coordinate.
// Add af_bayer4(FRAGCOORD.xy) / 255.0 to a gradient before output to kill banding.
float af_bayer4(vec2 pixel) {
	vec2 q = mod(floor(pixel), 4.0);
	// Two-level 2x2 Bayer [[0,2],[3,1]] composed into 4x4 without a table lookup.
	vec2 a = mod(q, 2.0);
	vec2 b = floor(q * 0.5);
	float l0 = mod(2.0 * a.x + 3.0 * a.y, 4.0);
	float l1 = mod(2.0 * b.x + 3.0 * b.y, 4.0);
	return (l0 * 4.0 + l1 + 0.5) / 16.0 - 0.5;
}

// Signed distance to a rounded box centred at 0 with half-size b and radius r.
float af_sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Rec.709 luminance.
float af_luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}
