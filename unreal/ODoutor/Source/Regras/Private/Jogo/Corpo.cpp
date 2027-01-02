// Escrito por ferramentas/gd_para_cpp.py a partir de vila/corpo.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Corpo.h"

#include "Jogo/Malha.h"
#include "Jogo/Rosto.h"

namespace doutor {

// Monta o corpo de cada pessoa a partir das feições: uma lista de medidas e escolhas (textos/aparencias.json).
// As medidas são as do boneco comum: 1,79 m de altura, quadril a 0,82 m, frente para +Z.

Var Corpo::ALTURA;
// metros do boneco comum, sem chapéu
Var Corpo::COURO;
Var Corpo::BRANCO;
Var Corpo::METAL;
Var Corpo::PARTES;
// O que o corpo novo já traz desenhado dentro das peças de cima.
Var Corpo::SOBRAS;
// O tamanho da cabeça em relação ao corpo. No Godot ela é maior que a de verdade, para se ver o rosto num celular.
Var Corpo::proporcao;
Var Corpo::prontas;
// cada corpo é feito uma vez só, mesmo que a pessoa apareça em dez cenas
Var Corpo::tinta_unica;
// Onde ficam as juntas: quem tem ombro largo tem os braços mais longe, e a cabeça de criança é maior.
// Junta a ficha com os traços: o que a ficha não disse vem do traço, e o que ela disse só balança um pouco.
// É aqui que dois homens de 1,70 m e porte 0,98 deixam de ter o mesmo corpo.
// A mesma pele em três lugares: onde o sol bate todo dia, e onde a roupa e o chapéu não deixam.
// A doença por cima da pessoa: o rosto continua sendo o dela, e a cor, o peso e o inchaço são do mal (regras/quadro.gd).
// A palidez tira o vermelho, e não a cor: a pele escura fica cinza, e não branca.
// a testa de quem sofre
// As onze peças de uma pessoa. Null é a peça que ela não tem.
// --- Tronco ------------------------------------------------------------------
// O contorno do corpo: [altura, raio dos lados, raio da frente, quanto vai para a frente].
Var Corpo::DELE;
Var Corpo::DELA;
// O raio do corpo numa altura qualquer: reta entre os dois anéis vizinhos, e depois o porte e a barriga.
// O peso vai mais para a cintura do que para os ombros e o pescoço.
// um morrinho em volta de 13 cm
// O ponto da frente do corpo a "x" metros do meio: é onde se costura um botão.
// O corpo da camisa e o pescoço.
// a camisa molhada no peito
// Mais molhada no meio, e na beira a cor já é a da roupa seca: mancha de suor não tem canto.
// Cada peça de roupa entra na mesma forma do tronco, então enfeitar não custa outro desenho.
// a gola aberta e a carreira de botões
// a camisa, que aparece no meio
// de -1 a 1: a corrente pendurada faz uma curva
// o casaco de couro do vaqueiro, com costura clara
// amarrado no pescoço, com a ponta na frente
// a bolsa atravessada
// o de Seu João: um cordão e um vidro de rolha, sem nada dentro
// a gola larga de renda
// a faixa de pano na cintura
// Uma tira que sobe pela frente e desce pelas costas.
// A faixa atravessada no peito, com ou sem balas.
// --- Saia e pernas -----------------------------------------------------------
// o pé que dói anda descalço, e de calça enrolada
// a calça entra no cano da bota
// o pé incha em volta do dedão, que é a junta que dói
// a perna incha e escurece em volta dos dois furos
// a sandália de couro do sertão
// --- Braços ------------------------------------------------------------------
// A ferida fica no antebraço direito, o lado que a câmera da consulta vê.
// a tala: duas ripas e três amarras
// o sangue desce em fios até a mão
// as bolhas
// a curva onde não devia haver curva, e o inchaço roxo
// A palma e o polegar, que aponta para a frente. Com mais detalhe, os quatro dedos, meio fechados como os de quem descansa.
// --- Cabeça ------------------------------------------------------------------
Var Corpo::MEIO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Corpo::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	Rosto::preparar();
	ALTURA = 1.79;
	COURO = Var::color("5a3a22"_t);
	BRANCO = Var::color("e9e2d0"_t);
	METAL = Var::color("d8b45a"_t);
	PARTES = Var::lista({
		"Peito"_t,
		"Saia"_t,
		"CalcaE"_t,
		"CalcaD"_t,
		"MangaE"_t,
		"MangaD"_t,
		"PunhoE"_t,
		"PunhoD"_t,
		"Cabeca"_t,
		"Nariz"_t,
		"Aba"_t
	});
	SOBRAS = Var::lista({
		"BotaE"_t,
		"BotaD"_t,
		"Cinto"_t,
		"Garganta"_t,
		"OmbroE"_t,
		"OmbroD"_t,
		"MaoE"_t,
		"MaoD"_t,
		"Cabelo"_t,
		"OlhoE"_t,
		"OlhoD"_t,
		"BrancoE"_t,
		"BrancoD"_t,
		"SobrancelhaE"_t,
		"SobrancelhaD"_t,
		"OrelhaE"_t,
		"OrelhaD"_t,
		"Copa"_t,
		"Veu"_t,
		"Gola"_t,
		"Quebrado"_t,
		"Cangaco"_t
	});
	proporcao = 0.88;
	prontas = Var::dicio({});
	DELE = Var::lista({
		Var::lista({0.60, 0.078, 0.074, 0.0}),
		Var::lista({0.575, 0.118, 0.088, 0.0}),
		Var::lista({0.545, 0.162, 0.106, 0.0}),
		Var::lista({0.50, 0.186, 0.124, 0.002}),
		Var::lista({0.43, 0.192, 0.138, 0.006}),
		Var::lista({0.30, 0.184, 0.142, 0.008}),
		Var::lista({0.12, 0.163, 0.128, 0.004}),
		Var::lista({0.0, 0.172, 0.132, 0.0}),
		Var::lista({-0.08, 0.17, 0.132, -0.002})
	});
	DELA = Var::lista({
		Var::lista({0.60, 0.066, 0.064, 0.0}),
		Var::lista({0.575, 0.102, 0.078, 0.0}),
		Var::lista({0.545, 0.14, 0.094, 0.0}),
		Var::lista({0.50, 0.162, 0.112, 0.004}),
		Var::lista({0.43, 0.166, 0.13, 0.012}),
		Var::lista({0.33, 0.158, 0.146, 0.022}),
		Var::lista({0.14, 0.13, 0.112, 0.004}),
		Var::lista({0.0, 0.172, 0.138, -0.002}),
		Var::lista({-0.08, 0.19, 0.152, -0.006})
	});
	MEIO = Rosto::MEIO;
}

Var Corpo::juntas(Var f) {
	return Var::dicio({{"ombro", largura(f, 0.45) + 0.004}, {"caido", 0.52 - 0.016 * Rosto::traco(f, "ombro_caido"_t)}, {"quadril", 0.11 + 0.012 * Rosto::traco(f, "quadril"_t)}, {"pescoco", 0.62 + 0.014 * Rosto::traco(f, "pescoco"_t)}, {"cabeca", (Flu(f.get("cabeca"_t, 1.0)) + 0.24 * f.at("crianca")) * proporcao}});
}

void Corpo::so_dele(Var f) {
	Var t = f.get("tracos"_t, Var::dicio({}));
	Fixo pele = Var::color(f.at("pele"));
	f["pele_clara"] = clampf_(Var(pele.get_luminance() - 0.25) * 2.2, 0.0, 1.0);
	if (!t.is_empty()) {
		f["porte"] = clampf_(f.get("porte"_t, 1.0) + 0.045 * t.at("peso"), 0.7, 1.5);
		f["ombros"] = (f.has("ombros"_t) ? Var(f.at("ombros") + 0.02 * t.at("largo")) : Var(1.0 + 0.07 * t.at("largo")));
		f["rosto"] = f.get("rosto"_t, 1.0 + 0.055 * t.at("macas")) + 0.02 * t.at("mandibula");
		f["comprido"] = f.get("comprido"_t, 1.0 + 0.05 * t.at("testa")) + 0.015 * t.at("queixo_frente");
		f["nariz"] = f.get("nariz"_t, 1.0 + 0.28 * t.at("nariz_asas")) + 0.06 * t.at("nariz_ponta");
		f["queixo"] = f.get("queixo"_t, (f.at("dela") ? Var(0.95) : Var(1.0)) + 0.05 * t.at("mandibula"));
		f["palpebra"] = f.get("palpebra"_t, 0.38 + 0.3 * t.at("olheira"));
		f["cenho"] = f.get("cenho"_t, 0.6 * t.at("arco"));
		f["sobrancelha"] = f.get("sobrancelha"_t, (f.at("dela") ? Var(0.8) : Var(1.15)) * (1.0 + 0.25 * t.at("sobrancelha_grossa")));
		pele = (t.at("pele") > 0 ? Var(pele.lightened(0.035 * t.at("pele"))) : Var(pele.darkened(-0.05 * t.at("pele"))));
		pele = pele.lerp((t.at("pele_quente") > 0 ? Var(Var::color("a5542e"_t)) : Var(Var::color("6f6a3a"_t))), 0.06 * absf_(t.at("pele_quente")));
	}
	pele = adoecer(f, pele);
	t = f.get("tracos"_t, Var::dicio({}));
	f["pele"] = pele;
	f["queimado"] = pele.lerp(Var::color("8c3f22"_t), 0.28 * f.at("pele_clara")).darkened(0.14);
	f["guardada"] = pele.lightened(0.1 + 0.06 * f.at("pele_clara"));
	Flu sol = t.get("sol"_t, 0.0);
	f["braco_de_fora"] = pele.lerp(f.at("queimado"), sol);
	f["braco_guardado"] = pele.lerp(f.at("guardada"), sol);
}

Var Corpo::adoecer(Var f, Var pele) {
	Var q = f.get("quadro"_t, Var::dicio({}));
	if (q.is_empty()) {
		return pele;
	}
	Fixo cinza = Color::from_hsv(pele.at("h"), pele.at("s") * 0.45, minf_(pele.at("v") * 1.1, 1.0));
	pele = pele.lerp(cinza, 0.85 * clampf_(mal(f, "palidez"_t), 0.0, 1.0));
	pele = pele.lerp(Var::color("c9a227"_t).darkened(0.6 * (1.0 - pele.at("v"))), 0.3 * clampf_(mal(f, "amarelo"_t), 0.0, 1.0));
	pele = pele.lerp(Var::color("b5382c"_t).darkened(0.5 * (1.0 - pele.at("v"))), 0.13 * clampf_(mal(f, "rubor"_t), 0.0, 1.0));
	f["porte"] = clampf_(f.get("porte"_t, 1.0) - 0.13 * mal(f, "magreza"_t), 0.66, 1.5);
	f["barriga"] = f.get("barriga"_t, 0.0) * (1.0 - 0.6 * mal(f, "magreza"_t)) + 0.24 * mal(f, "barriga"_t);
	f["palpebra"] = clampf_(f.get("palpebra"_t, 0.35) + 0.45 * mal(f, "pesada"_t) + 0.15 * mal(f, "fraqueza"_t) - 0.5 * mal(f, "olho_aberto"_t), 0.0, 0.95);
	f["cenho"] = f.get("cenho"_t, 0.0) * 0.5 - 0.7 * maxf_(maxf_(mal(f, "dor"_t), mal(f, "lagrima"_t)), 0.7 * mal(f, "fraqueza"_t));
	if (mal(f, "sem_sobrancelha"_t) > 0.4) {
		f["sobrancelha"] = 0.25;
	}
	Var t = f.get("tracos"_t, Var::dicio({})).duplicate();
	if (!t.is_empty()) {
		t["olheira"] = t.at("olheira") + 1.5 * mal(f, "olheira"_t);
		t["olho_fundo"] = t.at("olho_fundo") + 1.6 * mal(f, "olhos_fundos"_t);
		t["bochecha"] = t.at("bochecha") - 1.5 * mal(f, "magreza"_t) + 1.8 * mal(f, "inchaco"_t);
		t["macas"] = t.at("macas") + 0.8 * mal(f, "magreza"_t) - 0.4 * mal(f, "inchaco"_t);
		t["papada"] = t.at("papada") + 0.9 * mal(f, "inchaco"_t);
		t["sorriso"] = minf_(t.at("sorriso"), 1.0) - 1.1 * mal(f, "fraqueza"_t) - 0.8 * mal(f, "dor"_t);
		t["pernas"] = t.at("pernas") + 3.2 * mal(f, "pernas"_t);
		t["bracos"] = t.at("bracos") - 1.1 * mal(f, "magreza"_t);
		f["tracos"] = t;
	}
	return pele;
}

Flu Corpo::mal(Var f, Tex qual) {
	return f.get("quadro"_t, Var::dicio({})).get(qual, 0.0);
}

Var Corpo::fazer(Var f) {
	Fixo perna = calca(f);
	Fixo mordida = (f.get("quadro"_t, Var::dicio({})).get("ferida"_t, ""_t) == "cobra"_t || f.get("quadro"_t, Var::dicio({})).get("perna"_t, ""_t) == "gota"_t ? Var(calca(f, true)) : Var(perna));
	Fixo braco = manga(f);
	return Var::dicio({{"Peito", tronco(f)}, {"Saia", (f.at("de_saia") ? Var(saia(f)) : Var(Var()))}, {"CalcaE", perna}, {"CalcaD", mordida}, {"MangaE", braco}, {"MangaD", braco}, {"PunhoE", antebraco(f, false)}, {"PunhoD", antebraco(f, true)}, {"Cabeca", cabeca(f)}, {"Nariz", rosto(f)}, {"Aba", chapeu(f)}});
}

Var Corpo::lisa(Var cor) {
	return funcao([=](Int _i, Int _j) -> Var { return cor; });
}

Var Corpo::anel(Var f, Flu y, Flu folga) {
	Var contorno = (f.at("dela") ? Var(DELA) : Var(DELE));
	Var achado = contorno.at(-1);
	for (Var i : cada(contorno.size() - 1)) {
		if (y <= contorno.at(i).at(0) && y >= contorno.at(i + 1).at(0)) {
			Flu t = (contorno.at(i).at(0) - y) / (contorno.at(i).at(0) - contorno.at(i + 1).at(0));
			achado = range_(4).map(funcao([=](Int n) -> Var { return lerpf_(contorno.at(i).at(n), contorno.at(i + 1).at(n), t); }));
			break;
		}
	}
	if (y > contorno.at(0).at(0)) {
		achado = contorno.at(0);
	}
	Flu porte = f.get("porte"_t, 1.0);
	Fixo peso = 1.0 + (porte - 1.0) * smoothstep_(0.62, 0.15, y);
	Fixo largo = lerpf_(1.0, f.get("ombros"_t, 1.0), smoothstep_(0.15, 0.45, y) * smoothstep_(0.61, 0.55, y));
	Flu barriga = f.get("barriga"_t, 0.0) * exp_(-pow_(Var(y - 0.13) / 0.15, 2.0));
	Flu peito = 1.0 + 0.07 * Rosto::traco(f, "peito"_t) * exp_(-pow_(Var(y - 0.38) / 0.12, 2.0));
	Flu quadril = 1.0 + 0.08 * Rosto::traco(f, "quadril"_t) * smoothstep_(0.12, -0.04, y);
	return Var::lista({y, achado.at(1) * peso * largo * quadril + 0.35 * barriga + folga, achado.at(2) * peso * peito + 0.55 * barriga + folga, achado.at(3) + 0.5 * barriga});
}

Flu Corpo::largura(Var f, Flu y) {
	return anel(f, y).at(1);
}

Var Corpo::na_frente(Var f, Flu x, Flu y, Flu folga) {
	Fixo a = anel(f, y, folga);
	return Var::vector3(x, y, a.at(2) * sqrt_(maxf_(0.0, 1.0 - pow_(x / a.at(1), 2.0))) + a.at(3));
}

Var Corpo::cascas(Var f, Flu de_y, Flu ate_y, Int passos, Flu folga) {
	return range_(passos + 1).map(funcao([=](Int i) -> Var { return anel(f, lerpf_(de_y, ate_y, Flu(i) / passos), folga); }));
}

Var Corpo::tronco(Var f) {
	Fixo m = novo<Malha>();
	Var pano = f.at("roupa");
	Tex estampa = f.get("estampa"_t, "lisa"_t);
	Fixo tinta_do_pano = funcao([=](Int i, Int j) -> Var {
		if (const Var caso_ = estampa; true) {
			if (caso_ == "listras"_t) {
				return (Var(j % 2) == 0 ? Var(pano) : Var(f.at("cor2")));
			} else if (caso_ == "xadrez"_t) {
				return (Var(Var(i + j) % 2) == 0 ? Var(pano) : Var(f.at("cor2")));
			} else if (caso_ == "barras"_t) {
				return (Var(i % 2) == 0 ? Var(pano) : Var(f.at("cor2")));
			}
		}
		return pano;
	});
	Fixo linhas = (Var::lista({"xadrez"_t, "barras"_t}).contem(estampa) ? Var(9) : Var(6));
	m.chama("torno", {cascas(f, 0.6, (f.at("de_saia") ? Var(-0.08) : Var(-0.035)), linhas), tinta_do_pano, (estampa != "lisa"_t ? Var(20) : Var(14))});
	Fixo fino = (f.at("dela") ? Var(0.9) : Var(1.0));
	fino *= 1.0 + 0.1 * Rosto::traco(f, "mandibula"_t) + 0.35 * (f.get("porte"_t, 1.0) - 1.0);
	m.chama("torno", {Var::lista({Var::lista({0.72, 0.061 * fino, 0.062 * fino, 0.004}), Var::lista({0.64, 0.063 * fino, 0.065 * fino, 0.002}), Var::lista({0.57, 0.08 * fino, 0.076 * fino, 0.0})}), lisa(f.at("braco_de_fora")), 10});
	if (!f.at("de_saia")) {
		m.chama("torno", {cascas(f, 0.015, -0.035, 1, 0.006), lisa(COURO), 14});
	}
	for (Tex item : cada(f.at("pecas"))) {
		vestir(m, f, item);
	}
	if (mal(f, "suor"_t) > 0.35 && !f.at("pecas").contem("paleto"_t)) {
		Var molhado = Var::color(f.at("roupa")).darkened(0.3);
		Fixo larga = (f.at("pecas").contem("colete"_t) || f.at("pecas").contem("gibao"_t) ? Var(0.24) : Var(0.3 + 0.35 * mal(f, "suor"_t)));
		Fixo mancha = funcao([=](Int i, Int j) -> Var { return molhado.lerp(f.at("roupa"), clampf_(pow_(absf_(j - 5) / 5.0, 2.0) + pow_(absf_(i - 2) / 4.0, 2.0), 0.0, 1.0)); });
		m.chama("torno", {cascas(f, 0.53, 0.5 - 0.2 * mal(f, "suor"_t), 6, 0.0025), mancha, 10, -larga, larga});
		if (!f.at("pecas").contem("colete"_t) && !f.at("pecas").contem("gibao"_t)) {
			m.chama("torno", {cascas(f, 0.53, 0.47 - 0.25 * mal(f, "suor"_t), 6, 0.0025), mancha, 10, PI_ - larga, PI_ + larga});
		}
	}
	if (f.get("quadro"_t, Var::dicio({})).get("ferida"_t, ""_t) == "bala"_t) {
		Fixo onde = na_frente(f, -0.1, 0.2, 0.0);
		if (f.at("quadro").get("curativo"_t, false)) {
			m.chama("torno", {cascas(f, 0.27, 0.13, 2, 0.012), lisa(BRANCO), 16});
		} else {
			for (Var i : cada(9)) {
				Fixo r = 0.016 * sqrt_(Flu(i));
				EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("bola", {o1, o2, o3, 9, 5}); }, na_frente(f, -0.1 + r * cos_(i * 2.4), 0.19 - 0.012 * i + r * sin_(i * 2.4), -0.006), Var::vector3(0.034, 0.036, 0.012), (i ? Var(Var::color("7a1512"_t)) : Var(Var::color("3a0808"_t)))}.valor();
			}
			m.chama("bola", {onde, Vector3::ONE_ * 0.012, Var::color("2a0606"_t), 8, 5});
		}
	}
	if (f.at("cangaco")) {
		for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
			faixa(m, f, lado, Var::color("4a2f1c"_t), true);
		}
	}
	if (f.at("de_veu")) {
		m.chama("torno", {Var::lista({Var::lista({0.62, 0.085, 0.085, 0.01}), Var::lista({0.5, 0.235, 0.17, 0.01})}), lisa(BRANCO), 14});
		cruz(m, f, METAL);
	}
	return m.chama("fechar", {});
}

void Corpo::vestir(Var m, Var f, Tex item) {
	Var escuro = Var::color(f.at("roupa")).darkened(0.35);
	if (const Var caso_ = item; true) {
		if (caso_ == "camisa"_t) {
			EmOrdem{[&](const Var& o1, const Var& o2, const Var& o5) { return m.chama("cano", {o1, o2, 0.05, 0.004, o5, 5}); }, na_frente(f, 0, 0.56), na_frente(f, 0, 0.42), f.at("braco_de_fora")}.valor();
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				EmOrdem{[&](const Var& o1, const Var& o2, const Var& o5) { return m.chama("cano", {o1, o2, 0.018, 0.012, o5, 5}); }, na_frente(f, 0.062 * lado, 0.575), na_frente(f, 0.012 * lado, 0.43), Var::color(f.at("roupa")).lightened(0.12)}.valor();
			}
			for (Var i : cada(4)) {
				EmOrdem{[&](const Var& o1, const Var& o2) { return m.chama("bola", {o1, o2, escuro, 6, 4}); }, na_frente(f, 0, 0.37 - 0.09 * i, 0.004), Vector3::ONE_ * 0.011}.valor();
			}
		} else if (caso_ == "colete"_t) {
			m.chama("torno", {cascas(f, 0.55, 0.0, 5, 0.012), lisa(f.at("cor2")), 14, 0.32, TAU_ - 0.32});
			for (Var i : cada(3)) {
				EmOrdem{[&](const Var& o1, const Var& o2) { return m.chama("bola", {o1, o2, METAL, 6, 4}); }, na_frente(f, 0.07, 0.3 - 0.09 * i, 0.018), Vector3::ONE_ * 0.012}.valor();
			}
		} else if (caso_ == "paleto"_t) {
			m.chama("torno", {cascas(f, 0.6, 0.02, 5, 0.004), lisa(f.at("cor2")), 6, -0.5, 0.5});
			m.chama("torno", {cascas(f, 0.585, -0.17, 6, 0.018), lisa(f.at("roupa")), 14, 0.3, TAU_ - 0.3});
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				Fixo ponta = na_frente(f, 0.05 * lado, 0.24 + 0.6 * f.get("barriga"_t, 0.0), 0.026);
				EmOrdem{[&](const Var& o1, const Var& o5) { return m.chama("cano", {o1, ponta, 0.03, 0.016, o5, 4}); }, na_frente(f, 0.085 * lado, 0.565, 0.02), Var::color(f.at("roupa")).lightened(0.08)}.valor();
			}
			for (Var i : cada(3)) {
				EmOrdem{[&](const Var& o1, const Var& o2) { return m.chama("bola", {o1, o2, escuro, 6, 4}); }, na_frente(f, 0, 0.3 - 0.1 * i, 0.012), Vector3::ONE_ * 0.012}.valor();
			}
		} else if (caso_ == "gravata"_t) {
			EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("bola", {o1, o2, o3, 6, 4}); }, na_frente(f, 0, 0.565, 0.02), Var::vector3(0.024, 0.02, 0.02), f.at("cor3")}.valor();
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("bola", {o1, o2, o3, 6, 4}); }, na_frente(f, 0.045 * lado, 0.56, 0.02), Var::vector3(0.04, 0.024, 0.014), f.at("cor3")}.valor();
			}
		} else if (caso_ == "corrente"_t) {
			for (Var i : cada(9)) {
				Fixo t = Var(i / 4.0) - 1.0;
				EmOrdem{[&](const Var& o1, const Var& o2) { return m.chama("bola", {o1, o2, METAL, 5, 3}); }, na_frente(f, 0.055 + 0.05 * t, 0.17 + 0.045 * t * t, 0.026), Vector3::ONE_ * 0.009}.valor();
			}
		} else if (caso_ == "gibao"_t) {
			m.chama("torno", {cascas(f, 0.57, -0.13, 6, 0.016), lisa(f.at("cor2")), 14, 0.22, TAU_ - 0.22});
			for (Var i : cada(4)) {
				EmOrdem{[&](const Var& o1, const Var& o2, const Var& o5) { return m.chama("cano", {o1, o2, 0.007, 0.007, o5, 4}); }, na_frente(f, -0.06, 0.42 - 0.1 * i, 0.022), na_frente(f, 0.06, 0.42 - 0.1 * i, 0.022), Var::color("d9b98a"_t)}.valor();
			}
		} else if (caso_ == "suspensorio"_t) {
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				tira(m, f, 0.1 * lado, 0.085 * lado, f.at("cor2"), 0.016);
			}
		} else if (caso_ == "avental"_t) {
			m.chama("torno", {cascas(f, 0.42, 0.0, 4, 0.013), lisa(f.at("cor2")), 5, -0.62, 0.62});
		} else if (caso_ == "xale"_t) {
			m.chama("torno", {Var::lista({Var::lista({0.62, 0.1, 0.1, -0.01}), Var::lista({0.55, 0.27, 0.16, 0.0}), Var::lista({0.45, largura(f, 0.45) + 0.13, 0.21, 0.0}), Var::lista({0.24, largura(f, 0.45) + 0.12, 0.215, 0.01}), Var::lista({0.2, largura(f, 0.45) + 0.11, 0.2, 0.01})}), funcao([=](Int i, Int j) -> Var { return (i < 3 || Var(j % 2) == 0 ? Var(f.at("cor3")) : Var(Var::color(f.at("cor3")).lightened(0.3))); }), 18});
		} else if (caso_ == "batina"_t) {
			m.chama("torno", {Var::lista({Var::lista({0.62, 0.078, 0.078, 0.0}), Var::lista({0.585, 0.086, 0.086, 0.0})}), lisa(BRANCO), 10});
			for (Var i : cada(9)) {
				EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("bola", {o1, o2, o3, 5, 3}); }, na_frente(f, 0, 0.52 - 0.065 * i), Vector3::ONE_ * 0.01, Var::color("4a4448"_t)}.valor();
			}
			cruz(m, f, METAL);
		} else if (caso_ == "farda"_t) {
			m.chama("torno", {Var::lista({Var::lista({0.625, 0.08, 0.08, 0.0}), Var::lista({0.57, 0.105, 0.095, 0.0})}), lisa(f.at("cor3")), 10});
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				for (Var i : cada(5)) {
					EmOrdem{[&](const Var& o1, const Var& o2) { return m.chama("bola", {o1, o2, METAL, 5, 3}); }, na_frente(f, 0.055 * lado, 0.47 - 0.095 * i), Vector3::ONE_ * 0.013}.valor();
				}
				m.chama("bola", {Var::vector3(0.225 * lado, 0.555, 0), Var::vector3(0.075, 0.02, 0.06), f.at("cor3"), 8, 4});
			}
			tira(m, f, 0.14, -0.13, BRANCO, 0.018);
		} else if (caso_ == "lenco"_t) {
			m.chama("torno", {Var::lista({Var::lista({0.625, 0.08, 0.08, 0.0}), Var::lista({0.565, 0.115, 0.1, 0.0})}), lisa(f.at("cor3")), 10});
			EmOrdem{[&](const Var& o1, const Var& o2, const Var& o5) { return m.chama("cano", {o1, o2, 0.065, 0.004, o5, 4}); }, na_frente(f, 0, 0.57, 0.012), na_frente(f, 0, 0.42, 0.012), f.at("cor3")}.valor();
		} else if (caso_ == "bornal"_t) {
			faixa(m, f, 1.0, f.at("cor2"), false);
			EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("caixa", {o1, o2, o3}); }, Var::vector3(largura(f, 0.0) + 0.05, -0.1, 0.05), Var::vector3(0.09, 0.2, 0.22), f.at("cor2")}.valor();
			EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("caixa", {o1, o2, o3}); }, Var::vector3(largura(f, 0.0) + 0.055, -0.04, 0.05), Var::vector3(0.1, 0.09, 0.23), Var::color(f.at("cor2")).darkened(0.2)}.valor();
		} else if (caso_ == "rosario"_t) {
			for (Var i : cada(13)) {
				Fixo t = Var(i / 6.0) - 1.0;
				EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("bola", {o1, o2, o3, 5, 3}); }, na_frente(f, 0.085 * t, 0.36 + 0.2 * t * t, 0.014), Vector3::ONE_ * 0.012, Var::color("3a2016"_t)}.valor();
			}
			cruz(m, f, Var::color("8a5a30"_t));
		} else if (caso_ == "colar"_t) {
			for (Var i : cada(11)) {
				Fixo t = Var(i / 5.0) - 1.0;
				EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("bola", {o1, o2, o3, 6, 4}); }, na_frente(f, 0.075 * t, 0.5 + 0.055 * t * t, 0.01), Vector3::ONE_ * 0.014, f.at("cor3")}.valor();
			}
		} else if (caso_ == "vidrinho"_t) {
			for (Var i : cada(11)) {
				Fixo t = Var(i / 5.0) - 1.0;
				EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("bola", {o1, o2, o3, 5, 3}); }, na_frente(f, 0.07 * t, 0.24 + 0.32 * t * t, 0.03), Vector3::ONE_ * 0.007, Var::color("6d4a2e"_t)}.valor();
			}
			EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("bola", {o1, o2, o3, 8, 6}); }, na_frente(f, 0, 0.17, 0.04), Var::vector3(0.03, 0.045, 0.026), Var::color("bfe3e0"_t)}.valor();
			EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("bola", {o1, o2, o3, 6, 4}); }, na_frente(f, 0, 0.225, 0.04), Var::vector3(0.013, 0.014, 0.012), Var::color("a8743c"_t)}.valor();
		} else if (caso_ == "babado"_t) {
			m.chama("torno", {Var::lista({Var::lista({0.6, 0.1, 0.09, 0.0}), Var::lista({0.53, 0.215, 0.15, 0.0}), Var::lista({0.47, 0.25, 0.18, 0.01})}), funcao([=](Int _i, Int j) -> Var { return (Var(j % 2) == 0 ? Var(f.at("cor2")) : Var(Var::color(f.at("cor2")).darkened(0.1))); }), 18});
		} else if (caso_ == "cinta"_t) {
			m.chama("torno", {cascas(f, 0.13, 0.04, 2, 0.02), lisa(f.at("cor3")), 14});
		}
	}
}

void Corpo::cruz(Var m, Var f, Var cor) {
	Fixo meio = na_frente(f, 0, 0.31, 0.014);
	m.chama("caixa", {meio, Var::vector3(0.013, 0.08, 0.012), cor});
	m.chama("caixa", {meio + Var::vector3(0, 0.014, 0), Var::vector3(0.046, 0.013, 0.012), cor});
}

void Corpo::tira(Var m, Var f, Flu x_em_cima, Flu x_embaixo, Var cor, Flu raio) {
	for (Flu sentido : cada(Var::lista({1.0, -1.0}))) {
		Fixo antes = Vector3::INF_;
		for (Var i : cada(5)) {
			Fixo t = i / 4.0;
			Fixo p = na_frente(f, lerpf_(x_em_cima, (Var(x_em_cima * x_embaixo) < 0 ? Var(x_embaixo * sentido) : Var(x_embaixo)), t), lerpf_(0.555, 0.0, t), 0.004);
			p["z"] *= sentido;
			if (antes != Vector3::INF_) {
				m.chama("cano", {antes, p, raio, raio, cor, 4});
			}
			antes = p;
		}
	}
}

void Corpo::faixa(Var m, Var f, Flu lado, Var cor, Bol balas) {
	Fixo antes = Vector3::INF_;
	for (Var i : cada(15)) {
		Fixo volta = Var(TAU_ * i) / 14.0;
		Fixo y = 0.27 + 0.27 * cos_(volta);
		Fixo a = anel(f, y, 0.014);
		Flu x = Var(-lado * cos_(volta) * a.at(1)) * 0.72;
		Fixo p = Var::vector3(x, y, a.at(2) * sqrt_(maxf_(0.0, 1.0 - pow_(x / a.at(1), 2.0))) * signf_(sin_(volta) + 0.001) + a.at(3));
		if (Var::lista({0, 7, 14}).contem(i)) {
			p["z"] = 0.0;
			p["x"] = -lado * cos_(volta) * a.at(1);
		}
		if (antes != Vector3::INF_) {
			m.chama("cano", {antes, p, 0.02, 0.02, cor, 4});
			if (balas && p.at("z") > 0.05) {
				m.chama("bola", {Var(antes + p) / 2 + Var::vector3(0, 0, 0.02), Var::vector3(0.011, 0.024, 0.011), Var::color("a8824a"_t), 5, 3});
			}
		}
		antes = p;
	}
}

Var Corpo::saia(Var f) {
	Fixo m = novo<Malha>();
	Flu roda = f.get("roda"_t, 1.0);
	Flu barra = f.get("barra"_t, -0.76);
	Fixo cintura = anel(f, 0.06, 0.008);
	Fixo quadril = anel(f, -0.06, 0.02);
	Fixo aneis = Var::lista({cintura, quadril});
	for (Flu t : cada(Var::lista({0.35, 0.7, 0.86, 1.0}))) {
		aneis.append(Var::lista({lerpf_(-0.06, barra, t), lerpf_(quadril.at(1), 0.36 * roda, t), lerpf_(quadril.at(2), 0.34 * roda, t), quadril.at(3) * (1.0 - t)}));
	}
	Tex estampa = f.get("estampa"_t, "lisa"_t);
	m.chama("torno", {aneis, funcao([=](Int i, Int j) -> Var {
		if (f.at("pecas").contem("avental"_t) && i < 4 && (j < 3 || j > 15)) {
			return f.at("cor2");
		}
		if (f.get("barrado"_t, false) && i == 3) {
			return f.at("cor3");
		}
		if (const Var caso_ = estampa; true) {
			if (caso_ == "listras"_t) {
				return (Var(j % 2) == 0 ? Var(f.at("roupa")) : Var(f.at("cor2")));
			} else if (caso_ == "xadrez"_t) {
				return (Var(Var(i + j) % 2) == 0 ? Var(f.at("roupa")) : Var(f.at("cor2")));
			} else if (caso_ == "barras"_t) {
				return (Var(i % 2) == 0 ? Var(f.at("roupa")) : Var(f.at("cor2")));
			}
		}
		return f.at("roupa");
	}), 18});
	return m.chama("fechar", {});
}

Var Corpo::calca(Var f, Bol mordida) {
	Fixo m = novo<Malha>();
	Flu grossa = lerpf_(1.0, f.get("porte"_t, 1.0), 0.7) * (1.0 + 0.09 * Rosto::traco(f, "pernas"_t));
	Var pele = f.at("braco_de_fora");
	Tex tipo = (f.at("de_saia") ? Var("curta"_t) : Var(f.get("calca"_t, "comprida"_t)));
	Bol gota = mordida && f.at("quadro").get("perna"_t, ""_t) == "gota"_t;
	if (gota && !f.at("de_saia")) {
		tipo = "arregacada"_t;
	}
	Flu fim = Var::dicio({{"comprida", -0.72}, {"arregacada", -0.5}, {"curta", -0.42}}).at(tipo);
	if (tipo == "comprida"_t && f.get("pe"_t, "bota"_t) == "bota"_t) {
		fim = -0.54;
	}
	if (!f.at("de_saia")) {
		Fixo joelho = 0.068 * grossa;
		m.chama("torno", {Var::lista({Var::lista({0.03, 0.07 * grossa, 0.075 * grossa, 0.0}), Var::lista({-0.06, 0.088 * grossa, 0.1 * grossa, 0.0}), Var::lista({-0.22, 0.079 * grossa, 0.088 * grossa, 0.004}), Var::lista({-0.37, joelho, joelho * 1.04, 0.006}), Var::lista({-0.47, 0.066 * grossa, 0.071 * grossa, -0.004}), Var::lista({fim, (fim < -0.6 ? Var(0.062 * grossa) : Var(0.067 * grossa)), 0.068 * grossa, 0.0})}), lisa(f.at("calcas")), 10});
		if (tipo == "arregacada"_t) {
			m.chama("torno", {Var::lista({Var::lista({fim + 0.03, 0.082 * grossa, 0.085 * grossa, 0.0}), Var::lista({fim - 0.02, 0.082 * grossa, 0.085 * grossa, 0.0})}), lisa(Var::color(f.at("calcas")).lightened(0.15)), 10});
		}
	}
	if (tipo != "comprida"_t) {
		m.chama("torno", {Var::lista({Var::lista({fim + 0.02, 0.05 * grossa, 0.052 * grossa, 0.0}), Var::lista({-0.53, 0.052 * grossa, 0.06 * grossa, -0.012}), Var::lista({-0.66, 0.038 * grossa, 0.043 * grossa, -0.008}), Var::lista({-0.76, 0.033, 0.04, 0.0})}), lisa(pele), 8});
	}
	if (gota) {
		Fixo brasa = pele.lerp(Var::color("c8402f"_t), 0.62);
		m.chama("bola", {Var::vector3(0, -0.782, 0.055), Var::vector3(0.056, 0.043, 0.13), pele.lerp(brasa, 0.35), 12, 6});
		m.chama("bola", {Var::vector3(-0.03, -0.782, 0.14), Var::vector3(0.038, 0.037, 0.05), brasa, 10, 6});
		return m.chama("fechar", {});
	}
	if (mordida) {
		Fixo roxo = pele.lerp(Var::color("4a1f33"_t), 0.6);
		m.chama("torno", {Var::lista({Var::lista({-0.44, 0.07 * grossa, 0.075 * grossa, 0.0}), Var::lista({-0.56, 0.088 * grossa, 0.094 * grossa, -0.006}), Var::lista({-0.7, 0.074, 0.08, 0.0}), Var::lista({-0.77, 0.056, 0.07, 0.01})}), funcao([=](Int i, Int j) -> Var { return (i == 1 ? Var(roxo) : Var(pele.lerp(roxo, 0.3 + 0.1 * (j % 3)))); }), 12});
		for (Flu x : cada(Var::lista({-0.012, 0.012}))) {
			m.chama("bola", {Var::vector3(x, -0.6, 0.09 * grossa), Vector3::ONE_ * 0.006, Var::color("2a0c10"_t), 6, 4});
		}
		if (f.at("quadro").get("curativo"_t, false)) {
			m.chama("torno", {Var::lista({Var::lista({-0.52, 0.09 * grossa, 0.096 * grossa, -0.004}), Var::lista({-0.66, 0.084 * grossa, 0.09 * grossa, 0.0})}), lisa(BRANCO), 12});
		}
		m.chama("bola", {Var::vector3(0, -0.785, 0.055), Var::vector3(0.058, 0.042, 0.13), pele.lerp(roxo, 0.35), 10, 5});
		return m.chama("fechar", {});
	}
	Fixo couro = Var::color(f.get("cor_pe"_t, "2a1f18"_t));
	if (const Var caso_ = f.get("pe"_t, "bota"_t); true) {
		if (caso_ == "bota"_t) {
			m.chama("torno", {Var::lista({Var::lista({-0.5, Var(0.08 * grossa) + 0.004, Var(0.083 * grossa) + 0.004, 0.0}), Var::lista({-0.72, 0.066, 0.07, 0.0}), Var::lista({-0.79, 0.062, 0.075, 0.0})}), lisa(couro), 10});
			m.chama("bola", {Var::vector3(0, -0.765, 0.06), Var::vector3(0.062, 0.052, 0.135), couro, 10, 5});
			m.chama("caixa", {Var::vector3(0, -0.808, 0.05), Var::vector3(0.11, 0.02, 0.24), couro.darkened(0.4)});
		} else if (caso_ == "sapato"_t) {
			m.chama("bola", {Var::vector3(0, -0.77, 0.06), Var::vector3(0.058, 0.045, 0.135), couro, 10, 5});
			m.chama("caixa", {Var::vector3(0, -0.808, 0.05), Var::vector3(0.105, 0.02, 0.235), couro.darkened(0.4)});
		} else if (caso_ == "alpercata"_t) {
			m.chama("bola", {Var::vector3(0, -0.772, 0.055), Var::vector3(0.05, 0.036, 0.125), pele, 10, 5});
			m.chama("caixa", {Var::vector3(0, -0.808, 0.05), Var::vector3(0.112, 0.02, 0.25), Var::color("8a5a34"_t)});
			for (Flu z : cada(Var::lista({0.02, 0.11}))) {
				m.chama("caixa", {Var::vector3(0, -0.752 - 0.08 * (z - 0.02), z), Var::vector3(0.108, 0.05, 0.022), Var::color("6a4226"_t)});
			}
		} else if (caso_ == "descalco"_t) {
			m.chama("bola", {Var::vector3(0, -0.785, 0.055), Var::vector3(0.05, 0.036, 0.125), pele, 10, 5});
		}
	}
	return m.chama("fechar", {});
}

Var Corpo::manga(Var f) {
	Fixo m = novo<Malha>();
	Flu grosso = lerpf_((f.at("dela") ? Var(0.88) : Var(1.0)), f.get("porte"_t, 1.0), 0.6) * (1.0 + 0.11 * Rosto::traco(f, "bracos"_t));
	Var cor = (f.at("pecas").contem("colete"_t) && f.get("mangas_do_colete"_t, false) ? Var(f.at("cor2")) : Var(f.at("roupa")));
	Bol curta = f.get("manga"_t, "comprida"_t) == "curta"_t;
	Flu bufante = (f.get("manga"_t, ""_t) == "bufante"_t ? Var(1.35) : Var(1.0));
	m.chama("bola", {Var::vector3(-0.014, -0.026, 0), Var::vector3(0.066, 0.064, 0.07) * grosso * bufante, cor, 12, 6});
	if (curta) {
		m.chama("torno", {Var::lista({Var::lista({-0.02, 0.064 * grosso, 0.069 * grosso, 0.0}), Var::lista({-0.15, 0.066 * grosso, 0.068 * grosso, 0.0})}), lisa(cor), 10});
		m.chama("cano", {Var::vector3(0, -0.1, 0), Var::vector3(0, -0.29, 0), 0.052 * grosso, 0.042 * grosso, f.at("braco_guardado"), 8});
	} else {
		m.chama("torno", {Var::lista({Var::lista({-0.02, 0.064 * grosso * bufante, 0.069 * grosso * bufante, 0.0}), Var::lista({-0.14, 0.06 * grosso, 0.063 * grosso, 0.0}), Var::lista({-0.3, 0.051 * grosso, 0.052 * grosso, 0.0})}), lisa(cor), 10});
	}
	return m.chama("fechar", {});
}

Var Corpo::antebraco(Var f, Bol direito) {
	Fixo m = novo<Malha>();
	Flu grosso = lerpf_((f.at("dela") ? Var(0.88) : Var(1.0)), f.get("porte"_t, 1.0), 0.5) * (1.0 + 0.09 * Rosto::traco(f, "bracos"_t));
	Tex jeito = f.get("manga"_t, "comprida"_t);
	Var pele = f.at("braco_de_fora");
	if (Var::lista({"curta"_t, "arregacada"_t}).contem(jeito)) {
		m.chama("bola", {Vector3::ZERO_, Vector3::ONE_ * 0.044 * grosso, (jeito == "curta"_t ? Var(pele) : Var(f.at("roupa"))), 8, 5});
		m.chama("cano", {Vector3::ZERO_, Var::vector3(0, -0.24, 0), 0.045 * grosso, 0.029 * grosso, pele, 8});
		if (jeito == "arregacada"_t) {
			m.chama("cano", {Var::vector3(0, 0.0, 0), Var::vector3(0, -0.06, 0), 0.055 * grosso, 0.056 * grosso, Var::color(f.at("roupa")).lightened(0.1), 10});
		}
	} else {
		m.chama("bola", {Vector3::ZERO_, Vector3::ONE_ * 0.052 * grosso, f.at("roupa"), 8, 5});
		m.chama("cano", {Vector3::ZERO_, Var::vector3(0, -0.225, 0), 0.052 * grosso, 0.04 * grosso, f.at("roupa"), 10});
		if (f.at("pecas").contem("paleto"_t) || f.at("pecas").contem("farda"_t)) {
			m.chama("cano", {Var::vector3(0, -0.215, 0), Var::vector3(0, -0.24, 0), 0.041 * grosso, 0.041 * grosso, (f.at("pecas").contem("farda"_t) ? Var(f.at("cor3")) : Var(f.at("cor2"))), 10});
		}
	}
	if (direito) {
		ferir(m, f, grosso, pele);
	}
	mao(m, f, pele, lerpf_(1.0, grosso, 0.5));
	if (direito && f.get("bengala"_t, false)) {
		m.chama("cano", {Var::vector3(0, -0.25, 0.06), Var::vector3(0.0, -0.74, 0.1), 0.015, 0.011, Var::color("6a4428"_t), 6});
		m.chama("cano", {Var::vector3(0, -0.25, 0.1), Var::vector3(0, -0.25, -0.03), 0.018, 0.016, Var::color("6a4428"_t), 6});
	}
	return m.chama("fechar", {});
}

void Corpo::ferir(Var m, Var f, Flu grosso, Var pele) {
	Var q = f.get("quadro"_t, Var::dicio({}));
	Tex qual = q.get("ferida"_t, ""_t);
	if (Var::lista({""_t, "cobra"_t, "bala"_t}).contem(qual)) {
		return;
	}
	Fixo sangue = Var::color("7a1512"_t);
	if (q.get("curativo"_t, false)) {
		Fixo fim = (qual == "corte"_t ? Var(-0.2) : Var(-0.23));
		m.chama("torno", {Var::lista({Var::lista({-0.03, 0.056 * grosso, 0.057 * grosso, 0.0}), Var::lista({fim, 0.046 * grosso, 0.047 * grosso, 0.0})}), funcao([=](Int i, Int j) -> Var { return (Var(i + j) % 2 ? Var(BRANCO) : Var(BRANCO.darkened(0.07))); }), 12});
		if (qual == "osso"_t) {
			for (Flu x : cada(Var::lista({-1.0, 1.0}))) {
				m.chama("caixa", {Var::vector3(0.056 * grosso * x, -0.13, 0), Var::vector3(0.008, 0.25, 0.036), Var::color("8a6238"_t)});
			}
			for (Flu y : cada(Var::lista({-0.04, -0.13, -0.21}))) {
				m.chama("cano", {Var::vector3(0, y, 0), Var::vector3(0, y - 0.014, 0), 0.066 * grosso, 0.064 * grosso, Var::color("c9b48a"_t), 10});
			}
		}
		return;
	}
	if (const Var caso_ = qual; true) {
		if (caso_ == "corte"_t) {
			for (Var i : cada(7)) {
				Fixo volta = 0.4 + 0.32 * i;
				Fixo raio = 0.049 * grosso;
				Fixo de = Var::vector3(raio * cos_(volta), -0.1 - 0.008 * (i % 3), raio * sin_(volta));
				m.chama("cano", {de, Var::vector3(de.at("x") * 0.72, -0.2 - 0.016 * (Var(i * 5) % 4), de.at("z") * 0.72), 0.0062, 0.0028, sangue, 4});
			}
			m.chama("cano", {Var::vector3(0.03, -0.09, 0.045) * Var::vector3(grosso, 1, grosso), Var::vector3(-0.03, -0.125, 0.045) * Var::vector3(grosso, 1, grosso), 0.008, 0.004, sangue.darkened(0.35), 5});
		} else if (caso_ == "queimadura"_t) {
			Fixo viva = pele.lerp(Var::color("c2452f"_t), 0.62);
			m.chama("torno", {Var::lista({Var::lista({-0.02, 0.05 * grosso, 0.051 * grosso, 0.0}), Var::lista({-0.12, 0.046 * grosso, 0.047 * grosso, 0.0}), Var::lista({-0.235, 0.037 * grosso, 0.038 * grosso, 0.0})}), funcao([=](Int i, Int j) -> Var { return (Var(i * 3 + j) % 4 ? Var(viva) : Var(viva.lerp(Var::color("e39a7c"_t), 0.5))); }), 12});
			for (Var i : cada(9)) {
				Fixo volta = i * 2.4;
				m.chama("bola", {Var::vector3(0.043 * grosso * cos_(volta), -0.05 - 0.018 * i, 0.043 * grosso * sin_(volta)), Vector3::ONE_ * (0.009 + 0.003 * (i % 3)), Var::color("e8b79a"_t), 6, 4});
			}
		} else if (caso_ == "osso"_t) {
			m.chama("bola", {Var::vector3(0.016, -0.13, 0.018), Var::vector3(0.054, 0.062, 0.054) * grosso, pele.lerp(Var::color("5a2a4a"_t), 0.42), 10, 7});
			m.chama("bola", {Var::vector3(0.024, -0.145, 0.03), Var::vector3(0.038, 0.03, 0.036) * grosso, pele.lerp(Var::color("5a2a4a"_t), 0.6), 8, 5});
		}
	}
}

void Corpo::mao(Var m, Var f, Var pele, Flu grossa) {
	if (Rosto::detalhe == 1) {
		m.chama("bola", {Var::vector3(0, -0.285, 0), Var::vector3(0.034, 0.064, 0.05) * grossa, pele, 8, 5});
		m.chama("bola", {Var::vector3(0, -0.265, 0.045), Var::vector3(0.017, 0.036, 0.018) * grossa, pele, 6, 4});
		return;
	}
	m.chama("bola", {Var::vector3(0, -0.268, 0.002), Var::vector3(0.021, 0.05, 0.042) * grossa, pele, 10, 7});
	Fixo comprida = 1.0 + 0.1 * Rosto::traco(f, "pescoco"_t);
	for (Var i : cada(4)) {
		Flu z = (0.029 - 0.0195 * i) * grossa;
		Flu longo = Var::lista({0.05, 0.057, 0.053, 0.042}).at(i) * comprida;
		Fixo raiz = Var::vector3(0, -0.303 + 0.004 * absf_(i - 1.3), z);
		Fixo meio = raiz + Var::vector3(-0.006, Var(-longo) * 0.62, 0.001);
		Fixo ponta = meio + Var::vector3(-0.016, Var(-longo) * 0.5, 0.002);
		m.chama("cano", {raiz, meio, 0.0104 * grossa, 0.0094 * grossa, pele, 6});
		m.chama("bola", {meio, Vector3::ONE_ * (0.0097 + 0.0045 * Rosto::mal(f, "juntas"_t)) * grossa, pele.lerp(Var::color("c25a4a"_t), 0.35 * clampf_(Rosto::mal(f, "juntas"_t), 0.0, 1.0)), 6, 4});
		m.chama("cano", {meio, ponta, 0.0094 * grossa, 0.0078 * grossa, pele, 6});
		m.chama("bola", {ponta, Vector3::ONE_ * 0.008 * grossa, pele.lightened(0.12), 6, 4});
	}
	m.chama("cano", {Var::vector3(0, -0.245, 0.033), Var::vector3(-0.005, -0.283, 0.058), 0.0125 * grossa, 0.0108 * grossa, pele, 6});
	m.chama("bola", {Var::vector3(-0.005, -0.283, 0.058), Vector3::ONE_ * 0.011 * grossa, pele, 6, 4});
	m.chama("cano", {Var::vector3(-0.005, -0.283, 0.058), Var::vector3(-0.009, -0.31, 0.062), 0.0105 * grossa, 0.0085 * grossa, pele, 6});
	m.chama("bola", {Var::vector3(-0.009, -0.31, 0.062), Vector3::ONE_ * 0.0088 * grossa, pele.lightened(0.12), 6, 4});
}

Var Corpo::cranio(Var f) {
	return Var::vector3(0.162 * f.get("rosto"_t, 1.0), 0.19 * f.get("comprido"_t, 1.0), 0.168);
}

Var Corpo::cabeca(Var f) {
	Fixo m = novo<Malha>();
	Rosto::esculpir(m, f);
	Fixo r = cranio(f);
	Var pele = f.at("braco_de_fora");
	if (!f.at("de_veu")) {
		for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
			Fixo tamanho = 1.0 + 0.2 * Rosto::traco(f, "orelha"_t);
			Fixo onde = Var::vector3((r.at("x") - 0.002 + 0.004 * Rosto::traco(f, "orelha"_t)) * lado, Rosto::no_rosto(f, 0.16), -0.008);
			m.chama("bola", {onde, Var::vector3(0.016, 0.038, 0.026) * tamanho, pele, 7, 6, Basis::from_euler(Var::vector3(-0.15, 0.3 * lado, 0))});
			m.chama("bola", {onde + Var::vector3(0.006 * lado, 0.003, 0.004), Var::vector3(0.013, 0.024, 0.015) * tamanho, pele.darkened(0.3), 6, 4});
		}
	}
	cabelo(m, f);
	barba(m, f);
	return m.chama("fechar", {});
}

void Corpo::cabelo(Var m, Var f) {
	Tex tipo = f.get("cabelo"_t, "curto"_t);
	Var cor = f.at("cabelo_cor");
	Fixo r = cranio(f);
	Bol coberto = f.at("de_chapeu") || f.has("lenco"_t) || f.at("de_veu");
	if (tipo == "careca"_t || f.at("de_veu")) {
		return;
	}
	if (tipo == "calvo"_t) {  // só a coroa em volta
		Rosto::touca(m, f, cor, 0.011, true);
		return;
	}
	if (tipo == "raspado"_t) {
		Rosto::touca(m, f, cor.lerp(f.at("pele"), 0.15), 0.004);
		return;
	}
	// Cada cabelo tem a sua grossura: o curto de um não é o curto do outro.
	Rosto::touca(m, f, cor, (0.013 + 0.005 * Rosto::traco(f, "bochecha"_t)) * (coberto ? Var(0.7) : Var(1.0)));
	if (const Var caso_ = tipo; true) {
		if (caso_ == "crespo"_t) {  // o cabelo que cresce para cima e para os lados
			Flu cheio = 0.055 * f.get("volume"_t, 1.0);
			Rosto::touca(m, f, cor, (coberto ? Var(0.5) : Var(1.0)) * (0.02 + 1.15 * cheio), false, Rosto::LINHA, true);
			if (Rosto::detalhe == 1 && !coberto) {
				for (Var i : cada(14)) {
					Fixo p = espiral(i, 14);
					m.chama("bola", {Var::vector3(0, 0.215, -0.045) + p * Var::vector3(r.at("x") + cheio * 0.7, r.at("y") * 0.85 + cheio * 0.8, r.at("z") + cheio * 0.6), Vector3::ONE_ * 0.042, cor.lightened(0.03 * (i % 3)), 6, 4});
				}
			}
		} else if (caso_ == "cacheado"_t) {
			for (Var i : cada(16)) {
				Fixo p = espiral(i, 16);
				if (coberto && p.at("y") > 0.2) {
					continue;
				}
				m.chama("bola", {Var::vector3(0, 0.17, -0.045) + p * Var::vector3(r.at("x") + 0.01, r.at("y") + 0.005, r.at("z") + 0.005), Vector3::ONE_ * (0.05 + 0.008 * (i % 3)), cor.lightened(0.04 * (i % 3)), 6, 4});
			}
		} else if (caso_ == "liso"_t || caso_ == "ondulado"_t) {
			Flu longo = f.get("comprimento"_t, 0.2);
			m.chama("bola", {Var::vector3(0, 0.13 - longo * 0.5, -0.095), Var::vector3(r.at("x") - 0.005, 0.08 + longo * 0.62, 0.085), cor, 12, 7});
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				m.chama("bola", {Var::vector3((r.at("x") + 0.002) * lado, 0.12 - longo * 0.25, -0.03), Var::vector3(0.032, 0.07 + longo * 0.35, 0.06), cor, 8, 6});
				if (tipo == "ondulado"_t) {
					for (Var i : cada(4)) {
						m.chama("bola", {Var::vector3((r.at("x") - 0.01 - 0.03 * i) * lado, 0.02 - longo * 0.5 + 0.02 * (i % 2), -0.11), Vector3::ONE_ * 0.052, cor.lightened(0.05 * (i % 2)), 6, 4});
					}
				}
			}
		} else if (caso_ == "coque"_t) {
			m.chama("bola", {Var::vector3(0, 0.2, -0.215), Var::vector3(0.075, 0.075, 0.062), cor.lightened(0.04), 10, 6});
		} else if (caso_ == "coque_alto"_t) {
			if (!coberto) {
				m.chama("bola", {Var::vector3(0, 0.405, -0.06), Var::vector3(0.082, 0.07, 0.08), cor.lightened(0.04), 10, 6});
			}
		} else if (caso_ == "rabo"_t) {
			m.chama("bola", {Var::vector3(0, 0.22, -0.205), Var::vector3(0.05, 0.05, 0.05), Var::color(f.at("cor3")), 8, 5});
			m.chama("bola", {Var::vector3(0, 0.08, -0.235), Var::vector3(0.058, 0.15, 0.055), cor, 8, 6});
		} else if (caso_ == "trancas"_t) {
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				for (Var i : cada(6)) {
					m.chama("bola", {Var::vector3((0.155 + 0.004 * i) * lado, 0.09 - 0.05 * i, 0.0 + 0.018 * i), Vector3::ONE_ * (0.036 - 0.002 * i), cor.lightened(0.05 * (i % 2)), 6, 4});
				}
				m.chama("bola", {Var::vector3(0.18 * lado, -0.205, 0.105), Var::vector3(0.03, 0.014, 0.03), f.at("cor3"), 6, 4});
			}
		} else if (caso_ == "tranca"_t) {
			for (Var i : cada(8)) {
				m.chama("bola", {Var::vector3(0, 0.1 - 0.055 * i, -0.19 - 0.002 * i), Vector3::ONE_ * (0.045 - 0.002 * i), cor.lightened(0.05 * (i % 2)), 6, 4});
			}
		} else if (caso_ == "nago"_t) {  // as tranças rentes, da testa à nuca
			for (Var i : cada(5)) {
				Fixo x = Var(i - 2) * 0.062;
				for (Var n : cada(6)) {
					Fixo volta = 0.5 + n * 0.42;
					Fixo fundo = sqrt_(maxf_(0.05, 1.0 - pow_(x / (r.at("x") + 0.02), 2.0)));
					if (!(coberto && cos_(volta - 0.9) > 0.3)) {
						m.chama("bola", {Var::vector3(x, 0.19 + (r.at("y") + 0.004) * fundo * sin_(volta), -0.03 + (r.at("z") + 0.012) * fundo * cos_(volta)), Var::vector3(0.024, 0.026, 0.032), cor.lightened(0.07 * (n % 2)), 5, 3});
					}
				}
			}
		} else if (caso_ == "topete"_t) {
			if (!coberto) {
				m.chama("bola", {Var::vector3(0.03, 0.33, 0.075), Var::vector3(0.115, 0.045, 0.075), cor.lightened(0.03), 10, 6});
			}
		}
	}
}

// Pontos bem espalhados na metade de cima e de trás da cabeça: a mesma espiral do girassol.
Var Corpo::espiral(Int i, Int total) {
	Fixo y = 1.0 - 1.25 * (i + 0.5) / total;
	Fixo raio = sqrt_(maxf_(0.0, 1.0 - y * y));
	Fixo volta = i * 2.39996;  // o ângulo de ouro, em radianos
	Fixo p = Var::vector3(cos_(volta) * raio, y, sin_(volta) * raio);
	if (p.at("z") > 0.1 && p.at("y") < 0.75) {
		p["z"] = -p.at("z");  // nada na frente dos olhos
	}
	return p;
}

void Corpo::barba(Var m, Var f) {
	Tex tipo = f.get("barba"_t, "limpa"_t);
	Fixo pelo = Var::color(f.get("cor_barba"_t, f.at("cabelo_cor")));
	Fixo labio = Rosto::boca(f) + 0.0215;  // o meio entre o nariz e a boca
	if (Var::lista({"bigode"_t, "cavanhaque"_t, "cheia"_t, "comprida"_t}).contem(tipo)) {
		for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
			EmOrdem{[&](const Var& o1, const Var& o2) { return m.chama("cano", {o1, o2, 0.0115, 0.011, pelo, 6}); }, Rosto::frente(f, 0.003 * lado, labio, 0.002), Rosto::frente(f, 0.032 * lado, labio - 0.003, 0.002)}.valor();
			EmOrdem{[&](const Var& o1, const Var& o2) { return m.chama("cano", {o1, o2, 0.011, 0.004, pelo, 6}); }, Rosto::frente(f, 0.032 * lado, labio - 0.003, 0.002), Rosto::frente(f, 0.066 * lado, labio - 0.02, 0.001)}.valor();
		}
	}
	if (const Var caso_ = tipo; true) {
		if (caso_ == "bigodao"_t) {  // as pontas sobem
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				EmOrdem{[&](const Var& o1, const Var& o2) { return m.chama("cano", {o1, o2, 0.017, 0.015, pelo, 7}); }, Rosto::frente(f, 0.0, labio, 0.006), Rosto::frente(f, 0.066 * lado, labio - 0.012, 0.008)}.valor();
				EmOrdem{[&](const Var& o1, const Var& o2) { return m.chama("cano", {o1, o2, 0.015, 0.003, pelo, 7}); }, Rosto::frente(f, 0.064 * lado, labio - 0.012, 0.008), Rosto::frente(f, 0.108 * lado, labio + 0.024, 0.018)}.valor();
			}
		} else if (caso_ == "cavanhaque"_t) {
			Fixo fim = Rosto::frente(f, 0, Rosto::no_rosto(f, 0.03));
			m.chama("bola", {fim + Var::vector3(0, -0.012, -0.004), Var::vector3(0.034, 0.05, 0.026), pelo, 9, 6});
		} else if (caso_ == "cheia"_t || caso_ == "comprida"_t) {
			m.chama("bola", {Var::vector3(0, 0.034, 0.02), Var::vector3(0.137 * f.get("rosto"_t, 1.0), 0.088, 0.141), pelo, 16, 8});
			m.chama("bola", {Var::vector3(0, 0.0, 0.07), Var::vector3(0.088, 0.062, 0.086), pelo.lightened(0.03), 12, 7});
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				m.chama("bola", {Var::vector3(0.136 * f.get("rosto"_t, 1.0) * lado, 0.1, 0.02), Var::vector3(0.019, 0.062, 0.04), pelo, 8, 6});
			}
			if (tipo == "comprida"_t) {
				m.chama("bola", {Var::vector3(0, -0.07, 0.085), Var::vector3(0.095, 0.145, 0.065), pelo.lightened(0.08), 10, 7});
			}
		} else if (caso_ == "costeletas"_t) {
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				m.chama("bola", {Var::vector3(0.13 * f.get("rosto"_t, 1.0) * lado, 0.112, 0.036), Var::vector3(0.02, 0.056, 0.036), pelo, 8, 6});
			}
		}
	}
}

// O que só se vê de perto: olhos, sobrancelhas, óculos e as marcas da vida. Some a 20 metros.
Var Corpo::rosto(Var f) {
	Fixo m = novo<Malha>();
	Rosto::olhos(m, f);
	Rosto::sobrancelhas(m, f);
	Rosto::marcas(m, f);
	Rosto::sintomas(m, f);
	if (f.get("oculos"_t, false)) {
		for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
			Fixo o = Rosto::olho(f, lado);
			Fixo olho = Rosto::frente(f, o.at("x"), o.at("y"));
			Fixo antes = Vector3::INF_;
			for (Var i : cada(11)) {
				Fixo volta = Var(TAU_ * i) / 10.0;
				Fixo p = olho + Var::vector3(0.041 * cos_(volta), 0.039 * sin_(volta), 0.027);
				if (antes != Vector3::INF_) {
					m.chama("cano", {antes, p, 0.0035, 0.0035, METAL, 4});
				}
				antes = p;
			}
			m.chama("cano", {olho + Var::vector3(0.041 * lado, 0, 0.027), Var::vector3(cranio(f).at("x") * lado, 0.18, 0.0), 0.003, 0.003, METAL, 4});
		}
		EmOrdem{[&](const Var& o1, const Var& o2) { return m.chama("cano", {o1, o2, 0.0035, 0.0035, METAL, 4}); }, Rosto::frente(f, -0.02, 0.19, 0.01), Rosto::frente(f, 0.02, 0.19, 0.01)}.valor();
	}
	if (f.get("brincos"_t, false)) {
		for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
			m.chama("bola", {Var::vector3((cranio(f).at("x") + 0.012) * lado, 0.1, 0.002), Vector3::ONE_ * 0.014, METAL, 6, 4});
		}
	}
	return m.chama("fechar", {});
}

// --- O que vai na cabeça -----------------------------------------------------
// O zero daqui é o nó do chapéu, 29 cm acima da base do pescoço.
Var Corpo::chapeu(Var f) {
	Fixo m = novo<Malha>();
	Fixo r = cranio(f);
	Var cor = f.at("feltro");
	if (f.at("de_veu")) {
		Fixo veu = Var::color(f.get("veu"_t, "22222a"_t));
		Rosto::touca(m, f, veu, 0.03, false, Rosto::VEU);
		descer(m);
		m.chama("torno", {Var::lista({Var::lista({-0.2, r.at("x") + 0.03, 0.15, -0.06}), Var::lista({-0.5, 0.22, 0.15, -0.09})}), lisa(veu), 10, PI_ * 0.42, PI_ * 1.58});
		// A tira branca da testa.
		m.chama("torno", {Var::lista({Var::lista({0.0, 0.142, 0.14, 0.0}), Var::lista({-0.045, 0.158, 0.156, 0.0})}), lisa(BRANCO), 10, -1.1, 1.1});
		return m.chama("fechar", {});
	}
	if (f.has("lenco"_t) && !f.at("de_chapeu")) {
		Fixo pano = Var::color(f.at("lenco"));
		Rosto::touca(m, f, pano, 0.02, false, Rosto::LENCO);
		descer(m);
		m.chama("bola", {Var::vector3(0, -0.2, -0.2), Var::vector3(0.04, 0.035, 0.03), pano.darkened(0.12), 7, 5});
		for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
			m.chama("cano", {Var::vector3(0, -0.2, -0.205), Var::vector3(0.07 * lado, -0.34, -0.225), 0.022, 0.035, pano.darkened(0.06), 5});
		}
		return m.chama("fechar", {});
	}
	if (!f.at("de_chapeu")) {
		return Var();
	}
	Fixo fita = Var::color(f.get("fita"_t, cor.darkened(0.45).to_html(false)));
	Fixo l = r.at("x") / 0.162;  // a copa acompanha a largura da cabeça
	Tex tipo = (f.at("cangaco") ? Var("cangaceiro"_t) : Var(f.get("chapeu"_t, "feltro"_t)));
	if (const Var caso_ = tipo; true) {
		if (caso_ == "feltro"_t || caso_ == "panama"_t) {
			aba(m, cor, 0.3, 0.018, -0.012);
			m.chama("torno", {Var::lista({Var::lista({0.15, 0.03, 0.03, 0.0}), Var::lista({0.165, 0.1, 0.105, 0.0}), Var::lista({0.15, 0.142 * l, 0.15, 0.0}), Var::lista({0.0, 0.18 * l, 0.186, 0.0})}), lisa(cor), 14});
			m.chama("torno", {Var::lista({Var::lista({0.042, 0.176 * l, 0.182, 0.0}), Var::lista({0.004, 0.186 * l, 0.191, 0.0})}), lisa(fita), 14});
		} else if (caso_ == "palha"_t) {
			aba(m, cor, 0.37, 0.012, -0.05);
			m.chama("torno", {Var::lista({Var::lista({0.15, 0.01, 0.01, 0.0}), Var::lista({0.145, 0.11, 0.115, 0.0}), Var::lista({0.0, 0.181 * l, 0.187, 0.0})}), funcao([=](Int i, Int j) -> Var { return (Var(i + j) % 2 ? Var(cor) : Var(cor.darkened(0.08))); }), 14});
			m.chama("torno", {Var::lista({Var::lista({0.035, 0.178 * l, 0.184, 0.0}), Var::lista({0.004, 0.187 * l, 0.192, 0.0})}), lisa(fita), 14});
		} else if (caso_ == "couro"_t) {  // o do vaqueiro: copa redonda e barbicacho
			aba(m, cor, 0.28, 0.02, 0.022);
			cupula(m, 0.13, Var::vector2(0.187 * l, 0.192), cor);
			m.chama("torno", {Var::lista({Var::lista({0.03, 0.182 * l, 0.187, 0.0}), Var::lista({0.015, 0.187 * l, 0.192, 0.0})}), lisa(Var::color("d9b98a"_t)), 14});
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				m.chama("cano", {Var::vector3((r.at("x") + 0.012) * lado, -0.03, 0.03), Var::vector3(0.0, -0.32, 0.12), 0.006, 0.006, Var::color("d9b98a"_t), 4});
			}
		} else if (caso_ == "coco"_t) {
			aba(m, cor, 0.245, 0.02, 0.03);
			cupula(m, 0.155, Var::vector2(0.183 * l, 0.188), cor);
			m.chama("torno", {Var::lista({Var::lista({0.045, 0.181 * l, 0.186, 0.0}), Var::lista({0.004, 0.188 * l, 0.193, 0.0})}), lisa(fita), 14});
		} else if (caso_ == "cartola"_t) {
			aba(m, cor, 0.26, 0.02, 0.022);
			m.chama("torno", {Var::lista({Var::lista({0.3, 0.01, 0.01, 0.0}), Var::lista({0.298, 0.172 * l, 0.176, 0.0}), Var::lista({0.14, 0.16 * l, 0.165, 0.0}), Var::lista({0.0, 0.181 * l, 0.187, 0.0})}), lisa(cor), 14});
			m.chama("torno", {Var::lista({Var::lista({0.05, 0.178 * l, 0.183, 0.0}), Var::lista({0.004, 0.187 * l, 0.192, 0.0})}), lisa(fita), 14});
		} else if (caso_ == "cangaceiro"_t) {  // o do vaqueiro, com a aba da frente quebrada. Estrela e moeda no chapéu são de uns 50 anos depois.
			aba(m, cor, 0.235, 0.018, 0.01);
			cupula(m, 0.13, Var::vector2(0.185 * l, 0.19), cor);
			m.chama("meia_lua", {0.205, 0.235, 0.115, cor.lightened(0.06)});
			m.chama("torno", {Var::lista({Var::lista({0.03, 0.18 * l, 0.185, 0.0}), Var::lista({0.015, 0.185 * l, 0.19, 0.0})}), lisa(Var::color("b08a5c"_t)), 14});
			for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
				m.chama("cano", {Var::vector3((r.at("x") + 0.012) * lado, -0.03, 0.03), Var::vector3(0.0, -0.32, 0.12), 0.006, 0.006, Var::color("b08a5c"_t), 4});
			}
		} else if (caso_ == "quepe"_t) {  // o boné da farda
			m.chama("torno", {Var::lista({Var::lista({0.12, 0.01, 0.01, 0.02}), Var::lista({0.125, 0.15 * l, 0.15, 0.02}), Var::lista({0.0, 0.18 * l, 0.186, 0.0}), Var::lista({-0.03, 0.182 * l, 0.188, 0.0})}), lisa(cor), 14});
			m.chama("torno", {Var::lista({Var::lista({0.015, 0.181 * l, 0.187, 0.0}), Var::lista({-0.03, 0.187 * l, 0.193, 0.0})}), lisa(f.at("cor3")), 14});
			m.chama("bola", {Var::vector3(0, -0.03, 0.2), Var::vector3(0.12, 0.012, 0.075), Var::color("14110f"_t), 12, 4});
			m.chama("bola", {Var::vector3(0, 0.06, 0.176), Var::vector3(0.025, 0.025, 0.01), METAL, 6, 4});
		} else if (caso_ == "gorro"_t) {
			cupula(m, 0.105, Var::vector2(0.188 * l, 0.194), cor, -0.045);
			m.chama("torno", {Var::lista({Var::lista({-0.01, 0.19 * l, 0.196, 0.0}), Var::lista({-0.05, 0.19 * l, 0.197, 0.0})}), lisa(cor.darkened(0.2)), 14});
		}
	}
	// O chapéu assenta na testa: a cabeça esculpida é mais fina ali do que era a bola.
	for (Var i : cada(m.at("pontos").size())) {
		m.at("pontos")[i] = Var::vector3(m.at("pontos").at(i).at("x") * 0.9, m.at("pontos").at(i).at("y") - 0.014, m.at("pontos").at(i).at("z") * 0.9);
	}
	return m.chama("fechar", {});
}

// A copa redonda: só a metade de cima de uma bola.
void Corpo::cupula(Var m, Flu alto, Var raios, Var cor, Flu base) {
	Fixo aneis = Var::lista({});
	for (Var i : cada(7)) {
		Fixo volta = maxf_(0.04, Var(PI_ / 2 * i) / 6.0);
		aneis.append(Var::lista({base + alto * cos_(volta), raios.at("x") * sin_(volta), raios.at("y") * sin_(volta), 0.0}));
	}
	m.chama("torno", {aneis, lisa(cor), 14});
}

// O que foi medido a partir do pescoço passa a contar a partir do nó do chapéu.
void Corpo::descer(Var m) {
	for (Var i : cada(m.at("pontos").size())) {
		m.at("pontos")[i] = m.at("pontos").at(i) - Var::vector3(0, 0.29, 0);
	}
}

// A aba, por cima e por baixo. "cai" é quanto a beirada desce (ou sobe, se positivo).
void Corpo::aba(Var m, Var cor, Flu raio, Flu grossa, Flu cai) {
	m.chama("torno", {Var::lista({Var::lista({grossa, 0.12, 0.12, 0.0}), Var::lista({grossa / 2 + cai * 0.35, raio * 0.75, raio * 0.77, 0.0}), Var::lista({cai, raio, raio * 1.03, 0.0}), Var::lista({cai - grossa / 2, raio, raio * 1.03, 0.0}), Var::lista({Var(-grossa) / 2, 0.12, 0.12, 0.0})}), lisa(cor), 18});
}

static const Classe::Registro registro_Corpo("corpo", {
	{"juntas", [](const Args& a) -> Var { return Var(Corpo::juntas(a[0])); }},
	{"so_dele", [](const Args& a) -> Var { return (Corpo::so_dele(a[0]), Var()); }},
	{"adoecer", [](const Args& a) -> Var { return Var(Corpo::adoecer(a[0], a[1])); }},
	{"mal", [](const Args& a) -> Var { return Var(Corpo::mal(a[0], a[1])); }},
	{"fazer", [](const Args& a) -> Var { return Var(Corpo::fazer(a[0])); }},
	{"lisa", [](const Args& a) -> Var { return Var(Corpo::lisa(a[0])); }},
	{"anel", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Corpo::anel(a[0], a[1])) : Var(Corpo::anel(a[0], a[1], a[2])); }},
	{"largura", [](const Args& a) -> Var { return Var(Corpo::largura(a[0], a[1])); }},
	{"na_frente", [](const Args& a) -> Var { return a.size() <= 3 ? Var(Corpo::na_frente(a[0], a[1], a[2])) : Var(Corpo::na_frente(a[0], a[1], a[2], a[3])); }},
	{"cascas", [](const Args& a) -> Var { return a.size() <= 4 ? Var(Corpo::cascas(a[0], a[1], a[2], a[3])) : Var(Corpo::cascas(a[0], a[1], a[2], a[3], a[4])); }},
	{"tronco", [](const Args& a) -> Var { return Var(Corpo::tronco(a[0])); }},
	{"vestir", [](const Args& a) -> Var { return (Corpo::vestir(a[0], a[1], a[2]), Var()); }},
	{"cruz", [](const Args& a) -> Var { return (Corpo::cruz(a[0], a[1], a[2]), Var()); }},
	{"tira", [](const Args& a) -> Var { return (Corpo::tira(a[0], a[1], a[2], a[3], a[4], a[5]), Var()); }},
	{"faixa", [](const Args& a) -> Var { return (Corpo::faixa(a[0], a[1], a[2], a[3], a[4]), Var()); }},
	{"saia", [](const Args& a) -> Var { return Var(Corpo::saia(a[0])); }},
	{"calca", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Corpo::calca(a[0])) : Var(Corpo::calca(a[0], a[1])); }},
	{"manga", [](const Args& a) -> Var { return Var(Corpo::manga(a[0])); }},
	{"antebraco", [](const Args& a) -> Var { return Var(Corpo::antebraco(a[0], a[1])); }},
	{"ferir", [](const Args& a) -> Var { return (Corpo::ferir(a[0], a[1], a[2], a[3]), Var()); }},
	{"mao", [](const Args& a) -> Var { return (Corpo::mao(a[0], a[1], a[2], a[3]), Var()); }},
	{"cranio", [](const Args& a) -> Var { return Var(Corpo::cranio(a[0])); }},
	{"cabeca", [](const Args& a) -> Var { return Var(Corpo::cabeca(a[0])); }},
	{"cabelo", [](const Args& a) -> Var { return (Corpo::cabelo(a[0], a[1]), Var()); }},
	{"espiral", [](const Args& a) -> Var { return Var(Corpo::espiral(a[0], a[1])); }},
	{"barba", [](const Args& a) -> Var { return (Corpo::barba(a[0], a[1]), Var()); }},
	{"rosto", [](const Args& a) -> Var { return Var(Corpo::rosto(a[0])); }},
	{"chapeu", [](const Args& a) -> Var { return Var(Corpo::chapeu(a[0])); }},
	{"cupula", [](const Args& a) -> Var { return a.size() <= 4 ? (Corpo::cupula(a[0], a[1], a[2], a[3]), Var()) : (Corpo::cupula(a[0], a[1], a[2], a[3], a[4]), Var()); }},
	{"descer", [](const Args& a) -> Var { return (Corpo::descer(a[0]), Var()); }},
	{"aba", [](const Args& a) -> Var { return (Corpo::aba(a[0], a[1], a[2], a[3], a[4]), Var()); }},
}, &Corpo::preparar);

}  // namespace doutor
