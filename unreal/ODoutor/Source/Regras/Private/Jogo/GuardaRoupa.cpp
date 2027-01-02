// Escrito por ferramentas/gd_para_cpp.py a partir de regras/guarda_roupa.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/GuardaRoupa.h"

#include "Jogo/Dupla.h"
#include "Jogo/Estado.h"

namespace doutor {

// O baú do Bento: o que existe para vestir e o que ele já viveu para ganhar cada peça.
// Roupa do baú não muda conta nenhuma do jogo. Só o pijama muda, e ele não mora no baú: veja regras/estado.gd. Os nomes e os textos estão em textos/guarda_roupa.json.

// Com estas o jogo começa: a aparência que Bento tem na abertura.
Var GuardaRoupa::NO_COMECO;
// Uma regra vazia vale desde o primeiro dia. "marcas" pede uma delas, e não todas.
Var GuardaRoupa::PECAS;
// O vestido é dela, e a barba é dele. O resto do baú serve para os dois.
Var GuardaRoupa::SO_DELA;
Var GuardaRoupa::SO_DELE;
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
			{"fraque", Var::dicio({{"item", "fraque"_t}})},
			{"gibao_de_veado", Var::dicio({{"item", "gibao_de_veado"_t}})},
			{"vestido", Var::dicio({})}
		})},
		{"chapeu", Var::dicio({
			{"preto", Var::dicio({})},
			{"sem_chapeu", Var::dicio({})},
			{"coco", Var::dicio({{"marcas", Var::lista({"bode_verdade"_t})}})},
			{"palha", Var::dicio({{"marcas", Var::lista({"retirantes_acolhidos"_t})}})},
			{"couro", Var::dicio({{"marcas", Var::lista({"damiao_vive"_t, "damiao_calou"_t})}})},
			{"cartola", Var::dicio({{"item", "cartola"_t}})},
			{"panama", Var::dicio({{"item", "panama"_t}})},
			{"boina", Var::dicio({{"item", "boina"_t}})},
			{"cascavel", Var::dicio({{"item", "chapeu_de_couro"_t}})}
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
			{"chita", Var::dicio({{"item", "lenco_de_chita"_t}})},
			{"dente", Var::dicio({{"item", "dente_no_cordao"_t}})}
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
			{"grisalho", Var::dicio({{"ano", 1885}})},
			{"rabo", Var::dicio({})},
			{"coque", Var::dicio({})},
			{"comprido", Var::dicio({})}
		})}
	});
	SO_DELA = Var::lista({"vestido"_t});
	SO_DELE = Var::lista({"barba"_t});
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

// Os lugares do corpo que quem está jogando pode mudar.
Var GuardaRoupa::lugares(Var partida) {
	return PECAS.keys().filter(funcao([=](Tex lugar) -> Var { return !(partida.chama("e_ela", {}) && SO_DELE.contem(lugar)); }));
}

// Tudo o que existe para aquele lugar do corpo, já ganho ou não.
Var GuardaRoupa::pecas_de(Tex lugar, Var partida) {
	return PECAS.at(lugar).keys().filter(funcao([=](Tex peca) -> Var { return partida.chama("e_ela", {}) || !SO_DELA.contem(peca); }));
}

// O que já dá para vestir naquele lugar do corpo.
Var GuardaRoupa::no_bau(Tex lugar, Var partida) {
	return pecas_de(lugar, partida).filter(funcao([=](Tex peca) -> Var { return ganhou(PECAS.at(lugar).at(peca), partida); }));
}

void GuardaRoupa::usar(Tex lugar, Tex peca, Var partida) {
	if (!no_bau(lugar, partida).contem(peca) || partida.at("aparencia").at(lugar) == peca) {
		return;
	}
	partida.at("aparencia")[lugar] = peca;
	partida.at("feito_hoje").append("vestiu_"_t + peca);  // a vila só estranha no dia em que é novidade
}

// Tira o chapéu e lembra qual era, ou põe de volta o último. Não é roupa nova: a vila não comenta.
void GuardaRoupa::mudar_chapeu(Var partida) {
	if (partida.at("aparencia").at("chapeu") != "sem_chapeu"_t) {
		partida["chapeu_tirado"] = partida.at("aparencia").at("chapeu");
		partida.at("aparencia")["chapeu"] = "sem_chapeu"_t;
	} else {
		// O que foi trocado na feira não volta: fica o preto, que todo baú tem.
		partida.at("aparencia")["chapeu"] = (no_bau("chapeu"_t, partida).contem(partida.at("chapeu_tirado")) ? Var(partida.at("chapeu_tirado")) : Var(NO_COMECO.at("chapeu")));
	}
}

// As peças que chegaram desde a última vez. Cada uma é anunciada uma vez só.
Var GuardaRoupa::novas(Var partida) {
	Fixo chegaram = Var::lista({});
	for (Tex lugar : cada(lugares(partida))) {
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
	return EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return vestido(o1, o2, o3); }, Dupla::corpo_de_agora(partida), partida.chama("e_ela", {}), partida.chama("meu_nome", {})}.valor();
}

// O mesmo, para quem ficou esperando.
Var GuardaRoupa::no_corpo_do_outro(Var partida) {
	return EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return vestido(o1, o2, o3); }, partida.at("dupla").at("outro"), !partida.chama("e_ela", {}), Dupla::nome_de(1 - partida.at("dupla").at("agora"), partida.at("dupla"))}.valor();
}

// A roupa escolhida, sem o pijama: é com ela que se entra numa cena da história.
Var GuardaRoupa::de_rua(Var partida) {
	return partida.at("aparencia").merged(Var::dicio({{"ela", partida.chama("e_ela", {})}, {"letra", partida.chama("meu_nome", {}).left(1).to_upper()}}));
}

// "letra" é a que Cravina borda no lenço.
Var GuardaRoupa::vestido(Var de_quem, Bol ela, Tex nome) {
	Var corpo = de_quem.at("aparencia").merged(Var::dicio({{"ela", ela}, {"letra", nome.left(1).to_upper()}}));
	if (de_quem.at("de_pijama")) {
		corpo.merge(Var::dicio({{"roupa", "pijama"_t}, {"chapeu", "touca"_t}, {"pescoco", "sem_pescoco"_t}, {"lembranca", "sem_lembranca"_t}}), true);
	}
	corpo["barba_por_fazer"] = Estado::passou(de_quem.at("asseio"), "barba"_t);
	corpo["cabelo_grande"] = Estado::passou(de_quem.at("asseio"), "cabelo"_t);
	return corpo;
}

Var GuardaRoupa::para_a_cena(Var aparencia, Tex cena) {
	return (CENAS_DO_PALETO.contem(cena) ? Var(aparencia.merged(Var::dicio({{"roupa", "anselmo"_t}}), true)) : Var(aparencia));
}

static const Classe::Registro registro_GuardaRoupa("guarda_roupa", {
	{"ganhou", [](const Args& a) -> Var { return Var(GuardaRoupa::ganhou(a[0], a[1])); }},
	{"lugares", [](const Args& a) -> Var { return Var(GuardaRoupa::lugares(a[0])); }},
	{"pecas_de", [](const Args& a) -> Var { return Var(GuardaRoupa::pecas_de(a[0], a[1])); }},
	{"no_bau", [](const Args& a) -> Var { return Var(GuardaRoupa::no_bau(a[0], a[1])); }},
	{"usar", [](const Args& a) -> Var { return (GuardaRoupa::usar(a[0], a[1], a[2]), Var()); }},
	{"mudar_chapeu", [](const Args& a) -> Var { return (GuardaRoupa::mudar_chapeu(a[0]), Var()); }},
	{"novas", [](const Args& a) -> Var { return Var(GuardaRoupa::novas(a[0])); }},
	{"no_corpo", [](const Args& a) -> Var { return Var(GuardaRoupa::no_corpo(a[0])); }},
	{"no_corpo_do_outro", [](const Args& a) -> Var { return Var(GuardaRoupa::no_corpo_do_outro(a[0])); }},
	{"de_rua", [](const Args& a) -> Var { return Var(GuardaRoupa::de_rua(a[0])); }},
	{"vestido", [](const Args& a) -> Var { return Var(GuardaRoupa::vestido(a[0], a[1], a[2])); }},
	{"para_a_cena", [](const Args& a) -> Var { return Var(GuardaRoupa::para_a_cena(a[0], a[1])); }},
}, &GuardaRoupa::preparar);

}  // namespace doutor
