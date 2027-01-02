// Escrito por ferramentas/gd_para_cpp.py a partir de regras/epoca.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Epoca.h"

#include "Jogo/Calendario.h"

namespace doutor {

// A época do jogo: que notícia já chegou à vila, onde estão as coisas de 1878 e como se manda um telegrama.
// Só contas e listas. Os textos estão em textos/epoca.json, e quem põe tudo na rua é vila/epoca.gd.
// De onde veio cada fato: docs/passo-32-a-epoca-de-1878.md.

// As coisas para achar. "loja" fica na calçada de uma loja de regras/comercio.gd; "onde" é um ponto do mapa.
// "forma" é o desenho, em vila/epoca.gd.
Var Epoca::ACHADOS;
Var Epoca::NA_CALCADA;
// contado da loja: do lado do balcão, longe de quem atende
Var Epoca::JORNAL;
Var Epoca::FAMA_DO_ALMANAQUE;
// quem achou as doze coisas vira assunto
// O alfabeto do telégrafo, só com as letras de PALAVRA. O ponto é um toque curto, e o traço, um comprido.
Var Epoca::MORSE;
Var Epoca::PALAVRA;
Var Epoca::DESDE_O_FIO;
// quando o cabo do mar já chegava à capital
Var Epoca::PRECO_DO_TELEGRAMA;
// mil-réis
Var Epoca::FAMA_DO_TELEGRAMA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Epoca::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ACHADOS = Var::dicio({
		{"moedas", Var::dicio({{"loja", "bodega"_t}, {"forma", "moedas"_t}})},
		{"retrato", Var::dicio({{"loja", "coletoria"_t}, {"forma", "quadro"_t}})},
		{"pesos", Var::dicio({{"loja", "ferraria"_t}, {"forma", "pesos"_t}})},
		{"costura", Var::dicio({{"loja", "armarinho"_t}, {"forma", "costura"_t}})},
		{"formulario", Var::dicio({{"loja", "botica"_t}, {"forma", "livro"_t}})},
		{"tipos", Var::dicio({{"loja", "livraria"_t}, {"forma", "quadro"_t}})},
		{"bendego", Var::dicio({{"loja", "ourives"_t}, {"forma", "pedra"_t}})},
		{"querosene", Var::dicio({{"loja", "armazem"_t}, {"forma", "lampiao"_t}})},
		{"ferro", Var::dicio({{"loja", "drogaria"_t}, {"forma", "vidros"_t}})},
		{"ibiapina", Var::dicio({{"onde", Var::vector3(3.9, 0, -25.4)}, {"forma", "carta"_t}})},
		{"selos", Var::dicio({{"onde", Var::vector3(-4.6, 0, 1.6)}, {"forma", "carta"_t}})},
		{"telegrafo", Var::dicio({{"onde", Var::vector3(23.5, 0, -28.5)}, {"forma", "telegrafo"_t}})}
	});
	NA_CALCADA = Var::vector3(-1.5, 0, 2.3);
	JORNAL = Var::vector3(4.6, 0, -6);
	FAMA_DO_ALMANAQUE = 5;
	MORSE = Var::dicio({{"B", "-..."_t}, {"R", ".-."_t}, {"A", ".-"_t}, {"S", "..."_t}, {"I", ".."_t}, {"L", ".-.."_t}});
	PALAVRA = "BRASIL"_t;
	DESDE_O_FIO = "1882-04-01"_t;
	PRECO_DO_TELEGRAMA = 2;
	FAMA_DO_TELEGRAMA = 2;
}

// --- O jornal ----------------------------------------------------------------
// As notícias que já chegaram, da mais nova para a mais velha. "chega" é o dia em que o jornal alcança o sertão,
// semanas depois do fato. A data vem como ano-mês-dia, e nessa ordem comparar os textos é comparar os dias.
Var Epoca::chegaram(Var edicoes, Int data) {
	Fixo hoje = em_texto(data);
	Fixo lista = edicoes.filter(funcao([=](Var edicao) -> Var { return edicao.at("chega") <= hoje; }));
	lista.sort_custom(funcao([=](Var a, Var b) -> Var { return a.at("chega") > b.at("chega"); }));
	return lista;
}

Tex Epoca::em_texto(Int data) {
	Fixo dia = Calendario::partes(data);
	return "%04d-%02d-%02d"_t % Var::lista({dia.at("year"), dia.at("month"), dia.at("day")});
}

// --- As coisas de 1878 -------------------------------------------------------
Tex Epoca::marca(Tex id) {
	return "epoca_"_t + id;
}

Var Epoca::achados(Var marcas) {
	Var lista = Var::lista({});
	for (Tex id : cada(ACHADOS)) {
		if (marcas.contem(marca(id))) {
			lista.append(id);
		}
	}
	return lista;
}

// --- O telégrafo -------------------------------------------------------------
Bol Epoca::ha_fio(Int data) {
	return data >= Calendario::ler(DESDE_O_FIO);
}

// Três toques para escolher: o da letra e os de outras duas. A conta com "vez" muda a ordem sem usar sorteio,
// para os dois jogadores de uma mesma vila verem a mesma tela.
Var Epoca::toques(Tex letra, Int vez) {
	Var letras = MORSE.keys();
	Fixo onde = letras.find(letra);
	Var lista = Var::lista({});
	for (Int passo : cada(Var::lista({0, 1, 3}))) {
		lista.append(MORSE.at(letras.at((onde + passo) % letras.size())));
	}
	for (Var i : cada(vez % 3)) {
		lista.chama("push_back", {lista.pop_front()});
	}
	return lista;
}

static const Classe::Registro registro_Epoca("epoca", {
	{"chegaram", [](const Args& a) -> Var { return Var(Epoca::chegaram(a[0], a[1])); }},
	{"em_texto", [](const Args& a) -> Var { return Var(Epoca::em_texto(a[0])); }},
	{"marca", [](const Args& a) -> Var { return Var(Epoca::marca(a[0])); }},
	{"achados", [](const Args& a) -> Var { return Var(Epoca::achados(a[0])); }},
	{"ha_fio", [](const Args& a) -> Var { return Var(Epoca::ha_fio(a[0])); }},
	{"toques", [](const Args& a) -> Var { return Var(Epoca::toques(a[0], a[1])); }},
}, &Epoca::preparar);

}  // namespace doutor
