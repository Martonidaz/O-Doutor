// Escrito por ferramentas/gd_para_cpp.py a partir de regras/escambo.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Escambo.h"

#include "Jogo/Casa.h"
#include "Jogo/Comercio.h"
#include "Jogo/GuardaRoupa.h"
#include "Jogo/Oficio.h"
#include "Jogo/Veiculos.h"

namespace doutor {

// Vender o que é seu e trocar uma coisa por outra. Na troca a sua coisa vale mais do que na venda:
// o lojista paga com mercadoria, que para ele custou menos. Na troca vale o preço cheio, sem pechincha.
// Os dois lados seguem o mercado do dia: se só um seguisse, daria para comprar na baixa e revender na hora com lucro.

Var Escambo::NA_VENDA;
Var Escambo::NA_TROCA;
Var Escambo::DA_MALA;
// quanto cada unidade custaria numa loja. Tônico ninguém aceita: lojista conhece lojista
Var Escambo::POSSE;
// os animais do doutor. Enquanto o arquivo não existe, não há o que vender
Var Escambo::posse;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Escambo::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	NA_VENDA = 0.5;
	NA_TROCA = 0.7;
	DA_MALA = Var::dicio({{"ervas", 4}, {"doses", 5}});
	POSSE = "res://regras/posse.gd"_t;
	posse = Var();
}

Var Escambo::animais() {
	if (posse == Var() && ResourceLoader::exists(POSSE)) {
		posse = Classe::de(POSSE);
	}
	return posse;
}

// Livro que já ensinou não volta para a loja: senão, comprar e vender o mesmo livro ensinaria sem parar.
Bol Escambo::se_vende(Tex item) {
	return Comercio::ITENS.has(item) && Comercio::ITENS.at(item).at("vez") == "uma"_t && !Comercio::ITENS.at(item).has("efeito"_t);
}

// Tudo o que é seu e tem preço. Cada linha é {"tipo", "id", "preco"}, e animal traz também o nome.
Var Escambo::bens(Var partida) {
	Var lista = Var::lista({});
	for (Tex item : cada(partida.at("itens"))) {
		if (se_vende(item)) {
			lista.append(Var::dicio({{"tipo", "item"_t}, {"id", item}, {"preco", Comercio::cheio(item, partida)}}));
		}
	}
	for (Tex movel : cada(Casa::MOVEIS)) {
		if (Casa::tem(movel, partida)) {
			lista.append(Var::dicio({{"tipo", "movel"_t}, {"id", movel}, {"preco", Casa::MOVEIS.at(movel).at("preco")}}));
		}
	}
	for (Tex veiculo : cada(partida.at("veiculos"))) {
		lista.append(Var::dicio({{"tipo", "veiculo"_t}, {"id", veiculo}, {"preco", Veiculos::LISTA.at(veiculo).at("preco")}}));
	}
	if (animais()) {
		for (Var animal : cada(animais().chama("meus", {partida}))) {
			lista.append(Var::dicio({{"tipo", "animal"_t}, {"id", animal.at("id")}, {"preco", animal.at("preco")}, {"nome", animal.at("nome")}}));
		}
	}
	return lista;
}

// O que esta loja aceita: miudeza e item em qualquer uma, móvel com o marceneiro e animal com o seleiro.
Var Escambo::aceitos(Tex loja, Var partida) {
	Var lista = Var::lista({});
	for (Tex coisa : cada(DA_MALA)) {
		if (partida.at("mala").at(coisa) > 0) {
			lista.append(Var::dicio({{"tipo", "mala"_t}, {"id", coisa}, {"preco", DA_MALA.at(coisa)}}));
		}
	}
	for (Tex produto : cada(Oficio::tudo())) {
		if (Oficio::quanto_tem(produto, partida) > 0) {
			lista.append(Var::dicio({{"tipo", "produto"_t}, {"id", produto}, {"preco", Oficio::cheio(produto, partida)}}));
		}
	}
	for (Var bem : cada(bens(partida))) {
		if (bem.at("tipo") == "item"_t || (bem.at("tipo") == "movel"_t && loja == "marcenaria"_t) || (Var::lista({"animal"_t, "veiculo"_t}).contem(bem.at("tipo")) && loja == "selaria"_t)) {
			lista.append(bem);
		}
	}
	return lista;
}

Int Escambo::na_venda(Var bem) {
	return maxi_(1, floori_(bem.at("preco") * NA_VENDA));
}

Int Escambo::na_troca(Var bem) {
	return maxi_(1, floori_(bem.at("preco") * NA_TROCA));
}

void Escambo::tirar(Var bem, Var partida) {
	if (const Var caso_ = bem.at("tipo"); true) {
		if (caso_ == "mala"_t) {
			partida.at("mala")[bem.at("id")] -= 1;
		} else if (caso_ == "produto"_t) {
			Oficio::por(bem.at("id"), -1, partida);
		} else if (caso_ == "veiculo"_t) {
			partida.at("veiculos").erase(bem.at("id"));
		} else if (caso_ == "movel"_t) {
			Casa::perder(bem.at("id"), partida);
		} else if (caso_ == "animal"_t) {
			animais().chama("vender", {bem.at("id"), partida});
		} else if (caso_ == "item"_t) {
			partida.at("itens").erase(bem.at("id"));
			// Quem vendeu a cartola não sai da loja com ela na cabeça.
			for (Tex lugar : cada(GuardaRoupa::NO_COMECO)) {
				if (!GuardaRoupa::no_bau(lugar, partida).contem(partida.at("aparencia").at(lugar))) {
					partida.at("aparencia")[lugar] = GuardaRoupa::NO_COMECO.at(lugar);
				}
			}
		}
	}
}

void Escambo::vender(Var bem, Var partida) {
	tirar(bem, partida);
	partida["dinheiro"] += na_venda(bem);
}

Int Escambo::soma(Var oferta) {
	return oferta.reduce(funcao([=](Int total, Var bem) -> Var { return total + na_troca(bem); }), 0);
}

// O que falta em moedas para fechar a troca. O que sobra não volta: por isso vale escolher bem o que oferecer.
Int Escambo::falta(Tex item, Var oferta, Var partida) {
	return maxi_(0, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, Comercio::cheio(item, partida), soma(oferta)}.valor());
}

Bol Escambo::trocar(Tex item, Var oferta, Var partida) {
	if (oferta.is_empty() || Comercio::situacao(item, partida) != ""_t || EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, partida.at("dinheiro"), falta(item, oferta, partida)}.valor()) {
		return false;
	}
	partida["dinheiro"] -= falta(item, oferta, partida);
	for (Var bem : cada(oferta)) {
		tirar(bem, partida);
	}
	Comercio::entregar(item, partida);
	return true;
}

static const Classe::Registro registro_Escambo("escambo", {
	{"animais", [](const Args& a) -> Var { return Var(Escambo::animais()); }},
	{"se_vende", [](const Args& a) -> Var { return Var(Escambo::se_vende(a[0])); }},
	{"bens", [](const Args& a) -> Var { return Var(Escambo::bens(a[0])); }},
	{"aceitos", [](const Args& a) -> Var { return Var(Escambo::aceitos(a[0], a[1])); }},
	{"na_venda", [](const Args& a) -> Var { return Var(Escambo::na_venda(a[0])); }},
	{"na_troca", [](const Args& a) -> Var { return Var(Escambo::na_troca(a[0])); }},
	{"tirar", [](const Args& a) -> Var { return (Escambo::tirar(a[0], a[1]), Var()); }},
	{"vender", [](const Args& a) -> Var { return (Escambo::vender(a[0], a[1]), Var()); }},
	{"soma", [](const Args& a) -> Var { return Var(Escambo::soma(a[0])); }},
	{"falta", [](const Args& a) -> Var { return Var(Escambo::falta(a[0], a[1], a[2])); }},
	{"trocar", [](const Args& a) -> Var { return Var(Escambo::trocar(a[0], a[1], a[2])); }},
}, &Escambo::preparar);

}  // namespace doutor
