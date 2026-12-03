shader_type canvas_item;
// Direction C ground pieces. Two jobs, both in art pixels:
// 1. The earth under the street crumbles away at a drop instead of ending in a straight
//    cut. The mask holds, per row, how far the edge is eaten in (R: left edge, G: right
//    edge, 0..1 = 0..32 art px); built by tools/build_city_c.py. A 2 px dark rim follows it.
// 2. Pieces laid over other pieces dissolve into them along chosen sides with an ordered
//    (Bayer) dither, so no straight seam shows between two textures.

uniform sampler2D mask : filter_nearest;
uniform bool use_mask = false;
uniform float len_px = 0.0;     // piece width in art pixels (region width for a strip)
uniform float height_px = 0.0;  // piece height in art pixels
uniform bool cut_left = false;
uniform bool cut_right = false;
uniform float fade_top = 0.0;
uniform float fade_bottom = 0.0;
uniform float fade_left = 0.0;
uniform float fade_right = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;   // art pixels from the piece's top-left corner
}

float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

float ramp(float d, float w) {
	return w > 0.0 ? clamp((d + 0.5) / w, 0.0, 1.0) : 1.0;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = floor(local);
	if (use_mask) {
		float rows = float(textureSize(mask, 0).y);
		vec4 m = texture(mask, vec2(0.5, (min(p.y, rows - 1.0) + 0.5) / rows));
		float eat = 1e6;
		if (cut_left) {
			eat = min(eat, p.x - m.r * 32.0);
		}
		if (cut_right) {
			eat = min(eat, (len_px - 1.0 - p.x) - m.g * 32.0);
		}
		if (eat < 0.0) {
			c.a = 0.0;
		} else if (eat < 2.0) {
			c.rgb *= 0.45;
		}
	}
	float keep = ramp(p.y, fade_top) * ramp(height_px - 1.0 - p.y, fade_bottom)
		* ramp(p.x, fade_left) * ramp(len_px - 1.0 - p.x, fade_right);
	if (keep < bayer(p)) {
		c.a = 0.0;
	}
	COLOR = c;
}
