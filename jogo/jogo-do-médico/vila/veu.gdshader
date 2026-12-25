shader_type canvas_item;
// A tela de quem está no fogo: a fumaça fecha das bordas para o meio, e a roupa queimando acende a beira.

uniform float fumaca : hint_range(0.0, 1.0) = 0.0;
uniform float brasa : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// 0 no meio da tela e 1 nos cantos.
	float beira = length(UV - vec2(0.5)) * 1.4142;
	float onda = 0.06 * sin(TIME * 2.1 + UV.x * 9.0) + 0.05 * sin(TIME * 1.3 + UV.y * 7.0);
	float escuro = smoothstep(1.05 - fumaca, 1.35 - fumaca * 0.75, beira + onda) * fumaca * 0.96 + 0.3 * fumaca;
	float quente = smoothstep(0.55, 1.15, beira + onda * 1.6) * brasa * (0.75 + 0.25 * sin(TIME * 13.0));
	vec3 cor = mix(vec3(0.07, 0.055, 0.05), vec3(1.0, 0.36, 0.06), clamp(quente, 0.0, 1.0));
	COLOR = vec4(cor, clamp(max(escuro, quente * 0.8), 0.0, 0.97));
}
