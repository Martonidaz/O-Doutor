// Escrito por ferramentas/gd_para_cpp.py a partir de regras/folclore.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Folclore.h"

#include "Jogo/Calendario.h"

namespace doutor {

// Quando cada ser aparece. Aqui só há perguntas de sim ou não: quem desenha é vila/seres.gd.

Var Folclore::IDS;
// O que cada um dá a quem o trata bem. Fica em Partida.itens, como o que se compra na loja.
Var Folclore::TESOUROS;
// O que Nicolau só põe à venda depois que você ouve a história de quem quer aquilo.
Var Folclore::ENCOMENDAS;
Var Folclore::ERVAS_DEMAIS;
// moitas colhidas no mesmo dia
Var Folclore::QUINTA;
// no Godot, domingo é 0
Var Folclore::SEXTA;
Var Folclore::SOL_BAIXO;
// a hora em que as sombras esticam e o corpo-seco acorda
// Da lua nova à lua nova passam, em média, 29,53 dias. Esse ciclo se chama mês sinódico.
Var Folclore::MES_DA_LUA;
// Uma lua nova conhecida, 6 de janeiro de 2000 às 18h14 de Greenwich, contada em dias desde 1970.
Var Folclore::LUA_NOVA;
Var Folclore::FOLGA_DA_LUA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Folclore::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	IDS = Var::lista({
		"saci"_t,
		"caipora"_t,
		"fulozinha"_t,
		"mula"_t,
		"lobisomem"_t,
		"fogo"_t,
		"mae_dagua"_t,
		"botija"_t,
		"moca"_t,
		"papa_figo"_t,
		"mae_da_lua"_t,
		"cabriola"_t,
		"corpo_seco"_t,
		"mae_do_ouro"_t,
		"labatut"_t
	});
	TESOUROS = Var::dicio({
		{"saci", "assobio"_t},
		{"caipora", "cipo"_t},
		{"fulozinha", "fita"_t},
		{"mula", "freio"_t},
		{"lobisomem", "figa"_t},
		{"fogo", "lamparina"_t},
		{"mae_dagua", "concha"_t},
		{"botija", "caco"_t},
		{"moca", "xale"_t},
		{"papa_figo", "saco"_t},
		{"mae_da_lua", "pena"_t},
		{"cabriola", "chocalho"_t},
		{"corpo_seco", "terra"_t},
		{"mae_do_ouro", "peso"_t},
		{"labatut", "botao"_t}
	});
	ENCOMENDAS = Var::dicio({{"peneira", "saci"_t}, {"fumo", "caipora"_t}, {"mingau", "fulozinha"_t}});
	ERVAS_DEMAIS = 3;
	QUINTA = 4;
	SEXTA = 5;
	SOL_BAIXO = 16.5;
	MES_DA_LUA = 29.530589;
	LUA_NOVA = 10962.76;
	FOLGA_DA_LUA = 1.5;
}

// dias antes e depois em que ela ainda parece cheia
// Quantos dias a lua tem na noite desta data. fposmod é o resto da divisão, e nunca dá negativo.
Flu Folclore::idade_da_lua(Int data) {
	return fposmod_(data + 0.95 - LUA_NOVA, MES_DA_LUA);  // 0,95: oito da noite no Ceará são quase 23h em Greenwich
}

Bol Folclore::lua_cheia(Int data) {
	return absf_(idade_da_lua(data) - MES_DA_LUA / 2) <= FOLGA_DA_LUA;
}

// Que parte da lua está acesa, de 0 (nova) a 1 (cheia). O cosseno sobe e desce uma vez por ciclo:
// vale 1 na lua nova e -1 na cheia. A conta vira isso ao contrário e encolhe para caber entre 0 e 1.
Flu Folclore::luz_da_lua(Int data) {
	return Var(1.0 - cos_(TAU_ * idade_da_lua(data) / MES_DA_LUA)) / 2.0;
}

Bol Folclore::lua_clara(Int data) {
	return luz_da_lua(data) >= 0.5;
}

Int Folclore::dia_da_semana(Int data) {
	return Calendario::partes(data).at("weekday");
}

Bol Folclore::noite_de_lobisomem(Int data) {
	return dia_da_semana(data) == SEXTA || lua_cheia(data);
}

// "agora" diz como está a vila: hora, noite, tempo, dia, data, ervas, cavalo, festa e marcas.
Bol Folclore::aparece(Tex id, Var agora) {
	if (agora.at("marcas").contem("viu_"_t + id)) {
		return false;  // cada um aparece até haver um acerto
	}
	if (const Var caso_ = id; true) {
		if (caso_ == "saci"_t) {
			return agora.at("dia") >= 2 && agora.at("hora") >= 10.0 && agora.at("hora") <= 16.5 && agora.at("tempo") != "chuva"_t;
		} else if (caso_ == "caipora"_t) {
			return !agora.at("noite") && agora.at("ervas") >= ERVAS_DEMAIS;
		} else if (caso_ == "fulozinha"_t) {
			return !agora.at("noite") && agora.at("cavalo");
		} else if (caso_ == "mula"_t) {
			return agora.at("noite") && dia_da_semana(agora.at("data")) == QUINTA && !agora.at("festa");
		} else if (caso_ == "lobisomem"_t) {
			return agora.at("noite") && agora.at("dia") >= 2 && noite_de_lobisomem(agora.at("data"));
		} else if (caso_ == "fogo"_t) {
			return agora.at("noite") && agora.at("tempo") != "chuva"_t;
		} else if (caso_ == "mae_dagua"_t) {
			return agora.at("noite") && Var::lista({"verde"_t, "chuva"_t}).contem(agora.at("tempo"));
		} else if (caso_ == "botija"_t) {
			return agora.at("noite") && agora.at("marcas").contem("sonhou_botija"_t);
		} else if (caso_ == "moca"_t) {
			return agora.at("noite") && agora.at("cavalo");
		} else if (caso_ == "papa_figo"_t) {
			return agora.at("noite") && agora.at("tempo") != "chuva"_t;
		} else if (caso_ == "mae_da_lua"_t) {
			return agora.at("noite") && agora.at("tempo") != "chuva"_t && lua_clara(agora.at("data"));
		} else if (caso_ == "mae_do_ouro"_t) {
			return agora.at("noite") && agora.at("tempo") != "chuva"_t && !lua_clara(agora.at("data"));
		} else if (caso_ == "cabriola"_t || caso_ == "labatut"_t) {
			return agora.at("noite");
		} else if (caso_ == "corpo_seco"_t) {
			return agora.at("noite") || agora.at("hora") >= SOL_BAIXO;
		}
	}
	return false;
}

// O assobio da Comadre engana: longe é perto, e perto é longe. Devolve o volume em decibéis.
Flu Folclore::volume_do_assobio(Flu metros) {
	return lerpf_(-26.0, 0.0, clampf_(Var(metros - 6.0) / 54.0, 0.0, 1.0));
}

// Onde está a luz da mãe do ouro no voo, com "parte" de 0 (saiu) a 1 (chegou).
// Para os lados ela anda em linha reta. Para cima, 4 x (1 - x) vale 0 nas pontas e 1 no meio: uma parábola.
Var Folclore::voo(Var de, Var para, Flu parte, Flu altura) {
	return de.lerp(para, parte) + Var(Vector3::UP_ * altura) * 4.0 * parte * (1.0 - parte);
}

// Guarda a escolha feita num encontro. Devolve falso se a conversa pode continuar depois.
Bol Folclore::viver(Var partida, Tex id, Var resposta) {
	if (resposta.has("precisa"_t)) {
		partida.at("itens").erase(resposta.at("precisa"));
	}
	if (resposta.has("volta"_t)) {
		if (resposta.at("volta") == "amanha"_t) {
			partida.at("feito_hoje").append("ser_"_t + id);
		}
		return false;
	}
	partida.chama("aplicar", {Var::dicio({{"dinheiro", maxi_(Int(resposta.get("dinheiro"_t, 0)), -partida.at("dinheiro"))}, {"honra", Int(resposta.get("honra"_t, 0))}, {"fama", Int(resposta.get("fama"_t, 0))}})});
	partida["vida"] = clampi_(partida.at("vida") + Int(resposta.get("vida"_t, 0)), 10, 100);
	partida.chama("praticar", {"medicina"_t, Int(resposta.get("medicina"_t, 0))});
	if (resposta.get("ervas"_t, ""_t) == "metade"_t) {
		partida.at("mala")["ervas"] = floori_(partida.at("mala").at("ervas") / 2.0);
	}
	if (resposta.has("tesouro"_t)) {
		partida.at("itens").append(resposta.at("tesouro"));
	}
	partida.at("marcas").append_array(Var::lista({"viu_"_t + id, resposta.at("marca")}));
	return true;
}

// O que o morador tem para hoje: "causo", "conto" ou nada.
Tex Folclore::assunto(Tex id, Var marcas) {
	if (marcas.contem("contou_"_t + id)) {
		return ""_t;
	}
	if (marcas.contem("viu_"_t + id)) {
		return "conto"_t;
	}
	return (marcas.contem("ouviu_"_t + id) ? Var(""_t) : Var("causo"_t));
}

static const Classe::Registro registro_Folclore("folclore", {
	{"idade_da_lua", [](const Args& a) -> Var { return Var(Folclore::idade_da_lua(a[0])); }},
	{"lua_cheia", [](const Args& a) -> Var { return Var(Folclore::lua_cheia(a[0])); }},
	{"luz_da_lua", [](const Args& a) -> Var { return Var(Folclore::luz_da_lua(a[0])); }},
	{"lua_clara", [](const Args& a) -> Var { return Var(Folclore::lua_clara(a[0])); }},
	{"dia_da_semana", [](const Args& a) -> Var { return Var(Folclore::dia_da_semana(a[0])); }},
	{"noite_de_lobisomem", [](const Args& a) -> Var { return Var(Folclore::noite_de_lobisomem(a[0])); }},
	{"aparece", [](const Args& a) -> Var { return Var(Folclore::aparece(a[0], a[1])); }},
	{"volume_do_assobio", [](const Args& a) -> Var { return Var(Folclore::volume_do_assobio(a[0])); }},
	{"voo", [](const Args& a) -> Var { return Var(Folclore::voo(a[0], a[1], a[2], a[3])); }},
	{"viver", [](const Args& a) -> Var { return Var(Folclore::viver(a[0], a[1], a[2])); }},
	{"assunto", [](const Args& a) -> Var { return Var(Folclore::assunto(a[0], a[1])); }},
}, &Folclore::preparar);

}  // namespace doutor
