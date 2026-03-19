shader_type canvas_item;

uniform float white_start : hint_range(0.0, 1.0) = 0.90;
uniform float white_end : hint_range(0.0, 1.0) = 0.985;
uniform float saturation_start : hint_range(0.0, 1.0) = 0.015;
uniform float saturation_end : hint_range(0.0, 1.0) = 0.10;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	float max_channel = max(color.r, max(color.g, color.b));
	float min_channel = min(color.r, min(color.g, color.b));
	float saturation = max_channel - min_channel;
	float whiteness = 1.0 - max(abs(color.r - 1.0), max(abs(color.g - 1.0), abs(color.b - 1.0)));
	float near_white = smoothstep(white_start, white_end, whiteness);
	float low_saturation = 1.0 - smoothstep(saturation_start, saturation_end, saturation);
	float key_amount = near_white * low_saturation;
	color.a *= 1.0 - key_amount;
	COLOR = color;
}
