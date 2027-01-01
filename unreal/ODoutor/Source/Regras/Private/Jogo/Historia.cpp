// Escrito por ferramentas/gd_para_cpp.py a partir de regras/historia.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Historia.h"


namespace doutor {

// Decide qual cena da história vem agora. As cenas estão em textos/historia.json.

// A primeira cena que ainda não aconteceu, se já chegou o dia dela. Só uma por dia.
// Começa a procurar depois da última cena vivida: quem tem uma partida antiga
// não volta a 1878 por causa de uma cena que só entrou no jogo depois.
// algumas só existem num dos caminhos
// A cena que começa assim que esta acaba, sem esperar outro dia.
// "emenda" é a lista das cenas depois das quais ela pode vir.
// A conversa de fim de tarde que alguém quer ter hoje: uma por dia, depois do último doente.
// "depois_de" é a marca que abre a conversa, e "ate" a que fecha, para as que têm prazo.
// A última de Seu João só vem para quem ouviu a verdade dele e virou compadre.
// As respostas que Inácia pode ter anotado no caderno.
// --- A peste -----------------------------------------------------------------
Var Historia::VILA;
// pessoas em Olho d'Água
Var Historia::PASSA_PARA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Historia::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	VILA = 400;
	PASSA_PARA = 3.0;
}

Var Historia::proxima(Var cenas, Var partida) {
	if (!partida.at("historia_ligada") || partida.at("ultima_cena") == partida.at("dia")) {
		return Var::dicio({});
	}
	Fixo cena = primeira(cenas, partida.at("marcas"));
	return (cena && partida.at("dia") >= Int(cena.at("dia")) ? Var(cena) : Var(Var::dicio({})));
}

Var Historia::primeira(Var cenas, Var marcas) {
	Fixo vividas = 0;
	for (Var i : cada(cenas.size())) {
		if (marcas.contem("cena_"_t + Tex(cenas.at(i).at("id")))) {
			vividas = i + 1;
		}
	}
	for (Var cena : cada(cenas.slice(vividas))) {
		if (vale(cena, marcas)) {
			return cena;
		}
	}
	return Var::dicio({});
}

Var Historia::emenda(Var cenas, Var marcas, Tex acabou) {
	Fixo cena = primeira(cenas, marcas);
	return (cena.get("emenda"_t, Var::lista({})).contem(acabou) ? Var(cena) : Var(Var::dicio({})));
}

Var Historia::tarde(Var conversas, Var partida) {
	if (!partida.at("historia_ligada") || partida.chama("tem_paciente", {}) || partida.at("feito_hoje").contem("tarde"_t)) {
		return Var::dicio({});
	}
	for (Var conversa : cada(conversas)) {
		Bol abriu = partida.at("marcas").contem(conversa.at("depois_de"));
		Bol fechou = partida.at("marcas").contem("cena_"_t + Tex(conversa.at("id"))) || partida.at("marcas").contem(conversa.get("ate"_t, ""_t));
		Bol pode = conversa.get("exige"_t, Var::lista({})).all(funcao([=](Tex marca) -> Var { return partida.at("marcas").contem(marca); })) && (!conversa.has("compadre"_t) || partida.chama("tem_afinidade", {conversa.at("compadre"), "compadre"_t}));
		if (abriu && !fechou && pode) {
			return conversa;
		}
	}
	return Var::dicio({});
}

Var Historia::anotadas(Var conversas, Var marcas) {
	Var frases = Var::lista({});
	for (Var conversa : cada(conversas)) {
		for (Var escolha : cada(conversa.at("escolhas"))) {
			if (marcas.contem(escolha.at("marca"))) {
				frases.append(escolha.at("caderno"));
			}
		}
	}
	return frases;
}

// cada doente passa a bexiga para três, se os três puderem pegar
// Se só uma parte da vila pode pegar, cada doente passa para 3 vezes essa parte.
// Para dar menos de um, essa parte tem de ser menor que 1/3. Ou seja: 2/3 protegidos.
Int Historia::precisa_proteger() {
	return ceili_(VILA * (1.0 - 1.0 / PASSA_PARA));
}

Tex Historia::vila_depois(Int protegidos) {
	if (protegidos >= precisa_proteger()) {
		return "peste_salva"_t;
	}
	return (protegidos >= 150 ? Var("peste_ferida"_t) : Var("peste_morta"_t));
}

// Como a vila recebe a verdade. Vale como uma marca, mas muda com a honra e a fama.
Tex Historia::humor(Int honra, Int fama) {
	if (fama >= 85) {
		return "vila_descre"_t;
	}
	if (honra >= 15) {
		return "vila_ri"_t;
	}
	return (honra <= -15 ? Var("vila_pedra"_t) : Var("vila_cala"_t));
}

// Uma fala, uma pessoa ou uma escolha pode depender do que você fez antes.
Bol Historia::vale(Var parte, Var marcas) {
	if (parte.has("se_nao"_t) && marcas.contem(parte.at("se_nao"))) {
		return false;
	}
	return !parte.has("se"_t) || marcas.contem(parte.at("se"));
}

Var Historia::filtrar(Var partes, Var marcas) {
	return partes.filter(funcao([=](Var parte) -> Var { return vale(parte, marcas); }));
}

// Inácia atende como viu você atender a vida inteira. "conta" diz quantas vezes foi cada
// jeito, e "sorte" é um número de 0 a 1: cada jeito ocupa um pedaço do tamanho da conta.
Tex Historia::heranca(Var conta, Flu sorte) {
	Fixo total = 0;
	for (Tex jeito : cada(conta)) {
		total += conta.at(jeito);
	}
	if (total == 0) {
		return "herdou_tratar"_t;
	}
	Fixo resto = sorte * total;
	for (Tex jeito : cada(conta)) {
		resto -= conta.at(jeito);
		if (resto < 0) {
			return "herdou_"_t + jeito;
		}
	}
	return "herdou_tratar"_t;
}

static const Classe::Registro registro_Historia("historia", {
	{"proxima", [](const Args& a) -> Var { return Var(Historia::proxima(a[0], a[1])); }},
	{"primeira", [](const Args& a) -> Var { return Var(Historia::primeira(a[0], a[1])); }},
	{"emenda", [](const Args& a) -> Var { return Var(Historia::emenda(a[0], a[1], a[2])); }},
	{"tarde", [](const Args& a) -> Var { return Var(Historia::tarde(a[0], a[1])); }},
	{"anotadas", [](const Args& a) -> Var { return Var(Historia::anotadas(a[0], a[1])); }},
	{"precisa_proteger", [](const Args& a) -> Var { return Var(Historia::precisa_proteger()); }},
	{"vila_depois", [](const Args& a) -> Var { return Var(Historia::vila_depois(a[0])); }},
	{"humor", [](const Args& a) -> Var { return Var(Historia::humor(a[0], a[1])); }},
	{"vale", [](const Args& a) -> Var { return Var(Historia::vale(a[0], a[1])); }},
	{"filtrar", [](const Args& a) -> Var { return Var(Historia::filtrar(a[0], a[1])); }},
	{"heranca", [](const Args& a) -> Var { return Var(Historia::heranca(a[0], a[1])); }},
}, &Historia::preparar);

}  // namespace doutor
