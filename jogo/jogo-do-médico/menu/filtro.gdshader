shader_type canvas_item;
// Roda uma vez para cada ponto da tela. A conta está explicada em docs/passo-22-opcoes-e-partidas.md.

uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_nearest;
uniform int modo = 0;
uniform float brilho = 1.0;
uniform float contraste = 1.0;

// O que cada pessoa enxerga, em luz: matrizes de Machado, Oliveira e Fernandes (2009), no grau máximo.
// O GLSL recebe a matriz por colunas, então cada linha escrita aqui é uma coluna da conta no papel.
const mat3 PROTANOPIA = mat3(vec3(0.152286, 0.114503, -0.003882), vec3(1.052583, 0.786281, -0.048116), vec3(-0.204868, 0.099216, 1.051998));
const mat3 DEUTERANOPIA = mat3(vec3(0.367322, 0.280085, -0.011820), vec3(0.860646, 0.672501, 0.042940), vec3(-0.227968, 0.047413, 0.968881));
const mat3 TRITANOPIA = mat3(vec3(1.255528, -0.078411, 0.004733), vec3(-0.076749, 0.930809, 0.691367), vec3(-0.178779, 0.147602, 0.303900));

vec3 ajudar(vec3 cor) {
	vec3 luz = pow(cor, vec3(2.2));
	vec3 visto = luz;
	if (modo == 1) {
		visto = PROTANOPIA * luz;
	} else if (modo == 2) {
		visto = DEUTERANOPIA * luz;
	} else {
		visto = TRITANOPIA * luz;
	}
	vec3 perdido = luz - visto;
	// O que se perde passa para os canais que a pessoa enxerga.
	if (modo == 3) {
		luz += vec3(perdido.r + 0.7 * perdido.b, perdido.g + 0.7 * perdido.b, 0.0);
	} else {
		luz += vec3(0.0, 0.7 * perdido.r + perdido.g, 0.7 * perdido.r + perdido.b);
	}
	return pow(clamp(luz, 0.0, 1.0), vec3(1.0 / 2.2));
}

void fragment() {
	vec3 cor = texture(tela, SCREEN_UV).rgb;
	if (modo > 0) {
		cor = ajudar(cor);
	}
	cor = (cor - 0.5) * contraste + 0.5;
	// Um expoente clareia o escuro sem estourar o claro: 0 continua 0, e 1 continua 1.
	COLOR = vec4(pow(clamp(cor, 0.0, 1.0), vec3(1.0 / brilho)), 1.0);
}
