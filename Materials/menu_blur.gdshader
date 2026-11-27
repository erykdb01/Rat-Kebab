shader_type canvas_item;
// Rozmycie i przyciemnienie tła menu: miękki pas za napisami z lewej albo cały ekran.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float lod = 2.0;
uniform float darkness = 0.6;
uniform float full = 0.0; // 1 = rozmyty cały ekran (pomoc, ustawienia)

void fragment() {
	float mask = max(1.0 - smoothstep(0.25, 0.62, UV.x), full);
	vec2 spread = SCREEN_PIXEL_SIZE * exp2(lod);
	vec3 blurred = vec3(0.0);
	// 5x5 próbek z wagami, żeby nie było widać kwadratów z mipmapy.
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			float weight = (3.0 - abs(float(x))) * (3.0 - abs(float(y))) / 81.0;
			blurred += textureLod(screen, SCREEN_UV + vec2(float(x), float(y)) * spread, lod).rgb * weight;
		}
	}
	vec3 color = mix(textureLod(screen, SCREEN_UV, 0.0).rgb, blurred, mask);
	color = mix(color, vec3(0.025, 0.022, 0.028), mask * darkness);
	COLOR = vec4(color, 1.0);
}
