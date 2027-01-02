// Escrito por ferramentas/gd_para_cpp.py a partir de regras/dinheiro.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Dinheiro.h"


namespace doutor {

// Como se escrevia o dinheiro no Império. A Partida guarda um número inteiro, e cada 1 vale 1 mil-réis.
// O cifrão separa os mil-réis dos réis, e os dois-pontos separam os contos: um conto são mil mil-réis.
// 12 vira "12$000", e 1250 vira "1:250$000", que se lê "um conto e duzentos e cinquenta mil-réis".

Var Dinheiro::CONTO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Dinheiro::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	CONTO = 1000;
}

Tex Dinheiro::escrever(Int n) {
	Fixo sinal = (n < 0 ? Var("-"_t) : Var(""_t));
	Fixo valor = absi_(n);
	if (valor < CONTO) {
		return "%s%d$000"_t % Var::lista({sinal, valor});
	}
	// A divisão de inteiros joga o resto fora, e o % é o resto. %03d põe zeros na frente: 1005 é "1:005$000".
	return "%s%d:%03d$000"_t % Var::lista({sinal, valor / CONTO, valor % CONTO});
}

// Com o sinal sempre à vista, para o que se ganha e o que se perde: "+12$000" ou "-4$000".
Tex Dinheiro::com_sinal(Int n) {
	return (n >= 0 ? Var("+"_t) : Var(""_t)) + escrever(n);
}

static const Classe::Registro registro_Dinheiro("dinheiro", {
	{"escrever", [](const Args& a) -> Var { return Var(Dinheiro::escrever(a[0])); }},
	{"com_sinal", [](const Args& a) -> Var { return Var(Dinheiro::com_sinal(a[0])); }},
}, &Dinheiro::preparar);

}  // namespace doutor
