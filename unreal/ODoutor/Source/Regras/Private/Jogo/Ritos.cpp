// Escrito por ferramentas/gd_para_cpp.py a partir de regras/ritos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Ritos.h"

#include "Jogo/Festejos.h"
#include "Jogo/Folclore.h"

namespace doutor {

// Missas, cultos e rituais: em que dia e em que hora cada casa se reúne, e o que muda em quem participa.
// O que se lê está em textos/ritos.json. Quem desenha é vila/ritos.gd.

// "dia" é o da semana, com domingo igual a 0. "de" e "ate" são horas.
// "casa" é a casa de fé de regras/lugares.gd, ou vazio para as duas igrejas.
// "pe" é onde fica quem conduz, e "roda" diz se o povo dança em círculo em vez de ficar em filas.
Var Ritos::LISTA;
// As festas do ano, com as mesmas chaves. O dia vem de regras/festejos.gd, e todas são diante da capela.
// "de_pe": ninguém se ajoelha. "enfeite" é o que vila/ritos.gd constrói no meio do povo.
Var Ritos::PRACA;
Var Ritos::FESTAS;
Var Ritos::BEBADO;
// com mais que isto, todos percebem
Var Ritos::VEXAME;
Var Ritos::SUSPEITA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Ritos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LISTA = Var::dicio({
		{"missa", Var::dicio({
			{"casa", ""_t},
			{"lider", "Elias"_t},
			{"dia", 0},
			{"de", 0.0},
			{"ate", 14.0},
			{"onde", Var::vector3(0, 0, -23.6)},
			{"giro", 0.0},
			{"efeito", Var::dicio({{"honra", 2}, {"fama", 2}})}
		})},
		{"missa_da_se", Var::dicio({
			{"casa", ""_t},
			{"lider", ""_t},
			{"dia", 0},
			{"de", 0.0},
			{"ate", 14.0},
			{"onde", Var::vector3(-17.4, 0, 540)},
			{"giro", 90.0},
			{"efeito", Var::dicio({{"honra", 1}, {"fama", 3}})}
		})},
		{"culto", Var::dicio({
			{"casa", "crentes"_t},
			{"dia", 0},
			{"de", 0.0},
			{"ate", 24.0},
			{"efeito", Var::dicio({{"honra", 3}, {"fama", -1}, {"pratica", "oratoria"_t}})}
		})},
		{"toque", Var::dicio({
			{"casa", "terreiro"_t},
			{"dia", 6},
			{"de", 17.5},
			{"ate", 24.0},
			{"roda", true},
			{"batida", true},
			{"efeito", Var::dicio({{"honra", 2}, {"vida", 25}})},
			{"batida_policial", 0.2}
		})},
		{"velas", Var::dicio({
			{"casa", "velas"_t},
			{"dia", 5},
			{"de", 14.0},
			{"ate", 24.0},
			{"efeito", Var::dicio({{"honra", 4}})}
		})},
		{"tore", Var::dicio({
			{"casa", "aldeia"_t},
			{"dia", 6},
			{"de", 17.5},
			{"ate", 24.0},
			{"roda", true},
			{"batida", true},
			{"efeito", Var::dicio({{"honra", 3}, {"pratica", "vigor"_t}})}
		})},
		{"sessao", Var::dicio({
			{"casa", "mesa"_t},
			{"dia", 2},
			{"de", 17.5},
			{"ate", 24.0},
			{"efeito", Var::dicio({{"honra", 1}, {"fama", 1}, {"pratica", "saude"_t}})}
		})},
		{"oracao", Var::dicio({
			{"casa", "alufa"_t},
			{"dia", 5},
			{"de", 0.0},
			{"ate", 14.0},
			{"efeito", Var::dicio({{"honra", 3}, {"pratica", "carisma"_t}})}
		})}
	});
	PRACA = Var::vector3(0, 0, -23.6);
	FESTAS = Var::dicio({
		{"entrudo", Var::dicio({
			{"casa", ""_t},
			{"de", 14.0},
			{"ate", 24.0},
			{"onde", PRACA},
			{"roda", true},
			{"enfeite", "limas"_t},
			{"efeito", Var::dicio({{"honra", 1}, {"fama", 3}, {"vida", -3}})},
			{"batida_policial", 0.2}
		})},
		{"paixao", Var::dicio({
			{"casa", ""_t},
			{"lider", "Elias"_t},
			{"de", 14.0},
			{"ate", 24.0},
			{"onde", PRACA},
			{"enfeite", "cruz"_t},
			{"calado", true},
			{"efeito", Var::dicio({{"honra", 3}})}
		})},
		{"judas", Var::dicio({
			{"casa", ""_t},
			{"de", 0.0},
			{"ate", 14.0},
			{"onde", PRACA},
			{"roda", true},
			{"enfeite", "judas"_t},
			{"efeito", Var::dicio({{"honra", 1}, {"fama", 2}})},
			{"batida_policial", 0.2}
		})},
		{"finados", Var::dicio({
			{"casa", ""_t},
			{"lider", "Elias"_t},
			{"de", 14.0},
			{"ate", 24.0},
			{"onde", PRACA},
			{"enfeite", "velas"_t},
			{"efeito", Var::dicio({{"honra", 3}})}
		})},
		{"galo", Var::dicio({
			{"casa", ""_t},
			{"lider", "Elias"_t},
			{"de", 17.5},
			{"ate", 24.0},
			{"onde", PRACA},
			{"enfeite", "presepio"_t},
			{"efeito", Var::dicio({{"honra", 3}, {"fama", 2}, {"vida", 10}})}
		})},
		{"boi", Var::dicio({
			{"casa", ""_t},
			{"de", 17.5},
			{"ate", 24.0},
			{"onde", PRACA},
			{"roda", true},
			{"batida", true},
			{"enfeite", "boi"_t},
			{"efeito", Var::dicio({{"honra", 1}, {"fama", 4}, {"vida", 15}, {"pratica", "carisma"_t}})}
		})},
		{"constituicao", Var::dicio({
			{"casa", ""_t},
			{"de", 14.0},
			{"ate", 24.0},
			{"onde", PRACA},
			{"de_pe", true},
			{"enfeite", "bandeiras"_t},
			{"efeito", Var::dicio({{"honra", 1}, {"fama", 2}})}
		})},
		{"independencia", Var::dicio({
			{"casa", ""_t},
			{"de", 14.0},
			{"ate", 24.0},
			{"onde", PRACA},
			{"de_pe", true},
			{"enfeite", "bandeiras"_t},
			{"efeito", Var::dicio({{"honra", 1}, {"fama", 2}})}
		})},
		{"aniversario", Var::dicio({
			{"casa", ""_t},
			{"de", 14.0},
			{"ate", 24.0},
			{"onde", PRACA},
			{"de_pe", true},
			{"enfeite", "bandeiras"_t},
			{"efeito", Var::dicio({{"honra", 1}, {"fama", 2}})}
		})}
	});
	BEBADO = 0.3;
	VEXAME = Var::dicio({{"honra", -5}, {"fama", -4}});
	SUSPEITA = 12;
}

// quando a polícia bate no terreiro
Var Ritos::ids() {
	return LISTA.keys() + FESTAS.keys();
}

Var Ritos::ficha(Tex id) {
	return (LISTA.has(id) ? Var(LISTA.at(id)) : Var(FESTAS.at(id)));
}

Bol Ritos::e_hoje(Tex id, Int data) {
	return (FESTAS.has(id) ? Var(Festejos::no_dia(data).contem(id)) : Var(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 == o2; }, Folclore::dia_da_semana(data), LISTA.at(id).at("dia")}.valor()));
}

Bol Ritos::e_agora(Tex id, Int data, Flu hora) {
	Fixo rito = ficha(id);
	return e_hoje(id, data) && hora >= rito.at("de") && hora < rito.at("ate");
}

// O que aconteceu: "bem", "vexame" (chegou bêbado) ou "batida" (a polícia entrou).
Tex Ritos::como_foi(Tex id, Flu embriaguez, Flu sorteio) {
	if (embriaguez > BEBADO) {
		return "vexame"_t;
	}
	return (sorteio < ficha(id).get("batida_policial"_t, 0.0) ? Var("batida"_t) : Var("bem"_t));
}

void Ritos::viver(Var partida, Tex id, Tex como) {
	partida.at("feito_hoje").append("rito_"_t + id);
	Var efeito = (como == "vexame"_t ? Var(VEXAME) : Var(ficha(id).at("efeito")));
	partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", Int(efeito.get("honra"_t, 0))}, {"fama", Int(efeito.get("fama"_t, 0))}})});
	partida["vida"] = clampi_(partida.at("vida") + Int(efeito.get("vida"_t, 0)), 0, 100);
	if (efeito.has("pratica"_t)) {
		partida.chama("praticar", {efeito.at("pratica"), 2});
	}
	if (como == "batida"_t) {
		partida.chama("levantar_suspeita", {SUSPEITA});
	}
	if (como != "vexame"_t && !partida.at("marcas").contem("rito_"_t + id)) {
		partida.at("marcas").append("rito_"_t + id);
	}
}

static const Classe::Registro registro_Ritos("ritos", {
	{"ids", [](const Args& a) -> Var { return Var(Ritos::ids()); }},
	{"ficha", [](const Args& a) -> Var { return Var(Ritos::ficha(a[0])); }},
	{"e_hoje", [](const Args& a) -> Var { return Var(Ritos::e_hoje(a[0], a[1])); }},
	{"e_agora", [](const Args& a) -> Var { return Var(Ritos::e_agora(a[0], a[1], a[2])); }},
	{"como_foi", [](const Args& a) -> Var { return Var(Ritos::como_foi(a[0], a[1], a[2])); }},
	{"viver", [](const Args& a) -> Var { return (Ritos::viver(a[0], a[1], a[2]), Var()); }},
}, &Ritos::preparar);

}  // namespace doutor
