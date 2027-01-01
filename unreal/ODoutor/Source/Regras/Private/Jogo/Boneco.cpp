// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/boneco.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Boneco.h"


namespace doutor {

// Uma pessoa da rua, para quem só precisa saber quem ela é e se está ouvindo.


// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Boneco::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
}

static const Classe::Registro registro_Boneco("boneco", {
	{"new", [](const Args&) -> Var { return novo<Boneco>(); }},
}, &Boneco::preparar);

Boneco::Boneco() {
	preparar();
}

static const Campos<Boneco>& campos_Boneco() {
	static const Campos<Boneco> tabela = {
		{"atento", campo<&Boneco::atento>()},
	};
	return tabela;
}

static const Metodos<Boneco>& metodos_Boneco() {
	static const Metodos<Boneco> tabela = {
	};
	return tabela;
}

Var Boneco::le(const Var& nome) const { if (!campos_Boneco().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Boneco(), *this, nome); }
void Boneco::por(const Var& nome, const Var& valor) { if (!campos_Boneco().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Boneco(), *this, nome, valor); }
Var Boneco::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Boneco(), *this, nome, a); }
bool Boneco::tem(const std::string& nome) const { return campos_Boneco().count(nome) > 0 || No::tem(nome); }
bool Boneco::tem_metodo(const std::string& nome) const { return metodos_Boneco().count(nome) > 0; }

}  // namespace doutor
