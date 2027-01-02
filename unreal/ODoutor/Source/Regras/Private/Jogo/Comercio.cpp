// Escrito por ferramentas/gd_para_cpp.py a partir de regras/comercio.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Comercio.h"

#include "Jogo/Cidades.h"
#include "Jogo/Mercado.h"

namespace doutor {

// As lojas do sertão: onde fica cada uma, o que ela vende, por quanto e o que a coisa faz.
// Os nomes e as falas estão em textos/comercio.json. Quem constrói é vila/comercio.gd.
// 
// Para criar uma loja: uma linha em LOJAS e as frases dela no arquivo de textos.
// Para criar uma mercadoria: uma linha em ITENS, o nome no arquivo de textos e o id na lista da loja.

// "onde" é o lugar no mapa e "giro" é para onde a porta olha, em quartos de volta:
// 0 para o sul, 1 para o leste, 2 para o norte e -1 para o oeste.
// Uma loja só abre se a cidade dela já existe em regras/cidades.gd.
Var Comercio::LOJAS;
// Estas duas não têm balcão de mercadoria: o painel delas está em vila/propriedade.gd.
// Estas duas também têm painel próprio, em vila/bolsa.gd: a casa comissária e a praça do comércio da capital.
// A barraca de comidas da festa junina: quem a constrói é vila/festa.gd, e só nas noites de festa.
// "vez": "uma" fica com você para sempre; "dia" é uma por dia; "sempre" não tem limite.
// "efeito" acontece na hora da compra. O que uma coisa guardada faz está escrito ao lado dela.
Var Comercio::ITENS;
// Comida e bebida. "fome" e "sede" são quantos pontos aliviam.
// Para o trabalho.
// uma dose caseira a mais em cada preparo
// todo remédio comprado custa 1 moeda a menos, e no mínimo 1
// uma pergunta a mais por consulta
// outra pergunta a mais
// Para examinar melhor. O que cada um mostra na consulta está em regras/doencas.gd.
// Para a despensa de casa, em regras/oficio.gd.
// Para o corpo e para a rua.
// a noite devolve 25 de vida a mais
// anda e corre 10% mais depressa
// o efeito mora na frente da montaria
// 5 pontos a mais na chance de convencer
// daqui até o fraque, vai para o baú de roupas
// estes três também se fazem em casa, em regras/oficio.gd
// Para o jogo e para a festa.
// dá para pedir conselho durante a partida
// mostra as cartas do outro, e pode ser descoberto
// serve no casamento da festa
// Para os outros.
Var Comercio::DESCONTO;
// o que se ganha pechinchando
Var Comercio::ERVA_VENDIDA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Comercio::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LOJAS = Var::dicio({
		{"bodega", Var::dicio({
			{"cidade", 0},
			{"onde", Var::vector3(8.4, 0, 18.6)},
			{"giro", -1.0},
			{"cor", "d9a58a"_t},
			{"fixo", Var::dicio({{"usa_saia", true}, {"idade", "velho"_t}})},
			{"itens", Var::lista({"cuscuz"_t, "carne_de_sol"_t, "rapadura"_t, "cafe"_t, "cajuina"_t, "rede"_t})}
		})},
		{"ferraria", Var::dicio({
			{"cidade", 0},
			{"onde", Var::vector3(20, 0, -33)},
			{"giro", 0.0},
			{"cor", "8a7a6a"_t},
			{"fixo", Var::dicio({{"usa_saia", false}, {"idade", "adulto"_t}, {"cor_roupa", "5a4a38"_t}})},
			{"itens", Var::lista({"almofariz"_t, "balanca"_t, "enxada"_t, "martelo_de_reflexo"_t, "pincas"_t})},
			{"armas", true}
		})},
		{"feira", Var::dicio({
			{"cidade", 0},
			{"onde", Var::vector3(46, 0, 17.5)},
			{"giro", 0.0},
			{"barraca", true},
			{"fixo", Var::dicio({{"usa_saia", true}, {"idade", "adulto"_t}})},
			{"itens", Var::lista({"caju"_t, "melancia"_t, "queijo"_t, "mel"_t, "ervas"_t, "flor"_t, "lenco_de_chita"_t})},
			{"compra_produtos", true}
		})},
		{"selaria", Var::dicio({
			{"cidade", 0},
			{"onde", Var::vector3(45, 0, 5)},
			{"giro", -1.0},
			{"cor", "c9a070"_t},
			{"fixo", Var::dicio({{"usa_saia", false}, {"idade", "velho"_t}, {"cor_roupa", "7a5230"_t}})},
			{"itens", Var::lista({"botas"_t, "sela"_t, "alforje"_t, "poncho"_t, "gibao_de_veado"_t, "chapeu_de_couro"_t})},
			{"compra_couro", true},
			{"animais", true},
			{"veiculos", true}
		})},
		{"botica", Var::dicio({
			{"cidade", 1},
			{"onde", Var::vector3(8.4, 0, 155)},
			{"giro", -1.0},
			{"cor", "a9c2c4"_t},
			{"fixo", Var::dicio({{"usa_saia", false}, {"idade", "velho"_t}, {"cor_roupa", "e8e2d4"_t}})},
			{"itens", Var::lista({"dose"_t, "unguento"_t, "caderneta"_t, "lupa"_t, "pincas"_t, "guia_de_plantas"_t, "manual_de_quimica"_t})},
			{"compra_ervas", true}
		})},
		{"armarinho", Var::dicio({
			{"cidade", 1},
			{"onde", Var::vector3(-8.4, 0, 155)},
			{"giro", 1.0},
			{"cor", "c98aa0"_t},
			{"fixo", Var::dicio({{"usa_saia", true}, {"idade", "adulto"_t}})},
			{"itens", Var::lista({"camisa_xadrez"_t, "colete"_t, "gravata"_t, "panama"_t, "boina"_t, "agasalhos"_t})}
		})},
		{"ourives", Var::dicio({
			{"cidade", 2},
			{"onde", Var::vector3(8.4, 0, 290)},
			{"giro", -1.0},
			{"cor", "e3c069"_t},
			{"fixo", Var::dicio({{"usa_saia", false}, {"idade", "adulto"_t}, {"cor_roupa", "3a2f4a"_t}})},
			{"itens", Var::lista({
				"relogio"_t,
				"monoculo"_t,
				"lupa"_t,
				"microscopio"_t,
				"lampiao_de_exame"_t,
				"alianca"_t,
				"baralho_marcado"_t,
				"dente_no_cordao"_t
			})}
		})},
		{"livraria", Var::dicio({
			{"cidade", 2},
			{"onde", Var::vector3(-8.4, 0, 290)},
			{"giro", 1.0},
			{"cor", "7f9a7a"_t},
			{"fixo", Var::dicio({{"usa_saia", true}, {"idade", "velho"_t}})},
			{"itens", Var::lista({"livro_de_retorica"_t, "livro_de_xadrez"_t, "cartilhas"_t})}
		})},
		{"armazem", Var::dicio({
			{"cidade", 3},
			{"onde", Var::vector3(22, 0, 400)},
			{"giro", -1.0},
			{"cor", "9ab0a0"_t},
			{"fixo", Var::dicio({{"usa_saia", false}, {"idade", "adulto"_t}})},
			{"itens", Var::lista({"peixe"_t, "carne_de_sol"_t, "cajuina"_t, "unguento"_t, "botas"_t, "rede"_t})}
		})},
		{"modista", Var::dicio({
			{"cidade", 4},
			{"onde", Var::vector3(28, 0, 507)},
			{"giro", -1.0},
			{"cor", "d8b0c0"_t},
			{"fixo", Var::dicio({{"usa_saia", true}, {"idade", "adulto"_t}})},
			{"itens", Var::lista({"fraque"_t, "cartola"_t, "panama"_t, "gravata"_t, "monoculo"_t, "relogio"_t, "agasalhos"_t})}
		})},
		{"drogaria", Var::dicio({
			{"cidade", 4},
			{"onde", Var::vector3(28, 0, 517)},
			{"giro", -1.0},
			{"cor", "efe6d2"_t},
			{"fixo", Var::dicio({{"usa_saia", false}, {"idade", "velho"_t}, {"cor_roupa", "e8e2d4"_t}})},
			{"itens", Var::lista({
				"termometro"_t,
				"microscopio"_t,
				"lampiao_de_exame"_t,
				"martelo_de_reflexo"_t,
				"dose"_t,
				"unguento"_t,
				"manual_de_quimica"_t
			})}
		})},
		{"engenho", Var::dicio({
			{"cidade", 0},
			{"onde", Var::vector3(28, 0, 30)},
			{"giro", -1.0},
			{"cor", "b9905a"_t},
			{"fixo", Var::dicio({{"usa_saia", false}, {"idade", "velho"_t}, {"cor_roupa", "d8cdb4"_t}})},
			{"itens", Var::lista({"aguardente"_t, "acucar"_t, "fruta"_t, "sebo"_t})},
			{"compra_produtos", true}
		})},
		{"marcenaria", Var::dicio({
			{"cidade", 0},
			{"onde", Var::vector3(-9, 0, 33)},
			{"giro", 1.0},
			{"cor", "a98a62"_t},
			{"painel", "marcenaria"_t},
			{"itens", Var::lista({})},
			{"mostra", Var::lista({"cadeira"_t, "caixa"_t, "banco"_t, "cabide"_t})},
			{"fixo", Var::dicio({{"usa_saia", false}, {"idade", "adulto"_t}, {"cor_roupa", "6a7a4a"_t}})}
		})},
		{"coletoria", Var::dicio({
			{"cidade", 0},
			{"onde", Var::vector3(-9, 0, 38.6)},
			{"giro", 1.0},
			{"cor", "d8d4c4"_t},
			{"painel", "coletoria"_t},
			{"itens", Var::lista({})},
			{"mostra", Var::lista({"papelada"_t, "livro_caixa"_t, "papelada"_t, "carimbo"_t})},
			{"fixo", Var::dicio({{"usa_saia", false}, {"idade", "velho"_t}, {"cor_roupa", "2c2f3a"_t}})}
		})},
		{"comissaria", Var::dicio({
			{"cidade", 0},
			{"onde", Var::vector3(9, 0, 38.6)},
			{"giro", -1.0},
			{"cor", "b8a07a"_t},
			{"painel", "bolsa"_t},
			{"itens", Var::lista({})},
			{"mostra", Var::lista({"saca"_t, "livro_caixa"_t, "saca"_t, "papelada"_t})},
			{"fixo", Var::dicio({{"usa_saia", false}, {"idade", "velho"_t}, {"cor_roupa", "4a3a2a"_t}})}
		})},
		{"praca", Var::dicio({
			{"cidade", 4},
			{"onde", Var::vector3(28, 0, 527)},
			{"giro", -1.0},
			{"cor", "c4ccd0"_t},
			{"painel", "bolsa"_t},
			{"itens", Var::lista({})},
			{"mostra", Var::lista({"papelada"_t, "saca"_t, "livro_caixa"_t, "carimbo"_t})},
			{"fixo", Var::dicio({{"usa_saia", false}, {"idade", "adulto"_t}, {"cor_roupa", "1f2430"_t}})}
		})},
		{"festa", Var::dicio({
			{"cidade", 0},
			{"da_festa", true},
			{"fixo", Var::dicio({{"usa_saia", true}, {"idade", "velho"_t}})},
			{"itens", Var::lista({"milho_assado"_t, "canjica"_t, "pamonha"_t, "pe_de_moleque"_t, "bolo_de_milho"_t, "quentao"_t})}
		})}
	});
	ITENS = Var::dicio({
		{"cuscuz", Var::dicio({{"preco", 3}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 12}, {"fome", 45}})}})},
		{"carne_de_sol", Var::dicio({
			{"preco", 5},
			{"vez", "sempre"_t},
			{"efeito", Var::dicio({{"vida", 20}, {"fome", 70}, {"sede", -10}})}
		})},
		{"rapadura", Var::dicio({{"preco", 2}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 8}, {"fome", 20}})}})},
		{"cafe", Var::dicio({
			{"preco", 1},
			{"vez", "sempre"_t},
			{"efeito", Var::dicio({{"vida", 2}, {"sede", 10}, {"embriaguez", -0.3}})}
		})},
		{"cajuina", Var::dicio({{"preco", 2}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 4}, {"sede", 50}})}})},
		{"caju", Var::dicio({
			{"preco", 1},
			{"vez", "sempre"_t},
			{"efeito", Var::dicio({{"vida", 4}, {"fome", 8}, {"sede", 15}})}
		})},
		{"melancia", Var::dicio({
			{"preco", 2},
			{"vez", "sempre"_t},
			{"efeito", Var::dicio({{"vida", 6}, {"fome", 10}, {"sede", 40}})}
		})},
		{"queijo", Var::dicio({{"preco", 3}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 12}, {"fome", 35}})}})},
		{"mel", Var::dicio({{"preco", 4}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 22}, {"fome", 10}})}})},
		{"peixe", Var::dicio({{"preco", 4}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 18}, {"fome", 60}})}})},
		{"milho_assado", Var::dicio({{"preco", 1}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 5}, {"fome", 20}})}})},
		{"canjica", Var::dicio({{"preco", 2}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 8}, {"fome", 30}})}})},
		{"pamonha", Var::dicio({{"preco", 2}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 8}, {"fome", 35}})}})},
		{"pe_de_moleque", Var::dicio({{"preco", 1}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 5}, {"fome", 12}})}})},
		{"bolo_de_milho", Var::dicio({{"preco", 2}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 8}, {"fome", 30}})}})},
		{"quentao", Var::dicio({
			{"preco", 1},
			{"vez", "sempre"_t},
			{"efeito", Var::dicio({{"vida", 3}, {"sede", 10}, {"embriaguez", 0.2}})}
		})},
		{"ervas", Var::dicio({{"preco", 4}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"ervas", 1}})}})},
		{"dose", Var::dicio({{"preco", 5}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"doses", 1}})}})},
		{"unguento", Var::dicio({{"preco", 6}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"vida", 40}})}})},
		{"almofariz", Var::dicio({{"preco", 18}, {"vez", "uma"_t}})},
		{"balanca", Var::dicio({{"preco", 22}, {"vez", "uma"_t}})},
		{"caderneta", Var::dicio({{"preco", 15}, {"vez", "uma"_t}})},
		{"termometro", Var::dicio({{"preco", 35}, {"vez", "uma"_t}})},
		{"lupa", Var::dicio({{"preco", 14}, {"vez", "uma"_t}})},
		{"martelo_de_reflexo", Var::dicio({{"preco", 12}, {"vez", "uma"_t}})},
		{"pincas", Var::dicio({{"preco", 10}, {"vez", "uma"_t}})},
		{"lampiao_de_exame", Var::dicio({{"preco", 20}, {"vez", "uma"_t}})},
		{"microscopio", Var::dicio({{"preco", 60}, {"vez", "uma"_t}})},
		{"aguardente", Var::dicio({{"preco", 3}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"despensa", "aguardente"_t}})}})},
		{"acucar", Var::dicio({{"preco", 1}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"despensa", "acucar"_t}})}})},
		{"fruta", Var::dicio({{"preco", 1}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"despensa", "fruta"_t}})}})},
		{"sebo", Var::dicio({{"preco", 1}, {"vez", "sempre"_t}, {"efeito", Var::dicio({{"despensa", "sebo"_t}})}})},
		{"guia_de_plantas", Var::dicio({
			{"preco", 18},
			{"vez", "uma"_t},
			{"efeito", Var::dicio({{"pratica", "plantas"_t}, {"pontos", 10}})}
		})},
		{"manual_de_quimica", Var::dicio({
			{"preco", 18},
			{"vez", "uma"_t},
			{"efeito", Var::dicio({{"pratica", "alquimia"_t}, {"pontos", 10}})}
		})},
		{"livro_de_retorica", Var::dicio({
			{"preco", 18},
			{"vez", "uma"_t},
			{"efeito", Var::dicio({{"pratica", "oratoria"_t}, {"pontos", 10}})}
		})},
		{"rede", Var::dicio({{"preco", 16}, {"vez", "uma"_t}})},
		{"botas", Var::dicio({{"preco", 24}, {"vez", "uma"_t}})},
		{"sela", Var::dicio({{"preco", 25}, {"vez", "uma"_t}})},
		{"alforje", Var::dicio({{"preco", 15}, {"vez", "uma"_t}})},
		{"relogio", Var::dicio({{"preco", 30}, {"vez", "uma"_t}})},
		{"camisa_xadrez", Var::dicio({{"preco", 8}, {"vez", "uma"_t}})},
		{"gravata", Var::dicio({{"preco", 12}, {"vez", "uma"_t}})},
		{"cartola", Var::dicio({{"preco", 20}, {"vez", "uma"_t}})},
		{"colete", Var::dicio({{"preco", 10}, {"vez", "uma"_t}})},
		{"panama", Var::dicio({{"preco", 14}, {"vez", "uma"_t}})},
		{"boina", Var::dicio({{"preco", 6}, {"vez", "uma"_t}})},
		{"flor", Var::dicio({{"preco", 2}, {"vez", "uma"_t}})},
		{"lenco_de_chita", Var::dicio({{"preco", 4}, {"vez", "uma"_t}})},
		{"poncho", Var::dicio({{"preco", 14}, {"vez", "uma"_t}})},
		{"monoculo", Var::dicio({{"preco", 16}, {"vez", "uma"_t}})},
		{"gibao_de_veado", Var::dicio({{"preco", 26}, {"vez", "uma"_t}})},
		{"chapeu_de_couro", Var::dicio({{"preco", 16}, {"vez", "uma"_t}})},
		{"dente_no_cordao", Var::dicio({{"preco", 12}, {"vez", "uma"_t}})},
		{"fraque", Var::dicio({{"preco", 35}, {"vez", "uma"_t}})},
		{"livro_de_xadrez", Var::dicio({{"preco", 8}, {"vez", "uma"_t}})},
		{"baralho_marcado", Var::dicio({{"preco", 10}, {"vez", "uma"_t}})},
		{"alianca", Var::dicio({{"preco", 12}, {"vez", "uma"_t}})},
		{"enxada", Var::dicio({{"preco", 6}, {"vez", "dia"_t}, {"efeito", Var::dicio({{"honra", 3}, {"fama", 1}})}})},
		{"agasalhos", Var::dicio({{"preco", 8}, {"vez", "dia"_t}, {"efeito", Var::dicio({{"honra", 4}, {"fama", 1}})}})},
		{"cartilhas", Var::dicio({{"preco", 6}, {"vez", "dia"_t}, {"efeito", Var::dicio({{"honra", 3}, {"fama", 1}})}})}
	});
	DESCONTO = 0.2;
	ERVA_VENDIDA = 2;
}

// o que o boticário paga por uma erva sua
Bol Comercio::existe(Tex loja) {
	return LOJAS.at(loja).at("cidade") < Cidades::LISTA.size();
}

// A sela e o alforje chegam junto com as estradas novas: antes disso não teriam efeito nenhum.
Var Comercio::a_venda(Tex loja) {
	return LOJAS.at(loja).at("itens").filter(funcao([=](Tex item) -> Var { return !Var::lista({"sela"_t, "alforje"_t}).contem(item) || Cidades::LISTA.size() > 3; }));
}

// "sim" ou "nao" se hoje já se pechinchou ali, ou "" se ainda não.
Tex Comercio::pechincha(Tex loja, Var partida) {
	for (Tex como : cada(Var::lista({"sim"_t, "nao"_t}))) {
		if (partida.at("feito_hoje").contem("pechincha_%s_%s"_t % Var::lista({como, loja}))) {
			return como;
		}
	}
	return ""_t;
}

// O preço de etiqueta com o mercado do dia, sem desconto nenhum. É também o que vale na troca.
Int Comercio::cheio(Tex item, Var partida) {
	return maxi_(1, roundi_(Mercado::na_loja(item, ITENS.at(item).at("preco"), partida)));
}

// Primeiro o mercado do dia, depois o carisma, se o jogo já tem carisma, e depois a pechincha. Nada sai de graça.
Int Comercio::preco(Tex item, Tex loja, Var partida) {
	return com_desconto(cheio(item, partida), loja, partida);
}

Int Comercio::com_desconto(Int moedas, Tex loja, Var partida) {
	if (partida.has_method("preco_para"_t)) {
		moedas = partida.chama("preco_para", {moedas});
	}
	if (pechincha(loja, partida) == "sim"_t) {
		moedas = floori_(moedas * (1.0 - DESCONTO));
	}
	return maxi_(1, moedas);
}

// "seu" se já foi comprado, "hoje" se só amanhã, "" se dá para levar.
Tex Comercio::situacao(Tex item, Var partida) {
	if (partida.at("itens").contem(item)) {
		return "seu"_t;
	}
	return (partida.at("feito_hoje").contem("comprou_"_t + item) ? Var("hoje"_t) : Var(""_t));
}

Bol Comercio::pode(Tex item, Tex loja, Var partida) {
	return situacao(item, partida) == ""_t && EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, partida.at("dinheiro"), preco(item, loja, partida)}.valor();
}

Bol Comercio::comprar(Tex item, Tex loja, Var partida) {
	if (!pode(item, loja, partida)) {
		return false;
	}
	partida["dinheiro"] -= preco(item, loja, partida);
	entregar(item, partida);
	return true;
}

// A coisa muda de mão, tenha sido paga com moeda ou com outra coisa.
void Comercio::entregar(Tex item, Var partida) {
	if (const Var caso_ = ITENS.at(item).at("vez"); true) {
		if (caso_ == "uma"_t) {
			partida.at("itens").append(item);
		} else if (caso_ == "dia"_t) {
			partida.at("feito_hoje").append("comprou_"_t + item);
		}
	}
	sentir(ITENS.at(item).get("efeito"_t, Var::dicio({})), partida);
}

// Uma tentativa por loja, por dia. Quem convence leva tudo com 20% de desconto até amanhã.
Bol Comercio::pechinchar(Tex loja, Var partida) {
	Bol conseguiu = partida.chama("convencer", {});
	partida.at("feito_hoje").append("pechincha_%s_%s"_t % Var::lista({(conseguiu ? Var("sim"_t) : Var("nao"_t)), loja}));
	return conseguiu;
}

Bol Comercio::vender_erva(Var partida) {
	if (partida.at("mala").at("ervas") <= 0) {
		return false;
	}
	partida.at("mala")["ervas"] -= 1;
	partida["dinheiro"] += ERVA_VENDIDA;
	return true;
}

// Tudo o que uma compra, um jogo ou uma escolha da festa pode mudar.
void Comercio::sentir(Var efeito, Var partida) {
	partida.chama("aplicar", {Var::dicio({{"dinheiro", Int(efeito.get("dinheiro"_t, 0))}, {"honra", Int(efeito.get("honra"_t, 0))}, {"fama", Int(efeito.get("fama"_t, 0))}})});
	partida.chama("levantar_suspeita", {Int(efeito.get("suspeita"_t, 0))});
	partida["vida"] = clampi_(partida.at("vida") + Int(efeito.get("vida"_t, 0)), 0, 100);
	partida["embriaguez"] = maxf_(0.0, partida.at("embriaguez") + Flu(efeito.get("embriaguez"_t, 0.0)));
	for (Tex coisa : cada(Var::lista({"ervas"_t, "doses"_t}))) {
		partida.at("mala")[coisa] += Int(efeito.get(coisa, 0));
	}
	if (efeito.has("pratica"_t) && partida.at("pontos").has(efeito.at("pratica"))) {
		partida.chama("praticar", {efeito.at("pratica"), Int(efeito.get("pontos"_t, partida.at("PONTOS_POR_USO")))});
	}
	if ((efeito.has("fome"_t) || efeito.has("sede"_t)) && partida.has_method("alimentar"_t)) {
		partida.chama("alimentar", {Int(efeito.get("fome"_t, 0)), Int(efeito.get("sede"_t, 0))});
	}
	if (efeito.has("despensa"_t)) {
		partida.at("despensa")[efeito.at("despensa")] = Int(partida.at("despensa").get(efeito.at("despensa"), 0)) + 1;
	}
	if (efeito.has("marca"_t) && !partida.at("marcas").contem(efeito.at("marca"))) {
		partida.at("marcas").append(efeito.at("marca"));
	}
}

// O chão que as lojas e a festa ocupam: ali não nasce mato.
Bol Comercio::livre(Var ponto) {
	for (Var loja : cada(LOJAS.values())) {
		if (loja.has("onde"_t) && ponto.distance_to(loja.at("onde")) < 4.5) {
			return false;
		}
	}
	return true;
}

static const Classe::Registro registro_Comercio("comercio", {
	{"existe", [](const Args& a) -> Var { return Var(Comercio::existe(a[0])); }},
	{"a_venda", [](const Args& a) -> Var { return Var(Comercio::a_venda(a[0])); }},
	{"pechincha", [](const Args& a) -> Var { return Var(Comercio::pechincha(a[0], a[1])); }},
	{"cheio", [](const Args& a) -> Var { return Var(Comercio::cheio(a[0], a[1])); }},
	{"preco", [](const Args& a) -> Var { return Var(Comercio::preco(a[0], a[1], a[2])); }},
	{"com_desconto", [](const Args& a) -> Var { return Var(Comercio::com_desconto(a[0], a[1], a[2])); }},
	{"situacao", [](const Args& a) -> Var { return Var(Comercio::situacao(a[0], a[1])); }},
	{"pode", [](const Args& a) -> Var { return Var(Comercio::pode(a[0], a[1], a[2])); }},
	{"comprar", [](const Args& a) -> Var { return Var(Comercio::comprar(a[0], a[1], a[2])); }},
	{"entregar", [](const Args& a) -> Var { return (Comercio::entregar(a[0], a[1]), Var()); }},
	{"pechinchar", [](const Args& a) -> Var { return Var(Comercio::pechinchar(a[0], a[1])); }},
	{"vender_erva", [](const Args& a) -> Var { return Var(Comercio::vender_erva(a[0])); }},
	{"sentir", [](const Args& a) -> Var { return (Comercio::sentir(a[0], a[1]), Var()); }},
	{"livre", [](const Args& a) -> Var { return Var(Comercio::livre(a[0])); }},
}, &Comercio::preparar);

}  // namespace doutor
