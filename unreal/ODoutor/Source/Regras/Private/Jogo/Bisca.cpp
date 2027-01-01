// Escrito por ferramentas/gd_para_cpp.py a partir de regras/bisca.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Bisca.h"


namespace doutor {

// A bisca de dois: quarenta cartas, um trunfo e 120 pontos na mesa. Ganha quem passa de 60.
// Uma carta é um número de 0 a 39. O naipe é a carta dividida por 10; a força é o resto.

Var Bisca::NAIPES;
// Da mais fraca à mais forte. Na bisca, o sete (a bisca) só perde para o ás.
Var Bisca::FIGURAS;
Var Bisca::PONTOS;
Var Bisca::NA_MAO;
Var Bisca::TOTAL;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Bisca::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	NAIPES = Var::lista({"copas"_t, "ouros"_t, "espadas"_t, "paus"_t});
	FIGURAS = Var::lista({"2"_t, "3"_t, "4"_t, "5"_t, "6"_t, "Q"_t, "J"_t, "K"_t, "7"_t, "A"_t});
	PONTOS = Var::lista({0, 0, 0, 0, 0, 2, 3, 4, 10, 11});
	NA_MAO = 3;
	TOTAL = 120;
}

// a sua e a do outro
// a carta virada, que é também a última do monte
// a carta de quem saiu e a de quem respondeu
// quem joga agora: 0 é você
Var Bisca::nova(Var dado, Int comeca) {
	Var jogo = novo<Bisca>();
	Var baralho = Var::lista({});
	baralho.assign(range_(40));
	for (Var i : cada(range_(39, 0, -1))) {
		Fixo j = dado.chama("randi_range", {0, i});
		Fixo guardada = baralho.at(i);
		baralho[i] = baralho.at(j);
		baralho[j] = guardada;
	}
	jogo["monte"] = baralho;
	for (Var n : cada(NA_MAO)) {
		for (Var quem : cada(2)) {
			jogo.at("maos").at(quem).append(jogo.at("monte").pop_back());
		}
	}
	jogo["trunfo"] = jogo.at("monte").at(0);  // fica embaixo: é a última a ser comprada
	jogo["vez"] = comeca;
	return jogo;
}

Int Bisca::naipe(Int carta) {
	return carta / 10;
}

Int Bisca::forca(Int carta) {
	return carta % 10;
}

Int Bisca::vale(Int carta) {
	return PONTOS.at(forca(carta));
}

// A segunda carta só ganha com mais força no mesmo naipe, ou com trunfo sobre quem não é.
Bol Bisca::ganha(Int segunda, Int primeira, Int do_trunfo) {
	if (naipe(segunda) == naipe(primeira)) {
		return forca(segunda) > forca(primeira);
	}
	return naipe(segunda) == do_trunfo;
}

void Bisca::jogar(Int carta) {
	maos.at(vez).erase(carta);
	mesa.append(carta);
	vez = 1 - vez;
}

Bol Bisca::mesa_cheia() {
	return mesa.size() == 2;
}

// Recolhe as duas cartas. Quem ganhou compra primeiro e sai na próxima. Devolve quem ganhou.
Int Bisca::recolher() {
	// Depois de duas cartas, a vez voltou a ser de quem saiu.
	Fixo vencedor = (ganha(mesa.at(1), mesa.at(0), naipe(trunfo)) ? Var(1 - vez) : Var(vez));
	pontos[vencedor] += vale(mesa.at(0)) + vale(mesa.at(1));
	mesa.clear();
	for (Int quem : cada(Var::lista({vencedor, 1 - vencedor}))) {
		if (!monte.is_empty()) {
			maos.at(quem).append(monte.pop_back());
		}
	}
	vez = vencedor;
	return vencedor;
}

Bol Bisca::acabou() {
	return maos.at(0).is_empty() && maos.at(1).is_empty() && mesa.is_empty();
}

// 1 se você ganhou, -1 se perdeu, 0 com 60 a 60.
Int Bisca::resultado() {
	return signi_(pontos.at(0) - pontos.at(1));
}

// Escolhe a carta do adversário. "descuido" é a chance de jogar qualquer uma.
Int Bisca::escolher(Flu descuido, Var dado) {
	Var mao = maos.at(vez);
	if (dado.chama("randf", {}) < descuido) {
		return mao.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, dado.chama("randi", {}), mao.size()}.valor());
	}
	Fixo do_trunfo = naipe(trunfo);
	Fixo custo = funcao([=, this](Int carta) -> Var {
		// O que custa perder uma carta: os pontos dela, e mais um tanto se for trunfo.
		return vale(carta) * 2 + forca(carta) + (naipe(carta) == do_trunfo ? Var(12) : Var(0));
	});
	Int barata = mao.reduce(funcao([=](Int a, Int b) -> Var { return (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 <= o2; }, custo.call(a), custo.call(b)}.valor() ? Var(a) : Var(b)); }));
	if (mesa.is_empty()) {
		return barata;
	}
	Fixo ganham = mao.filter(funcao([=, this](Int carta) -> Var { return ganha(carta, mesa.at(0), do_trunfo); }));
	if (ganham.is_empty()) {
		return barata;
	}
	Fixo sem_trunfo = ganham.filter(funcao([=](Int carta) -> Var { return naipe(carta) != do_trunfo; }));
	if (!sem_trunfo.is_empty()) {
		return sem_trunfo.reduce(funcao([=, this](Int a, Int b) -> Var {
			// Ganhar com a carta mais valiosa do mesmo naipe põe os pontos dela no seu monte.
			return (vale(a) >= vale(b) ? Var(a) : Var(b));
		}));
	}
	Int menor = ganham.reduce(funcao([=](Int a, Int b) -> Var { return (forca(a) <= forca(b) ? Var(a) : Var(b)); }));
	// Trunfo só sai para buscar pontos, ou quando qualquer outra carta custaria mais.
	return (vale(mesa.at(0)) >= 10 || (vale(mesa.at(0)) >= 2 && forca(menor) < 5) || EmOrdem{[&](const Var& o1, const Var& o2) { return o1 <= o2; }, custo.call(menor), custo.call(barata)}.valor() ? Var(menor) : Var(barata));
}

Tex Bisca::nome(Int carta) {
	return FIGURAS.at(forca(carta)) + " de "_t + NAIPES.at(naipe(carta));
}

static const Classe::Registro registro_Bisca("bisca", {
	{"nova", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Bisca::nova(a[0])) : Var(Bisca::nova(a[0], a[1])); }},
	{"naipe", [](const Args& a) -> Var { return Var(Bisca::naipe(a[0])); }},
	{"forca", [](const Args& a) -> Var { return Var(Bisca::forca(a[0])); }},
	{"vale", [](const Args& a) -> Var { return Var(Bisca::vale(a[0])); }},
	{"ganha", [](const Args& a) -> Var { return Var(Bisca::ganha(a[0], a[1], a[2])); }},
	{"nome", [](const Args& a) -> Var { return Var(Bisca::nome(a[0])); }},
	{"new", [](const Args&) -> Var { return novo<Bisca>(); }},
}, &Bisca::preparar);

Bisca::Bisca() {
	preparar();
}

static const Campos<Bisca>& campos_Bisca() {
	static const Campos<Bisca> tabela = {
		{"monte", campo<&Bisca::monte>()},
		{"maos", campo<&Bisca::maos>()},
		{"trunfo", campo<&Bisca::trunfo>()},
		{"mesa", campo<&Bisca::mesa>()},
		{"vez", campo<&Bisca::vez>()},
		{"pontos", campo<&Bisca::pontos>()},
		{"NAIPES", {[](const Bisca&) -> Var { return Bisca::NAIPES; }, nullptr}},
		{"FIGURAS", {[](const Bisca&) -> Var { return Bisca::FIGURAS; }, nullptr}},
		{"PONTOS", {[](const Bisca&) -> Var { return Bisca::PONTOS; }, nullptr}},
		{"NA_MAO", {[](const Bisca&) -> Var { return Bisca::NA_MAO; }, nullptr}},
		{"TOTAL", {[](const Bisca&) -> Var { return Bisca::TOTAL; }, nullptr}},
	};
	return tabela;
}

static const Metodos<Bisca>& metodos_Bisca() {
	static const Metodos<Bisca> tabela = {
		{"nova", [](Bisca& e, const Args& a) -> Var { return a.size() <= 1 ? Var(e.nova(a[0])) : Var(e.nova(a[0], a[1])); }},
		{"naipe", [](Bisca& e, const Args& a) -> Var { return Var(e.naipe(a[0])); }},
		{"forca", [](Bisca& e, const Args& a) -> Var { return Var(e.forca(a[0])); }},
		{"vale", [](Bisca& e, const Args& a) -> Var { return Var(e.vale(a[0])); }},
		{"ganha", [](Bisca& e, const Args& a) -> Var { return Var(e.ganha(a[0], a[1], a[2])); }},
		{"jogar", [](Bisca& e, const Args& a) -> Var { return (e.jogar(a[0]), Var()); }},
		{"mesa_cheia", [](Bisca& e, const Args& a) -> Var { return Var(e.mesa_cheia()); }},
		{"recolher", [](Bisca& e, const Args& a) -> Var { return Var(e.recolher()); }},
		{"acabou", [](Bisca& e, const Args& a) -> Var { return Var(e.acabou()); }},
		{"resultado", [](Bisca& e, const Args& a) -> Var { return Var(e.resultado()); }},
		{"escolher", [](Bisca& e, const Args& a) -> Var { return Var(e.escolher(a[0], a[1])); }},
		{"nome", [](Bisca& e, const Args& a) -> Var { return Var(e.nome(a[0])); }},
	};
	return tabela;
}

Var Bisca::le(const Var& nome) const { return ler_campo(campos_Bisca(), *this, nome); }
void Bisca::por(const Var& nome, const Var& valor) { por_campo(campos_Bisca(), *this, nome, valor); }
Var Bisca::chama(const std::string& nome, const Args& a) { return chamar_metodo(metodos_Bisca(), *this, nome, a); }
bool Bisca::tem(const std::string& nome) const { return campos_Bisca().count(nome) > 0; }
bool Bisca::tem_metodo(const std::string& nome) const { return metodos_Bisca().count(nome) > 0; }

}  // namespace doutor
