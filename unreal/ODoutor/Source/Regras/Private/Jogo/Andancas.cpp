// Escrito por ferramentas/gd_para_cpp.py a partir de regras/andancas.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Andancas.h"


namespace doutor {

// As andanças: o que há para fazer longe das missões. Cinco lugares para explorar, com achados em cada um,
// doze folhas de um cordel que o vento espalhou e doze bichos do mato para desenhar no caderno.
// Aqui só há posições e contas. Os textos estão em textos/andancas.json, e quem constrói é vila/andancas.gd.

// "raio" é o espaço que o mato deixa livre, em metros. "cidade" é a parte do mapa em que o lugar fica.
Var Andancas::LUGARES;
// --- A gruta por dentro ------------------------------------------------------
// Cada letra é um quadrado de 3 metros: "#" é pedra, "." é caminho e "E" é a entrada.
// V, R, M, O e C são o que há para ver: os veados, a roda, a mão, a arca do holandês e o dente.
Var Andancas::GRUTA;
Var Andancas::QUADRADO;
Var Andancas::LADOS;
// os quatro vizinhos
// O canto da gruta, fora do mapa da vila, como as salas das casas: em x maior que 60 já é "dentro".
Var Andancas::CANTO;
// Quantos quadrados há da entrada até lá, pelo caminho mais curto. É a busca em largura: visita primeiro todos
// os vizinhos, depois os vizinhos deles, como a água que se espalha. Devolve -1 se não há caminho.
// --- Os achados --------------------------------------------------------------
// O que se examina em cada lugar. Os de dentro da gruta apontam para a letra do desenho de cima.
Var Andancas::ACHADOS;
// As folhas do cordel, na ordem dos versos. Estão espalhadas do começo ao fim do mapa.
Var Andancas::FOLHAS;
// Os bichos do mato que valem um desenho. Os de terreiro todo mundo já viu.
Var Andancas::BICHOS;
Var Andancas::ALCANCE_DO_LAPIS;
// metros: dá para desenhar sem espantar
Var Andancas::TRACO;
// segundos parado, olhando
// --- O que fica guardado -----------------------------------------------------
Var Andancas::COLECOES;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Andancas::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LUGARES = Var::dicio({
		{"gruta", Var::dicio({{"centro", Var::vector3(-25.5, 0, -38.5)}, {"raio", 5.5}, {"cidade", 0}})},
		{"casa_de_farinha", Var::dicio({{"centro", Var::vector3(19, 0, 37.5)}, {"raio", 5.0}, {"cidade", 0}})},
		{"engenho_velho", Var::dicio({{"centro", Var::vector3(-44, 0, 74)}, {"raio", 11.0}, {"cidade", 1}})},
		{"mirante", Var::dicio({{"centro", Var::vector3(40, 0, 248)}, {"raio", 8.0}, {"cidade", 2}})},
		{"navio", Var::dicio({{"centro", Var::vector3(28, 0, 607)}, {"raio", 6.5}, {"cidade", 4}})}
	});
	GRUTA = Var::lista({
		"###########"_t,
		"#V..#O..#R#"_t,
		"#.#.#.#.#.#"_t,
		"#.#...#...#"_t,
		"#.#####.###"_t,
		"#...#.....#"_t,
		"###.#.###.#"_t,
		"#C..E.#M..#"_t,
		"###########"_t
	});
	QUADRADO = 3.0;
	LADOS = Var::lista({Var::vector2i(0, -1), Var::vector2i(0, 1), Var::vector2i(-1, 0), Var::vector2i(1, 0)});
	CANTO = Var::vector3(94, 0, -88);
	ACHADOS = Var::dicio({
		{"veados", Var::dicio({{"lugar", "gruta"_t}, {"letra", "V"_t}})},
		{"roda", Var::dicio({{"lugar", "gruta"_t}, {"letra", "R"_t}})},
		{"mao", Var::dicio({{"lugar", "gruta"_t}, {"letra", "M"_t}})},
		{"dente", Var::dicio({{"lugar", "gruta"_t}, {"letra", "C"_t}})},
		{"arca", Var::dicio({{"lugar", "gruta"_t}, {"letra", "O"_t}})},
		{"roda_de_ralar", Var::dicio({{"lugar", "casa_de_farinha"_t}, {"onde", Var::vector3(16.9, 0, 36.6)}})},
		{"cocho", Var::dicio({{"lugar", "casa_de_farinha"_t}, {"onde", Var::vector3(19.0, 0, 38.6)}})},
		{"forno", Var::dicio({{"lugar", "casa_de_farinha"_t}, {"onde", Var::vector3(21.3, 0, 37.0)}})},
		{"moenda", Var::dicio({{"lugar", "engenho_velho"_t}, {"onde", Var::vector3(-44.5, 0, 72.0)}})},
		{"bueiro", Var::dicio({{"lugar", "engenho_velho"_t}, {"onde", Var::vector3(-50.5, 0, 77.5)}})},
		{"formas", Var::dicio({{"lugar", "engenho_velho"_t}, {"onde", Var::vector3(-37.8, 0, 78.0)}})},
		{"vista", Var::dicio({{"lugar", "mirante"_t}, {"onde", Var::vector3(36.6, 0, 250.6)}})},
		{"marco", Var::dicio({{"lugar", "mirante"_t}, {"onde", Var::vector3(43.8, 0, 244.6)}})},
		{"ex_votos", Var::dicio({{"lugar", "mirante"_t}, {"onde", Var::vector3(37.0, 0, 242.0)}})},
		{"casco", Var::dicio({{"lugar", "navio"_t}, {"onde", Var::vector3(25.2, 0, 605.4)}})},
		{"porao", Var::dicio({{"lugar", "navio"_t}, {"onde", Var::vector3(28.6, 0, 603.8)}})},
		{"figura", Var::dicio({{"lugar", "navio"_t}, {"onde", Var::vector3(32.8, 0, 605.6)}})}
	});
	FOLHAS = Var::lista({
		Var::vector3(-9.5, 0, -3.5),
		Var::vector3(-46, 0, -17),
		Var::vector3(50, 0, -30),
		Var::vector3(11, 0, 22),
		Var::vector3(-53, 0, 16),
		Var::vector3(24, 0, 72),
		Var::vector3(-34, 0, 112),
		Var::vector3(28, 0, 175),
		Var::vector3(-48, 0, 225),
		Var::vector3(-46, 0, 345),
		Var::vector3(33, 0, 392),
		Var::vector3(-30, 0, 596)
	});
	BICHOS = Var::lista({
		"calango"_t,
		"asa_branca"_t,
		"urubu"_t,
		"caititu"_t,
		"teiu"_t,
		"raposa"_t,
		"tatu"_t,
		"cobra"_t,
		"jacare"_t,
		"veado"_t,
		"onca"_t,
		"pintada"_t
	});
	ALCANCE_DO_LAPIS = 9.0;
	TRACO = 3.0;
	COLECOES = Var::lista({"lugares"_t, "achados"_t, "folhas"_t, "desenhos"_t});
}

Var Andancas::casa_da_gruta(Tex letra) {
	for (Var linha : cada(GRUTA.size())) {
		Fixo coluna = GRUTA.at(linha).find(letra);
		if (coluna >= 0) {
			return Var::vector2i(coluna, linha);
		}
	}
	return Var::vector2i(-1, -1);
}

Var Andancas::na_gruta(Var casa) {
	return CANTO + Var::vector3((casa.at("x") + 0.5) * QUADRADO, 0, (casa.at("y") + 0.5) * QUADRADO);
}

Bol Andancas::e_pedra(Var casa) {
	if (casa.at("y") < 0 || casa.at("y") >= GRUTA.size() || casa.at("x") < 0 || casa.at("x") >= GRUTA.at(0).length()) {
		return true;
	}
	return GRUTA.at(casa.at("y")).at(casa.at("x")) == "#"_t;
}

Int Andancas::passos_ate(Tex letra) {
	Fixo destino = casa_da_gruta(letra);
	Var fila = Var::lista({casa_da_gruta("E"_t)});
	Fixo longe = Var::dicio({{fila.at(0), 0}});
	while (!fila.is_empty()) {
		Var aqui = fila.pop_front();
		if (aqui == destino) {
			return longe.at(aqui);
		}
		for (Var lado : cada(LADOS)) {
			if (!e_pedra(aqui + lado) && !longe.has(aqui + lado)) {
				longe[aqui + lado] = longe.at(aqui) + 1;
				fila.append(aqui + lado);
			}
		}
	}
	return -1;
}

Var Andancas::onde(Tex achado) {
	Var ficha = ACHADOS.at(achado);
	return (ficha.has("letra"_t) ? Var(na_gruta(casa_da_gruta(ficha.at("letra")))) : Var(ficha.at("onde")));
}

Var Andancas::achados_de(Tex lugar) {
	return ACHADOS.keys().filter(funcao([=](Tex id) -> Var { return ACHADOS.at(id).at("lugar") == lugar; }));
}

Var Andancas::nova() {
	return Var::dicio({{"lugares", Var::lista({})}, {"achados", Var::lista({})}, {"folhas", Var::lista({})}, {"desenhos", Var::lista({})}, {"adivinhas", Var::lista({})}});
}

Int Andancas::total(Tex colecao) {
	return Var::dicio({{"lugares", LUGARES.size()}, {"achados", ACHADOS.size()}, {"folhas", FOLHAS.size()}, {"desenhos", BICHOS.size()}}).at(colecao);
}

Int Andancas::quantos(Var partida, Tex colecao) {
	return partida.at("andancas").at(colecao).size();
}

// Guarda o que se achou e dá o prêmio. Devolve o que mudou: {} se já tinha, e "fechou" quando acabou a coleção.
Var Andancas::achar(Var partida, Tex colecao, Var o_que) {
	Var lista = partida.at("andancas").at(colecao);
	if (lista.contem(o_que)) {
		return Var::dicio({});
	}
	lista.append(o_que);
	Fixo premio = Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", 0}});
	if (const Var caso_ = colecao; true) {
		if (caso_ == "lugares"_t) {
			premio["fama"] = 1;
		} else if (caso_ == "achados"_t) {
			if (achados_de(ACHADOS.at(o_que).at("lugar")).all(funcao([=](Tex id) -> Var {
				// Quem examina tudo o que há num lugar tem o que contar na praça.
				return lista.contem(id);
			}))) {
				premio["fama"] = 2;
			}
		} else if (caso_ == "folhas"_t) {
			partida.chama("praticar", {"oratoria"_t, 1});
		} else if (caso_ == "desenhos"_t) {
			partida.chama("praticar", {"animais"_t, 2});
		}
	}
	Bol fechou = lista.size() == total(colecao);
	if (fechou) {
		premio["fama"] += 4;
		premio["honra"] += 3;
	}
	partida.chama("aplicar", {premio});
	premio["fechou"] = fechou;
	return premio;
}

// Uma conta de missão: {"folhas": 6} pede seis folhas; {"achados": ["arca"]} pede aquele achado.
Bol Andancas::tem(Var partida, Var pede) {
	for (Tex colecao : cada(pede)) {
		Bol falta = (pede.at(colecao).e_do_tipo("float") || pede.at(colecao).e_do_tipo("int") ? Var(partida.at("andancas").at(colecao).size() < Int(pede.at(colecao))) : Var(pede.at(colecao).any(funcao([=](Tex id) -> Var { return !partida.at("andancas").at(colecao).contem(id); }))));
		if (falta) {
			return false;
		}
	}
	return true;
}

Bol Andancas::num_lugar(Var ponto) {
	return LUGARES.values().any(funcao([=](Var lugar) -> Var { return ponto.distance_to(lugar.at("centro")) < lugar.at("raio"); }));
}

// Terreno onde o mato sorteado não é desenhado.
Bol Andancas::ocupa(Var ponto) {
	return num_lugar(ponto) || FOLHAS.any(funcao([=](Var folha) -> Var { return ponto.distance_to(folha) < 1.5; }));
}

static const Classe::Registro registro_Andancas("andancas", {
	{"casa_da_gruta", [](const Args& a) -> Var { return Var(Andancas::casa_da_gruta(a[0])); }},
	{"na_gruta", [](const Args& a) -> Var { return Var(Andancas::na_gruta(a[0])); }},
	{"e_pedra", [](const Args& a) -> Var { return Var(Andancas::e_pedra(a[0])); }},
	{"passos_ate", [](const Args& a) -> Var { return Var(Andancas::passos_ate(a[0])); }},
	{"onde", [](const Args& a) -> Var { return Var(Andancas::onde(a[0])); }},
	{"achados_de", [](const Args& a) -> Var { return Var(Andancas::achados_de(a[0])); }},
	{"nova", [](const Args& a) -> Var { return Var(Andancas::nova()); }},
	{"total", [](const Args& a) -> Var { return Var(Andancas::total(a[0])); }},
	{"quantos", [](const Args& a) -> Var { return Var(Andancas::quantos(a[0], a[1])); }},
	{"achar", [](const Args& a) -> Var { return Var(Andancas::achar(a[0], a[1], a[2])); }},
	{"tem", [](const Args& a) -> Var { return Var(Andancas::tem(a[0], a[1])); }},
	{"num_lugar", [](const Args& a) -> Var { return Var(Andancas::num_lugar(a[0])); }},
	{"ocupa", [](const Args& a) -> Var { return Var(Andancas::ocupa(a[0])); }},
}, &Andancas::preparar);

}  // namespace doutor
