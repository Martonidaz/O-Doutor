// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/rua.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Rua.h"

#include "Jogo/Animal.h"
#include "Jogo/Passante.h"
#include "Jogo/Tempo.h"

namespace doutor {

// Quem se mexe na rua sem ninguém mandar: os bichos e quem passa. Aqui se decide para onde cada um vai; o motor mostra.

Var Rua::LONGE;
// metros: bicho mais longe que isto espera parado
Var Rua::PASSEIAM;
// quanta gente anda na rua de dia
Var Rua::DE_NOITE;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Rua::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LONGE = 75.0;
	PASSEIAM = 9;
	DE_NOITE = 3;
}

// onde o doutor estava no quadro anterior
// segundos até alguém comentar
void Rua::comecar(Var lugares) {
	dado["seed"] = 1878;
	for (Var ficha : cada(lugares.get("bichos"_t, Var::lista({})))) {
		Fixo novo_ = novo<Animal>();
		novo_["nome"] = ficha.at("nome");
		novo_["tipo"] = ficha.at("tipo");
		novo_["centro"] = Var::vector3(ficha.at("centro").at(0), ficha.at("centro").at(1), ficha.at("centro").at(2));
		novo_["cercado"] = ficha.at("cercado");
		novo_["onde"] = Var::vector3(ficha.at("onde").at(0), ficha.at("onde").at(1), ficha.at("onde").at(2));
		novo_["rumo"] = dado.chama("randf", {}) * TAU_;
		novo_["tempo"] = dado.chama("randf", {}) * 10.0;
		novo_["dado"] = dado;
		bichos.append(novo_);
	}
	Var pontos = lugares.get("caminhos"_t, Var::lista({})).map(funcao([=](Var p) -> Var { return Var::vector3(p.at(0), p.at(1), p.at(2)); }));
	for (Int i : cada(mini_(PASSEIAM, lugares.get("passantes"_t, Var::lista({})).size()))) {
		Fixo alguem = novo<Passante>();
		alguem["nome"] = lugares.at("passantes").at(i).at("nome");
		alguem["voz"] = lugares.at("passantes").at(i).at("voz");
		alguem["caminhos"] = pontos;
		alguem["onde"] = pontos.at(i * 7 % pontos.size());  // 7 e o número de pontos não têm divisor comum: cada um nasce num ponto só seu
		alguem["falta"] = dado.chama("randf_range", {0.0, 4.0});
		alguem["dado"] = dado;
		gente.append(alguem);
	}
}

void Rua::passar(Flu segundos, Var doutor, Flu hora) {
	Fixo pressa = (antes != Vector3::INF_ ? Var(antes.distance_to(doutor) / maxf_(segundos, 0.001)) : Var(0.0));
	antes = doutor;
	for (Var bicho : cada(bichos)) {
		if (bicho.at("onde").distance_to(doutor) < LONGE) {
			bicho.chama("passar", {segundos, doutor, pressa});
		}
	}
	for (Var alguem : cada(na_rua(hora))) {
		alguem.chama("passar", {segundos});
	}
}

// De noite quase todo mundo está em casa.
Var Rua::na_rua(Flu hora) {
	return (Tempo::de_noite(fposmod_(hora, 24.0)) ? Var(gente.slice(0, DE_NOITE)) : Var(gente));
}

// Quem está perto comenta alguma coisa, de vez em quando. Devolve quem falou, ou null.
Var Rua::quem_comenta(Flu segundos, Var doutor, Flu hora) {
	calado -= segundos;
	if (calado > 0) {
		return Var();
	}
	for (Var alguem : cada(na_rua(hora))) {
		if (alguem.at("onde").distance_to(doutor) < 4.0) {
			calado = dado.chama("randf_range", {14.0, 30.0});
			return alguem;
		}
	}
	return Var();
}

Var Rua::mais_perto(Var doutor) {
	return bichos.filter(funcao([=](Var b) -> Var { return b.at("onde").distance_to(doutor) < LONGE; }));
}

void Rua::ficou_em(Tex nome, Var ponto, Var parede) {
	for (Var alguem : cada(gente)) {
		if (alguem.at("nome") == nome) {
			alguem.chama("ficou_em", {ponto, parede});
		}
	}
}

static const Classe::Registro registro_Rua("rua", {
	{"new", [](const Args&) -> Var { return novo<Rua>(); }},
}, &Rua::preparar);

Rua::Rua() {
	preparar();
}

static const Campos<Rua>& campos_Rua() {
	static const Campos<Rua> tabela = {
		{"bichos", campo<&Rua::bichos>()},
		{"gente", campo<&Rua::gente>()},
		{"dado", campo<&Rua::dado>()},
		{"antes", campo<&Rua::antes>()},
		{"calado", campo<&Rua::calado>()},
		{"LONGE", {[](const Rua&) -> Var { return Rua::LONGE; }, nullptr}},
		{"PASSEIAM", {[](const Rua&) -> Var { return Rua::PASSEIAM; }, nullptr}},
		{"DE_NOITE", {[](const Rua&) -> Var { return Rua::DE_NOITE; }, nullptr}},
		{"Animal", {[](const Rua&) -> Var { return Classe::de("animal"); }, nullptr}},
		{"Passante", {[](const Rua&) -> Var { return Classe::de("passante"); }, nullptr}},
		{"Tempo", {[](const Rua&) -> Var { return Classe::de("tempo"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Rua>& metodos_Rua() {
	static const Metodos<Rua> tabela = {
		{"comecar", [](Rua& e, const Args& a) -> Var { return (e.comecar(a[0]), Var()); }},
		{"passar", [](Rua& e, const Args& a) -> Var { return (e.passar(a[0], a[1], a[2]), Var()); }},
		{"na_rua", [](Rua& e, const Args& a) -> Var { return Var(e.na_rua(a[0])); }},
		{"quem_comenta", [](Rua& e, const Args& a) -> Var { return Var(e.quem_comenta(a[0], a[1], a[2])); }},
		{"mais_perto", [](Rua& e, const Args& a) -> Var { return Var(e.mais_perto(a[0])); }},
		{"ficou_em", [](Rua& e, const Args& a) -> Var { return (e.ficou_em(a[0], a[1], a[2]), Var()); }},
	};
	return tabela;
}

Var Rua::le(const Var& nome) const { if (!campos_Rua().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Rua(), *this, nome); }
void Rua::por(const Var& nome, const Var& valor) { if (!campos_Rua().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Rua(), *this, nome, valor); }
Var Rua::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Rua(), *this, nome, a); }
bool Rua::tem(const std::string& nome) const { return campos_Rua().count(nome) > 0 || No::tem(nome); }
bool Rua::tem_metodo(const std::string& nome) const { return metodos_Rua().count(nome) > 0; }

}  // namespace doutor
