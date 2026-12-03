// Cave atmosphere overlay for art/hollow_backdrop.gd and the Bastion field:
// two drifting fog layers, a warm forge glow from below, and a vignette.
// Put it on a ColorRect child drawn above the stonework and below the motes
// (and below the rocks). Alpha-blended; the ColorRect colour is ignored.
// Cost: 2 layers x 2 octaves = 4 value-noise calls (16 hashes), no textures.
shader_type canvas_item;
render_mode blend_mix, unshaded;

#include "res://art/shaders/af_common.gdshaderinc"

// Fog tint per place: Subthemes.PLACES[i].stone lightened, default Palette.STONE_LIGHT.
uniform vec4 fog_color : source_color = vec4(0.31, 0.29, 0.267, 1.0);
// Palette.EMBER for the distant forge; set alpha 0 to disable the glow.
uniform vec4 glow_color : source_color = vec4(0.831, 0.416, 0.157, 1.0);
// Palette.VOID for the vignette.
uniform vec4 vignette_color : source_color = vec4(0.067, 0.063, 0.063, 1.0);
uniform float fog_density : hint_range(0.0, 1.0) = 0.22;
uniform float fog_scale : hint_range(0.5, 12.0) = 3.0;
uniform float fog_speed : hint_range(0.0, 0.2) = 0.02;
// Fog is thicker near the floor and walls; the middle stays dark so rocks read.
uniform float fog_floor_bias : hint_range(0.0, 1.0) = 0.6;
uniform float centre_clear : hint_range(0.0, 1.0) = 0.5;
uniform vec2 glow_origin = vec2(0.5, 1.08); // in UV, just below the bottom edge
uniform float glow_radius : hint_range(0.05, 1.5) = 0.55;
uniform float glow_strength : hint_range(0.0, 1.0) = 0.16;
uniform float vignette : hint_range(0.0, 1.0) = 0.55;
uniform float motion : hint_range(0.0, 1.0) = 1.0;

float fbm2(vec2 p) {
	return af_noise(p) * 0.65 + af_noise(p * 2.13 + 17.0) * 0.35;
}

void fragment() {
	vec2 px_per_uv = 1.0 / max(fwidth(UV), vec2(1e-5));
	float aspect = px_per_uv.y / px_per_uv.x;
	vec2 q = vec2(UV.x, UV.y * aspect) * fog_scale;
	float t = TIME * fog_speed * motion;
	float f1 = fbm2(q + vec2(t, 0.0));
	float f2 = fbm2(q * 1.7 + vec2(-t * 1.6, t * 0.3) + 5.0);
	float fog = smoothstep(0.35, 0.85, f1 * 0.6 + f2 * 0.4);
	float floor_w = mix(1.0, smoothstep(0.2, 1.0, UV.y), fog_floor_bias);
	float side = abs(UV.x - 0.5) * 2.0;
	float clear = mix(1.0, smoothstep(0.0, 0.8, side) * 0.7 + 0.3, centre_clear);
	float fog_a = fog * floor_w * clear * fog_density;

	vec2 g = (UV - glow_origin) * vec2(1.0, aspect);
	float glow = (1.0 - smoothstep(0.0, glow_radius, length(g))) * glow_strength * glow_color.a;

	vec2 v = UV * 2.0 - 1.0;
	float vig = smoothstep(0.55, 1.45, length(v * vec2(1.0, 0.85))) * vignette;

	// Compose as one premultiplied-style layer over the stonework.
	vec3 col = fog_color.rgb * fog_a + glow_color.rgb * glow;
	float a = clamp(fog_a + glow, 0.0, 1.0);
	col = col / max(a, 1e-4);
	// Vignette darkens whatever is below by blending towards VOID.
	col = mix(col, vignette_color.rgb, vig / max(a + vig, 1e-4));
	a = clamp(a + vig, 0.0, 1.0);
	col += af_bayer4(FRAGCOORD.xy) / 255.0;
	COLOR = vec4(col, a);
}
