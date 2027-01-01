// Escrito por ferramentas/gd_para_cpp.py a partir de regras/movimento.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Movimento.h"


namespace doutor {

// A matemática de andar em 3D. Aqui não há teclado nem boneco: só vetores.

// Transforma as teclas (entrada) numa direção no chão, vista pela câmera.
// entrada.x: -1 esquerda, +1 direita. entrada.y: -1 frente, +1 trás.
// giro: para onde a câmera aponta, em radianos, girando em torno do eixo Y.
// O ângulo que o boneco precisa ter para olhar na direção dada.
// Que fração do caminho andar neste quadro para o movimento ficar macio.
// Dá o mesmo resultado a 30 ou a 60 quadros por segundo.
// Onde quem anda sozinho pode pisar: um retângulo, menos o círculo do poço.
Var Movimento::RUA_DE;
Var Movimento::RUA_ATE;
Var Movimento::POCO;
Var Movimento::RAIO_DO_POCO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Movimento::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	RUA_DE = Var::vector2(-4.4, -23.0);
	RUA_ATE = Var::vector2(4.6, 15.0);
	POCO = Var::vector2(-1.6, -17.5);
	RAIO_DO_POCO = 1.7;
}

Var Movimento::direcao_no_chao(Var entrada, Flu giro) {
	return Var::vector3(entrada.at("x"), 0, entrada.at("y")).rotated(Vector3::UP_, giro);
}

Flu Movimento::giro_para(Var direcao) {
	return atan2_(direcao.at("x"), direcao.at("z"));
}

Flu Movimento::suavizar(Flu rapidez, Flu delta) {
	return 1.0 - exp_(-rapidez * delta);
}

// Traz o ponto de volta para a rua. Dentro do poço, empurra até a borda.
Var Movimento::dentro_da_rua(Var ponto) {
	Fixo chao = Var::vector2(ponto.at("x"), ponto.at("z")).clamp(RUA_DE, RUA_ATE);
	Fixo do_poco = chao - POCO;
	if (do_poco.length() < RAIO_DO_POCO) {
		chao = POCO + (do_poco != Vector2::ZERO_ ? Var(do_poco.normalized()) : Var(Vector2::RIGHT_)) * RAIO_DO_POCO;
	}
	return Var::vector3(chao.at("x"), ponto.at("y"), chao.at("y"));
}

static const Classe::Registro registro_Movimento("movimento", {
	{"direcao_no_chao", [](const Args& a) -> Var { return Var(Movimento::direcao_no_chao(a[0], a[1])); }},
	{"giro_para", [](const Args& a) -> Var { return Var(Movimento::giro_para(a[0])); }},
	{"suavizar", [](const Args& a) -> Var { return Var(Movimento::suavizar(a[0], a[1])); }},
	{"dentro_da_rua", [](const Args& a) -> Var { return Var(Movimento::dentro_da_rua(a[0])); }},
}, &Movimento::preparar);

}  // namespace doutor
