// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/calado.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Calado.h"

#include "Jogo/Folclore.h"

namespace doutor {

// O lugar do que ainda não veio para o Unreal: gestos, brigas, folclore, política... Responde "nada" a tudo.
// Quando uma parte chegar, a linha dela em aldeia.gd deixa de usar este arquivo.


// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Calado::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
}

// o que vila/perigo.gd guarda dentro dele, e que também responde "nada"
void Calado::comecar(Var dona) {
	vila = dona;
	rixa = eu();
}

Var Calado::opcao(Var _quem) {
	return Var::lista({});
}

void Calado::aproximar(Var _quem) {
}

void Calado::falar(Var _quem) {
}

void Calado::calar(Var _quem) {
}

void Calado::policiar() {
}

Var Calado::caminhos(Tex _id) {
	return Var::lista({});
}

Var Calado::opcoes_da_prosa(Tex _id) {
	return Var::lista({});
}

Var Calado::opcoes_da_bancada() {
	return Var::lista({});
}

Bol Calado::tem_assunto(Tex _quem) {
	return false;
}

// Igual a vila/folclore.gd: o que se encomenda só aparece depois de ouvir falar.
Bol Calado::a_venda(Tex item) {
	return !Folclore::ENCOMENDAS.has(item) || (do_jogo("Partida").at("marcas").contem("ouviu_"_t + Folclore::ENCOMENDAS.at(item)) && !do_jogo("Partida").at("marcas").contem("viu_"_t + Folclore::ENCOMENDAS.at(item)));
}

static const Classe::Registro registro_Calado("calado", {
	{"new", [](const Args&) -> Var { return novo<Calado>(); }},
}, &Calado::preparar);

Calado::Calado() {
	preparar();
}

static const Campos<Calado>& campos_Calado() {
	static const Campos<Calado> tabela = {
		{"vila", campo<&Calado::vila>()},
		{"rixa", campo<&Calado::rixa>()},
		{"Regras", {[](const Calado&) -> Var { return Classe::de("folclore"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Calado>& metodos_Calado() {
	static const Metodos<Calado> tabela = {
		{"comecar", [](Calado& e, const Args& a) -> Var { return (e.comecar(a[0]), Var()); }},
		{"opcao", [](Calado& e, const Args& a) -> Var { return Var(e.opcao(a[0])); }},
		{"aproximar", [](Calado& e, const Args& a) -> Var { return (e.aproximar(a[0]), Var()); }},
		{"falar", [](Calado& e, const Args& a) -> Var { return (e.falar(a[0]), Var()); }},
		{"calar", [](Calado& e, const Args& a) -> Var { return (e.calar(a[0]), Var()); }},
		{"policiar", [](Calado& e, const Args& a) -> Var { return (e.policiar(), Var()); }},
		{"caminhos", [](Calado& e, const Args& a) -> Var { return Var(e.caminhos(a[0])); }},
		{"opcoes_da_prosa", [](Calado& e, const Args& a) -> Var { return Var(e.opcoes_da_prosa(a[0])); }},
		{"opcoes_da_bancada", [](Calado& e, const Args& a) -> Var { return Var(e.opcoes_da_bancada()); }},
		{"tem_assunto", [](Calado& e, const Args& a) -> Var { return Var(e.tem_assunto(a[0])); }},
		{"a_venda", [](Calado& e, const Args& a) -> Var { return Var(e.a_venda(a[0])); }},
	};
	return tabela;
}

Var Calado::le(const Var& nome) const { if (!campos_Calado().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Calado(), *this, nome); }
void Calado::por(const Var& nome, const Var& valor) { if (!campos_Calado().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Calado(), *this, nome, valor); }
Var Calado::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Calado(), *this, nome, a); }
bool Calado::tem(const std::string& nome) const { return campos_Calado().count(nome) > 0 || No::tem(nome); }
bool Calado::tem_metodo(const std::string& nome) const { return metodos_Calado().count(nome) > 0; }

}  // namespace doutor
