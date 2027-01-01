// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/lida.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Lida.h"

#include "Jogo/Vida.h"

namespace doutor {

// A parte da vida dos moradores que aparece nas conversas.
// recorta vila/vida.gd: opcoes_da_prosa apelido


// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Lida::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
}

// quem está no trabalho, à vista de todos: por enquanto, ninguém
void Lida::comecar(Var dona) {
	vila = dona;
	textos = Vida::ler().at("textos");
}

void Lida::perguntar_da_dor(Tex id) {
	do_jogo("Partida").at("feito_hoje").append("dor:"_t + id);
	do_jogo("Partida").chama("conviver", {id, Var::dicio({{"intimidade", 4}})});
	vila.chama("avisar", {textos.at("dor_fim").format(Var::dicio({{"nome", apelido(id)}, {"n", 4}}))});
	vila.at("prosa").chama("seguir", {id, Vida::dor(do_jogo("Partida"), id)});
}

// Entra na lista de vila/prosa.gd. Uma vez por dia cada pessoa.
Var Lida::opcoes_da_prosa(Tex id) {
	Var opcoes = Var::lista({});
	if (do_jogo("Partida").at("vida_ligada") && do_jogo("Partida").at("povo").at("gente").has(id) && Vida::ficha(id).at("dor") != ""_t && !do_jogo("Partida").at("feito_hoje").contem("dor:"_t + id)) {
		opcoes.append(Var::dicio({{"texto", textos.at("dor")}, {"acao", funcao([this](Var a0) { perguntar_da_dor(a0); }).bind(id)}}));
	}
	return opcoes;
}

Tex Lida::apelido(Tex id) {
	return Vida::nome(id);
}

static const Classe::Registro registro_Lida("lida", {
	{"new", [](const Args&) -> Var { return novo<Lida>(); }},
}, &Lida::preparar);

Lida::Lida() {
	preparar();
}

static const Campos<Lida>& campos_Lida() {
	static const Campos<Lida> tabela = {
		{"vila", campo<&Lida::vila>()},
		{"textos", campo<&Lida::textos>()},
		{"na_lida", campo<&Lida::na_lida>()},
		{"Vida", {[](const Lida&) -> Var { return Classe::de("vida"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Lida>& metodos_Lida() {
	static const Metodos<Lida> tabela = {
		{"comecar", [](Lida& e, const Args& a) -> Var { return (e.comecar(a[0]), Var()); }},
		{"perguntar_da_dor", [](Lida& e, const Args& a) -> Var { return (e.perguntar_da_dor(a[0]), Var()); }},
		{"opcoes_da_prosa", [](Lida& e, const Args& a) -> Var { return Var(e.opcoes_da_prosa(a[0])); }},
		{"apelido", [](Lida& e, const Args& a) -> Var { return Var(e.apelido(a[0])); }},
	};
	return tabela;
}

Var Lida::le(const Var& nome) const { if (!campos_Lida().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Lida(), *this, nome); }
void Lida::por(const Var& nome, const Var& valor) { if (!campos_Lida().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Lida(), *this, nome, valor); }
Var Lida::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Lida(), *this, nome, a); }
bool Lida::tem(const std::string& nome) const { return campos_Lida().count(nome) > 0 || No::tem(nome); }
bool Lida::tem_metodo(const std::string& nome) const { return metodos_Lida().count(nome) > 0; }

}  // namespace doutor
