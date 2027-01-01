// Escrito por ferramentas/gd_para_cpp.py a partir de regras/casa.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Casa.h"


namespace doutor {

// A casa e o consultório do doutor: os móveis, a tinta e o papel que diz de quem é a casa.
// Os nomes estão em textos/casa.json. Quem desenha é vila/reforma.gd.

Var Casa::ESCRITURA;
Var Casa::CONFORTO_DO_DONO;
// quem dorme no que é seu dorme melhor
Var Casa::TINTA;
// uma lata pinta uma parte
Var Casa::POR_FAMA;
// pontos de capricho no consultório para cada ponto de fama por manhã
// "pontos": em casa são conforto, e cada um é 1 de vida a mais ao acordar. No consultório são capricho.
// A maca, o biombo e o armário também servem na consulta.
Var Casa::MOVEIS;
// Os cantos livres da casa. Cada um recebe um móvel, então há mais móveis que lugar: é preciso escolher.
Var Casa::CANTOS;
Var Casa::PARTES;
Var Casa::CORES;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Casa::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ESCRITURA = 60;
	CONFORTO_DO_DONO = 5;
	TINTA = 5;
	POR_FAMA = 10;
	MOVEIS = Var::dicio({
		{"piano", Var::dicio({{"onde", "casa"_t}, {"preco", 30}, {"pontos", 6}})},
		{"poltrona", Var::dicio({{"onde", "casa"_t}, {"preco", 18}, {"pontos", 4}})},
		{"comoda", Var::dicio({{"onde", "casa"_t}, {"preco", 16}, {"pontos", 3}})},
		{"estante", Var::dicio({{"onde", "casa"_t}, {"preco", 14}, {"pontos", 3}})},
		{"oratorio", Var::dicio({{"onde", "casa"_t}, {"preco", 12}, {"pontos", 3}})},
		{"filtro", Var::dicio({{"onde", "casa"_t}, {"preco", 8}, {"pontos", 2}})},
		{"vaso", Var::dicio({{"onde", "casa"_t}, {"preco", 5}, {"pontos", 1}})},
		{"maca", Var::dicio({{"onde", "consultorio"_t}, {"preco", 24}, {"pontos", 5}})},
		{"armario", Var::dicio({{"onde", "consultorio"_t}, {"preco", 18}, {"pontos", 4}})},
		{"placa", Var::dicio({{"onde", "consultorio"_t}, {"preco", 14}, {"pontos", 4}})},
		{"biombo", Var::dicio({{"onde", "consultorio"_t}, {"preco", 12}, {"pontos", 3}})},
		{"lavatorio", Var::dicio({{"onde", "consultorio"_t}, {"preco", 10}, {"pontos", 3}})},
		{"jardineira", Var::dicio({{"onde", "consultorio"_t}, {"preco", 5}, {"pontos", 1}})}
	});
	CANTOS = Var::lista({"fundo"_t, "bau"_t, "canto"_t, "porta_esquerda"_t, "porta_direita"_t});
	PARTES = Var::dicio({
		{"dentro", "casa"_t},
		{"fora", "casa"_t},
		{"porta", "casa"_t},
		{"consultorio", "consultorio"_t},
		{"detalhe", "consultorio"_t}
	});
	CORES = Var::dicio({
		{"cal", "efe6d2"_t},
		{"amarelo", "e3c069"_t},
		{"rosa", "d99a96"_t},
		{"azul", "8fb3c4"_t},
		{"verde", "93b08a"_t},
		{"barro", "b5683f"_t},
		{"anil", "2f5f8f"_t},
		{"vinho", "7a2a36"_t},
		{"mata", "2f5a42"_t}
	});
}

Var Casa::nova() {
	return Var::dicio({{"escritura", false}, {"moveis", Var::dicio({})}, {"cores", Var::dicio({})}, {"consultorio", Var::dicio({{"maca", false}, {"biombo", false}, {"armario", false}})}});
}

Bol Casa::e_dono(Var partida) {
	return partida.at("casa").at("escritura");
}

Bol Casa::comprar_escritura(Var partida) {
	if (e_dono(partida) || partida.at("dinheiro") < ESCRITURA) {
		return false;
	}
	partida["dinheiro"] -= ESCRITURA;
	partida.at("casa")["escritura"] = true;
	return true;
}

Bol Casa::tem(Tex movel, Var partida) {
	if (MOVEIS.at(movel).at("onde") == "casa"_t) {
		return partida.at("casa").at("moveis").has(movel);
	}
	return partida.at("casa").at("consultorio").get(movel, false);
}

Bol Casa::comprar(Tex movel, Int preco, Var partida) {
	if (tem(movel, partida) || partida.at("dinheiro") < preco) {
		return false;
	}
	partida["dinheiro"] -= preco;
	receber(movel, partida);
	return true;
}

// Em casa, o móvel novo vai para o primeiro canto vazio. Se não há nenhum, fica guardado: canto "".
void Casa::receber(Tex movel, Var partida) {
	if (MOVEIS.at(movel).at("onde") == "casa"_t) {
		Fixo livres = cantos_livres(partida);
		partida.at("casa").at("moveis")[movel] = (livres ? Var(livres.at(0)) : Var(""_t));
	} else {
		partida.at("casa").at("consultorio")[movel] = true;
	}
}

void Casa::perder(Tex movel, Var partida) {
	if (MOVEIS.at(movel).at("onde") == "casa"_t) {
		partida.at("casa").at("moveis").erase(movel);
	} else {
		partida.at("casa").at("consultorio")[movel] = false;
	}
}

Var Casa::cantos_livres(Var partida) {
	return CANTOS.filter(funcao([=](Tex canto) -> Var { return !partida.at("casa").at("moveis").values().contem(canto); }));
}

// Leva o móvel para o próximo canto vazio. Depois do último ele é guardado, e aí a volta recomeça.
void Casa::mudar_de_canto(Tex movel, Var partida) {
	Tex agora = partida.at("casa").at("moveis").at(movel);
	for (Tex canto : cada(CANTOS.slice(CANTOS.find(agora) + 1))) {
		if (cantos_livres(partida).contem(canto)) {
			partida.at("casa").at("moveis")[movel] = canto;
			return;
		}
	}
	partida.at("casa").at("moveis")[movel] = ""_t;
}

// A casa só se pinta com a escritura na mão. O consultório é seu desde o começo.
Bol Casa::pode_pintar(Tex parte, Var partida) {
	return PARTES.at(parte) == "consultorio"_t || e_dono(partida);
}

Bol Casa::pintar(Tex parte, Tex cor, Var partida) {
	if (!pode_pintar(parte, partida) || partida.at("dinheiro") < TINTA || partida.at("casa").at("cores").get(parte, ""_t) == cor) {
		return false;
	}
	partida["dinheiro"] -= TINTA;
	partida.at("casa").at("cores")[parte] = cor;
	return true;
}

// Móvel guardado não conforta ninguém.
Int Casa::conforto(Var partida) {
	Fixo soma = (e_dono(partida) ? Var(CONFORTO_DO_DONO) : Var(0));
	for (Tex movel : cada(partida.at("casa").at("moveis"))) {
		if (partida.at("casa").at("moveis").at(movel) != ""_t) {
			soma += MOVEIS.at(movel).at("pontos");
		}
	}
	return soma;
}

Int Casa::capricho(Var partida) {
	Fixo soma = 0;
	for (Tex movel : cada(partida.at("casa").at("consultorio"))) {
		if (partida.at("casa").at("consultorio").at(movel)) {
			soma += MOVEIS.at(movel).at("pontos");
		}
	}
	return soma;
}

Int Casa::fama_por_dia(Var partida) {
	return floori_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 / o2; }, capricho(partida), Flu(POR_FAMA)}.valor());
}

static const Classe::Registro registro_Casa("casa", {
	{"nova", [](const Args& a) -> Var { return Var(Casa::nova()); }},
	{"e_dono", [](const Args& a) -> Var { return Var(Casa::e_dono(a[0])); }},
	{"comprar_escritura", [](const Args& a) -> Var { return Var(Casa::comprar_escritura(a[0])); }},
	{"tem", [](const Args& a) -> Var { return Var(Casa::tem(a[0], a[1])); }},
	{"comprar", [](const Args& a) -> Var { return Var(Casa::comprar(a[0], a[1], a[2])); }},
	{"receber", [](const Args& a) -> Var { return (Casa::receber(a[0], a[1]), Var()); }},
	{"perder", [](const Args& a) -> Var { return (Casa::perder(a[0], a[1]), Var()); }},
	{"cantos_livres", [](const Args& a) -> Var { return Var(Casa::cantos_livres(a[0])); }},
	{"mudar_de_canto", [](const Args& a) -> Var { return (Casa::mudar_de_canto(a[0], a[1]), Var()); }},
	{"pode_pintar", [](const Args& a) -> Var { return Var(Casa::pode_pintar(a[0], a[1])); }},
	{"pintar", [](const Args& a) -> Var { return Var(Casa::pintar(a[0], a[1], a[2])); }},
	{"conforto", [](const Args& a) -> Var { return Var(Casa::conforto(a[0])); }},
	{"capricho", [](const Args& a) -> Var { return Var(Casa::capricho(a[0])); }},
	{"fama_por_dia", [](const Args& a) -> Var { return Var(Casa::fama_por_dia(a[0])); }},
}, &Casa::preparar);

}  // namespace doutor
