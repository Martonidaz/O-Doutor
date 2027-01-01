// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/joao.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Joao.h"

#include "Jogo/Contador.h"

namespace doutor {

// Seu João, sem o tamborete: as frases de hoje e a pergunta que conserta a amizade.
// recorta vila/joao.gd: frases espera_pergunta

Var Joao::ID;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Joao::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	Contador::preparar();
	ID = Contador::QUEM;
}

void Joao::comecar(Var dona) {
	vila = dona;
	textos = JSON::parse_string(FileAccess::get_file_as_string("res://textos/contador.json"_t));
}

// Fora da história do dia: a versão dele do último acontecimento, ou a verdade seca de quem está magoado.
Var Joao::frases() {
	if (Contador::calado(do_jogo("Partida").at("contos"), do_jogo("Partida").at("dia"))) {
		return textos.at("magoado");
	}
	for (Var i : cada(range_(do_jogo("Partida").at("marcas").size() - 1, -1, -1))) {
		if (textos.at("cronicas").has(do_jogo("Partida").at("marcas").at(i))) {
			return Var::lista({textos.at("cronicas").at(do_jogo("Partida").at("marcas").at(i))}) + vila.at("textos").at("prosa").at(ID);
		}
	}
	return vila.at("textos").at("prosa").at(ID);
}

// No dia da desfeita ele não aceita conversa. Do outro dia em diante, basta perguntar o resto.
Bol Joao::espera_pergunta() {
	return !do_jogo("Partida").at("feito_hoje").contem(ID) && do_jogo("Partida").at("contos").at("volta") > (do_jogo("Partida").at("dia") + 1);
}

static const Classe::Registro registro_Joao("joao", {
	{"new", [](const Args&) -> Var { return novo<Joao>(); }},
}, &Joao::preparar);

Joao::Joao() {
	preparar();
}

static const Campos<Joao>& campos_Joao() {
	static const Campos<Joao> tabela = {
		{"vila", campo<&Joao::vila>()},
		{"textos", campo<&Joao::textos>()},
		{"ID", {[](const Joao&) -> Var { return Joao::ID; }, nullptr}},
		{"Contador", {[](const Joao&) -> Var { return Classe::de("contador"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Joao>& metodos_Joao() {
	static const Metodos<Joao> tabela = {
		{"comecar", [](Joao& e, const Args& a) -> Var { return (e.comecar(a[0]), Var()); }},
		{"frases", [](Joao& e, const Args& a) -> Var { return Var(e.frases()); }},
		{"espera_pergunta", [](Joao& e, const Args& a) -> Var { return Var(e.espera_pergunta()); }},
	};
	return tabela;
}

Var Joao::le(const Var& nome) const { if (!campos_Joao().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Joao(), *this, nome); }
void Joao::por(const Var& nome, const Var& valor) { if (!campos_Joao().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Joao(), *this, nome, valor); }
Var Joao::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Joao(), *this, nome, a); }
bool Joao::tem(const std::string& nome) const { return campos_Joao().count(nome) > 0 || No::tem(nome); }
bool Joao::tem_metodo(const std::string& nome) const { return metodos_Joao().count(nome) > 0; }

}  // namespace doutor
