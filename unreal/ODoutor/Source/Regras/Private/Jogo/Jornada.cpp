// Escrito por ferramentas/gd_para_cpp.py a partir de regras/jornada.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Jornada.h"


namespace doutor {

// As missões das cidades e as casas de fé: o que está aberto, em que etapa e o que uma escolha muda.
// As falas e os números estão em textos/jornada.json. Quem desenha é vila/jornada.gd.

Var Jornada::FEITA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Jornada::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	FEITA = -1;
}

// Em que etapa a missão está: 0 é o começo, FEITA é acabada.
Int Jornada::etapa(Var partida, Var missao) {
	return partida.at("jornada").get(missao.at("id"), 0);
}

// "se" são marcas que precisam existir, e "depois_de" são missões acabadas antes.
// "ate_ano" fecha a missão quando a história passa daquele tempo.
Bol Jornada::aberta(Var partida, Var missao) {
	if (etapa(partida, missao) == FEITA) {
		return false;
	}
	if (etapa(partida, missao) > 0) {
		return true;  // quem já começou pode acabar
	}
	if (partida.at("ano") > Int(missao.get("ate_ano"_t, 9999))) {
		return false;
	}
	return missao.get("se"_t, Var::lista({})).all(funcao([=](Tex marca) -> Var { return partida.at("marcas").contem(marca); })) && missao.get("depois_de"_t, Var::lista({})).all(funcao([=](Tex id) -> Var { return partida.at("jornada").get(id, 0) == FEITA; }));
}

// "se" mostra a resposta quando todas as marcas existem. "se_nao" a esconde nesse mesmo caso.
Bol Jornada::vale(Var partida, Var resposta) {
	Fixo tem = funcao([=](Tex marca) -> Var { return partida.at("marcas").contem(marca); });
	if (resposta.has("se_nao"_t) && resposta.at("se_nao").all(tem)) {
		return false;
	}
	return resposta.get("se"_t, Var::lista({})).all(tem);
}

// O que falta para poder escolher, ou vazio. A resposta aparece apagada, com o motivo ao lado.
Tex Jornada::falta(Var partida, Var resposta) {
	if (Var(partida.at("dinheiro") + Int(resposta.get("dinheiro"_t, 0))) < 0) {
		return "moedas"_t;
	}
	if (resposta.has("provas"_t)) {
		Var tem = resposta.at("provas").filter(funcao([=](Tex marca) -> Var { return partida.at("marcas").contem(marca); }));
		if (tem.size() < Int(resposta.at("quantas"))) {
			return "provas"_t;
		}
	}
	return ""_t;
}

// Guarda a escolha. "resultado" é a resposta ou, se a tentativa não deu certo, a falha dela.
void Jornada::viver(Var partida, Var missao, Var resultado) {
	for (Tex marca : cada(resultado.get("marcas"_t, Var::lista({})))) {
		if (!partida.at("marcas").contem(marca)) {
			partida.at("marcas").append(marca);
		}
	}
	// Ninguém fica devendo: se a pena é de seis moedas e só há quatro, vão as quatro.
	partida.chama("aplicar", {Var::dicio({{"dinheiro", maxi_(Int(resultado.get("dinheiro"_t, 0)), -partida.at("dinheiro"))}, {"honra", Int(resultado.get("honra"_t, 0))}, {"fama", Int(resultado.get("fama"_t, 0))}})});
	partida.chama("levantar_suspeita", {Int(resultado.get("suspeita"_t, 0))});
	partida["vida"] = clampi_(partida.at("vida") + Int(resultado.get("vida"_t, 0)), 10, 100);
	partida.at("mala")["ervas"] += Int(resultado.get("ervas"_t, 0));
	for (Tex habilidade : cada(resultado.get("pratica"_t, Var::dicio({})))) {
		if (partida.at("pontos").has(habilidade)) {
			partida.chama("praticar", {habilidade, Int(resultado.at("pratica").at(habilidade))});
		}
	}
	if (resultado.get("entrega"_t, false)) {
		partida["levando"] = Var::dicio({});
	}
	if (resultado.has("leva"_t)) {
		partida["levando"] = Var::dicio({{"missao", missao.at("id")}, {"tipo", resultado.at("leva").at("tipo")}, {"nome", resultado.at("leva").at("nome")}, {"animal", ""_t}});
	}
	if (resultado.has("vai"_t)) {
		partida.at("jornada")[missao.at("id")] = Int(resultado.at("vai"));
	} else if (!resultado.get("fica"_t, false)) {
		partida.at("jornada")[missao.at("id")] = FEITA;
	} else {
		partida.at("feito_hoje").append("jornada_"_t + missao.at("id"));
	}
}

// Quantas das casas de fé Bento já visitou.
Int Jornada::casas_de_fe(Var partida, Var todas) {
	return todas.filter(funcao([=](Var missao) -> Var { return missao.get("fe"_t, false) && etapa(partida, missao) == FEITA; })).size();
}

static const Classe::Registro registro_Jornada("jornada", {
	{"etapa", [](const Args& a) -> Var { return Var(Jornada::etapa(a[0], a[1])); }},
	{"aberta", [](const Args& a) -> Var { return Var(Jornada::aberta(a[0], a[1])); }},
	{"vale", [](const Args& a) -> Var { return Var(Jornada::vale(a[0], a[1])); }},
	{"falta", [](const Args& a) -> Var { return Var(Jornada::falta(a[0], a[1])); }},
	{"viver", [](const Args& a) -> Var { return (Jornada::viver(a[0], a[1], a[2]), Var()); }},
	{"casas_de_fe", [](const Args& a) -> Var { return Var(Jornada::casas_de_fe(a[0], a[1])); }},
}, &Jornada::preparar);

}  // namespace doutor
