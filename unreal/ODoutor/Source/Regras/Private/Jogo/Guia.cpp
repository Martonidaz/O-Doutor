// Escrito por ferramentas/gd_para_cpp.py a partir de regras/guia.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Guia.h"


namespace doutor {

// O que fazer agora para a história andar. Só a decisão: quem mostra são o menu e a vila.


// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Guia::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
}

// A cena da história vem primeiro, porque só aparece uma por dia. Depois os doentes, que vão embora ao anoitecer.
Tex Guia::passo(Bol historia, Bol paciente, Bol convite, Bol missao) {
	if (historia) {
		return "historia"_t;
	}
	if (paciente) {
		return "paciente"_t;
	}
	if (convite) {
		return "convite"_t;
	}
	return (missao ? Var("missao"_t) : Var("dormir"_t));
}

static const Classe::Registro registro_Guia("guia", {
	{"passo", [](const Args& a) -> Var { return Var(Guia::passo(a[0], a[1], a[2], a[3])); }},
}, &Guia::preparar);

}  // namespace doutor
