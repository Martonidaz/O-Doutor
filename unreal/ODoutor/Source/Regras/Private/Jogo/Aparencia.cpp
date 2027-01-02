// Escrito por ferramentas/gd_para_cpp.py a partir de vila/aparencia.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Aparencia.h"

#include "Jogo/Tracos.h"

namespace doutor {

// Quem é quem: devolve a aparência de cada pessoa. Quem tem nome tem ficha em textos/aparencias.json.
// Quem só passa na rua é sorteado, sempre do mesmo jeito: o vizinho de ontem é o vizinho de hoje.

Var Aparencia::ARQUIVO;
Var Aparencia::CORES;
Var Aparencia::INTERRUPTORES;
// Dez tons de pele, do mais claro ao mais escuro. Entre um e outro, o sorteio faz os do meio.
Var Aparencia::PELES;
// A ordem em que os tons são distribuídos. É um baralho: só repete depois que os dez saíram.
Var Aparencia::BARALHO;
Var Aparencia::PRETOS;
Var Aparencia::CASTANHOS;
Var Aparencia::CLAROS;
// louros e ruivos
Var Aparencia::GRISALHOS;
Var Aparencia::PANOS;
Var Aparencia::CALCAS;
Var Aparencia::CHAPEUS;
Var Aparencia::fichas;
Var Aparencia::mudancas;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Aparencia::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ARQUIVO = "res://textos/aparencias.json"_t;
	CORES = Var::lista({"cor_roupa"_t, "cor_calca"_t, "cor_pele"_t, "cor_chapeu"_t});
	INTERRUPTORES = Var::lista({"usa_chapeu"_t, "usa_saia"_t, "usa_veu"_t, "cangaco"_t, "tem_maleta"_t, "tem_febre"_t});
	PELES = Var::lista({
		"e9c6ab"_t,
		"dfb594"_t,
		"d2a07b"_t,
		"c8926b"_t,
		"b27a54"_t,
		"986143"_t,
		"7d4d34"_t,
		"633a27"_t,
		"4b2b1e"_t,
		"35201a"_t
	});
	BARALHO = Var::lista({6, 2, 8, 4, 0, 9, 5, 3, 7, 1});
	PRETOS = Var::lista({"120d0c"_t, "1b1411"_t, "241813"_t});
	CASTANHOS = Var::lista({"3a2417"_t, "4d3020"_t, "5e3c26"_t});
	CLAROS = Var::lista({"8a6236"_t, "a8834e"_t, "8c4322"_t, "a3552b"_t});
	GRISALHOS = Var::lista({"6a625c"_t, "8d8680"_t, "c9c4bc"_t, "e4e0d8"_t});
	PANOS = Var::lista({
		"6b7f94"_t,
		"8a5a44"_t,
		"5d7664"_t,
		"a5713f"_t,
		"7d6a4a"_t,
		"5c4a61"_t,
		"93805f"_t,
		"4f6a78"_t,
		"b5533f"_t,
		"c08a4a"_t,
		"e0d6bf"_t,
		"77505a"_t,
		"3f6b62"_t,
		"b99a5b"_t
	});
	CALCAS = Var::lista({"3a3128"_t, "4a3b2a"_t, "5a4a38"_t, "6d5a43"_t, "2f3440"_t, "8a7a62"_t});
	CHAPEUS = Var::dicio({
		{"palha", "cdb06e"_t},
		{"couro", "7a4c2a"_t},
		{"feltro", "4a3626"_t},
		{"gorro", "6a4a3a"_t},
		{"coco", "2c2624"_t}
	});
	fichas = Var::dicio({});
	mudancas = Var::dicio({});
}

// o que o tempo fez com cada um, em regras/vida.gd: o nome e o que somar à ficha
Var Aparencia::ler() {
	if (fichas.is_empty()) {
		fichas = JSON::parse_string(FileAccess::get_file_as_string(ARQUIVO));
	}
	return fichas;
}

// "Cravina, a cozinheira" e "Cravina" são a mesma pessoa.
Tex Aparencia::chave(Tex nome) {
	if (ler().at("pessoas").has(nome)) {
		return nome;
	}
	Fixo limpo = nome.get_slice(","_t, 0).strip_edges();
	return ler().at("apelidos").get(nome, ler().at("apelidos").get(limpo, limpo));
}

Bol Aparencia::tem(Tex nome) {
	return ler().at("pessoas").has(chave(nome));
}

// Veste o boneco conforme quem ele é: alguém com ficha, o parente de um paciente, ou um papel com uniforme.
// "por_cima" é a roupa que a cena pede, e vale mais que a da ficha. "semente" separa dois soldados iguais.
// "Inácia, moça" é Inácia
// A ficha é a pessoa em 1878. Aqui entram os anos, o peso, a gravidez e o luto.
Var Aparencia::envelhecer(Var ficha, Var mudou) {
	if (mudou.is_empty()) {
		return ficha;
	}
	Fixo agora = ficha.duplicate();
	agora["porte"] = clampf_(ficha.get("porte"_t, 1.0) + mudou.at("porte"), 0.72, 1.5);
	agora["barriga"] = ficha.get("barriga"_t, 0.0) + mudou.at("barriga");
	agora["altura"] = ficha.get("altura"_t, 1.65) + mudou.at("altura");
	agora["postura"] = minf_(ficha.get("postura"_t, 0.0) + mudou.at("postura"), 0.35);
	agora["rugas"] = ficha.get("rugas"_t, false) || mudou.at("rugas");
	if (ficha.has("cor_cabelo"_t)) {
		agora["cor_cabelo"] = Var::color(ficha.at("cor_cabelo")).lerp(Var::color("e4e0d8"_t), mudou.at("branco")).to_html(false);
	}
	if (mudou.at("luto")) {
		agora["cor_roupa"] = "24222a"_t;
		if (agora.get("usa_saia"_t, false)) {
			agora["cor_calca"] = "24222a"_t;
		}
	}
	return agora;
}

// O corpo é sorteado, e a roupa é a do papel: todo soldado usa farda, mas nenhum é igual ao outro.
// O que a cena pede entra antes do sorteio: se ela pede saia, o rosto e o cabelo são de mulher.
Var Aparencia::uniforme(Tex papel, Int semente, Var por_cima) {
	return sortear(semente, 0, ler().at("uniformes").at(papel).merged(por_cima, true));
}

// Irmão, filho e neto têm um tom de pele perto do tom do paciente. Marido e patrão, não.
Var Aparencia::parente(Tex de_quem) {
	Var fixo = ler().at("parentes").at(de_quem).duplicate();
	Fixo semente = hash_(de_quem);
	if (fixo.has("sangue"_t)) {
		Var paciente = ler().at("pessoas").at(chave(de_quem));
		Fixo pele = Var::color(paciente.at("cor_pele"));
		fixo["cor_pele"] = (semente % 2 ? Var(pele.lightened(0.07)) : Var(pele.darkened(0.1))).to_html(false);
		fixo.erase("sangue"_t);
	}
	return sortear(semente, 0, fixo);
}

// Na história, a mesma pessoa aparece em idades diferentes: "Ismael" é menino em 1878 e moço em 1885.
Tex Aparencia::na_cena(Tex cena, Tex nome) {
	return ler().at("por_cena").get(cena, Var::dicio({})).get(nome, nome);
}

// A mesma pessoa em outro boneco: quem mora na rua e também aparece dentro de casa.
// --- Quem não tem nome -------------------------------------------------------
// A mesma semente dá sempre a mesma pessoa. O corpo depende só dela; a roupa muda com o dia.
Var Aparencia::sortear(Int semente, Int dia, Var fixo) {
	Fixo dado = novo<Dado>();
	dado["seed"] = hash_("corpo %d"_t % semente);
	Bol dela = fixo.get("usa_saia"_t, dado.chama("randf", {}) < 0.48);
	Tex idade = fixo.get("idade"_t, peso(dado, Var::dicio({{"jovem", 0.35}, {"adulto", 0.42}, {"velho", 0.23}})));
	// Quem passa da ponta volta para dentro (-0,2 vira 0,2 e 9,2 vira 8,8). Cortar daria o mesmo tom a muita gente.
	Fixo tom = 9.0 - absf_(9.0 - absf_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, BARALHO.at(posmod_(semente, BARALHO.size())), dado.chama("randf_range", {-0.45, 0.45})}.valor()));
	Fixo f = Var::dicio({{"usa_saia", dela}, {"cor_pele", tom_de_pele(tom).to_html(false)}, {"altura", clampf_((dela ? Var(dado.chama("randfn", {1.56, 0.06})) : Var(dado.chama("randfn", {1.67, 0.07}))), 1.40, 1.90)}, {"porte", clampf_(dado.chama("randfn", {1.02, 0.15}), 0.76, 1.45)}, {"ombros", clampf_(dado.chama("randfn", {1.0, 0.06}), 0.86, 1.14)}, {"rosto", clampf_(dado.chama("randfn", {1.0, 0.045}), 0.9, 1.1)}, {"comprido", clampf_(dado.chama("randfn", {1.0, 0.035}), 0.93, 1.08)}, {"nariz", clampf_(dado.chama("randfn", {1.0, 0.2}), 0.65, 1.5)}, {"queixo", clampf_(dado.chama("randfn", {(dela ? Var(0.9) : Var(1.0)), 0.06}), 0.8, 1.15)}, {"palpebra", dado.chama("randf_range", {0.1, 0.8})}, {"cenho", dado.chama("randf_range", {-0.8, 0.8})}});
	// A altura segue a curva do sino: a maioria perto da média, poucos muito altos ou baixos.
	if (f.at("porte") > 1.12) {
		f["barriga"] = dado.chama("randf_range", {0.03, 0.1});
	}
	pelos(dado, f, tom, idade, dela);
	f["andar"] = andar_de(dado, idade, dela, f.at("porte"));
	if (idade == "velho"_t) {
		f["altura"] -= 0.04;  // a coluna encolhe com os anos
		f["rugas"] = true;
		f["postura"] = dado.chama("randf_range", {0.04, 0.2});
		f["bengala"] = f.at("andar") == "manco"_t || (f.at("andar") == "arrastado"_t && dado.chama("randf", {}) < 0.5);
	}
	dado["seed"] = hash_("roupa %d %d"_t % Var::lista({semente, dia}));
	roupas(dado, f, idade, dela);
	f.merge(fixo, true);
	f.erase("idade"_t);
	f["tracos"] = Tracos::sortear(semente, f);
	return f;
}

// Um tom entre dois da lista: 2,3 é o tom 2 com 30% do tom 3.
Var Aparencia::tom_de_pele(Flu tom) {
	Fixo de_ = floori_(tom);
	return Var::color(PELES.at(de_)).lerp(Var::color(PELES.at(mini_(de_ + 1, PELES.size() - 1))), tom - de_);
}

// Escolhe uma chave do dicionário, com a chance que está ao lado dela.
Tex Aparencia::peso(Var dado, Var chances) {
	Flu bola = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, dado.chama("randf", {}), chances.values().reduce(funcao([=](Flu a, Flu b) -> Var { return a + b; }), 0.0)}.valor();
	for (Tex nome : cada(chances)) {
		bola -= chances.at(nome);
		if (bola <= 0) {
			return nome;
		}
	}
	return chances.keys().at(-1);
}

Var Aparencia::de(Var dado, Var lista) {
	return lista.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, dado.chama("randi", {}), lista.size()}.valor());
}

// Cabelo, barba e olhos. As chances dependem do tom da pele e da idade, mas nenhuma é zero.
void Aparencia::pelos(Var dado, Var f, Flu tom, Tex idade, Bol dela) {
	Fixo claro = clampf_(1.0 - tom / 5.0, 0.0, 1.0);  // 1 no tom mais claro, 0 do meio em diante
	Fixo cor = peso(dado, Var::dicio({{"preto", 0.6 - 0.35 * claro}, {"castanho", 0.32}, {"claro", 0.04 + 0.5 * claro}}));
	f["cor_cabelo"] = de(dado, Var::dicio({{"preto", PRETOS}, {"castanho", CASTANHOS}, {"claro", CLAROS}}).at(cor));
	f["olhos"] = (dado.chama("randf", {}) > (0.06 + 0.5 * claro) ? Var(de(dado, Var::lista({"2a1a12"_t, "3a2415"_t, "5a3a1e"_t}))) : Var(de(dado, Var::lista({"4f7a8c"_t, "5f7a4a"_t, "7a6a3a"_t}))));
	if (idade == "velho"_t) {
		f["cor_cabelo"] = de(dado, GRISALHOS);
	}
	Fixo crespo = clampf_(Var(tom - 2.0) / 6.0, 0.08, 0.85);
	if (dela) {
		f["cabelo"] = peso(dado, Var::dicio({{"crespo", crespo}, {"trancas", 0.25}, {"nago", crespo * 0.5}, {"cacheado", 0.35}, {"liso", 0.6 - 0.5 * crespo}, {"ondulado", 0.4}, {"coque", 0.45}, {"coque_alto", 0.2}, {"rabo", 0.2}, {"tranca", 0.25}}));
		f["comprimento"] = dado.chama("randf_range", {0.08, 0.34});
		f["brincos"] = dado.chama("randf", {}) < 0.4;
	} else {
		f["cabelo"] = peso(dado, Var::dicio({{"crespo", crespo}, {"curto", 0.6}, {"raspado", 0.2}, {"cacheado", 0.25}, {"topete", 0.15}, {"calvo", (idade == "velho"_t ? Var(0.6) : Var(0.05))}, {"careca", 0.12}}));
		f["barba"] = peso(dado, Var::dicio({{"limpa", (idade == "jovem"_t ? Var(0.6) : Var(0.3))}, {"por_fazer", 0.3}, {"bigode", 0.3}, {"cavanhaque", 0.12}, {"bigodao", 0.1}, {"cheia", 0.2}, {"costeletas", 0.08}, {"comprida", (idade == "velho"_t ? Var(0.15) : Var(0.02))}}));
	}
	f["volume"] = dado.chama("randf_range", {0.5, 1.3});
	f["sardas"] = claro > 0.4 && dado.chama("randf", {}) < 0.5;
	if (dado.chama("randf", {}) < 0.06) {
		f["cicatriz"] = de(dado, Var::lista({-1.0, 1.0}));
	}
}

Tex Aparencia::andar_de(Var dado, Tex idade, Bol dela, Flu porte) {
	if (idade == "velho"_t) {
		return peso(dado, Var::dicio({{"arrastado", 0.4}, {"manco", 0.25}, {"miudo", 0.3}, {"comum", 0.2}}));
	}
	if (porte > 1.2) {
		return "pesado"_t;
	}
	if (dela) {
		return peso(dado, Var::dicio({{"leve", 0.4}, {"miudo", 0.2}, {"apressado", 0.2}, {"firme", 0.1}, {"comum", 0.2}}));
	}
	return peso(dado, Var::dicio({{"comum", 0.25}, {"firme", 0.15}, {"gingado", 0.2}, {"vaqueiro", 0.2}, {"apressado", 0.15}, {"saltitante", 0.08}, {"manco", 0.06}, {"bebado", 0.03}}));
}

void Aparencia::roupas(Var dado, Var f, Tex idade, Bol dela) {
	f["cor_roupa"] = de(dado, PANOS);
	f["cor2"] = de(dado, PANOS);
	f["cor3"] = de(dado, PANOS);
	f["estampa"] = peso(dado, Var::dicio({{"lisa", 0.72}, {"listras", 0.13}, {"xadrez", 0.1}, {"barras", 0.05}}));
	f["pe"] = peso(dado, Var::dicio({{"alpercata", 0.5}, {"descalco", 0.25}, {"sapato", 0.15}, {"bota", (dela ? Var(0.1) : Var(0.3))}}));
	f["manga"] = peso(dado, Var::dicio({{"comprida", 0.4}, {"arregacada", 0.35}, {"curta", 0.2}, {"bufante", (dela ? Var(0.25) : Var(0.0))}}));
	if (dela) {
		f["cor_calca"] = f.at("cor_roupa");
		f["usa_chapeu"] = dado.chama("randf", {}) < 0.12;
		f["chapeu"] = "palha"_t;
		f["cor_chapeu"] = CHAPEUS.at("palha");
		f["roda"] = dado.chama("randf_range", {0.8, 1.15});
		f["barrado"] = dado.chama("randf", {}) < 0.35;
		f["pecas"] = Var::lista({peso(dado, Var::dicio({{"avental", 0.35}, {"xale", (idade == "velho"_t ? Var(0.3) : Var(0.12))}, {"babado", 0.2}, {"colar", 0.25}, {"rosario", 0.15}, {"lisa", 0.2}}))});
		if (!f.at("usa_chapeu") && dado.chama("randf", {}) < (idade == "velho"_t ? Var(0.55) : Var(0.25))) {
			f["lenco"] = de(dado, PANOS);
		}
	} else {
		f["cor_calca"] = de(dado, CALCAS);
		f["usa_chapeu"] = dado.chama("randf", {}) < 0.65;
		f["chapeu"] = peso(dado, Var::dicio({{"palha", 0.4}, {"couro", 0.25}, {"feltro", 0.2}, {"gorro", 0.08}, {"coco", 0.07}}));
		f["cor_chapeu"] = CHAPEUS.at(f.at("chapeu"));
		f["calca"] = peso(dado, Var::dicio({{"comprida", 0.65}, {"arregacada", 0.35}}));
		f["pecas"] = Var::lista({"camisa"_t});
		f.at("pecas").append(peso(dado, Var::dicio({{"suspensorio", 0.25}, {"colete", 0.2}, {"lenco", 0.2}, {"bornal", 0.2}, {"cinta", 0.1}, {"gibao", 0.1}, {"lisa", 0.3}})));
		if (f.at("pecas").contem("gibao"_t) || f.at("pecas").contem("bornal"_t)) {
			f["cor2"] = "7a5230"_t;
		}
	}
}

static const Classe::Registro registro_Aparencia("aparencia", {
	{"ler", [](const Args& a) -> Var { return Var(Aparencia::ler()); }},
	{"chave", [](const Args& a) -> Var { return Var(Aparencia::chave(a[0])); }},
	{"tem", [](const Args& a) -> Var { return Var(Aparencia::tem(a[0])); }},
	{"envelhecer", [](const Args& a) -> Var { return Var(Aparencia::envelhecer(a[0], a[1])); }},
	{"uniforme", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Aparencia::uniforme(a[0], a[1])) : Var(Aparencia::uniforme(a[0], a[1], a[2])); }},
	{"parente", [](const Args& a) -> Var { return Var(Aparencia::parente(a[0])); }},
	{"na_cena", [](const Args& a) -> Var { return Var(Aparencia::na_cena(a[0], a[1])); }},
	{"sortear", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Aparencia::sortear(a[0])) : a.size() <= 2 ? Var(Aparencia::sortear(a[0], a[1])) : Var(Aparencia::sortear(a[0], a[1], a[2])); }},
	{"tom_de_pele", [](const Args& a) -> Var { return Var(Aparencia::tom_de_pele(a[0])); }},
	{"peso", [](const Args& a) -> Var { return Var(Aparencia::peso(a[0], a[1])); }},
	{"de", [](const Args& a) -> Var { return Var(Aparencia::de(a[0], a[1])); }},
	{"pelos", [](const Args& a) -> Var { return (Aparencia::pelos(a[0], a[1], a[2], a[3], a[4]), Var()); }},
	{"andar_de", [](const Args& a) -> Var { return Var(Aparencia::andar_de(a[0], a[1], a[2], a[3])); }},
	{"roupas", [](const Args& a) -> Var { return (Aparencia::roupas(a[0], a[1], a[2], a[3]), Var()); }},
}, &Aparencia::preparar);

}  // namespace doutor
