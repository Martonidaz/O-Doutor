// Escrito por ferramentas/gd_para_cpp.py a partir de regras/ocio.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Ocio.h"


namespace doutor {

// Quando Bento está parado, em que ele pensa? As frases estão em textos/ocio.json.

Var Ocio::PRIMEIRO;
// segundos parado até o primeiro gesto
Var Ocio::ENTRE;
// daí em diante, um gesto a cada tantos segundos
Var Ocio::CHANCE_DE_PENSAR;
// os outros gestos são calados
Var Ocio::APERTA;
// a mesma medida de fome e sede de regras/habilidades.gd
Var Ocio::POUCA_VIDA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Ocio::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	PRIMEIRO = 9.0;
	ENTRE = Var::lista({10.0, 17.0});
	CHANCE_DE_PENSAR = 0.55;
	APERTA = 70;
	POUCA_VIDA = 40;
}

// Tudo o que é verdade agora, do mais urgente ao mais comum. "sempre" fecha a lista.
Var Ocio::situacoes(Var agora) {
	Var lista = Var::lista({});
	Fixo provas = Var::dicio({{"bebado", agora.at("embriaguez") > 0.35}, {"doente", agora.at("doente") != ""_t}, {"ferido", agora.at("vida") < POUCA_VIDA}, {"sede", agora.at("sede") >= APERTA}, {"fome", agora.at("fome") >= APERTA}, {"procurado", agora.at("procurado") > 0}, {"chuva", agora.at("tempo") == "chuva"_t && !agora.at("em_casa")}, {"noite", agora.at("noite")}, {"doentes", agora.at("espera_gente")}, {"honra_baixa", agora.at("honra") <= -15}, {"honra_alta", agora.at("honra") >= 15}, {"seca", agora.at("tempo") == "seca"_t && !agora.at("noite") && !agora.at("em_casa")}, {"verde", agora.at("tempo") == "verde"_t && !agora.at("noite") && !agora.at("em_casa")}});
	for (Tex nome : cada(provas)) {
		if (provas.at(nome)) {
			lista.append(nome);
		}
	}
	lista.append("sempre"_t);
	return lista;
}

// O primeiro pensamento ainda não dito hoje. Quando todos já foram ditos, {}: Bento fica calado.
// Cada frase vira {"gesto", "fala"}, e "ditas" é a lista das que já saíram.
Var Ocio::pensar(Var pensamentos, Var agora, Var ditas) {
	for (Var situacao : cada(situacoes(agora))) {
		for (Var ficha : cada(pensamentos)) {
			if (ficha.at("quando") != situacao) {
				continue;
			}
			for (Tex fala : cada(ficha.at("falas"))) {
				if (!ditas.contem(fala)) {
					return Var::dicio({{"gesto", ficha.at("gesto")}, {"fala", fala}});
				}
			}
		}
	}
	return Var::dicio({});
}

static const Classe::Registro registro_Ocio("ocio", {
	{"situacoes", [](const Args& a) -> Var { return Var(Ocio::situacoes(a[0])); }},
	{"pensar", [](const Args& a) -> Var { return Var(Ocio::pensar(a[0], a[1], a[2])); }},
}, &Ocio::preparar);

}  // namespace doutor
