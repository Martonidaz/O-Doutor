// Escrito por ferramentas/gd_para_cpp.py a partir de regras/bolsa.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Bolsa.h"

#include "Jogo/Mercado.h"

namespace doutor {

// O dinheiro que trabalha longe do bolso: a caderneta da Caixa Econômica, a conta com o comissário e os lotes e
// títulos da praça. Os preços vêm de regras/mercado.gd. O que o jogador tem fica em Partida.cofre, e é só dele.
// 
// As regras da Caixa são as do decreto 5.594, de 1874: até 50 mil-réis por semana, juro de 6% ao ano somado a cada
// semestre, só até 4 contos, e aviso antes de retirar mais de 100. No jogo, um semestre passa em 7 noites.

Var Bolsa::SEMESTRE;
// noites
Var Bolsa::POR_SEMANA;
Var Bolsa::JURO_DA_CAIXA;
// metade de 6% ao ano
Var Bolsa::RENDE_ATE;
Var Bolsa::SEM_AVISO;
// mais do que isto, só na manhã seguinte
Var Bolsa::JURO_DA_CONTA;
// o comissário paga mais, porque nada garante que ele pague
Var Bolsa::CORRIDA;
// dias entre a notícia da crise e a manhã em que a casa pode fechar as portas
Var Bolsa::CHANCE_DE_QUEBRAR;
Var Bolsa::SOBRA;
// do que estava na conta
Var Bolsa::COMISSAO;
// quem vai até a capital paga menos gente no caminho
Var Bolsa::LIMITE;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Bolsa::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	SEMESTRE = 7;
	POR_SEMANA = 50;
	JURO_DA_CAIXA = 0.03;
	RENDE_ATE = 4000;
	SEM_AVISO = 100;
	JURO_DA_CONTA = 0.04;
	CORRIDA = 2;
	CHANCE_DE_QUEBRAR = Var(1.0) / 3.0;
	SOBRA = 0.5;
	COMISSAO = Var::dicio({{"comissaria", 0.03}, {"praca", 0.01}});
	LIMITE = 20;
}

// de cada coisa
Var Bolsa::novo_() {
	return Var::dicio({{"caixa", 0}, {"conta", 0}, {"depositou", 0}, {"aviso", 0}, {"tem", Var::dicio({})}, {"custo", Var::dicio({})}, {"rende", Var::dicio({{"caixa", 0.0}, {"conta", 0.0}, {"titulos", 0.0}})}, {"noites", 0}, {"recados", Var::lista({})}});
}

// na Caixa, nesta semana
// o que já foi pedido e chega amanhã
// quantos lotes ou títulos de cada um, e quanto se pagou por eles
// o juro que já correu e ainda não foi pago
// O que volta para a mão já era do doutor: não é renda, e não paga imposto. Só o ganho paga.
void Bolsa::devolver(Var partida, Int era_dele, Int total) {
	partida["dinheiro"] += total;
	partida.at("fisco")["renda"] -= mini_(era_dele, total);
}

// --- A Caixa Econômica -------------------------------------------------------
Int Bolsa::cabe_na_caixa(Var partida) {
	return mini_(partida.at("dinheiro"), POR_SEMANA - Int(partida.at("cofre").at("depositou")));
}

Bol Bolsa::depositar(Int quanto, Var partida) {
	if (quanto <= 0 || quanto > cabe_na_caixa(partida)) {
		return false;
	}
	partida["dinheiro"] -= quanto;
	partida.at("cofre")["caixa"] += quanto;
	partida.at("cofre")["depositou"] += quanto;
	return true;
}

// Devolve "agora", "amanha" ou "" se não dá. Acima do limite, o dinheiro já sai da caderneta e chega de manhã.
Tex Bolsa::retirar(Int quanto, Var partida) {
	if (quanto <= 0 || quanto > partida.at("cofre").at("caixa")) {
		return ""_t;
	}
	partida.at("cofre")["caixa"] -= quanto;
	if (quanto > SEM_AVISO) {
		partida.at("cofre")["aviso"] += quanto;
		return "amanha"_t;
	}
	devolver(partida, quanto, quanto);
	return "agora"_t;
}

// --- A conta com o comissário ------------------------------------------------
Bol Bolsa::confiar(Int quanto, Var partida) {
	if (quanto <= 0 || quanto > partida.at("dinheiro")) {
		return false;
	}
	partida["dinheiro"] -= quanto;
	partida.at("cofre")["conta"] += quanto;
	return true;
}

Bol Bolsa::cobrar(Int quanto, Var partida) {
	if (quanto <= 0 || quanto > partida.at("cofre").at("conta")) {
		return false;
	}
	partida.at("cofre")["conta"] -= quanto;
	devolver(partida, quanto, quanto);
	return true;
}

// --- A praça -----------------------------------------------------------------
Int Bolsa::quantos(Tex qual, Var partida) {
	return Int(partida.at("cofre").at("tem").get(qual, 0));
}

// Quem compra paga a comissão por cima, e quem vende a deixa no balcão. O arredondamento é sempre da casa.
Int Bolsa::para_comprar(Tex qual, Int n, Tex casa, Var partida) {
	return ceili_(Var(Mercado::preco(qual, partida, partida.at("dia")) * n * (1.0 + COMISSAO.at(casa))) - 0.0001);
}

Int Bolsa::para_vender(Tex qual, Int n, Tex casa, Var partida) {
	return floori_(Var(Mercado::preco(qual, partida, partida.at("dia")) * n * (1.0 - COMISSAO.at(casa))) + 0.0001);
}

Bol Bolsa::pode_comprar(Tex qual, Int n, Tex casa, Var partida) {
	return n > 0 && (quantos(qual, partida) + n) <= LIMITE && EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, partida.at("dinheiro"), para_comprar(qual, n, casa, partida)}.valor();
}

Bol Bolsa::comprar(Tex qual, Int n, Tex casa, Var partida) {
	if (!pode_comprar(qual, n, casa, partida)) {
		return false;
	}
	Fixo custo = para_comprar(qual, n, casa, partida);
	partida["dinheiro"] -= custo;
	partida.at("cofre").at("tem")[qual] = quantos(qual, partida) + n;
	partida.at("cofre").at("custo")[qual] = Int(partida.at("cofre").at("custo").get(qual, 0)) + custo;
	return true;
}

// Quanto custaram, em média, estes "n". É o que se desconta do ganho.
Int Bolsa::custo_de(Tex qual, Int n, Var partida) {
	Fixo tem = quantos(qual, partida);
	return (tem == 0 ? Var(0) : Var(roundi_(Int(partida.at("cofre").at("custo").at(qual)) * n / Flu(tem))));
}

Bol Bolsa::vender(Tex qual, Int n, Tex casa, Var partida) {
	if (n <= 0 || quantos(qual, partida) < n) {
		return false;
	}
	Fixo custo = custo_de(qual, n, partida);
	devolver(partida, custo, para_vender(qual, n, casa, partida));
	partida.at("cofre").at("tem")[qual] -= n;
	partida.at("cofre").at("custo")[qual] -= custo;
	if (partida.at("cofre").at("tem").at(qual) == 0) {
		partida.at("cofre").at("tem").erase(qual);
		partida.at("cofre").at("custo").erase(qual);
	}
	return true;
}

// Tudo o que está fora do bolso, pelo preço de hoje.
Int Bolsa::guardado(Var partida) {
	Int soma = partida.at("cofre").at("caixa") + partida.at("cofre").at("conta") + partida.at("cofre").at("aviso");
	for (Tex qual : cada(partida.at("cofre").at("tem"))) {
		soma += EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, quantos(qual, partida), Mercado::preco(qual, partida, partida.at("dia"))}.valor();
	}
	return soma;
}

// --- A noite -----------------------------------------------------------------
// Roda quando o dia já virou, antes dos impostos. Os recados são chaves de textos/mercado.json.
void Bolsa::amanhecer(Var partida) {
	Var cofre = partida.at("cofre");
	cofre["recados"] = Var::lista({});
	cofre["noites"] += 1;
	if (cofre.at("aviso") > 0) {
		Int chegou = cofre.at("aviso");
		cofre["aviso"] = 0;
		devolver(partida, chegou, chegou);
		recado("aviso"_t, chegou, partida);
	}
	correr_juros(cofre);
	if (Var(cofre.at("noites") % SEMESTRE) == 0) {
		cofre["depositou"] = 0;
		pagar_juros(partida);
	}
	if (quebrou(partida)) {
		Int havia = cofre.at("conta");
		cofre["conta"] = floori_(havia * SOBRA);
		recado("quebrou"_t, havia - Int(cofre.at("conta")), partida);
	}
}

// O juro corre todo dia, um sétimo por noite. Assim não adianta pôr o dinheiro na véspera e tirar no dia seguinte.
void Bolsa::correr_juros(Var cofre) {
	cofre.at("rende")["caixa"] += mini_(cofre.at("caixa"), RENDE_ATE) * JURO_DA_CAIXA / SEMESTRE;
	cofre.at("rende")["conta"] += cofre.at("conta") * JURO_DA_CONTA / SEMESTRE;
	for (Tex qual : cada(cofre.at("tem"))) {
		if (Mercado::LISTA.at(qual).has("juro"_t)) {
			cofre.at("rende")["titulos"] += Int(cofre.at("tem").at(qual)) * Flu(Mercado::LISTA.at(qual).at("juro")) / SEMESTRE;
		}
	}
}

// Só se paga mil-réis inteiro. O pedaço que falta fica correndo até o outro semestre.
void Bolsa::pagar_juros(Var partida) {
	Var cofre = partida.at("cofre");
	for (Tex onde : cada(Var::lista({"caixa"_t, "conta"_t, "titulos"_t}))) {
		Fixo inteiro = floori_(cofre.at("rende").at(onde) + 0.0001);  // sem isto, 2,9999999 viraria 2
		if (inteiro <= 0) {
			continue;
		}
		cofre.at("rende")[onde] = maxf_(0.0, cofre.at("rende").at(onde) - inteiro);
		if (onde == "titulos"_t) {
			partida["dinheiro"] += inteiro;
		} else {
			cofre[onde] += inteiro;
		}
		recado("juro_"_t + onde, inteiro, partida);
	}
}

// Na crise, todos correm a tirar o dinheiro da casa no mesmo dia, e ela não tem o de todos.
Bol Bolsa::quebrou(Var partida) {
	if (partida.at("cofre").at("conta") <= 0) {
		return false;
	}
	for (Var uma : cada(Mercado::noticias(partida, partida.at("dia")))) {
		if (uma.at("id") == "crise_na_praca"_t && (partida.at("dia") - Int(uma.at("dia"))) == CORRIDA) {
			return (Var(Mercado::sorte(partida, partida.at("dia"), 4) + 1.0) / 2.0) < CHANCE_DE_QUEBRAR;
		}
	}
	return false;
}

void Bolsa::recado(Tex chave, Int valor, Var partida) {
	partida.at("cofre").at("recados").append(Var::dicio({{"chave", chave}, {"valor", valor}}));
}

static const Classe::Registro registro_Bolsa("bolsa", {
	{"novo", [](const Args& a) -> Var { return Var(Bolsa::novo_()); }},
	{"devolver", [](const Args& a) -> Var { return (Bolsa::devolver(a[0], a[1], a[2]), Var()); }},
	{"cabe_na_caixa", [](const Args& a) -> Var { return Var(Bolsa::cabe_na_caixa(a[0])); }},
	{"depositar", [](const Args& a) -> Var { return Var(Bolsa::depositar(a[0], a[1])); }},
	{"retirar", [](const Args& a) -> Var { return Var(Bolsa::retirar(a[0], a[1])); }},
	{"confiar", [](const Args& a) -> Var { return Var(Bolsa::confiar(a[0], a[1])); }},
	{"cobrar", [](const Args& a) -> Var { return Var(Bolsa::cobrar(a[0], a[1])); }},
	{"quantos", [](const Args& a) -> Var { return Var(Bolsa::quantos(a[0], a[1])); }},
	{"para_comprar", [](const Args& a) -> Var { return Var(Bolsa::para_comprar(a[0], a[1], a[2], a[3])); }},
	{"para_vender", [](const Args& a) -> Var { return Var(Bolsa::para_vender(a[0], a[1], a[2], a[3])); }},
	{"pode_comprar", [](const Args& a) -> Var { return Var(Bolsa::pode_comprar(a[0], a[1], a[2], a[3])); }},
	{"comprar", [](const Args& a) -> Var { return Var(Bolsa::comprar(a[0], a[1], a[2], a[3])); }},
	{"custo_de", [](const Args& a) -> Var { return Var(Bolsa::custo_de(a[0], a[1], a[2])); }},
	{"vender", [](const Args& a) -> Var { return Var(Bolsa::vender(a[0], a[1], a[2], a[3])); }},
	{"guardado", [](const Args& a) -> Var { return Var(Bolsa::guardado(a[0])); }},
	{"amanhecer", [](const Args& a) -> Var { return (Bolsa::amanhecer(a[0]), Var()); }},
	{"correr_juros", [](const Args& a) -> Var { return (Bolsa::correr_juros(a[0]), Var()); }},
	{"pagar_juros", [](const Args& a) -> Var { return (Bolsa::pagar_juros(a[0]), Var()); }},
	{"quebrou", [](const Args& a) -> Var { return Var(Bolsa::quebrou(a[0])); }},
	{"recado", [](const Args& a) -> Var { return (Bolsa::recado(a[0], a[1], a[2]), Var()); }},
}, &Bolsa::preparar);

}  // namespace doutor
