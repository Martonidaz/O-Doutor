// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/passante.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Passante.h"

#include "Jogo/Movimento.h"

namespace doutor {

// Quem passa na rua. Vai de ponto em ponto, para um pouco e segue: o mesmo passeio de vila/gente.gd.
// Aqui só se decide para onde ir. Quem esbarra nas paredes é o motor, que devolve o lugar certo por ficou_em().

Var Passante::ANDAR;
// metros por segundo
Var Passante::PERTO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Passante::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ANDAR = 1.4;
	PERTO = 4.0;
}

// metros: daqui ele comenta alguma coisa com o doutor
// o do corpo, em mundo.json
// para onde olha, em radianos
// segundos até voltar a andar
// segundos até poder falar de novo
// para onde aponta o último obstáculo tocado
// por que lado dá a volta nele: 1, -1, ou 0 se ainda não escolheu
// segundos desde que encostou nele
void Passante::passar(Flu segundos) {
	falta -= segundos;
	calado -= segundos;
	Fixo quer = Vector3::ZERO_;
	if (passear()) {
		quer = desviar((destino - onde).normalized(), segundos);
		rumo = lerp_angle_(rumo, Movimento::giro_para(quer), Movimento::suavizar(9.0, segundos));
	}
	bateu = false;
	velocidade = velocidade.move_toward(quer * ANDAR, 12.0 * segundos);
	onde += velocidade * segundos;
}

// Verdadeiro enquanto há para onde andar.
Bol Passante::passear() {
	if (falta > 0) {
		return false;
	}
	if (destino == Vector3::INF_) {
		destino = proximo_ponto();
	}
	if (onde.distance_to(destino) < 0.6) {
		destino = Vector3::INF_;
		falta = dado.chama("randf_range", {0.5, 4.0});
		return false;
	}
	return true;
}

// Um dos quatro pontos mais próximos, para andar pela rua e não atravessar casas.
Var Passante::proximo_ponto() {
	Fixo perto = caminhos.duplicate();
	perto.sort_custom(funcao([=, this](Var a, Var b) -> Var { return a.distance_to(onde) < b.distance_to(onde); }));
	return perto.at(dado.chama("randi_range", {1, mini_(4, perto.size() - 1)}));
}

// Contra um obstáculo, anda ao longo dele em vez de empurrar. Escolhe um lado e não troca, senão ficaria indo e voltando.
Var Passante::desviar(Var direcao, Flu segundos) {
	solto += segundos;
	if (bateu) {
		solto = 0.0;
		if (lado == 0.0) {
			lado = (ao_longo().dot(direcao) >= 0 ? Var(1.0) : Var(-1.0));
		}
	} else if (solto > 1.0) {
		lado = 0.0;
	}
	if (solto >= 0.3) {
		travado = 0.0;
		return direcao;
	}
	travado += segundos;
	if (travado > 2.5) {
		travado = 0.0;
		destino = Vector3::INF_;
	}
	return ao_longo() * lado + parede * (solto == 0.0 ? Var(0.2) : Var(0.0));
}

// A parede aponta para fora dela. Um quarto de volta dá a direção em que ela corre.
Var Passante::ao_longo() {
	return Var::vector3(-parede.at("z"), 0, parede.at("x"));
}

void Passante::ficou_em(Var ponto, Var encostou) {
	onde = ponto;
	if (encostou != Vector3::ZERO_) {
		bateu = true;
		parede = encostou;
	}
}

static const Classe::Registro registro_Passante("passante", {
	{"new", [](const Args&) -> Var { return novo<Passante>(); }},
}, &Passante::preparar);

Passante::Passante() {
	preparar();
}

static const Campos<Passante>& campos_Passante() {
	static const Campos<Passante> tabela = {
		{"nome", campo<&Passante::nome>()},
		{"voz", campo<&Passante::voz>()},
		{"onde", campo<&Passante::onde>()},
		{"rumo", campo<&Passante::rumo>()},
		{"velocidade", campo<&Passante::velocidade>()},
		{"caminhos", campo<&Passante::caminhos>()},
		{"destino", campo<&Passante::destino>()},
		{"falta", campo<&Passante::falta>()},
		{"calado", campo<&Passante::calado>()},
		{"dado", campo<&Passante::dado>()},
		{"parede", campo<&Passante::parede>()},
		{"bateu", campo<&Passante::bateu>()},
		{"lado", campo<&Passante::lado>()},
		{"solto", campo<&Passante::solto>()},
		{"travado", campo<&Passante::travado>()},
		{"ANDAR", {[](const Passante&) -> Var { return Passante::ANDAR; }, nullptr}},
		{"PERTO", {[](const Passante&) -> Var { return Passante::PERTO; }, nullptr}},
		{"Movimento", {[](const Passante&) -> Var { return Classe::de("movimento"); }, nullptr}},
		{"Tempo", {[](const Passante&) -> Var { return Classe::de("tempo"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Passante>& metodos_Passante() {
	static const Metodos<Passante> tabela = {
		{"passar", [](Passante& e, const Args& a) -> Var { return (e.passar(a[0]), Var()); }},
		{"passear", [](Passante& e, const Args& a) -> Var { return Var(e.passear()); }},
		{"proximo_ponto", [](Passante& e, const Args& a) -> Var { return Var(e.proximo_ponto()); }},
		{"desviar", [](Passante& e, const Args& a) -> Var { return Var(e.desviar(a[0], a[1])); }},
		{"ao_longo", [](Passante& e, const Args& a) -> Var { return Var(e.ao_longo()); }},
		{"ficou_em", [](Passante& e, const Args& a) -> Var { return (e.ficou_em(a[0], a[1]), Var()); }},
	};
	return tabela;
}

Var Passante::le(const Var& nome) const { if (!campos_Passante().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Passante(), *this, nome); }
void Passante::por(const Var& nome, const Var& valor) { if (!campos_Passante().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Passante(), *this, nome, valor); }
Var Passante::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Passante(), *this, nome, a); }
bool Passante::tem(const std::string& nome) const { return campos_Passante().count(nome) > 0 || No::tem(nome); }
bool Passante::tem_metodo(const std::string& nome) const { return metodos_Passante().count(nome) > 0; }

}  // namespace doutor
