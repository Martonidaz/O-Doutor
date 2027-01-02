// Escrito por ferramentas/gd_para_cpp.py a partir de regras/oficio.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Oficio.h"

#include "Jogo/Mercado.h"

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
// O que fica dos bichos, por regras/despojos.gd. Quem compra é a feira, o engenho e o seleiro.
Var Oficio::DESPOJOS;
// O que se faz com eles. As colunas são as de PRODUTOS. "item" é o que fica com você para sempre, em vez de ir para
// a despensa: o nome é o de regras/comercio.gd. Couro precisa curtir na casca de angico: por isso descansa uns dias.
Var Oficio::OBRAS;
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
	DESPOJOS = Var::dicio({
		{"escamas", Var::dicio({{"preco", 1}})},
		{"couro_miudo", Var::dicio({{"preco", 1}})},
		{"couro_de_teiu", Var::dicio({{"preco", 2}})},
		{"dente", Var::dicio({{"preco", 2}})},
		{"couro_de_cobra", Var::dicio({{"preco", 3}})},
		{"casco_de_tatu", Var::dicio({{"preco", 3}})},
		{"pele_de_raposa", Var::dicio({{"preco", 4}})},
		{"couro_de_caititu", Var::dicio({{"preco", 5}})},
		{"couro_de_veado", Var::dicio({{"preco", 6}})},
		{"couro_de_jacare", Var::dicio({{"preco", 12}})},
		{"pele_de_onca", Var::dicio({{"preco", 15}})},
		{"pele_de_pintada", Var::dicio({{"preco", 30}})}
	});
	OBRAS = Var::dicio({
		{"correia", Var::dicio({{"leva", Var::dicio({{"couro_miudo", 2}})}, {"rende", 1}, {"dias", 0}, {"preco", 3}})},
		{"cola", Var::dicio({{"leva", Var::dicio({{"escamas", 4}})}, {"rende", 1}, {"dias", 0}, {"preco", 5}})},
		{"flor_de_escama", Var::dicio({{"leva", Var::dicio({{"escamas", 3}})}, {"rende", 1}, {"dias", 0}, {"preco", 5}})},
		{"bainha", Var::dicio({{"leva", Var::dicio({{"couro_de_teiu", 1}})}, {"rende", 1}, {"dias", 1}, {"preco", 5}})},
		{"cinto", Var::dicio({{"leva", Var::dicio({{"couro_de_cobra", 1}})}, {"rende", 1}, {"dias", 1}, {"preco", 6}})},
		{"cesta_de_tatu", Var::dicio({{"leva", Var::dicio({{"casco_de_tatu", 1}})}, {"rende", 1}, {"dias", 1}, {"preco", 6}})},
		{"gola", Var::dicio({{"leva", Var::dicio({{"pele_de_raposa", 1}})}, {"rende", 1}, {"dias", 1}, {"preco", 8}})},
		{"bolsa", Var::dicio({
			{"leva", Var::dicio({{"couro_de_jacare", 1}, {"cola", 1}})},
			{"rende", 1},
			{"dias", 2},
			{"preco", 24}
		})},
		{"botas", Var::dicio({
			{"leva", Var::dicio({{"couro_de_caititu", 2}, {"cola", 1}})},
			{"rende", 1},
			{"dias", 2},
			{"item", "botas"_t}
		})},
		{"alforje", Var::dicio({
			{"leva", Var::dicio({{"couro_de_veado", 1}, {"correia", 1}})},
			{"rende", 1},
			{"dias", 2},
			{"item", "alforje"_t}
		})},
		{"sela", Var::dicio({
			{"leva", Var::dicio({{"couro_de_veado", 2}, {"correia", 2}, {"cola", 1}})},
			{"rende", 1},
			{"dias", 3},
			{"item", "sela"_t}
		})},
		{"gibao_de_veado", Var::dicio({
			{"leva", Var::dicio({{"couro_de_veado", 2}, {"correia", 1}})},
			{"rende", 1},
			{"dias", 3},
			{"item", "gibao_de_veado"_t}
		})},
		{"chapeu_de_couro", Var::dicio({
			{"leva", Var::dicio({{"couro_de_veado", 1}, {"couro_de_cobra", 1}})},
			{"rende", 1},
			{"dias", 2},
			{"item", "chapeu_de_couro"_t}
		})},
		{"dente_no_cordao", Var::dicio({
			{"leva", Var::dicio({{"dente", 1}, {"correia", 1}})},
			{"rende", 1},
			{"dias", 0},
			{"item", "dente_no_cordao"_t}
		})}
	});
	QUEDA = 0.85;
	COM_CARROCA = 1.25;
	SABAO_DADO = Var::dicio({{"honra", 3}, {"fama", 1}});
}

// uma vez por dia
// Tudo o que se usa ou se vende: o que sai do tacho, o que vem da roça e o que vem dos bichos.
Var Oficio::tudo() {
	return PRODUTOS.keys() + COLHEITAS.keys() + de_bicho();
}

// O que o seleiro compra: as peles e o que se faz com elas. O que é "item" nunca passa pela despensa.
Var Oficio::de_bicho() {
	return DESPOJOS.keys() + OBRAS.keys().filter(funcao([=](Tex obra) -> Var { return !OBRAS.at(obra).has("item"_t); }));
}

Var Oficio::regra(Tex coisa) {
	if (PRODUTOS.has(coisa)) {
		return PRODUTOS.at(coisa);
	}
	if (COLHEITAS.has(coisa)) {
		return COLHEITAS.at(coisa);
	}
	return (DESPOJOS.has(coisa) ? Var(DESPOJOS.at(coisa)) : Var(OBRAS.at(coisa)));
}

// Ainda vira alguma coisa na bancada?
Bol Oficio::serve_de_insumo(Tex coisa) {
	return OBRAS.values().any(funcao([=](Var obra) -> Var { return obra.at("leva").has(coisa); }));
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

// Uma sela basta. Vale também para a que ainda está curtindo.
Bol Oficio::ja_tem(Tex produto, Var partida) {
	return regra(produto).has("item"_t) && (partida.at("itens").contem(regra(produto).at("item")) || partida.at("descansando").any(funcao([=](Var tacho) -> Var { return tacho.at("produto") == produto; })));
}

Bol Oficio::pode_fazer(Tex produto, Var partida) {
	if (ja_tem(produto, partida)) {
		return false;
	}
	Var leva = regra(produto).at("leva");
	return leva.keys().all(funcao([=](Tex coisa) -> Var { return quanto_tem(coisa, partida) >= leva.at(coisa); }));
}

// O que descansa só aparece na despensa na manhã certa.
Bol Oficio::fazer(Tex produto, Var partida) {
	if (!pode_fazer(produto, partida)) {
		return false;
	}
	Var receita = regra(produto);
	for (Tex coisa : cada(receita.at("leva"))) {
		por(coisa, -receita.at("leva").at(coisa), partida);
	}
	if (receita.at("dias") == 0) {
		entregar(produto, partida);
	} else {
		partida.at("descansando").append(Var::dicio({{"produto", produto}, {"dia", partida.at("dia") + receita.at("dias")}}));
	}
	return true;
}

// O que tem "item" vai para você, e o resto vai para a despensa.
void Oficio::entregar(Tex produto, Var partida) {
	if (!regra(produto).has("item"_t)) {
		por(produto, regra(produto).at("rende"), partida);
	} else if (!partida.at("itens").contem(regra(produto).at("item"))) {  // enquanto curtia, você pode ter comprado um
		partida.at("itens").append(regra(produto).at("item"));
	}
}

// Devolve o que ficou pronto nesta manhã.
Var Oficio::amanhecer(Var partida) {
	Var prontos = Var::lista({});
	for (Var tacho : cada(partida.at("descansando").duplicate())) {
		if (tacho.at("dia") <= partida.at("dia")) {
			entregar(tacho.at("produto"), partida);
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

// O preço de um produto com o mercado do dia, antes de qualquer desconto.
Int Oficio::cheio(Tex produto, Var partida) {
	return maxi_(1, roundi_(Mercado::na_loja(produto, regra(produto).at("preco"), partida)));
}

// A primeira vale o preço cheio do mercado de hoje. A segunda, 85% dele. A terceira, 85% de 85%.
Int Oficio::preco(Tex produto, Var partida) {
	Int ja = partida.at("feito_hoje").count("vendeu_"_t + produto);
	Flu moedas = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, Mercado::na_loja(produto, regra(produto).at("preco"), partida), pow_(QUEDA, ja)}.valor();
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
	{"de_bicho", [](const Args& a) -> Var { return Var(Oficio::de_bicho()); }},
	{"regra", [](const Args& a) -> Var { return Var(Oficio::regra(a[0])); }},
	{"serve_de_insumo", [](const Args& a) -> Var { return Var(Oficio::serve_de_insumo(a[0])); }},
	{"quanto_tem", [](const Args& a) -> Var { return Var(Oficio::quanto_tem(a[0], a[1])); }},
	{"por", [](const Args& a) -> Var { return (Oficio::por(a[0], a[1], a[2]), Var()); }},
	{"ja_tem", [](const Args& a) -> Var { return Var(Oficio::ja_tem(a[0], a[1])); }},
	{"pode_fazer", [](const Args& a) -> Var { return Var(Oficio::pode_fazer(a[0], a[1])); }},
	{"fazer", [](const Args& a) -> Var { return Var(Oficio::fazer(a[0], a[1])); }},
	{"entregar", [](const Args& a) -> Var { return (Oficio::entregar(a[0], a[1]), Var()); }},
	{"amanhecer", [](const Args& a) -> Var { return Var(Oficio::amanhecer(a[0])); }},
	{"usar", [](const Args& a) -> Var { return Var(Oficio::usar(a[0], a[1])); }},
	{"cheio", [](const Args& a) -> Var { return Var(Oficio::cheio(a[0], a[1])); }},
	{"preco", [](const Args& a) -> Var { return Var(Oficio::preco(a[0], a[1])); }},
	{"vender", [](const Args& a) -> Var { return Var(Oficio::vender(a[0], a[1])); }},
	{"pode_dar_sabao", [](const Args& a) -> Var { return Var(Oficio::pode_dar_sabao(a[0])); }},
	{"dar_sabao", [](const Args& a) -> Var { return Var(Oficio::dar_sabao(a[0])); }},
}, &Oficio::preparar);

}  // namespace doutor
