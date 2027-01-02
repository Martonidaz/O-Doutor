// Escrito por ferramentas/gd_para_cpp.py a partir de regras/namoro.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Namoro.h"

#include "Jogo/Caminhos.h"
#include "Jogo/Vida.h"

namespace doutor {

// O coração do doutor: querer ou não querer, namorar, noivar e casar. Só contas; o que muda mora em Partida.coracao.
// Quem não quer não vê nada disto no jogo. Os textos estão em textos/caminhos.json, na parte "namoro".

Var Namoro::ADULTO;
// só se namora gente feita
Var Namoro::COMECA;
// de amor, de 0 a 100
Var Namoro::PARA_PEDIR;
Var Namoro::AO_CASAR;
Var Namoro::NOIVADO;
// noites entre o sim e a capela
Var Namoro::ESPERA;
// e mais um dia no altar, para quem se atrasou
Var Namoro::SAUDADE;
// por noite sem um gesto
Var Namoro::DE_CASADO;
// depois de casar esfria mais devagar
Var Namoro::RECUSA;
Var Namoro::PESA_A_IDEIA;
// quanto o caminho escolhido aumenta ou diminui cada gesto
Var Namoro::HONRA_QUE_AFASTA;
Var Namoro::VERGONHA;
// por noite, para quem casou com alguém que a vila teme
Var Namoro::DOTE;
// moedas por noite: são dois trabalhando
Var Namoro::CUIDADO;
// de vida por noite
Var Namoro::GESTOS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Namoro::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ADULTO = 21;
	COMECA = 20;
	PARA_PEDIR = 60;
	AO_CASAR = 80;
	NOIVADO = 3;
	ESPERA = 1;
	SAUDADE = -3;
	DE_CASADO = -1;
	RECUSA = -15;
	PESA_A_IDEIA = 0.5;
	HONRA_QUE_AFASTA = -40;
	VERGONHA = -4;
	DOTE = 2;
	CUIDADO = 10;
	GESTOS = Var::dicio({
		{"passeio", Var::dicio({{"amor", 8}})},
		{"presente", Var::dicio({{"amor", 14}, {"custo", 5}})},
		{"verso", Var::dicio({{"amor", 12}, {"erra", -3}})}
	});
}

// este pode dar errado: a chance é a de convencer
Var Namoro::novo_() {
	return Var::dicio({{"quer", ""_t}, {"com", ""_t}, {"fase", ""_t}, {"amor", 0}, {"dia", 0}, {"gesto", 0}, {"foram", Var::lista({})}});
}

// --- Querer ------------------------------------------------------------------
// "sim", "nao" ou "" para quem ainda não disse. Quem já tem alguém precisa terminar antes de dizer não.
Bol Namoro::decidir(Var p, Bol quer) {
	if (!quer && p.at("coracao").at("com") != ""_t) {
		return false;
	}
	p.at("coracao")["quer"] = (quer ? Var("sim"_t) : Var("nao"_t));
	p.at("marcas").erase("viveu_so"_t);
	if (!quer) {
		p.at("marcas").append("viveu_so"_t);  // o fim da história lembra
	}
	return true;
}

Bol Namoro::e_o_par(Var p, Tex id) {
	return id != ""_t && p.at("coracao").at("com") == id;
}

Bol Namoro::casado(Var p) {
	return p.at("coracao").at("fase") == "casado"_t;
}

// Gente adulta, livre, sem luto e que a vila já conta entre os que casam.
Bol Namoro::livre(Var p, Tex id) {
	if (!p.at("povo").get("gente"_t, Var::dicio({})).has(id) || !Vida::mora(p, id)) {
		return false;
	}
	Var dela = p.at("povo").at("gente").at(id);
	return Vida::ficha(id).get("casa_se"_t, false) && Var::lista({"solteiro"_t, "viuvo"_t}).contem(dela.at("estado")) && dela.at("luto") == 0 && Vida::idade(p, id) >= ADULTO && !Vida::em_cena(p, id);
}

Bol Namoro::pode_cortejar(Var p, Tex id) {
	return p.at("coracao").at("quer") == "sim"_t && p.at("coracao").at("com") == ""_t && !p.at("coracao").at("foram").contem(id) && p.chama("tem_afinidade", {id, "amigo"_t}) && livre(p, id);
}

Bol Namoro::cortejar(Var p, Tex id) {
	if (!pode_cortejar(p, id)) {
		return false;
	}
	p.at("coracao").merge(Var::dicio({{"com", id}, {"fase", "namoro"_t}, {"amor", COMECA}, {"dia", p.at("dia")}, {"gesto", p.at("dia")}}), true);
	p.chama("anotar", {"namorou"_t, id});
	return true;
}

// --- Gestos ------------------------------------------------------------------
// De -1 a 1: o cosseno entre o que a pessoa pensa e o que o caminho do doutor diz dele.
// É a mesma conta de Vida.afinidade_de_ideias, com o caminho no lugar do segundo morador.
Flu Namoro::combina(Var p, Tex id) {
	Var a = Vida::ficha(id).at("opina");
	Var b = Caminhos::LISTA.at(p.at("caminho").at("qual")).at("opina");
	Fixo u = Var::vector3(a.at(0), a.at(1), a.at(2));
	Fixo v = Var::vector3(b.at(0), b.at(1), b.at(2));
	return (u.is_zero_approx() ? Var(0.0) : Var(u.dot(v) / (u.length() * v.length())));
}

// Um gesto vale mais para quem aprova a sua vida, e menos para quem não aprova.
Int Namoro::quanto_vale(Var p, Tex gesto) {
	return roundi_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, GESTOS.at(gesto).at("amor"), 1.0 + PESA_A_IDEIA * combina(p, p.at("coracao").at("com"))}.valor());
}

Bol Namoro::pode_o_gesto(Var p, Tex gesto) {
	return p.at("coracao").at("com") != ""_t && !p.at("feito_hoje").contem("gesto:"_t + gesto) && p.at("dinheiro") >= GESTOS.at(gesto).get("custo"_t, 0);
}

Bol Namoro::fazer(Var p, Tex gesto) {
	if (!pode_o_gesto(p, gesto)) {
		return false;
	}
	p.at("feito_hoje").append("gesto:"_t + gesto);
	p["dinheiro"] -= GESTOS.at(gesto).get("custo"_t, 0);
	p.at("coracao")["gesto"] = p.at("dia");
	Bol deu = !GESTOS.at(gesto).has("erra"_t) || p.chama("convencer", {p.at("coracao").at("com")});
	mudar(p, (deu ? Var(quanto_vale(p, gesto)) : Var(Int(GESTOS.at(gesto).at("erra")))));
	if (deu) {
		p.chama("aproximar", {p.at("coracao").at("com"), 2});
	}
	return deu;
}

void Namoro::mudar(Var p, Int quanto) {
	p.at("coracao")["amor"] = clampi_(p.at("coracao").at("amor") + quanto, 0, 100);
}

// --- Noivar e casar ----------------------------------------------------------
Int Namoro::chance_do_pedido(Var p) {
	return clampi_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, p.at("coracao").at("amor"), roundi_(20 * combina(p, p.at("coracao").at("com")))}.valor(), 5, 95);
}

Bol Namoro::pode_pedir(Var p) {
	return p.at("coracao").at("fase") == "namoro"_t && p.at("coracao").at("amor") >= PARA_PEDIR && p.at("itens").contem("alianca"_t) && !p.at("feito_hoje").contem("gesto:pedido"_t);
}

Bol Namoro::pedir(Var p) {
	if (!pode_pedir(p)) {
		return false;
	}
	p.at("feito_hoje").append("gesto:pedido"_t);
	p.at("coracao")["gesto"] = p.at("dia");
	if (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, p.at("rumo").chama("randf", {}) * 100, chance_do_pedido(p)}.valor()) {
		mudar(p, RECUSA);  // a aliança continua no bolso, para outro dia
		return false;
	}
	p.at("itens").erase("alianca"_t);
	p.at("coracao")["fase"] = "noivado"_t;
	p.at("coracao")["dia"] = p.at("dia") + NOIVADO;
	return true;
}

Bol Namoro::e_o_dia(Var p) {
	return p.at("coracao").at("fase") == "noivado"_t && p.at("dia") >= p.at("coracao").at("dia");
}

void Namoro::casar(Var p) {
	if (!e_o_dia(p)) {
		return;
	}
	p.at("coracao")["fase"] = "casado"_t;
	p.at("coracao")["gesto"] = p.at("dia");
	p.at("coracao")["amor"] = maxi_(p.at("coracao").at("amor"), AO_CASAR);
	p.at("povo").at("gente").at(p.at("coracao").at("com"))["estado"] = "casado"_t;
	if (!p.at("marcas").contem("bento_casou"_t)) {
		p.at("marcas").append("bento_casou"_t);
	}
	p.chama("anotar", {"casou"_t, p.at("coracao").at("com")});
	p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 3}, {"fama", 4}})});
}

// "como" é "terminou", "altar" (o doutor não foi), "cansou" ou "morreu".
void Namoro::terminar(Var p, Tex como) {
	Tex com = p.at("coracao").at("com");
	if (com == ""_t) {
		return;
	}
	if (casado(p)) {
		if (p.at("dupla").at("outro").at("coracao").at("fase") != "casado"_t) {
			p.at("marcas").erase("bento_casou"_t);  // o outro irmão ainda pode estar casado, e a marca é dos dois
		}
		if (p.at("povo").at("gente").has(com)) {
			p.at("povo").at("gente").at(com)["estado"] = "solteiro"_t;
		}
	}
	if (como != "morreu"_t) {
		p.chama("aproximar", {com, (como == "altar"_t ? Var(-40) : Var(-15))});
		p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", (como == "altar"_t ? Var(-5) : Var(0))}, {"fama", (como == "altar"_t ? Var(-6) : Var(-1))}})});
	}
	p.at("coracao").at("foram").append(com);
	p.at("coracao").merge(Var::dicio({{"com", ""_t}, {"fase", ""_t}, {"amor", 0}, {"dia", p.at("dia")}}), true);
}

// --- A noite -----------------------------------------------------------------
void Namoro::amanhecer(Var p) {
	Tex com = p.at("coracao").at("com");
	if (com == ""_t) {
		return;
	}
	if (!Vida::mora(p, com)) {
		terminar(p, "morreu"_t);
		p.at("avisos").append("namoro_morreu:"_t + com);
		return;
	}
	if (p.at("coracao").at("gesto") < (p.at("dia") - 1)) {
		mudar(p, (casado(p) ? Var(DE_CASADO) : Var(SAUDADE)));
	}
	if (casado(p) && p.at("honra") <= HONRA_QUE_AFASTA) {
		mudar(p, VERGONHA);
	}
	if (p.at("coracao").at("fase") == "noivado"_t && p.at("dia") > (p.at("coracao").at("dia") + ESPERA)) {
		terminar(p, "altar"_t);
		p.at("avisos").append("namoro_altar:"_t + com);
	} else if (p.at("coracao").at("amor") <= 0) {
		terminar(p, "cansou"_t);
		p.at("avisos").append("namoro_cansou:"_t + com);
	} else if (casado(p)) {
		p["dinheiro"] += DOTE;
		p["vida"] = mini_(100, p.at("vida") + CUIDADO);
	} else if (p.at("coracao").at("fase") == "noivado"_t) {
		p.at("avisos").append((e_o_dia(p) ? Var("namoro_hoje:"_t) : Var("namoro_falta:"_t)) + com);
	}
}

static const Classe::Registro registro_Namoro("namoro", {
	{"novo", [](const Args& a) -> Var { return Var(Namoro::novo_()); }},
	{"decidir", [](const Args& a) -> Var { return Var(Namoro::decidir(a[0], a[1])); }},
	{"e_o_par", [](const Args& a) -> Var { return Var(Namoro::e_o_par(a[0], a[1])); }},
	{"casado", [](const Args& a) -> Var { return Var(Namoro::casado(a[0])); }},
	{"livre", [](const Args& a) -> Var { return Var(Namoro::livre(a[0], a[1])); }},
	{"pode_cortejar", [](const Args& a) -> Var { return Var(Namoro::pode_cortejar(a[0], a[1])); }},
	{"cortejar", [](const Args& a) -> Var { return Var(Namoro::cortejar(a[0], a[1])); }},
	{"combina", [](const Args& a) -> Var { return Var(Namoro::combina(a[0], a[1])); }},
	{"quanto_vale", [](const Args& a) -> Var { return Var(Namoro::quanto_vale(a[0], a[1])); }},
	{"pode_o_gesto", [](const Args& a) -> Var { return Var(Namoro::pode_o_gesto(a[0], a[1])); }},
	{"fazer", [](const Args& a) -> Var { return Var(Namoro::fazer(a[0], a[1])); }},
	{"mudar", [](const Args& a) -> Var { return (Namoro::mudar(a[0], a[1]), Var()); }},
	{"chance_do_pedido", [](const Args& a) -> Var { return Var(Namoro::chance_do_pedido(a[0])); }},
	{"pode_pedir", [](const Args& a) -> Var { return Var(Namoro::pode_pedir(a[0])); }},
	{"pedir", [](const Args& a) -> Var { return Var(Namoro::pedir(a[0])); }},
	{"e_o_dia", [](const Args& a) -> Var { return Var(Namoro::e_o_dia(a[0])); }},
	{"casar", [](const Args& a) -> Var { return (Namoro::casar(a[0]), Var()); }},
	{"terminar", [](const Args& a) -> Var { return (Namoro::terminar(a[0], a[1]), Var()); }},
	{"amanhecer", [](const Args& a) -> Var { return (Namoro::amanhecer(a[0]), Var()); }},
}, &Namoro::preparar);

}  // namespace doutor
