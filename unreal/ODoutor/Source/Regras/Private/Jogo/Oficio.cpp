// Escrito por ferramentas/gd_para_cpp.py a partir de regras/oficio.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Oficio.h"


namespace doutor {

// O que o doutor sabe fazer em casa para usar e vender: bebidas, sabão, vela, pomada.
// Os nomes estão em textos/propriedade.json. Tudo fica na despensa: os insumos e o que já está pronto.
// 
// Para criar um produto: uma linha em PRODUTOS e o nome dele no arquivo de textos.

Var Oficio::INSUMOS;
// "leva" é o que gasta (erva vem da mala), "rende" é quantos saem e "dias" é o descanso até ficar pronto.
// "preco" é o que a primeira unidade vale para quem compra. "efeito" é o que acontece com quem usa.
Var Oficio::PRODUTOS;
// O que sai da roça, da água e do mato, do jeito que vem. Não passa pelo tacho: come-se ou vende-se.
// De onde vem cada um está em regras/roca.gd, regras/pesca.gd, regras/caca.gd e regras/gado.gd.
Var Oficio::COLHEITAS;
Var Oficio::QUEDA;
// cada unidade vendida no mesmo dia baixa o preço da próxima
Var Oficio::COM_CARROCA;
// quem chega de carroça vende para a rua inteira
Var Oficio::SABAO_DADO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Oficio::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	INSUMOS = Var::lista({"aguardente"_t, "acucar"_t, "fruta"_t, "sebo"_t});
	PRODUTOS = Var::dicio({
		{"refresco", Var::dicio({
			{"leva", Var::dicio({{"fruta", 2}})},
			{"rende", 2},
			{"dias", 0},
			{"preco", 2},
			{"efeito", Var::dicio({{"vida", 3}, {"sede", 45}})}
		})},
		{"alua", Var::dicio({
			{"leva", Var::dicio({{"fruta", 1}, {"acucar", 1}})},
			{"rende", 3},
			{"dias", 1},
			{"preco", 3},
			{"efeito", Var::dicio({{"vida", 5}, {"fome", 10}, {"sede", 40}})}
		})},
		{"licor", Var::dicio({
			{"leva", Var::dicio({{"aguardente", 1}, {"fruta", 1}, {"acucar", 1}})},
			{"rende", 3},
			{"dias", 3},
			{"preco", 5},
			{"efeito", Var::dicio({{"vida", 4}, {"embriaguez", 0.25}})}
		})},
		{"vinho_de_caju", Var::dicio({
			{"leva", Var::dicio({{"fruta", 3}, {"acucar", 1}})},
			{"rende", 3},
			{"dias", 5},
			{"preco", 6},
			{"efeito", Var::dicio({{"vida", 6}, {"sede", 10}, {"embriaguez", 0.2}})}
		})},
		{"raizada", Var::dicio({
			{"leva", Var::dicio({{"aguardente", 1}, {"ervas", 1}})},
			{"rende", 2},
			{"dias", 2},
			{"preco", 6},
			{"efeito", Var::dicio({{"vida", 8}, {"embriaguez", 0.35}})}
		})},
		{"xarope", Var::dicio({
			{"leva", Var::dicio({{"acucar", 2}, {"ervas", 1}})},
			{"rende", 2},
			{"dias", 0},
			{"preco", 5},
			{"efeito", Var::dicio({{"vida", 14}})}
		})},
		{"pomada", Var::dicio({
			{"leva", Var::dicio({{"sebo", 1}, {"ervas", 1}})},
			{"rende", 1},
			{"dias", 0},
			{"preco", 8},
			{"efeito", Var::dicio({{"vida", 35}})}
		})},
		{"sabao", Var::dicio({{"leva", Var::dicio({{"sebo", 2}, {"ervas", 1}})}, {"rende", 4}, {"dias", 2}, {"preco", 3}})},
		{"vela", Var::dicio({{"leva", Var::dicio({{"sebo", 2}})}, {"rende", 2}, {"dias", 0}, {"preco", 2}})}
	});
	COLHEITAS = Var::dicio({
		{"feijao", Var::dicio({{"preco", 2}, {"efeito", Var::dicio({{"vida", 2}, {"fome", 25}})}})},
		{"milho", Var::dicio({{"preco", 2}, {"efeito", Var::dicio({{"vida", 2}, {"fome", 20}})}})},
		{"mandioca", Var::dicio({{"preco", 2}, {"efeito", Var::dicio({{"vida", 2}, {"fome", 25}})}})},
		{"jerimum", Var::dicio({{"preco", 2}, {"efeito", Var::dicio({{"vida", 3}, {"fome", 20}})}})},
		{"gergelim", Var::dicio({{"preco", 4}, {"efeito", Var::dicio({{"vida", 4}, {"fome", 10}})}})},
		{"algodao", Var::dicio({{"preco", 5}})},
		{"peixe", Var::dicio({{"preco", 3}, {"efeito", Var::dicio({{"vida", 4}, {"fome", 30}})}})},
		{"caca", Var::dicio({{"preco", 3}, {"efeito", Var::dicio({{"vida", 4}, {"fome", 30}})}})},
		{"leite", Var::dicio({{"preco", 2}, {"efeito", Var::dicio({{"vida", 4}, {"fome", 15}, {"sede", 25}})}})}
	});
	QUEDA = 0.85;
	COM_CARROCA = 1.25;
	SABAO_DADO = Var::dicio({{"honra", 3}, {"fama", 1}});
}

// uma vez por dia
// Tudo o que se usa ou se vende: primeiro o que sai do tacho, depois o que vem da roça.
Var Oficio::tudo() {
	return PRODUTOS.keys() + COLHEITAS.keys();
}

Var Oficio::regra(Tex coisa) {
	return (PRODUTOS.has(coisa) ? Var(PRODUTOS.at(coisa)) : Var(COLHEITAS.at(coisa)));
}

Int Oficio::quanto_tem(Tex coisa, Var partida) {
	return (coisa == "ervas"_t ? Var(partida.at("mala").at("ervas")) : Var(Int(partida.at("despensa").get(coisa, 0))));
}

void Oficio::por(Tex coisa, Int quanto, Var partida) {
	if (coisa == "ervas"_t) {
		partida.at("mala")["ervas"] += quanto;
	} else {
		partida.at("despensa")[coisa] = quanto_tem(coisa, partida) + quanto;
	}
}

Bol Oficio::pode_fazer(Tex produto, Var partida) {
	Var leva = PRODUTOS.at(produto).at("leva");
	return leva.keys().all(funcao([=](Tex coisa) -> Var { return quanto_tem(coisa, partida) >= leva.at(coisa); }));
}

// O que descansa só aparece na despensa na manhã certa.
Bol Oficio::fazer(Tex produto, Var partida) {
	if (!pode_fazer(produto, partida)) {
		return false;
	}
	Var receita = PRODUTOS.at(produto);
	for (Tex coisa : cada(receita.at("leva"))) {
		por(coisa, -receita.at("leva").at(coisa), partida);
	}
	if (receita.at("dias") == 0) {
		por(produto, receita.at("rende"), partida);
	} else {
		partida.at("descansando").append(Var::dicio({{"produto", produto}, {"dia", partida.at("dia") + receita.at("dias")}}));
	}
	return true;
}

// Devolve o que ficou pronto nesta manhã.
Var Oficio::amanhecer(Var partida) {
	Var prontos = Var::lista({});
	for (Var tacho : cada(partida.at("descansando").duplicate())) {
		if (tacho.at("dia") <= partida.at("dia")) {
			por(tacho.at("produto"), PRODUTOS.at(tacho.at("produto")).at("rende"), partida);
			partida.at("descansando").erase(tacho);
			prontos.append(tacho.at("produto"));
		}
	}
	return prontos;
}

Bol Oficio::usar(Tex produto, Var partida) {
	if (quanto_tem(produto, partida) <= 0 || !regra(produto).has("efeito"_t)) {
		return false;
	}
	por(produto, -1, partida);
	partida.chama("sentir_compra", {regra(produto).at("efeito")});
	return true;
}

// A primeira vale o preço cheio. A segunda, 85% dele. A terceira, 85% de 85%.
Int Oficio::preco(Tex produto, Var partida) {
	Int ja = partida.at("feito_hoje").count("vendeu_"_t + produto);
	Flu moedas = regra(produto).at("preco") * pow_(QUEDA, ja);
	if (partida.at("veiculos").contem("carroca"_t)) {
		moedas *= COM_CARROCA;
	}
	return maxi_(1, roundi_(moedas));
}

Bol Oficio::vender(Tex produto, Var partida) {
	if (quanto_tem(produto, partida) <= 0) {
		return false;
	}
	partida["dinheiro"] += preco(produto, partida);
	por(produto, -1, partida);
	partida.at("feito_hoje").append("vendeu_"_t + produto);
	return true;
}

Bol Oficio::pode_dar_sabao(Var partida) {
	return quanto_tem("sabao"_t, partida) > 0 && !partida.at("feito_hoje").contem("deu_sabao"_t);
}

Bol Oficio::dar_sabao(Var partida) {
	if (!pode_dar_sabao(partida)) {
		return false;
	}
	por("sabao"_t, -1, partida);
	partida.at("feito_hoje").append("deu_sabao"_t);
	partida.chama("sentir_compra", {SABAO_DADO});
	return true;
}

static const Classe::Registro registro_Oficio("oficio", {
	{"tudo", [](const Args& a) -> Var { return Var(Oficio::tudo()); }},
	{"regra", [](const Args& a) -> Var { return Var(Oficio::regra(a[0])); }},
	{"quanto_tem", [](const Args& a) -> Var { return Var(Oficio::quanto_tem(a[0], a[1])); }},
	{"por", [](const Args& a) -> Var { return (Oficio::por(a[0], a[1], a[2]), Var()); }},
	{"pode_fazer", [](const Args& a) -> Var { return Var(Oficio::pode_fazer(a[0], a[1])); }},
	{"fazer", [](const Args& a) -> Var { return Var(Oficio::fazer(a[0], a[1])); }},
	{"amanhecer", [](const Args& a) -> Var { return Var(Oficio::amanhecer(a[0])); }},
	{"usar", [](const Args& a) -> Var { return Var(Oficio::usar(a[0], a[1])); }},
	{"preco", [](const Args& a) -> Var { return Var(Oficio::preco(a[0], a[1])); }},
	{"vender", [](const Args& a) -> Var { return Var(Oficio::vender(a[0], a[1])); }},
	{"pode_dar_sabao", [](const Args& a) -> Var { return Var(Oficio::pode_dar_sabao(a[0])); }},
	{"dar_sabao", [](const Args& a) -> Var { return Var(Oficio::dar_sabao(a[0])); }},
}, &Oficio::preparar);

}  // namespace doutor
