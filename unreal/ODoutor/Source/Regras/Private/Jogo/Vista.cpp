// Escrito por ferramentas/gd_para_cpp.py a partir de regras/vista.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Vista.h"


namespace doutor {

// Quem vê quem. Só vetores, para dar para testar sem abrir o jogo.


// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Vista::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
}

// Verdadeiro se o alvo está perto e dentro do cone de visão.
// "abertura" é o ângulo para cada lado: 60 graus dá um cone de 120.
Bol Vista::no_cone(Var ate_o_alvo, Var frente, Flu alcance, Flu abertura) {
	if (ate_o_alvo.length() > alcance) {
		return false;
	}
	if (ate_o_alvo.length() < 0.01) {
		return true;
	}
	// O produto escalar de duas setas de tamanho 1 é o cosseno do ângulo entre elas.
	return frente.normalized().dot(ate_o_alvo.normalized()) >= cos_(deg_to_rad_(abertura));
}

static const Classe::Registro registro_Vista("vista", {
	{"no_cone", [](const Args& a) -> Var { return Var(Vista::no_cone(a[0], a[1], a[2], a[3])); }},
}, &Vista::preparar);

}  // namespace doutor
