// Animated embers rising from a forge glow, with a wavering heat band.
// Additive overlay: put it on a ColorRect (mouse_filter IGNORE) over the
// backdrop or under the Forge page header; the ColorRect colour is ignored.
// No screen texture is read (see af_heat_haze_screen for the distortion
// variant), so the cost is one cheap pass over the rect.
//
// Two ember layers, one ember per grid cell per layer: 2 x (1 hash pair +
// 1 distance) per pixel, no loops. `side_mask` keeps motion at the sides so
// the rocks in the middle read clearly (docs/UI_DESIGN.md).
shader_type canvas_item;
render_mode blend_add, unshaded;

#include "res://art/shaders/af_common.gdshaderinc"

// Palette.EMBER and Palette.AMBER.
uniform vec4 ember_color : source_color = vec4(0.831, 0.416, 0.157, 1.0);
uniform vec4 hot_color : source_color = vec4(0.761, 0.604, 0.357, 1.0);
uniform float ember_density : hint_range(4.0, 40.0) = 14.0; // cells across
uniform float ember_size : hint_range(0.5, 6.0) = 2.2; // pixels
uniform float rise_speed : hint_range(0.0, 0.5) = 0.06; // rect heights per second
uniform float ember_strength : hint_range(0.0, 2.0) = 1.3;
uniform float heat_height : hint_range(0.0, 1.0) = 0.22; // glow band from the bottom
uniform float heat_strength : hint_range(0.0, 1.0) = 0.18;
uniform float side_mask : hint_range(0.0, 1.0) = 0.7; // 1 = embers only at the sides
// Global motion scale: 0 freezes everything (reduced motion holds one frame).
uniform float motion : hint_range(0.0, 1.0) = 1.0;

float ember_layer(vec2 uv, vec2 px_per_uv, float cells, float t, float seed) {
	vec2 aspect = vec2(1.0, px_per_uv.y / px_per_uv.x);
	vec2 g = uv * aspect * cells;
	g.y += t * cells * aspect.y; // scroll up
	vec2 cell = floor(g);
	float h = af_hash12(cell + seed);
	if (h > 0.55) {
		return 0.0; // most cells are empty
	}
	vec2 pos = vec2(af_hash12(cell + seed + 7.1), af_hash12(cell + seed + 3.7));
	pos.x += 0.15 * sin(t * 6.0 + h * 30.0); // sideways drift
	vec2 d_px = (fract(g) - pos) / (cells * aspect) * px_per_uv;
	float d = length(d_px);
	float flicker = 0.6 + 0.4 * sin(t * 20.0 + h * 50.0);
	return (1.0 - smoothstep(0.0, ember_size, d)) * flicker;
}

void fragment() {
	vec2 px_per_uv = 1.0 / max(fwidth(UV), vec2(1e-5));
	float t = TIME * rise_speed * motion;
	float e = ember_layer(UV, px_per_uv, ember_density, t, 0.0);
	e += 0.6 * ember_layer(UV, px_per_uv, ember_density * 1.7, t * 0.7, 19.0);
	// Fade embers out as they rise and towards the centre column.
	float height = 1.0 - UV.y;
	e *= smoothstep(1.0, 0.25, height);
	float centre = abs(UV.x - 0.5) * 2.0;
	e *= mix(1.0, smoothstep(0.35, 0.9, centre), side_mask);
	// Heat band: a soft gradient from the bottom whose top edge wavers.
	float wave = af_noise(vec2(UV.x * 6.0, TIME * 0.6 * motion)) * 0.08;
	float band = 1.0 - smoothstep(0.0, heat_height + wave, height);
	vec3 col = mix(ember_color.rgb, hot_color.rgb, e) * e * ember_strength;
	col += ember_color.rgb * band * band * heat_strength;
	col += af_bayer4(FRAGCOORD.xy) / 255.0;
	COLOR = vec4(max(col, 0.0), 1.0);
}
