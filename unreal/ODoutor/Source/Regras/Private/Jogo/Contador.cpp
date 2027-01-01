// Escrito por ferramentas/gd_para_cpp.py a partir de regras/contador.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Contador.h"


namespace doutor {

// As contas de Seu João, o contador de histórias: quanto pesa acreditar, aumentar ou desmascarar,
// e por quantos dias ele se cala depois. As histórias estão em textos/conversas.json.
// Só números, para dar para testar sem abrir o jogo. Quem guarda é regras/partida.gd.

Var Contador::QUEM;
// Quanto cada resposta muda a afinidade. A primeira pergunta do dia já deu 6, como em qualquer conversa.
Var Contador::PESA;
// quem entra na história gosta mais do que quem só escuta
// "E depois, Seu João?", quando ele está magoado
// o jornal dos camelos
Var Contador::MAIOR_SILENCIO;
// dias
Var Contador::APRENDE_COM;
// aumentos: daqui em diante, você também sabe contar
Var Contador::DESISTE_COM;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Contador::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	QUEM = "Joao"_t;
	PESA = Var::dicio({{"acreditou", 4}, {"aumentou", 6}, {"perguntou", 5}, {"desculpou", 20}, {"desmascarou", -14}});
	MAIOR_SILENCIO = 8;
	APRENDE_COM = 3;
	DESISTE_COM = 3;
}

// desmascaradas: daqui em diante, ele para de vez, se nada mudar
Var Contador::novo_() {
	return Var::dicio({{"acreditou", 0}, {"aumentou", 0}, {"desmascarou", 0}, {"volta", 0}});
}

// 2, 4, 8, 8... Cada vez que você desmascara, a mágoa dobra, até o teto.
Int Contador::silencio(Int vezes) {
	return (vezes > 0 ? Var(mini_(Int(pow_(2, vezes)), MAIOR_SILENCIO)) : Var(0));
}

// "volta" é o primeiro dia em que ele conta de novo. O dia de hoje não entra na conta do silêncio.
void Contador::anotar(Var contos, Tex como, Int dia) {
	if (contos.has(como)) {
		contos[como] += 1;
	}
	if (const Var caso_ = como; true) {
		if (caso_ == "desmascarou"_t) {
			contos["volta"] = Var(dia + silencio(contos.at("desmascarou"))) + 1;
		} else if (caso_ == "perguntou"_t) {
			contos["volta"] = mini_(contos.at("volta"), dia + 1);
		} else if (caso_ == "acreditou"_t || caso_ == "aumentou"_t || caso_ == "desculpou"_t) {
			contos.erase("desistiu"_t);
		}
	}
	if (como == "desmascarou"_t && contos.at("desmascarou") >= DESISTE_COM) {
		contos["desistiu"] = true;
	}
}

Bol Contador::calado(Var contos, Int dia) {
	return dia < contos.at("volta");
}

// As marcas que estas contas acendem. Quem volta a acreditar apaga "joao_mudo".
Var Contador::marcas(Var contos) {
	Var lista = Var::lista({});
	if (contos.at("aumentou") >= APRENDE_COM) {
		lista.append("joao_aprendiz"_t);
	}
	if (contos.get("desistiu"_t, false)) {
		lista.append("joao_mudo"_t);
	}
	return lista;
}

static const Classe::Registro registro_Contador("contador", {
	{"novo", [](const Args& a) -> Var { return Var(Contador::novo_()); }},
	{"silencio", [](const Args& a) -> Var { return Var(Contador::silencio(a[0])); }},
	{"anotar", [](const Args& a) -> Var { return (Contador::anotar(a[0], a[1], a[2]), Var()); }},
	{"calado", [](const Args& a) -> Var { return Var(Contador::calado(a[0], a[1])); }},
	{"marcas", [](const Args& a) -> Var { return Var(Contador::marcas(a[0])); }},
}, &Contador::preparar);

}  // namespace doutor
