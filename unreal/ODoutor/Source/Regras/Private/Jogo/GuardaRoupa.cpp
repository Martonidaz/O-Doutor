// Escrito por ferramentas/gd_para_cpp.py a partir de regras/guarda_roupa.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/GuardaRoupa.h"

#include "Jogo/Estado.h"

namespace doutor {

// O baú do Bento: o que existe para vestir e o que ele já viveu para ganhar cada peça.
// Roupa do baú não muda conta nenhuma do jogo. Só o pijama muda, e ele não mora no baú: veja regras/estado.gd. Os nomes e os textos estão em textos/guarda_roupa.json.

// Com estas o jogo começa: a aparência que Bento tem na abertura.
Var GuardaRoupa::NO_COMECO;
// Uma regra vazia vale desde o primeiro dia. "marcas" pede uma delas, e não todas.
Var GuardaRoupa::PECAS;
// Nestas cenas alguém fala do paletó do doutor Anselmo. Bento vai com ele, seja qual for a roupa do dia.
Var GuardaRoupa::CENAS_DO_PALETO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void GuardaRoupa::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	NO_COMECO = Var::dicio({
		{"roupa", "anselmo"_t},
		{"chapeu", "preto"_t},
		{"barba", "limpo"_t},
		{"pescoco", "sem_pescoco"_t},
		{"lembranca", "sem_lembranca"_t},
		{"cabelo", "curto"_t}
	});
	PECAS = Var::dicio({
		{"roupa", Var::dicio({
			{"anselmo", Var::dicio({})},
			{"camisa", Var::dicio({})},
			{"linho", Var::dicio({{"item", "paleto"_t}})},
			{"guarda_po", Var::dicio({{"marcas", Var::lista({"bexiga_isolou"_t})}})},
			{"gibao", Var::dicio({{"marcas", Var::lista({"sereno_vive"_t})}})},
			{"casaca", Var::dicio({{"marcas", Var::lista({"politica_aceitou"_t})}})},
			{"xadrez", Var::dicio({{"item", "camisa_xadrez"_t}})},
			{"colete", Var::dicio({{"item", "colete"_t}})},
			{"poncho", Var::dicio({{"item", "poncho"_t}})},
			{"fraque", Var::dicio({{"item", "fraque"_t}})}
		})},
		{"chapeu", Var::dicio({
			{"preto", Var::dicio({})},
			{"sem_chapeu", Var::dicio({})},
			{"coco", Var::dicio({{"marcas", Var::lista({"bode_verdade"_t})}})},
			{"palha", Var::dicio({{"marcas", Var::lista({"retirantes_acolhidos"_t})}})},
			{"couro", Var::dicio({{"marcas", Var::lista({"damiao_vive"_t, "damiao_calou"_t})}})},
			{"cartola", Var::dicio({{"item", "cartola"_t}})},
			{"panama", Var::dicio({{"item", "panama"_t}})},
			{"boina", Var::dicio({{"item", "boina"_t}})}
		})},
		{"barba", Var::dicio({
			{"limpo", Var::dicio({})},
			{"bigode", Var::dicio({{"dia", 4}})},
			{"cavanhaque", Var::dicio({{"dia", 7}})},
			{"cheia", Var::dicio({{"dia", 10}})},
			{"comprida", Var::dicio({{"ano", 1885}})}
		})},
		{"pescoco", Var::dicio({
			{"sem_pescoco", Var::dicio({})},
			{"rabiola", Var::dicio({{"marcas", Var::lista({"pipa_defendeu"_t, "pipa_subiu"_t})}})},
			{"lenco", Var::dicio({{"marcas", Var::lista({"cravina_nome"_t})}})},
			{"saquinho", Var::dicio({{"marcas", Var::lista({"bexiga_vendeu"_t})}})},
			{"rosario", Var::dicio({{"marcas", Var::lista({"defunto_milagre"_t, "capela_mandou"_t})}})},
			{"gravata", Var::dicio({{"item", "gravata"_t}})},
			{"chita", Var::dicio({{"item", "lenco_de_chita"_t}})}
		})},
		{"lembranca", Var::dicio({
			{"sem_lembranca", Var::dicio({})},
			{"estrela", Var::dicio({{"marcas", Var::lista({"meninos_amigos"_t, "meninos_igreja"_t})}})},
			{"corrente", Var::dicio({{"marcas", Var::lista({"mapa_assinou"_t, "sereno_traido"_t})}})},
			{"luto", Var::dicio({{"marcas", Var::lista({"cena_dose"_t})}})},
			{"oculos", Var::dicio({{"marcas", Var::lista({"clara_verdade"_t, "clara_heroi"_t})}})},
			{"flor", Var::dicio({{"item", "flor"_t}})},
			{"monoculo", Var::dicio({{"item", "monoculo"_t}})}
		})},
		{"cabelo", Var::dicio({
			{"curto", Var::dicio({})},
			{"raspado", Var::dicio({})},
			{"cheio", Var::dicio({{"dia", 5}})},
			{"trancas", Var::dicio({{"dia", 8}})},
			{"grisalho", Var::dicio({{"ano", 1885}})}
		})}
	});
	CENAS_DO_PALETO = Var::lista({"pipa"_t, "retirantes"_t, "damiao"_t, "capela"_t, "porta"_t});
}

Bol GuardaRoupa::ganhou(Var regra, Var partida) {
	if (partida.at("dia") < regra.get("dia"_t, 1) || partida.at("ano") < regra.get("ano"_t, 0)) {
		return false;
	}
	if (regra.has("item"_t) && !partida.at("itens").contem(regra.at("item"))) {
		return false;
	}
	return !regra.has("marcas"_t) || regra.at("marcas").any(funcao([=](Tex marca) -> Var { return partida.at("marcas").contem(marca); }));
}

// O que já dá para vestir naquele lugar do corpo.
Var GuardaRoupa::no_bau(Tex lugar, Var partida) {
	return PECAS.at(lugar).keys().filter(funcao([=](Tex peca) -> Var { return ganhou(PECAS.at(lugar).at(peca), partida); }));
}

void GuardaRoupa::usar(Tex lugar, Tex peca, Var partida) {
	if (!no_bau(lugar, partida).contem(peca) || partida.at("aparencia").at(lugar) == peca) {
		return;
	}
	partida.at("aparencia")[lugar] = peca;
	partida.at("feito_hoje").append("vestiu_"_t + peca);  // a vila só estranha no dia em que é novidade
}

// As peças que chegaram desde a última vez. Cada uma é anunciada uma vez só.
Var GuardaRoupa::novas(Var partida) {
	Fixo chegaram = Var::lista({});
	for (Tex lugar : cada(PECAS)) {
		for (Tex peca : cada(no_bau(lugar, partida))) {
			if (PECAS.at(lugar).at(peca) && !partida.at("pecas_vistas").contem(peca)) {
				partida.at("pecas_vistas").append(peca);
				chegaram.append(peca);
			}
		}
	}
	return chegaram;
}

// O que se vê no corpo agora. O pijama tapa a roupa escolhida, que continua guardada para depois.
Var GuardaRoupa::no_corpo(Var partida) {
	Var corpo = partida.at("aparencia").duplicate();
	if (partida.at("de_pijama")) {
		corpo.merge(Var::dicio({{"roupa", "pijama"_t}, {"chapeu", "touca"_t}, {"pescoco", "sem_pescoco"_t}, {"lembranca", "sem_lembranca"_t}}), true);
	}
	corpo["barba_por_fazer"] = Estado::passou(partida.at("asseio"), "barba"_t);
	corpo["cabelo_grande"] = Estado::passou(partida.at("asseio"), "cabelo"_t);
	return corpo;
}

Var GuardaRoupa::para_a_cena(Var aparencia, Tex cena) {
	return (CENAS_DO_PALETO.contem(cena) ? Var(aparencia.merged(Var::dicio({{"roupa", "anselmo"_t}}), true)) : Var(aparencia));
}

static const Classe::Registro registro_GuardaRoupa("guarda_roupa", {
	{"ganhou", [](const Args& a) -> Var { return Var(GuardaRoupa::ganhou(a[0], a[1])); }},
	{"no_bau", [](const Args& a) -> Var { return Var(GuardaRoupa::no_bau(a[0], a[1])); }},
	{"usar", [](const Args& a) -> Var { return (GuardaRoupa::usar(a[0], a[1], a[2]), Var()); }},
	{"novas", [](const Args& a) -> Var { return Var(GuardaRoupa::novas(a[0])); }},
	{"no_corpo", [](const Args& a) -> Var { return Var(GuardaRoupa::no_corpo(a[0])); }},
	{"para_a_cena", [](const Args& a) -> Var { return Var(GuardaRoupa::para_a_cena(a[0], a[1])); }},
}, &GuardaRoupa::preparar);

}  // namespace doutor
