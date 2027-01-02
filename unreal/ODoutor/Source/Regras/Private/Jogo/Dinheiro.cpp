// Escrito por ferramentas/gd_para_cpp.py a partir de regras/dinheiro.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Dinheiro.h"


namespace doutor {

// Como o dinheiro se escrevia em 1878. Por dentro, tudo continua um número inteiro: 1 é mil-réis.


// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Dinheiro::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
}

// 12 vira "12$000". De mil em diante, os dois-pontos separam os contos: 1250 vira "1:250$000".
Tex Dinheiro::escrever(Int n) {
	Fixo sinal = (n < 0 ? Var("-"_t) : Var(""_t));
	n = absi_(n);
	if (n < 1000) {
		return "%s%d$000"_t % Var::lista({sinal, n});
	}
	return "%s%d:%03d$000"_t % Var::lista({sinal, floori_(n / 1000.0), n % 1000});
}

static const Classe::Registro registro_Dinheiro("dinheiro", {
	{"escrever", [](const Args& a) -> Var { return Var(Dinheiro::escrever(a[0])); }},
}, &Dinheiro::preparar);

}  // namespace doutor
