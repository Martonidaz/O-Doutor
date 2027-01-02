// Escrito por ferramentas/gd_para_cpp.py a partir de vila/rosto.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Rosto.h"


namespace doutor {

// O rosto esculpido. Antes a cabeça era uma bola com outra bola no queixo, e todo mundo tinha a mesma cara.
// Agora ela é uma pele só: um perfil dá a largura e a fundura em cada altura, e pequenos morros e covas
// (a curva do sino, e^(-d²)) fazem sobrancelha, órbita, nariz, maçã, boca e queixo. Os números de cada
// pessoa vêm de vila/tracos.gd, e por isso não há dois rostos iguais.

Var Rosto::MEIO;
// o centro da cabeça, a partir da base do pescoço
// O perfil, de cima para baixo: a altura e, em cada uma, metade da largura, quanto vai para a frente e para trás.
Var Rosto::ALTURAS;
Var Rosto::PERFIL;
Var Rosto::NADA;
// um só, para não criar um dicionário a cada pergunta: um rosto faz vinte mil
Var Rosto::detalhe;
// 2 é para quem tem placa de sobra: a versão do Unreal
// Um traço da pessoa, de -1 a 1. Zero é o rosto médio.
// A altura "de fábrica": desfaz o rosto comprido ou curto, para achar o olho no lugar do olho.
// Quanto de um sinal da doença esta pessoa mostra hoje (regras/quadro.gd). Zero é quem está bom.
// Onde ficam os olhos e a boca desta pessoa.
// Quanto a pele sobe ou desce em cada ponto da frente, em metros.
// A órbita: a cova onde mora o olho.
// O nariz: sobe da raiz até a ponta, e cai de uma vez para o lábio.
// A boca: dois morrinhos e um vinco no meio. O vinco sobe nos cantos de quem ri à toa.
// Maçãs, bochechas, queixo e, nos mais velhos, o sulco que desce do nariz.
// Quanto o canto da boca sobe (ou cai) em cada ponto, e a boca torta de quem nasceu assim.
// O ponto do rosto em (x, y), visto de frente.
// --- A cor de cada ponto -----------------------------------------------------
// A pele não é uma tinta só. O sol escurece o nariz e as maçãs, o chapéu guarda a testa, o sangue aparece no lábio.
// A linha do chapéu: dali para cima o sol nunca chegou.
// da orelha para trás não há lábio, olho, barba nem marca
// O lábio.
// A febre acende as maçãs; o resfriado, a ponta do nariz; a falta de ar deixa azul em volta da boca.
// roxas no escorbuto, claras no mal de Lázaro
// As narinas.
// As marcas que são só cor: queimadura, vitiligo, pano da gravidez, manchas da idade.
// a borda de uma mancha nunca é lisa
// a mancha cor de vinho, de nascença
// --- A forma -----------------------------------------------------------------
// As colunas se juntam na frente, onde está o que se olha: o cubo espalha as de trás.
// --- Cabelo ------------------------------------------------------------------
// A linha do cabelo: a altura em que ele começa, para cada volta da cabeça (0 é a frente, PI é a nuca).
Var Rosto::VOLTAS;
Var Rosto::LINHA;
// O lenço amarrado cobre as orelhas, e o véu da freira só deixa o rosto.
Var Rosto::LENCO;
Var Rosto::VEU;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Rosto::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	MEIO = Var::vector3(0, 0.16, 0);
	ALTURAS = Var::lista({0.35, 0.338, 0.305, 0.262, 0.215, 0.185, 0.14, 0.10, 0.06, 0.02, -0.012, -0.03});
	PERFIL = Var::lista({
		Var::vector3(0.0, 0.0, 0.0),
		Var::vector3(0.07, 0.066, 0.082),
		Var::vector3(0.122, 0.116, 0.136),
		Var::vector3(0.15, 0.146, 0.163),
		Var::vector3(0.156, 0.155, 0.17),
		Var::vector3(0.156, 0.152, 0.17),
		Var::vector3(0.152, 0.15, 0.158),
		Var::vector3(0.141, 0.145, 0.134),
		Var::vector3(0.121, 0.138, 0.104),
		Var::vector3(0.084, 0.132, 0.072),
		Var::vector3(0.052, 0.108, 0.05),
		Var::vector3(0.0, 0.03, 0.02)
	});
	NADA = Var::dicio({});
	detalhe = 1;
	VOLTAS = Var::lista({0.0, 0.55, 0.95, 1.2, 1.36, 1.5, 1.95, 2.4, 3.1416});
	LINHA = Var::lista({0.288, 0.284, 0.262, 0.215, 0.15, 0.178, 0.165, 0.07, 0.03});
	LENCO = Var::lista({0.272, 0.268, 0.246, 0.19, 0.13, 0.09, 0.05, 0.03, 0.0});
	VEU = Var::lista({0.262, 0.256, 0.226, 0.15, 0.07, 0.03, 0.0, -0.01, -0.02});
}

Flu Rosto::sino(Flu d, Flu largo) {
	return exp_(-pow_(d / largo, 2.0));
}

Flu Rosto::traco(Var f, Tex nome) {
	return f.get("tracos"_t, NADA).get(nome, 0.0);
}

Flu Rosto::medida(Var f, Flu y) {
	return (y - MEIO.at("y")) / f.get("comprido"_t, 1.0) + MEIO.at("y");
}

Flu Rosto::mal(Var f, Tex qual) {
	return f.get("quadro"_t, NADA).get(qual, 0.0);
}

Flu Rosto::no_rosto(Var f, Flu y) {
	return (y - MEIO.at("y")) * f.get("comprido"_t, 1.0) + MEIO.at("y");
}

Var Rosto::perfil(Var f, Flu y) {
	Fixo h = clampf_(medida(f, y), ALTURAS.at(-1), ALTURAS.at(0));
	Fixo i = 0;
	while (i < (ALTURAS.size() - 2) && h < ALTURAS.at(i + 1)) {
		i += 1;
	}
	Fixo t = (ALTURAS.at(i) - h) / (ALTURAS.at(i) - ALTURAS.at(i + 1));
	Fixo p = PERFIL.at(i).cubic_interpolate(PERFIL.at(i + 1), PERFIL.at(maxi_(i - 1, 0)), PERFIL.at(mini_(i + 2, PERFIL.size() - 1)), t);
	p = p.max(Vector3::ZERO_);
	Flu queixo = f.get("queixo"_t, 1.0);
	p["x"] *= f.get("rosto"_t, 1.0) * (1.0 + 0.07 * traco(f, "testa"_t) * sino(h - 0.275, 0.04) + 0.06 * traco(f, "macas"_t) * sino(h - 0.145, 0.03) + (0.14 * traco(f, "mandibula"_t) - (f.at("dela") ? Var(0.06) : Var(0.0)) - 0.08 * f.at("crianca")) * sino(h - 0.065, 0.04) + (1.6 * (queixo - 1.0) + 0.16 * traco(f, "queixo_largo"_t)) * sino(h - 0.012, 0.035));
	p["y"] += 0.013 * traco(f, "queixo_frente"_t) * sino(h - 0.018, 0.035) + 0.008 * traco(f, "testa_frente"_t) * sino(h - 0.27, 0.04);
	p["y"] += 0.016 * maxf_(0.0, traco(f, "papada"_t)) * sino(h + 0.012, 0.022);
	return p;
}

Var Rosto::olho(Var f, Flu lado) {
	return Var::vector2((0.061 + 0.007 * traco(f, "olho_longe"_t)) * lado, no_rosto(f, 0.188 + 0.006 * traco(f, "olho_alto"_t) + 0.0035 * traco(f, "torto"_t) * lado));
}

Flu Rosto::boca(Var f) {
	return no_rosto(f, 0.088 + 0.006 * traco(f, "boca_alta"_t));
}

Flu Rosto::ponta_do_nariz(Var f) {
	return 0.137 + 0.008 * traco(f, "nariz_ponta"_t);
}

Flu Rosto::relevo(Var f, Flu x, Flu y) {
	Fixo h = medida(f, y);
	if (h > 0.262 || h < -0.02) {
		return 0.0;
	}
	Fixo lado = signf_(x);
	Fixo ax = absf_(x);
	Fixo r = (0.005 + 0.005 * traco(f, "arco"_t) - (f.at("dela") ? Var(0.003) : Var(0.0))) * sino(ax - 0.055, 0.042) * sino(h - 0.222, 0.014);
	Fixo o = olho(f, (lado != 0 ? Var(lado) : Var(1.0)));
	r -= (0.013 + 0.005 * traco(f, "olho_fundo"_t)) * sino(x - o.at("x"), 0.031) * sino(y - o.at("y"), 0.019);
	Flu largo = f.get("nariz"_t, 1.0);
	Fixo raiz = 0.214;
	Fixo ponta = ponta_do_nariz(f);
	Flu altura_da_ponta = 0.033 + 0.011 * traco(f, "nariz_frente"_t) - 0.008 * f.at("crianca") - (f.at("dela") ? Var(0.003) : Var(0.0));
	Fixo desce = clampf_((raiz - h) / (raiz - ponta), 0.0, 1.0);
	Flu eixo = 0.009 * traco(f, "nariz_torto"_t) * desce;
	Fixo alto = lerpf_(0.003 + 0.005 * (traco(f, "nariz_ponte"_t) + 0.4), altura_da_ponta, pow_(desce, 1.2)) + 0.009 * traco(f, "nariz_dorso"_t) * sin_(PI_ * minf_(desce * 1.15, 1.0));
	if (h < ponta) {
		alto *= smoothstep_(0.02, 0.0, ponta - h);
	} else if (h > raiz) {
		alto *= smoothstep_(0.02, 0.0, h - raiz);
	}
	r += alto * sino(x - eixo, lerpf_(0.0125, 0.0165 * lerpf_(1.0, largo, 0.8), desce));
	r += 0.015 * sino(absf_(x - eixo) - 0.0205 * largo * (1.0 + 0.14 * traco(f, "nariz_asas"_t)), 0.0105) * sino(Var(h - ponta) + 0.006, 0.0115);
	Fixo larga = 0.045 + 0.01 * traco(f, "boca_larga"_t);
	Fixo vinco = boca(f) + canto(f, x, larga);
	Fixo dentro = smoothstep_(1.2, 0.75, ax / larga);
	Fixo labios = 0.0075 + 0.0045 * traco(f, "labios"_t);
	r += labios * dentro * (sino(Var(y - vinco) - 0.008, 0.0068) + 1.15 * sino(Var(y - vinco) + 0.0095, 0.008)) - 0.006 * dentro * sino(y - vinco, 0.0036);
	r += (0.003 + 0.007 * traco(f, "macas"_t)) * sino(ax - 0.094, 0.03) * sino(h - 0.15, 0.02);
	r += (0.009 * traco(f, "bochecha"_t) + 0.006 * f.at("crianca")) * sino(ax - 0.084, 0.032) * sino(h - 0.108, 0.03);
	r += 0.007 * sino(x, 0.032) * sino(h - 0.022, 0.017);
	if (traco(f, "covinha"_t) > 0.55) {
		r -= 0.006 * sino(x, 0.0065) * sino(h - 0.02, 0.014);
	}
	if (f.get("rugas"_t, false)) {
		r -= 0.0045 * sino(ax - lerpf_(0.034, 0.062, clampf_(Var(0.128 - h) / 0.055, 0.0, 1.0)), 0.0055) * smoothstep_(0.065, 0.08, h) * smoothstep_(0.14, 0.125, h);
		r -= 0.003 * sino(ax - 0.088, 0.03) * sino(h - 0.1, 0.02);
	}
	return r;
}

Flu Rosto::canto(Var f, Flu x, Flu larga) {
	return 0.011 * traco(f, "sorriso"_t) * pow_(x / larga, 2.0) + 0.0035 * traco(f, "torto"_t) * x / larga;
}

Var Rosto::frente(Var f, Flu x, Flu y, Flu folga) {
	Fixo p = perfil(f, y);
	return Var::vector3(x, y, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, p.at("y") * sqrt_(maxf_(0.0, 1.0 - pow_(x / maxf_(p.at("x"), 0.001), 2.0))), relevo(f, x, y)}.valor() + folga);
}

Var Rosto::cor(Var f, Flu x, Flu y, Flu z) {
	Fixo h = medida(f, y);
	Var pele = f.at("pele");
	Fixo ax = absf_(x);
	Fixo na_frente = smoothstep_(-0.02, 0.06, z);
	Flu sol = traco(f, "sol"_t);
	Fixo queimada = sol * (0.45 + 0.55 * maxf_(sino(x, 0.03) * sino(h - 0.15, 0.035), sino(ax - 0.085, 0.04) * sino(h - 0.15, 0.03)));
	Fixo c = pele.lerp(f.at("queimado"), queimada);
	if (f.at("de_chapeu") || f.has("lenco"_t)) {
		c = c.lerp(f.at("guardada"), 0.85 * sol * smoothstep_(0.236, 0.248, h));
	}
	if (z < -0.07 && !f.has("quadro"_t)) {
		return c;
	}
	c = c.lerp(pele.lerp(Var::color("a8402c"_t), 0.3), 0.35 * sino(ax - 0.088, 0.035) * sino(h - 0.125, 0.028) * na_frente * f.at("pele_clara"));
	Fixo o = olho(f, (x != 0 ? Var(signf_(x)) : Var(1.0)));
	c = c.darkened(clampf_(0.12 + 0.3 * maxf_(0.0, traco(f, "olheira"_t)), 0.0, 0.5) * sino(x - o.at("x"), 0.034) * sino(Var(y - o.at("y")) + 0.006, 0.02) * na_frente);
	Fixo larga = 0.045 + 0.01 * traco(f, "boca_larga"_t);
	Fixo vinco = boca(f) + canto(f, x, larga);
	Fixo labio = smoothstep_(1.05, 0.85, ax / larga) * na_frente * smoothstep_(0.019 + 0.004 * traco(f, "labios"_t), 0.011, absf_(Var(y - vinco) + 0.001));
	Fixo boca_dele = pele.lerp(Var::color("8a2f2c"_t), 0.42).darkened(0.1);
	if (f.has("quadro"_t)) {
		c = c.lerp(Var::color("b8382c"_t).darkened(0.45 * (1.0 - pele.at("v"))), 0.5 * clampf_(mal(f, "rubor"_t), 0.0, 1.0) * sino(ax - 0.085, 0.045) * sino(h - 0.14, 0.035) * na_frente);
		c = c.lerp(Var::color("c0392f"_t).darkened(0.45 * (1.0 - pele.at("v"))), 0.62 * clampf_(mal(f, "nariz_vermelho"_t), 0.0, 1.0) * sino(x, 0.032) * sino(h - 0.136, 0.022) * na_frente);
		c = c.lerp(Var::color("4f5a78"_t).darkened(0.4 * (1.0 - pele.at("v"))), 0.4 * clampf_(mal(f, "azulado"_t), 0.0, 1.0) * sino(x, 0.07) * sino(y - vinco, 0.032) * na_frente);
		c = c.lerp(Var::color("b04038"_t).darkened(0.4 * (1.0 - pele.at("v"))), 0.4 * clampf_(mal(f, "olho_vermelho"_t), 0.0, 1.0) * sino(x - o.at("x"), 0.036) * sino(y - o.at("y"), 0.02) * na_frente);
		boca_dele = boca_dele.lerp(Var::color("56608a"_t), 0.6 * clampf_(mal(f, "azulado"_t), 0.0, 1.0)).lerp(Var::color("c9b0a0"_t).darkened(0.5 * (1.0 - pele.at("v"))), 0.6 * clampf_(maxf_(mal(f, "labio_seco"_t), mal(f, "palidez"_t) * 0.8), 0.0, 1.0));
		if (mal(f, "manchas"_t) > 0.0) {
			Fixo onda = sin_(Var(x * 71.0) + 1.3) * sin_(Var(h * 63.0) + 0.4) + 0.4 * sin_(x * 133.0 + h * 97.0);
			Fixo tinta = (f.at("quadro").at("doenca") == "lazaro"_t ? Var(Var::color("e3b49a"_t).darkened(0.35 * (1.0 - pele.at("v")))) : Var(pele.lerp(Var::color("5a2440"_t), 0.6)));
			c = c.lerp(tinta, 0.6 * clampf_(mal(f, "manchas"_t), 0.0, 1.0) * smoothstep_(0.62, 0.85, onda));
		}
	}
	c = c.lerp(boca_dele, 0.85 * labio);
	c = c.lerp(Var::color("7c0f14"_t), clampf_(mal(f, "gengiva"_t), 0.0, 1.0) * 0.9 * smoothstep_(1.0, 0.8, ax / larga) * na_frente * sino(Var(y - vinco) + 0.003, 0.0055));
	c = c.darkened(0.6 * smoothstep_(1.0, 0.85, ax / larga) * na_frente * sino(y - vinco, 0.0026));
	c = c.darkened(0.55 * sino(ax - 0.0125 * f.get("nariz"_t, 1.0), 0.0065) * sino(Var(h - ponta_do_nariz(f)) + 0.0155, 0.005) * na_frente);
	if (f.get("barba"_t, ""_t) == "por_fazer"_t) {
		c = c.lerp(f.at("cabelo_cor"), 0.3 * smoothstep_(0.125, 0.1, h) * (1.0 - labio) * smoothstep_(-0.06, 0.02, z));
	} else if (!f.at("dela") && f.at("crianca") < 0.1 && Var::lista({"limpa"_t, "bigode"_t, "bigodao"_t, "costeletas"_t}).contem(f.get("barba"_t, "limpa"_t))) {
		c = c.lerp(f.at("cabelo_cor"), 0.1 * smoothstep_(0.115, 0.09, h) * (1.0 - labio) * smoothstep_(-0.06, 0.02, z));
	}
	for (Var marca : cada(f.get("tracos"_t, Var::dicio({})).get("marcas"_t, Var::lista({})))) {
		c = manchar(f, marca, c, x, h, z);
	}
	return c;
}

Var Rosto::manchar(Var f, Var marca, Var c, Flu x, Flu h, Flu z) {
	Flu lado = marca.at(1);
	Fixo onda = 0.006 * sin_(x * 190.0 + lado) + 0.005 * sin_(h * 230.0);
	if (const Var caso_ = marca.at(0); true) {
		if (caso_ == "queimadura"_t) {
			Fixo d = Var::vector2(x - 0.11 * lado, h - 0.11).length() + onda;
			return c.lerp(Var::color(f.at("pele")).lerp(Var::color("c46a58"_t), 0.55).lightened(0.08), 0.8 * smoothstep_(0.066, 0.05, d) * smoothstep_(-0.07, -0.02, z));
		} else if (caso_ == "vitiligo"_t) {
			Fixo d = minf_(Var::vector2(x - 0.07 * lado, h - 0.215).length() * 1.1, Var::vector2(x + 0.03 * lado, h - 0.055).length()) + onda;
			return c.lerp(Var::color("e6c8b0"_t), 0.85 * smoothstep_(0.045, 0.036, d) * smoothstep_(0.0, 0.05, z));
		} else if (caso_ == "melasma"_t) {
			Fixo d = sino(absf_(x) - 0.08, 0.03) * sino(h - 0.15 + onda, 0.016) + 0.7 * sino(x, 0.05) * sino(h - 0.245, 0.014);
			return c.darkened(0.3 * clampf_(d * 1.4, 0.0, 1.0) * smoothstep_(0.0, 0.05, z));
		} else if (caso_ == "nascenca"_t) {
			Fixo d = Var::vector2(Var(x - 0.075 * lado) * 0.9, Var(h - 0.2) * 0.75).length() + onda;
			return c.lerp(Var::color(f.at("pele")).lerp(Var::color("7c2a3a"_t), 0.6), 0.75 * smoothstep_(0.052, 0.042, d) * smoothstep_(0.0, 0.05, z));
		}
	}
	return c;
}

void Rosto::esculpir(Var m, Var f) {
	Fixo colunas = (detalhe == 1 ? Var(26) : Var(72));
	Fixo linhas = (detalhe == 1 ? Var(20) : Var(54));
	Fixo de = no_rosto(f, ALTURAS.at(0));
	Fixo ate = no_rosto(f, ALTURAS.at(-1));
	Fixo lugares = Var::lista({});
	for (Var i : cada(linhas + 1)) {
		Fixo y = lerpf_(de, ate, Flu(i) / linhas);
		Fixo p = perfil(f, y);
		for (Var j : cada(colunas + 1)) {
			Fixo t = Var(2.0 * j / colunas) - 1.0;
			Fixo angulo = PI_ * (0.5 * t + 0.5 * t * t * t);
			Fixo x = p.at("x") * sin_(angulo);
			Fixo c = cos_(angulo);
			lugares.append(Var::vector3(x, y, (c > 0 ? Var(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, p.at("y") * c, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, relevo(f, x, y), smoothstep_(0.0, 0.3, c)}.valor()}.valor()) : Var(p.at("z") * c))));
		}
	}
	Int base = m.at("pontos").size();
	for (Var i : cada(linhas + 1)) {
		for (Var j : cada(colunas + 1)) {
			Fixo aqui = i * (colunas + 1) + j;
			Fixo antes = (j > 0 ? Var(aqui - 1) : Var(Var(aqui + colunas) - 1));
			Fixo depois = (j < colunas ? Var(aqui + 1) : Var(Var(aqui - colunas) + 1));
			Fixo normal = (lugares.at(mini_(i + 1, linhas) * (colunas + 1) + j) - lugares.at(maxi_(i - 1, 0) * (colunas + 1) + j)).cross(lugares.at(depois) - lugares.at(antes));
			if (normal.length_squared() < 1e-12) {
				normal = (i < (linhas / 2) ? Var(Vector3::UP_) : Var(Vector3::DOWN_));
			}
			Fixo lugar = lugares.at(aqui);
			EmOrdem{[&](const Var& o2, const Var& o3) { return m.chama("ponto", {lugar, o2, o3}); }, normal.normalized(), cor(f, lugar.at("x"), lugar.at("y"), lugar.at("z"))}.valor();
		}
	}
	m.chama("costurar", {base, linhas, colunas});
}

Flu Rosto::linha_do_cabelo(Var f, Flu angulo, Bol calvo, Var linha) {
	Fixo a = absf_(angulo);
	Fixo i = 0;
	while (i < (VOLTAS.size() - 2) && a > VOLTAS.at(i + 1)) {
		i += 1;
	}
	Fixo h = lerpf_(linha.at(i), linha.at(i + 1), clampf_((a - VOLTAS.at(i)) / (VOLTAS.at(i + 1) - VOLTAS.at(i)), 0.0, 1.0));
	if (linha != LINHA) {
		return h;
	}
	h += 0.014 * traco(f, "cabelo_alto"_t) * smoothstep_(1.3, 0.7, a) + 0.004 * traco(f, "torto"_t) * sin_(angulo * 2.0);
	if (f.get("rugas"_t, false) && !f.at("dela")) {  // as entradas
		h += 0.03 * sino(a - 0.62, 0.3);
	}
	if (f.at("dela")) {
		h += 0.02 * sino(a - 1.36, 0.12);  // sem costeleta
	}
	return (calvo ? Var(maxf_(h, 0.4 * smoothstep_(1.35, 1.1, a))) : Var(h));
}

// O cabelo nasce da própria cabeça: a mesma pele, um pouco mais grossa dali para trás.
void Rosto::touca(Var m, Var f, Var tinta, Flu grosso, Bol calvo, Var linha, Bol crespo) {
	Fixo colunas = (detalhe == 1 ? Var(26) : Var(100));
	Fixo linhas = (detalhe == 1 ? Var(18) : Var(44));
	Fixo de = no_rosto(f, ALTURAS.at(0));
	Fixo de_pano = linha != LINHA;
	Fixo ate = no_rosto(f, (de_pano ? Var(-0.02) : Var(0.0)));
	Int base = m.at("pontos").size();
	Fixo lugares = Var::lista({});
	Fixo cores = Var::lista({});
	for (Var i : cada(linhas + 1)) {
		Fixo y = lerpf_(de, ate, Flu(i) / linhas);
		Fixo p = perfil(f, y);
		Fixo h = medida(f, y);
		for (Var j : cada(colunas + 1)) {
			Fixo angulo = PI_ * (Var(2.0 * j / colunas) - 1.0);
			// O fio nasce rente e engrossa para trás; o pano tem a beirada inteira.
			Fixo acima = h - linha_do_cabelo(f, angulo, calvo, linha);
			Fixo dentro = smoothstep_(-0.004, 0.006, acima) * (de_pano ? Var(1.0) : Var((!crespo ? Var(0.3 + 0.7 * smoothstep_(0.0, 0.06, acima)) : Var(0.22 + 0.78 * smoothstep_(0.0, 0.16, acima))))) * (calvo ? Var(smoothstep_(0.31, 0.27, h)) : Var(1.0));
			// Os fios: um sobe e desce miúdo, que só se vê com detalhe.
			Fixo fio = (detalhe > 1 && !de_pano ? Var(sin_(angulo * 58.0 + 7.0 * sin_(h * 24.0)) * sin_(angulo * 23.0 + h * 40.0)) : Var(0.0));
			if (crespo) {  // os cachos miúdos: carocinhos em fileiras desencontradas
				fio = (Var(absf_(sin_(angulo * 15.0 + 1.5 * sin_(h * 31.0)) * sin_(h * 74.0 + 2.0 * sin_(angulo * 9.0))) * 2.0) - 1.0) * (detalhe > 1 ? Var(1.0) : Var(0.0));
			}
			Fixo para_fora = lerpf_(-0.012, grosso * (1.0 + 0.12 * fio), dentro);
			Fixo c = cos_(angulo);
			Fixo direcao = Var::vector3(sin_(angulo), 0.0, c);
			Fixo cheio = Var::vector3(p.at("x") * direcao.at("x"), y, (c > 0 ? Var(p.at("y")) : Var(p.at("z"))) * c);
			lugares.append(cheio + (cheio - MEIO).normalized() * para_fora);
			cores.append((fio > 0 ? Var(tinta.lightened(0.05 + 0.07 * fio)) : Var(tinta.darkened(-0.22 * fio))));
		}
	}
	for (Var i : cada(linhas + 1)) {
		for (Var j : cada(colunas + 1)) {
			Fixo aqui = i * (colunas + 1) + j;
			Fixo antes = (j > 0 ? Var(aqui - 1) : Var(Var(aqui + colunas) - 1));
			Fixo depois = (j < colunas ? Var(aqui + 1) : Var(Var(aqui - colunas) + 1));
			Fixo normal = (lugares.at(mini_(i + 1, linhas) * (colunas + 1) + j) - lugares.at(maxi_(i - 1, 0) * (colunas + 1) + j)).cross(lugares.at(depois) - lugares.at(antes));
			m.chama("ponto", {lugares.at(aqui), (normal.length_squared() > 1e-12 ? Var(normal.normalized()) : Var(Vector3::UP_)), cores.at(aqui)});
		}
	}
	m.chama("costurar", {base, linhas, colunas});
}

// --- Olhos -------------------------------------------------------------------
// Um pedaço de casca de bola. Serve de pálpebra: a beirada é a curva que abre o olho.
void Rosto::casca(Var m, Var centro, Flu raio, Var de, Var ate, Var tinta, Int lados, Int aneis) {
	Int base = m.at("pontos").size();
	for (Var i : cada(aneis + 1)) {
		for (Var j : cada(lados + 1)) {
			Fixo volta = lerpf_(-1.45, 1.45, Flu(j) / lados);
			Fixo sobe = EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return lerpf_(o1, o2, o3); }, de.call(volta), ate.call(volta), Flu(i) / aneis}.valor();
			Fixo direcao = Var::vector3(sin_(volta) * cos_(sobe), sin_(sobe), cos_(volta) * cos_(sobe));
			m.chama("ponto", {centro + direcao * raio, direcao, tinta});
		}
	}
	m.chama("costurar", {base, aneis, lados});
}

// A íris e a pupila são moedas coladas na bola do olho.
void Rosto::moeda(Var m, Var centro, Flu raio, Flu abertura, Var olhar, Var dentro, Var fora, Int lados) {
	Fixo giro = Basis::from_euler(Var::vector3(-olhar.at("y"), olhar.at("x"), 0));
	Int base = m.at("pontos").size();
	m.chama("ponto", {centro + giro * Var::vector3(0, 0, raio), giro * Var::vector3(0, 0, 1), dentro});
	for (Var j : cada(lados + 1)) {
		Fixo volta = TAU_ * j / lados;
		Fixo direcao = giro * Var::vector3(sin_(volta) * sin_(abertura), cos_(volta) * sin_(abertura), cos_(abertura));
		m.chama("ponto", {centro + direcao * raio, direcao, fora});
	}
	for (Var j : cada(lados)) {
		m.at("indices").append_array(Var::lista({base, base + 1 + j, base + 2 + j}));
	}
}

void Rosto::olhos(Var m, Var f) {
	Fixo lados = (detalhe == 1 ? Var(8) : Var(20));
	Fixo cego = 0.0;
	for (Var marca : cada(f.get("tracos"_t, Var::dicio({})).get("marcas"_t, Var::lista({})))) {
		if (marca.at(0) == "olho_branco"_t) {
			cego = marca.at(1);
		}
	}
	for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
		Fixo o = olho(f, lado);
		Flu raio = 0.0285 * (1.0 + 0.1 * traco(f, "olho_tamanho"_t) + 0.16 * f.at("crianca") + (f.at("dela") ? Var(0.05) : Var(0.0)));
		Fixo centro = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, frente(f, o.at("x"), o.at("y")), Var::vector3(0, 0, raio * 0.72)}.valor();
		Fixo branco = Var::color("e9e2d6"_t).lerp(Var::color("d8b43a"_t), 0.6 * clampf_(mal(f, "olho_amarelo"_t), 0.0, 1.0)).lerp(Var::color("cf6a5a"_t), 0.5 * clampf_(mal(f, "olho_vermelho"_t), 0.0, 1.0));
		m.chama("bola", {centro, Vector3::ONE_ * raio, branco, lados, Var(lados / 2) + 1});
		Fixo iris = Var::color(f.get("olhos"_t, "2a1a12"_t));
		Fixo olhar = Var::vector2(-0.05 * lado, 0.0);
		if (cego == lado) {
			iris = Var::color("b9c4c8"_t);
		}
		moeda(m, centro, raio * 1.012, 0.5, olhar, iris.lightened(0.18), iris.darkened(0.25), (detalhe == 1 ? Var(10) : Var(24)));
		moeda(m, centro, raio * 1.03, 0.22, olhar, (cego != lado ? Var(Var::color("0b0909"_t)) : Var(Var::color("dfe4e4"_t))), (cego != lado ? Var(Var::color("0b0909"_t)) : Var(Var::color("c6cfd1"_t))), (detalhe == 1 ? Var(8) : Var(20)));
		if (detalhe > 1) {  // o brilho, sempre do lado do sol
			moeda(m, centro, raio * 1.045, 0.06, olhar + Var::vector2(0.14, 0.16), Color::WHITE_, Color::WHITE_, 8);
		}
		// A pálpebra de cima desce com o cansaço; a de baixo sobe com o sol na cara.
		Flu caida = f.get("palpebra"_t, 0.35);
		Fixo cima = lerpf_(0.52, 0.16, clampf_(caida + 0.12 * traco(f, "torto"_t) * lado, 0.0, 1.0));
		Fixo baixo = 0.3 - 0.1 * traco(f, "sol"_t) + 0.05 * traco(f, "olho_tamanho"_t);
		Fixo puxa = 0.16 * traco(f, "olho_canto"_t) * lado;
		Var pele = Var::color(f.at("pele")).lerp(f.at("queimado"), 0.5 * traco(f, "sol"_t));
		casca(m, centro, raio * 1.09, funcao([=](Flu _v) -> Var { return 1.35; }), funcao([=](Flu v) -> Var { return cima * cos_(v * 0.95) + puxa * sin_(v); }), pele.darkened(0.1), lados);
		casca(m, centro, raio * 1.07, funcao([=](Flu v) -> Var { return -baixo * cos_(v * 0.95) + puxa * sin_(v); }), funcao([=](Flu _v) -> Var { return -1.3; }), pele.darkened(0.06), lados);
		casca(m, centro, raio * 1.115, funcao([=](Flu v) -> Var {
			// A beirada de cima é escura: são os cílios.
			return Var(cima * cos_(v * 0.95) + puxa * sin_(v)) + 0.07;
		}), funcao([=](Flu v) -> Var { return cima * cos_(v * 0.95) + puxa * sin_(v) - (f.at("dela") ? Var(0.03) : Var(0.0)); }), pele.darkened(0.72), lados, 1);
	}
}

void Rosto::sobrancelhas(Var m, Var f) {
	Flu grossa = f.get("sobrancelha"_t, (f.at("dela") ? Var(0.8) : Var(1.15))) * (1.0 + 0.35 * traco(f, "sobrancelha_grossa"_t));
	Flu tilt = f.get("cenho"_t, 0.0);  // positivo é bravo, negativo é triste
	Var pelo = Var::color(f.at("cabelo_cor")).lerp(Var::color("2a1f1a"_t), 0.25);
	Fixo falha = 0.0;
	for (Var marca : cada(f.get("tracos"_t, Var::dicio({})).get("marcas"_t, Var::lista({})))) {
		if (marca.at(0) == "corte_sobrancelha"_t) {
			falha = marca.at(1);
		}
	}
	for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
		Fixo o = olho(f, lado);
		Fixo alto = o.at("y") + 0.034 + 0.005 * traco(f, "sobrancelha_alta"_t) + 0.003 * traco(f, "torto"_t) * lado;
		Fixo antes = Vector3::INF_;
		Fixo passos = (detalhe == 1 ? Var(4) : Var(10));
		for (Var i : cada(passos + 1)) {
			Fixo t = Flu(i) / passos;
			Fixo x = lerpf_(0.024 - (traco(f, "sobrancelha_grossa"_t) > 0.85 && !f.at("dela") ? Var(0.014) : Var(0.0)), 0.1, t) * lado;
			Fixo y = alto + lerpf_(-0.012, 0.008, t) * tilt + (0.006 + 0.006 * traco(f, "sobrancelha_arco"_t)) * sin_(PI_ * minf_(t * 1.25, 1.0)) - 0.006 * t;
			Fixo p = frente(f, x, y, 0.0015);
			if (antes != Vector3::INF_ && !(falha == lado && absf_(t - 0.62) < (Var(0.55 / passos) + 0.03))) {
				m.chama("cano", {antes, p, 0.0085 * grossa * (1.1 - 0.6 * (t - 1.0 / passos)), 0.0085 * grossa * (1.1 - 0.6 * t), pelo, (detalhe == 1 ? Var(5) : Var(8))});
			}
			antes = p;
		}
	}
}

// --- As marcas da vida -------------------------------------------------------
// Cada marca é [qual, lado, a, b]: o lado é -1 ou 1, e "a" e "b" (de -1 a 1) tiram a marca do lugar de sempre.
void Rosto::marcas(Var m, Var f) {
	Var pele = Var::color(f.at("pele")).lerp(f.at("queimado"), 0.6 * traco(f, "sol"_t));
	Var claro = pele.lerp(Var::color("e2b8a4"_t), 0.5);  // a cicatriz não pega sol
	for (Var marca : cada(f.get("tracos"_t, Var::dicio({})).get("marcas"_t, Var::lista({})))) {
		Flu lado = marca.at(1);
		Flu a = marca.at(2);
		Flu b = marca.at(3);
		if (const Var caso_ = marca.at(0); true) {
			if (caso_ == "corte_face"_t) {
				risco(m, f, Var::vector2((0.05 + 0.012 * a) * lado, 0.158 + 0.01 * b), Var::vector2((0.104 + 0.01 * b) * lado, 0.098 - 0.014 * a), claro, 0.0048, 0.25 * a);
			} else if (caso_ == "corte_sobrancelha"_t) {
				risco(m, f, Var::vector2((0.072 + 0.006 * a) * lado, 0.25 + 0.006 * b), Var::vector2((0.08 + 0.01 * b) * lado, 0.208), claro, 0.0036, 0.1);
			} else if (caso_ == "corte_labio"_t) {
				risco(m, f, Var::vector2((0.014 + 0.008 * a) * lado, 0.118), Var::vector2((0.02 + 0.008 * b) * lado, 0.074), claro, 0.0036, 0.15);
			} else if (caso_ == "corte_queixo"_t) {
				risco(m, f, Var::vector2(0.03 * a, 0.04 + 0.006 * b), Var::vector2(0.03 * a + 0.03 * lado, 0.018), claro, 0.004, 0.2);
			} else if (caso_ == "corte_testa"_t) {
				risco(m, f, Var::vector2((0.01 + 0.02 * a) * lado, 0.262 + 0.008 * b), Var::vector2((0.07 + 0.012 * b) * lado, 0.24), claro, 0.0042, -0.3);
			} else if (caso_ == "corte_nariz"_t) {
				risco(m, f, Var::vector2(-0.022 * lado, 0.168 + 0.006 * a), Var::vector2(0.024 * lado, 0.158 + 0.006 * b), claro, 0.0036, 0.0);
			} else if (caso_ == "pinta"_t) {  // "a" e "b" correm o rosto todo
				EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3, const Var& o4, const Var& o5) { return m.chama("bola", {o1, o2, o3, o4, o5}); }, no_ponto(f, Var::vector2((0.06 + 0.04 * a) * lado, 0.12 + 0.065 * b), -0.001), Vector3::ONE_ * (0.0046 + 0.0014 * b), pele.lerp(Var::color("20100c"_t), 0.78), 6 * detalhe, 4 * detalhe}.valor();
			} else if (caso_ == "bexigas"_t) {  // quem teve a bexiga e escapou leva o rosto furado para o resto da vida
				Fixo dado = novo<Dado>();
				dado["seed"] = hash_(Var::lista({a, b}));
				for (Var i : cada(26)) {
					Fixo onde = EmOrdem{[&](const Var& o1, const Var& o2) { return Var::vector2(o1, o2); }, dado.chama("randf_range", {-0.115, 0.115}), dado.chama("randf_range", {0.05, 0.25})}.valor();
					if ((absf_(onde.at("y") - 0.188) < 0.03 && absf_(absf_(onde.at("x")) - 0.062) < 0.04) || (absf_(onde.at("y") - 0.088) < 0.02 && absf_(onde.at("x")) < 0.055)) {
						continue;
					}
					EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3, const Var& o4, const Var& o5) { return m.chama("bola", {o1, o2, o3, o4, o5}); }, no_ponto(f, onde, -0.0022), EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, Var::vector3(0.0062, 0.0055, 0.003), dado.chama("randf_range", {0.7, 1.2})}.valor(), pele.darkened(0.24), 5 * detalhe, 3 * detalhe}.valor();
				}
			} else if (caso_ == "manchas"_t) {  // as da idade e do sol, nas têmporas e na testa
				Fixo dado = novo<Dado>();
				dado["seed"] = hash_(Var::lista({b, a}));
				for (Var i : cada(9)) {
					Fixo onde = EmOrdem{[&](const Var& o1, const Var& o2) { return Var::vector2(o1, o2); }, dado.chama("randf_range", {0.05, 0.125}) * (i % 2 ? Var(1) : Var(-1)), dado.chama("randf_range", {0.12, 0.255})}.valor();
					EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3, const Var& o4, const Var& o5) { return m.chama("bola", {o1, o2, o3, o4, o5}); }, no_ponto(f, onde, -0.0038), EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, Var::vector3(0.0085, 0.0068, 0.0045), dado.chama("randf_range", {0.6, 1.2})}.valor(), pele.darkened(0.2), 7 * detalhe, 3 * detalhe}.valor();
				}
			} else if (caso_ == "verruga"_t) {
				EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3, const Var& o4, const Var& o5) { return m.chama("bola", {o1, o2, o3, o4, o5}); }, no_ponto(f, Var::vector2((0.034 + 0.03 * a) * lado, 0.135 + 0.06 * b), 0.001), Var::vector3(0.0068, 0.0066, 0.0066), pele.darkened(0.14), 7 * detalhe, 4 * detalhe}.valor();
			}
		}
	}
	if (f.get("sardas"_t, false)) {
		Fixo dado = novo<Dado>();
		dado["seed"] = hash_(f.at("pele"));
		for (Var i : cada(22 * detalhe)) {
			EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("bola", {o1, o2, o3, 4, 3}); }, no_ponto(f, EmOrdem{[&](const Var& o1, const Var& o2) { return Var::vector2(o1, o2); }, dado.chama("randfn", {0.0, 0.048}), dado.chama("randfn", {0.148, 0.016})}.valor(), -0.0018), EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, Vector3::ONE_, dado.chama("randf_range", {0.0028, 0.0044})}.valor(), pele.lerp(Var::color("7a3c1c"_t), 0.5)}.valor();
		}
	}
	if (f.get("rugas"_t, false) || traco(f, "sol"_t) > 0.72) {
		// Pés de galinha: de tanto apertar os olhos contra o clarão.
		for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
			for (Var i : cada(3)) {
				Fixo o = olho(f, lado);
				risco(m, f, Var::vector2(o.at("x") + 0.036 * lado, medida(f, o.at("y")) + 0.005 * (i - 1)), Var::vector2(o.at("x") + 0.056 * lado, medida(f, o.at("y")) + 0.016 * (i - 1)), pele.darkened(0.3), 0.0019, 0.0);
			}
		}
	}
	if (f.get("rugas"_t, false)) {
		for (Flu y : cada(Var::lista({0.248, 0.264, 0.28}))) {
			risco(m, f, Var::vector2(-0.05 - 0.01 * traco(f, "testa"_t), y), Var::vector2(0.05 + 0.01 * traco(f, "arco"_t), y + 0.003 * traco(f, "torto"_t)), pele.darkened(0.24), 0.0024, 0.1);
		}
	}
}

// O que a doença põe em cima da pele: o suor, a lágrima, o galo na testa.
void Rosto::sintomas(Var m, Var f) {
	if (!f.has("quadro"_t)) {
		return;
	}
	Fixo dado = novo<Dado>();
	dado["seed"] = hash_(f.at("pele"));
	Var gota = Var::color(f.at("pele")).lerp(Var::color("f4fbff"_t), 0.34);
	for (Var i : cada(Int(15.0 * clampf_(mal(f, "suor"_t), 0.0, 1.3)) * (detalhe == 1 ? Var(1) : Var(2)))) {
		// Na testa, nas têmporas, no buço e no pescoço: onde o suor junta antes de correr.
		Fixo onde = EmOrdem{[&](const Var& o1, const Var& o2) { return Var::vector2(o1, o2); }, dado.chama("randf_range", {-0.1, 0.1}), dado.chama("randf_range", {0.235, 0.275})}.valor();
		if (Var(i % 4) == 1) {
			onde = EmOrdem{[&](const Var& o1, const Var& o2) { return Var::vector2(o1, o2); }, dado.chama("randf_range", {0.095, 0.125}) * (Var(i % 8) == 1 ? Var(1) : Var(-1)), dado.chama("randf_range", {0.1, 0.23})}.valor();
		} else if (Var(i % 4) == 3) {
			onde = EmOrdem{[&](const Var& o1, const Var& o2) { return Var::vector2(o1, o2); }, dado.chama("randf_range", {-0.04, 0.04}), dado.chama("randf_range", {0.108, 0.12})}.valor();
		}
		Fixo grande = dado.chama("randf_range", {0.0026, 0.0044});
		Fixo p = no_ponto(f, onde, -0.0008);
		m.chama("bola", {p, Var::vector3(grande, grande * 1.5, grande), gota, 5, 4});
		if (Var(i % 5) == 0) {  // esta já correu, e deixou o rastro
			m.chama("cano", {p, no_ponto(f, onde - Var::vector2(-0.004, 0.032), -0.001), grande * 0.45, grande * 0.8, gota, 4});
		}
	}
	if (mal(f, "lagrima"_t) > 0.2) {
		for (Flu lado : cada(Var::lista({-1.0, 1.0}))) {
			Fixo antes = Vector3::INF_;
			for (Var i : cada(7)) {
				Fixo o = olho(f, lado);
				Fixo p = no_ponto(f, Var::vector2(o.at("x") + (0.012 - 0.002 * i) * lado, medida(f, o.at("y")) - 0.022 - 0.014 * i), -0.0006);
				if (antes != Vector3::INF_) {
					m.chama("cano", {antes, p, 0.0024, 0.0028, gota, 5});
				}
				antes = p;
			}
			m.chama("bola", {antes, Var::vector3(0.0048, 0.0068, 0.0046), gota, 6, 5});
		}
	}
	if (mal(f, "galo"_t) > 0.2) {
		Var inchado = Var::color(f.at("pele")).lerp(Var::color("6a2040"_t), 0.45);
		EmOrdem{[&](const Var& o1, const Var& o2) { return m.chama("bola", {o1, o2, inchado, 12, 8}); }, no_ponto(f, Var::vector2(-0.058, 0.25), -0.007), Var::vector3(0.03, 0.026, 0.021)}.valor();
		risco(m, f, Var::vector2(-0.066, 0.256), Var::vector2(-0.046, 0.246), Var::color("6a1214"_t), 0.0035, 0.1);
	}
	if (mal(f, "inchaco"_t) > 0.6 && f.at("quadro").at("doenca") == "lazaro"_t) {  // os caroços do mal de Lázaro
		for (Var i : cada(9)) {
			Fixo onde = EmOrdem{[&](const Var& o1, const Var& o2) { return Var::vector2(o1, o2); }, dado.chama("randf_range", {0.03, 0.11}) * (i % 2 ? Var(1) : Var(-1)), EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, Var::lista({0.245, 0.14, 0.06}).at(i % 3), dado.chama("randf_range", {-0.014, 0.014})}.valor()}.valor();
			EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return m.chama("bola", {o1, o2, o3, 8, 5}); }, no_ponto(f, onde, -0.003), EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, Vector3::ONE_, dado.chama("randf_range", {0.008, 0.013})}.valor(), Var::color(f.at("pele")).lerp(Var::color("a3584a"_t), 0.25)}.valor();
		}
	}
}

Var Rosto::no_ponto(Var f, Var onde, Flu folga) {
	return frente(f, onde.at("x"), no_rosto(f, onde.at("y")), folga);
}

// Um risco que acompanha a pele, fino nas pontas. "curva" o entorta.
void Rosto::risco(Var m, Var f, Var de, Var ate, Var tinta, Flu grosso, Flu curva) {
	Fixo passos = (detalhe == 1 ? Var(4) : Var(9));
	Fixo normal = (ate - de).orthogonal() * curva;
	Fixo antes = Vector3::INF_;
	for (Var i : cada(passos + 1)) {
		Fixo t = Flu(i) / passos;
		Fixo p = no_ponto(f, de.lerp(ate, t) + normal * sin_(PI_ * t), 0.0006 - grosso * 0.35);
		if (antes != Vector3::INF_) {
			m.chama("cano", {antes, p, grosso * (0.35 + 0.65 * sin_(PI_ * (t - 1.0 / passos))), grosso * (0.35 + 0.65 * sin_(PI_ * t)), tinta, 4 * detalhe});
		}
		antes = p;
	}
}

static const Classe::Registro registro_Rosto("rosto", {
	{"sino", [](const Args& a) -> Var { return Var(Rosto::sino(a[0], a[1])); }},
	{"traco", [](const Args& a) -> Var { return Var(Rosto::traco(a[0], a[1])); }},
	{"medida", [](const Args& a) -> Var { return Var(Rosto::medida(a[0], a[1])); }},
	{"mal", [](const Args& a) -> Var { return Var(Rosto::mal(a[0], a[1])); }},
	{"no_rosto", [](const Args& a) -> Var { return Var(Rosto::no_rosto(a[0], a[1])); }},
	{"perfil", [](const Args& a) -> Var { return Var(Rosto::perfil(a[0], a[1])); }},
	{"olho", [](const Args& a) -> Var { return Var(Rosto::olho(a[0], a[1])); }},
	{"boca", [](const Args& a) -> Var { return Var(Rosto::boca(a[0])); }},
	{"ponta_do_nariz", [](const Args& a) -> Var { return Var(Rosto::ponta_do_nariz(a[0])); }},
	{"relevo", [](const Args& a) -> Var { return Var(Rosto::relevo(a[0], a[1], a[2])); }},
	{"canto", [](const Args& a) -> Var { return Var(Rosto::canto(a[0], a[1], a[2])); }},
	{"frente", [](const Args& a) -> Var { return a.size() <= 3 ? Var(Rosto::frente(a[0], a[1], a[2])) : Var(Rosto::frente(a[0], a[1], a[2], a[3])); }},
	{"cor", [](const Args& a) -> Var { return Var(Rosto::cor(a[0], a[1], a[2], a[3])); }},
	{"manchar", [](const Args& a) -> Var { return Var(Rosto::manchar(a[0], a[1], a[2], a[3], a[4], a[5])); }},
	{"esculpir", [](const Args& a) -> Var { return (Rosto::esculpir(a[0], a[1]), Var()); }},
	{"linha_do_cabelo", [](const Args& a) -> Var { return a.size() <= 3 ? Var(Rosto::linha_do_cabelo(a[0], a[1], a[2])) : Var(Rosto::linha_do_cabelo(a[0], a[1], a[2], a[3])); }},
	{"touca", [](const Args& a) -> Var { return a.size() <= 4 ? (Rosto::touca(a[0], a[1], a[2], a[3]), Var()) : a.size() <= 5 ? (Rosto::touca(a[0], a[1], a[2], a[3], a[4]), Var()) : a.size() <= 6 ? (Rosto::touca(a[0], a[1], a[2], a[3], a[4], a[5]), Var()) : (Rosto::touca(a[0], a[1], a[2], a[3], a[4], a[5], a[6]), Var()); }},
	{"casca", [](const Args& a) -> Var { return a.size() <= 7 ? (Rosto::casca(a[0], a[1], a[2], a[3], a[4], a[5], a[6]), Var()) : (Rosto::casca(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7]), Var()); }},
	{"moeda", [](const Args& a) -> Var { return (Rosto::moeda(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7]), Var()); }},
	{"olhos", [](const Args& a) -> Var { return (Rosto::olhos(a[0], a[1]), Var()); }},
	{"sobrancelhas", [](const Args& a) -> Var { return (Rosto::sobrancelhas(a[0], a[1]), Var()); }},
	{"marcas", [](const Args& a) -> Var { return (Rosto::marcas(a[0], a[1]), Var()); }},
	{"sintomas", [](const Args& a) -> Var { return (Rosto::sintomas(a[0], a[1]), Var()); }},
	{"no_ponto", [](const Args& a) -> Var { return Var(Rosto::no_ponto(a[0], a[1], a[2])); }},
	{"risco", [](const Args& a) -> Var { return (Rosto::risco(a[0], a[1], a[2], a[3], a[4], a[5], a[6]), Var()); }},
}, &Rosto::preparar);

}  // namespace doutor
