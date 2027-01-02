// Escrito por ferramentas/gd_para_cpp.py a partir de vila/jeitos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Jeitos.h"

#include "Jogo/Corpo.h"

namespace doutor {

// A linguagem do corpo de cada um: como fica parado, que cacoete tem, como mexe as mãos ao falar.
// Os gestos são escritos como lugares para a mão ("na cintura", "no queixo"), e a conta do cotovelo sai sozinha.
// Assim a mão do gordo pousa na cintura do gordo, e a do magro na do magro.

Var Jeitos::BRACO;
// do ombro ao cotovelo, em metros do boneco comum
Var Jeitos::ANTEBRACO;
// do cotovelo à palma da mão
Var Jeitos::PARTES;
Var Jeitos::FALAS;
// A cinemática inversa de dois ossos. Ombro, cotovelo e mão formam um triângulo: dois lados são os ossos, e o
// terceiro é a distância até o alvo. A lei dos cossenos dá os ângulos; "polo" diz para que lado o cotovelo sai.
// Devolve o giro do ombro (três ângulos) e o do cotovelo (um), em radianos. Serve para o braço esquerdo.
// O corpo desta pessoa, no que interessa às mãos: as medidas saem de vila/corpo.gd.
// Onde vai a mão, e para onde aponta o cotovelo. Tudo a partir da cintura, com x para fora do corpo.
// Os da doença.
// Os da fala: a mão solta na frente do corpo.
// As duas mãos de cada jeito de ficar parado: a esquerda e a direita. Vazio é o braço solto.
Var Jeitos::PARADO;
// As duas mãos de quem está doente. A chave é o campo "mao" de regras/quadro.gd.
Var Jeitos::DOENTE;
// O barulho de cada tique, para quem o tem.
Var Jeitos::SONS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Jeitos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	BRACO = 0.29;
	ANTEBRACO = 0.285;
	PARTES = Var::lista({"%BracoE"_t, "%BracoD"_t, "%CotoveloE"_t, "%CotoveloD"_t, "%Pescoco"_t});
	FALAS = Var::lista({"explica"_t, "conta"_t, "abre"_t, "peito"_t, "aponta"_t, "corta"_t, "sobe"_t, "pesa"_t, "nega"_t});
	PARADO = Var::dicio({
		{"solto", Var::lista({""_t, ""_t})},
		{"cintura", Var::lista({"cintura"_t, "cintura"_t})},
		{"um_cintura", Var::lista({"cintura"_t, ""_t})},
		{"cruzados", Var::lista({"cruzado_cima"_t, "cruzado_baixo"_t})},
		{"atras", Var::lista({"costas"_t, "costas"_t})},
		{"queixo", Var::lista({"queixo"_t, "apoio"_t})},
		{"cinto", Var::lista({"cinto"_t, "cinto"_t})},
		{"juntas", Var::lista({"juntas"_t, "juntas"_t})},
		{"avental", Var::lista({"avental"_t, "avental"_t})}
	});
	DOENTE = Var::dicio({
		{"abraca", Var::lista({"abraca"_t, "abraca"_t})},
		{"barriga", Var::lista({"barriga"_t, "barriga_alta"_t})},
		{"peito", Var::lista({"peito"_t, ""_t})},
		{"apoia", Var::lista({"por_baixo"_t, "por_baixo"_t})},
		{"garganta", Var::lista({"garganta"_t, ""_t})},
		{"esconde", Var::lista({"costas"_t, "costas"_t})},
		{"cabeca", Var::lista({"tempora"_t, "tempora"_t})},
		{"testa", Var::lista({"testa"_t, ""_t})},
		{"segura", Var::lista({"segura"_t, "ferido"_t})},
		{"estende", Var::lista({""_t, "estendido"_t})},
		{"coxas", Var::lista({"coxa"_t, "coxa"_t})},
		{"cadeiras", Var::lista({"cadeira"_t, "cadeira"_t})}
	});
	SONS = Var::dicio({
		{"tossir", "tosse"_t},
		{"espirrar", "espirro"_t},
		{"solucar", "soluco"_t},
		{"gemer", "gemido"_t},
		{"colica", "gemido"_t},
		{"solucinho", "solucinho"_t},
		{"enjoo", "gemido"_t},
		{"levantar_o_pe", "gemido"_t},
		{"apertar_a_perna", "gemido"_t},
		{"esfregar_a_junta", "gemido"_t}
	});
}

Var Jeitos::alcancar(Var alvo, Var polo) {
	Fixo longe = clampf_(alvo.length(), 0.06, Var(BRACO + ANTEBRACO) * 0.995);
	Fixo rumo = alvo.normalized();
	Fixo fora = (polo - rumo * polo.dot(rumo)).normalized();
	Fixo no_ombro = acos_(clampf_((BRACO * BRACO + longe * longe - ANTEBRACO * ANTEBRACO) / (2.0 * BRACO * longe), -1.0, 1.0));
	Fixo no_cotovelo = acos_(clampf_((BRACO * BRACO + ANTEBRACO * ANTEBRACO - longe * longe) / (2.0 * BRACO * ANTEBRACO), -1.0, 1.0));
	Fixo osso = rumo * cos_(no_ombro) + fora * sin_(no_ombro);
	Fixo dobra = (rumo - osso * rumo.dot(osso)).normalized();
	return Var::lista({novo<Basis>((-osso).cross(dobra), -osso, dobra).chama("get_euler", {}), no_cotovelo - PI_});
}

Var Jeitos::medidas(Var f) {
	Var cintura = Corpo::anel(f, 0.08);
	Var peito = Corpo::anel(f, 0.32);
	Flu cabeca = f.get("cabeca"_t, 1.0) * Corpo::proporcao + 0.24 * f.at("crianca");
	return Var::dicio({{"ombro", Var::vector3(Corpo::largura(f, 0.45) + 0.012, 0.52, 0)}, {"lado", cintura.at(1)}, {"frente", cintura.at(2) + cintura.at(3)}, {"costas", cintura.at(2) - cintura.at(3)}, {"peito", peito.at(2) + peito.at(3)}, {"cabeca", cabeca}});
}

Var Jeitos::lugar(Tex qual, Var c) {
	Flu h = c.at("cabeca");
	if (const Var caso_ = qual; true) {
		if (caso_ == "cintura"_t) {
			return Var::lista({Var::vector3(c.at("lado") + 0.025, 0.09, 0.03), Var::vector3(1, 0.1, -0.5)});
		} else if (caso_ == "cinto"_t) {
			return Var::lista({Var::vector3(c.at("lado") * 0.62, 0.03, Var(c.at("frente") * 0.82) + 0.03), Var::vector3(1, 0, -0.5)});
		} else if (caso_ == "cruzado_cima"_t) {
			return Var::lista({Var::vector3(-0.13, 0.31, c.at("peito") + 0.075), Var::vector3(0.8, -1, 0.1)});
		} else if (caso_ == "cruzado_baixo"_t) {
			return Var::lista({Var::vector3(-0.11, 0.25, c.at("peito") + 0.05), Var::vector3(0.8, -1, 0.1)});
		} else if (caso_ == "costas"_t) {
			return Var::lista({Var::vector3(0.04, 0.02, Var(-c.at("costas")) - 0.05), Var::vector3(1, 0.1, -0.3)});
		} else if (caso_ == "juntas"_t) {
			return Var::lista({Var::vector3(0.022, 0.08, maxf_(c.at("frente"), c.at("peito")) + 0.05), Var::vector3(1, -0.2, -0.3)});
		} else if (caso_ == "avental"_t) {
			return Var::lista({Var::vector3(0.1, -0.02, c.at("frente") + 0.05), Var::vector3(1, 0, -0.5)});
		} else if (caso_ == "queixo"_t) {
			return Var::lista({Var::vector3(-0.03, 0.62 + 0.0 * h, Var(0.17 * h) + 0.02), Var::vector3(0.5, -1, 0.2)});
		} else if (caso_ == "apoio"_t) {
			return Var::lista({Var::vector3(-0.13, 0.24, c.at("peito") + 0.06), Var::vector3(1, -0.6, 0)});
		} else if (caso_ == "alto_da_cabeca"_t) {
			return Var::lista({Var::vector3(0.1 * h, 0.62 + 0.33 * h, -0.04), Var::vector3(1, 0.2, 0.2)});
		} else if (caso_ == "aba"_t) {
			return Var::lista({Var::vector3(0.22 * h, 0.62 + 0.28 * h, 0.13 * h), Var::vector3(1, -0.4, 0)});
		} else if (caso_ == "testa"_t) {
			return Var::lista({Var::vector3(0.0, 0.62 + 0.25 * h, 0.19 * h), Var::vector3(1, -0.3, 0.2)});
		} else if (caso_ == "barba"_t) {
			return Var::lista({Var::vector3(0.01, 0.62 + 0.02 * h, 0.17 * h), Var::vector3(0.7, -1, 0)});
		} else if (caso_ == "peito"_t) {
			return Var::lista({Var::vector3(-0.05, 0.38, c.at("peito") + 0.045), Var::vector3(1, -0.7, 0)});
		} else if (caso_ == "ombro_de_la"_t) {
			return Var::lista({Var::vector3(Var(-c.at("ombro").at("x")) * 0.8, 0.48, 0.13), Var::vector3(0.6, -1, 0.3)});
		} else if (caso_ == "ombro_de_ca"_t) {
			return Var::lista({Var::vector3(c.at("ombro").at("x") * 0.7, 0.47, 0.13), Var::vector3(1, -0.8, -0.3)});
		} else if (caso_ == "abraca"_t) {
			return Var::lista({Var::vector3(-0.15, 0.36, c.at("peito") + 0.05), Var::vector3(0.9, -1, 0.1)});
		} else if (caso_ == "barriga"_t) {
			return Var::lista({Var::vector3(0.0, 0.14, c.at("frente") + 0.035), Var::vector3(1, -0.2, -0.3)});
		} else if (caso_ == "barriga_alta"_t) {
			return Var::lista({Var::vector3(0.01, 0.2, c.at("frente") + 0.045), Var::vector3(1, -0.2, -0.3)});
		} else if (caso_ == "por_baixo"_t) {
			return Var::lista({Var::vector3(0.07, -0.01, Var(c.at("frente") * 0.9) + 0.03), Var::vector3(1, 0, -0.4)});
		} else if (caso_ == "garganta"_t) {
			return Var::lista({Var::vector3(0.0, 0.6, 0.12), Var::vector3(0.9, -1, 0.1)});
		} else if (caso_ == "tempora"_t) {
			return Var::lista({Var::vector3(0.17 * h, 0.62 + 0.22 * h, 0.06), Var::vector3(1, -0.3, 0.3)});
		} else if (caso_ == "boca"_t) {
			return Var::lista({Var::vector3(0.0, 0.62 + 0.09 * h, 0.2 * h), Var::vector3(0.9, -1, 0.1)});
		} else if (caso_ == "olhos"_t) {
			return Var::lista({Var::vector3(0.03, 0.62 + 0.19 * h, 0.19 * h), Var::vector3(1, -0.7, 0.1)});
		} else if (caso_ == "ouvido"_t) {
			return Var::lista({Var::vector3(0.2 * h, 0.62 + 0.16 * h, 0.02), Var::vector3(1, -0.5, 0.2)});
		} else if (caso_ == "coxa"_t) {
			return Var::lista({Var::vector3(0.1, -0.16, c.at("frente") + 0.07), Var::vector3(0.8, 0.5, -0.5)});
		} else if (caso_ == "cadeira"_t) {
			return Var::lista({Var::vector3(0.1, 0.04, Var(-c.at("costas")) - 0.03), Var::vector3(1, 0.2, -0.2)});
		} else if (caso_ == "ferido"_t) {
			return Var::lista({Var::vector3(0.02, 0.2, c.at("peito") + 0.1), Var::vector3(1, -0.6, -0.2)});
		} else if (caso_ == "segura"_t) {
			return Var::lista({Var::vector3(-0.06, 0.22, c.at("peito") + 0.14), Var::vector3(0.9, -0.8, -0.1)});
		} else if (caso_ == "estendido"_t) {
			return Var::lista({Var::vector3(0.12, 0.22, c.at("peito") + 0.34), Var::vector3(0.6, -1, -0.1)});
		} else if (caso_ == "explica"_t) {
			return Var::lista({Var::vector3(0.16, 0.27, c.at("peito") + 0.26), Var::vector3(0.7, -1, -0.3)});
		} else if (caso_ == "conta"_t) {
			return Var::lista({Var::vector3(0.06, 0.36, c.at("peito") + 0.2), Var::vector3(0.8, -1, -0.2)});
		} else if (caso_ == "abre"_t) {
			return Var::lista({Var::vector3(0.42, 0.24, c.at("peito") + 0.16), Var::vector3(0.2, -1, -0.4)});
		} else if (caso_ == "aponta"_t) {
			return Var::lista({Var::vector3(0.18, 0.42, c.at("peito") + 0.38), Var::vector3(0.6, -1, 0)});
		} else if (caso_ == "corta"_t) {
			return Var::lista({Var::vector3(0.1, 0.16, c.at("peito") + 0.25), Var::vector3(0.9, -0.7, -0.4)});
		} else if (caso_ == "sobe"_t) {
			return Var::lista({Var::vector3(0.28, 0.62, c.at("peito") + 0.18), Var::vector3(0.7, -1, 0)});
		} else if (caso_ == "pesa"_t) {
			return Var::lista({Var::vector3(0.26, 0.14, c.at("peito") + 0.22), Var::vector3(0.3, -1, -0.5)});
		} else if (caso_ == "nega"_t) {
			return Var::lista({Var::vector3(0.3, 0.4, c.at("peito") + 0.2), Var::vector3(0.8, -0.8, -0.2)});
		}
	}
	return Var::lista({});
}

Var Jeitos::giros(Tex qual, Var c, Var desvio) {
	Fixo onde = lugar(qual, c);
	return (onde ? Var(alcancar(onde.at(0) + desvio - c.at("ombro"), onde.at(1))) : Var(Var::lista({})));
}

// --- A cada quadro -----------------------------------------------------------
// O que a doença faz o corpo fazer, mesmo sem ele querer. "tronco" soma à inclinação das costas.
Var Jeitos::doer(Var c, Tex qual, Flu vez) {
	if (const Var caso_ = qual; true) {
		if (caso_ == "tossir"_t) {  // três tossidas, cada uma dobra o corpo
			Fixo bate = pow_(maxf_(0.0, sin_(vez * 9.0)), 3.0);
			return Var::dicio({{0, giros("boca"_t, c)}, {"cabeca", Var::vector3(0.1 + 0.28 * bate, 0, 0)}, {"tronco", Var::vector3(0.1 + 0.2 * bate, 0, 0)}});
		} else if (caso_ == "espirrar"_t) {  // enche o peito, para, e vai tudo de uma vez
			Fixo t = clampf_(vez / 1.5, 0.0, 1.0);
			Fixo foi = smoothstep_(1.5, 1.58, vez) * smoothstep_(2.3, 1.8, vez);
			return Var::dicio({{0, giros("boca"_t, c, Var::vector3(0, 0.02, 0.03 * (1.0 - foi)))}, {"cabeca", Var::vector3(-0.42 * t * (1.0 - foi) + 0.5 * foi, 0, 0)}, {"tronco", Var::vector3(-0.1 * t * (1.0 - foi) + 0.34 * foi, 0, 0)}});
		} else if (caso_ == "calafrio"_t) {
			Fixo bate = sin_(vez * 46.0);
			return Var::dicio({{0, giros("abraca"_t, c)}, {1, giros("abraca"_t, c, Var::vector3(0, -0.05, -0.02))}, {"cabeca", Var::vector3(0.2, 0.05 * bate, 0)}, {"tronco", Var::vector3(0.14, 0.02 * bate, 0.022 * bate)}});
		} else if (caso_ == "colica"_t) {
			return Var::dicio({{0, giros("barriga"_t, c)}, {1, giros("barriga_alta"_t, c)}, {"cabeca", Var::vector3(0.32, 0, 0.05 * sin_(vez * 7.0))}, {"tronco", Var::vector3(0.42, 0, 0)}});
		} else if (caso_ == "boca"_t) {
			return Var::dicio({{0, giros("boca"_t, c, Var::vector3(0.05, -0.02, -0.01))}, {"cabeca", Var::vector3(0.16, 0, 0.12)}});
		} else if (caso_ == "ofegar"_t) {
			Fixo ar = sin_(vez * 7.5);
			return Var::dicio({{"cabeca", Var::vector3(-0.2 + 0.05 * ar, 0, 0)}, {"tronco", Var::vector3(0.05 * ar, 0, 0)}});
		} else if (caso_ == "cambalear"_t) {
			return Var::dicio({{"cabeca", Var::vector3(0.1, 0, -0.12 * sin_(vez * 2.4))}, {"tronco", Var::vector3(0.06 * sin_(vez * 1.7), 0, 0.16 * sin_(vez * 2.4))}});
		} else if (caso_ == "desviar"_t) {
			return Var::dicio({{"cabeca", Var::vector3(0.2, 0.95, 0)}, {"tronco", Var::vector3(0.04, 0.25, 0)}});
		} else if (caso_ == "engolir"_t) {
			return Var::dicio({{0, giros("garganta"_t, c)}, {"cabeca", Var::vector3(-0.3 + 0.35 * smoothstep_(0.9, 1.5, vez), 0, 0)}});
		} else if (caso_ == "solucar"_t) {
			Fixo bate = maxf_(0.0, sin_(vez * 13.0));
			return Var::dicio({{0, giros("olhos"_t, c)}, {1, giros("olhos"_t, c)}, {"cabeca", Var::vector3(0.36, 0, 0)}, {"tronco", Var::vector3(0.14 - 0.06 * bate, 0, 0)}});
		} else if (caso_ == "sobressalto"_t) {
			Fixo foi = smoothstep_(0.2, 0.3, vez);
			return Var::dicio({{0, giros("peito"_t, c)}, {"cabeca", Var::vector3(-0.1, 1.0 * foi * cos_(maxf_(0.0, vez - 1.2) * 4.0), 0)}, {"tronco", Var::vector3(-0.12 * foi, 0.3 * foi, 0)}});
		} else if (caso_ == "bocejar"_t) {
			return Var::dicio({{0, giros("boca"_t, c, Var::vector3(0, 0, 0.03))}, {"cabeca", Var::vector3(-0.3, 0, 0.08)}, {"tronco", Var::vector3(-0.08, 0, 0)}});
		} else if (caso_ == "escutar"_t) {
			return Var::dicio({{0, giros("ouvido"_t, c)}, {"cabeca", Var::vector3(0.05, 0.5 * signf_(sin_(vez * 2.2)), 0.3)}});
		} else if (caso_ == "delirar"_t) {
			return Var::dicio({{1, giros("aponta"_t, c, Var::vector3(0.1 * sin_(vez * 5.0), 0.05 * cos_(vez * 4.0), 0))}, {"cabeca", Var::vector3(-0.15, 0.6 * sin_(vez * 3.1), 0.1)}, {"tronco", Var::vector3(0, 0.15 * sin_(vez * 3.1), 0.06)}});
		} else if (caso_ == "solucinho"_t) {
			Fixo bate = pow_(maxf_(0.0, sin_(vez * 4.6)), 14.0);
			return Var::dicio({{"cabeca", Var::vector3(0.1 - 0.3 * bate, 0, 0.1)}, {"tronco", Var::vector3(-0.1 * bate, 0, 0.08 * sin_(vez * 2.0))}});
		} else if (caso_ == "enjoo"_t) {
			return Var::dicio({{0, giros("boca"_t, c)}, {1, giros("barriga"_t, c)}, {"cabeca", Var::vector3(0.42, 0, 0)}, {"tronco", Var::vector3(0.34 + 0.05 * sin_(vez * 8.0), 0, 0)}});
		} else if (caso_ == "gemer"_t) {
			return Var::dicio({{"cabeca", Var::vector3(-0.3, 0.14 * sin_(vez * 6.0), 0.1)}, {"tronco", Var::vector3(0.1, 0, 0)}});
		} else if (caso_ == "levantar_o_pe"_t) {
			return Var::dicio({{"cabeca", Var::vector3(0.3, 0.12, 0)}, {"tronco", Var::vector3(0.06, 0, 0.13 + 0.02 * sin_(vez * 9.0))}});
		} else if (caso_ == "apertar_a_perna"_t) {
			return Var::dicio({{0, giros("coxa"_t, c, Var::vector3(0, -0.04, 0))}, {1, giros("coxa"_t, c, Var::vector3(0, -0.04, 0))}, {"cabeca", Var::vector3(0.3, 0, 0)}, {"tronco", Var::vector3(0.4 + 0.03 * sin_(vez * 5.0), 0, 0)}});
		} else if (caso_ == "esfregar_a_junta"_t) {
			Fixo vai = 0.035 * sin_(vez * 7.0);
			return Var::dicio({{0, giros("segura"_t, c, Var::vector3(0, vai, 0))}, {1, giros("ferido"_t, c)}, {"cabeca", Var::vector3(0.3, 0.1, 0)}, {"tronco", Var::vector3(0.05, 0, 0)}});
		} else if (caso_ == "soprar"_t) {
			return Var::dicio({{1, giros("estendido"_t, c, Var::vector3(-0.08, 0.14, -0.14))}, {"cabeca", Var::vector3(0.34, -0.12, 0)}, {"tronco", Var::vector3(0.08, 0, 0)}});
		}
	}
	return Var::dicio({});
}

// --- Falar -------------------------------------------------------------------
// Os três gestos que esta pessoa repete quando conversa, e a mão que ela usa. Saem dos traços dela.
Var Jeitos::da_fala(Var t) {
	Var lista = Var::lista({});
	Fixo de = Int(absf_(t.at("boca_larga") * 7919.0));
	for (Var i : cada(3)) {
		lista.append(FALAS.at((de + i * (1 + Int(absf_(t.at("sorriso") * 97.0)) % 4)) % FALAS.size()));
	}
	return lista;
}

static const Classe::Registro registro_Jeitos("jeitos", {
	{"alcancar", [](const Args& a) -> Var { return Var(Jeitos::alcancar(a[0], a[1])); }},
	{"medidas", [](const Args& a) -> Var { return Var(Jeitos::medidas(a[0])); }},
	{"lugar", [](const Args& a) -> Var { return Var(Jeitos::lugar(a[0], a[1])); }},
	{"giros", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Jeitos::giros(a[0], a[1])) : Var(Jeitos::giros(a[0], a[1], a[2])); }},
	{"doer", [](const Args& a) -> Var { return Var(Jeitos::doer(a[0], a[1], a[2])); }},
	{"da_fala", [](const Args& a) -> Var { return Var(Jeitos::da_fala(a[0])); }},
}, &Jeitos::preparar);

}  // namespace doutor
