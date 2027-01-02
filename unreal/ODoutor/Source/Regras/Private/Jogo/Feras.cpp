// Escrito por ferramentas/gd_para_cpp.py a partir de regras/feras.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Feras.h"


namespace doutor {

// Como briga cada bicho do mato: quanta vida tem, quanto demora para dar o bote e quando desiste.
// Só números, para dar para testar sem abrir o jogo. Quem corre e morde é vila/bicho.gd.

// "ronda": a quantos metros ele gira em volta do médico. "espera": segundos girando até resolver pular.
// "arma": segundos abaixado antes do pulo, que é o aviso. "bote": metros por segundo no pulo.
// "larga": com esta vida ele desiste e foge. O que ele deixa está em regras/despojos.gd.
Var Feras::LISTA;
// Dois bichos da mesma espécie não são iguais. O porte muda a briga, a conversa e o que ele deixa.
// "vida" soma. "dano", "espera" e "arma" multiplicam. "tamanho" é o do corpo. "teima" sai da chance de qualquer conversa.
Var Feras::PORTES;
Var Feras::SORTE_DO_PORTE;
// de cada seis, três são comuns
// Com bicho também se conversa. Cada número é a chance, em cem, no primeiro nível. Quem não tem o jeito não entende dele:
// a cobra não escuta grito nem quer carne, e por isso o que serve é ficar parado.
Var Feras::CONVERSA;
Var Feras::ISCA;
// o que se joga para distrair: uma carne da despensa
Var Feras::POR_NIVEL;
// bichos ensina a acalmar e a distrair. Intimidação ensina a espantar
Var Feras::FERIDO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Feras::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LISTA = Var::dicio({
		{"cobra", Var::dicio({
			{"vida", 2},
			{"ronda", 1.8},
			{"espera", Var::vector2(1.2, 2.2)},
			{"arma", 0.6},
			{"bote", 6.0},
			{"larga", 0}
		})},
		{"teiu", Var::dicio({
			{"vida", 2},
			{"ronda", 1.8},
			{"espera", Var::vector2(1.0, 2.0)},
			{"arma", 0.45},
			{"bote", 6.0},
			{"larga", 1}
		})},
		{"caititu", Var::dicio({
			{"vida", 3},
			{"ronda", 3.0},
			{"espera", Var::vector2(1.0, 2.2)},
			{"arma", 0.55},
			{"bote", 8.0},
			{"larga", 1}
		})},
		{"jacare", Var::dicio({
			{"vida", 7},
			{"ronda", 2.4},
			{"espera", Var::vector2(1.6, 3.0)},
			{"arma", 0.7},
			{"bote", 7.0},
			{"larga", 2}
		})},
		{"onca", Var::dicio({
			{"vida", 6},
			{"ronda", 3.4},
			{"espera", Var::vector2(1.2, 2.6)},
			{"arma", 0.5},
			{"bote", 9.5},
			{"larga", 1}
		})},
		{"pintada", Var::dicio({
			{"vida", 9},
			{"ronda", 3.6},
			{"espera", Var::vector2(1.0, 2.2)},
			{"arma", 0.45},
			{"bote", 10.5},
			{"larga", 1}
		})}
	});
	PORTES = Var::dicio({
		{"mirrado", Var::dicio({{"vida", -1}, {"dano", 0.75}, {"espera", 0.85}, {"arma", 1.2}, {"tamanho", 0.84}, {"teima", -10}})},
		{"comum", Var::dicio({{"vida", 0}, {"dano", 1.0}, {"espera", 1.0}, {"arma", 1.0}, {"tamanho", 1.0}, {"teima", 0}})},
		{"grande", Var::dicio({{"vida", 2}, {"dano", 1.25}, {"espera", 1.15}, {"arma", 0.95}, {"tamanho", 1.18}, {"teima", 12}})}
	});
	SORTE_DO_PORTE = Var::lista({"comum"_t, "mirrado"_t, "comum"_t, "grande"_t, "comum"_t, "mirrado"_t});
	CONVERSA = Var::dicio({
		{"cobra", Var::dicio({{"acalmar", 70}})},
		{"teiu", Var::dicio({{"espantar", 70}, {"acalmar", 25}, {"distrair", 55}})},
		{"caititu", Var::dicio({{"espantar", 45}, {"acalmar", 15}, {"distrair", 40}})},
		{"jacare", Var::dicio({{"espantar", 10}, {"acalmar", 20}, {"distrair", 60}})},
		{"onca", Var::dicio({{"espantar", 50}, {"acalmar", 10}, {"distrair", 55}})},
		{"pintada", Var::dicio({{"espantar", 20}, {"acalmar", 5}, {"distrair", 45}})}
	});
	ISCA = "caca"_t;
	POR_NIVEL = 8;
	FERIDO = 20;
}

// com metade da vida ele pensa em ir embora
// Sai do nome do bicho: é sorteado uma vez, e o mesmo bicho tem sempre o mesmo porte.
Tex Feras::porte_de(Tex nome) {
	return SORTE_DO_PORTE.at(absi_(hash_(nome)) % SORTE_DO_PORTE.size());
}

// Os números da espécie, já com o porte deste bicho.
Var Feras::ficha(Tex tipo, Tex porte) {
	Var dele = LISTA.at(tipo);
	Var muda = PORTES.at(porte);
	Fixo vida = maxi_(1, Int(dele.at("vida")) + Int(muda.at("vida")));
	return dele.merged(Var::dicio({{"vida", vida}, {"espera", dele.at("espera") * Flu(muda.at("espera"))}, {"arma", Flu(dele.at("arma")) * Flu(muda.at("arma"))}, {"larga", mini_(Int(dele.at("larga")), vida - 1)}}), true);
}

Int Feras::dano(Int quanto, Tex porte) {
	return roundi_(quanto * Flu(PORTES.at(porte).at("dano")));
}

Bol Feras::entende(Tex tipo, Tex jeito) {
	return CONVERSA.has(tipo) && CONVERSA.at(tipo).has(jeito);
}

// "nivel" é o da habilidade que serve para este jeito. "medo" é o da arma que está na mão, e só pesa para espantar.
Int Feras::chance(Tex jeito, Tex tipo, Tex porte, Int nivel, Int medo, Bol ferido) {
	if (!entende(tipo, jeito)) {
		return 0;
	}
	Int soma = Int(CONVERSA.at(tipo).at(jeito)) + POR_NIVEL * (nivel - 1) - Int(PORTES.at(porte).at("teima"));
	if (jeito == "espantar"_t) {
		soma += roundi_(medo / 2.0);
	}
	if (ferido) {
		soma += FERIDO;
	}
	return clampi_(soma, 5, 95);
}

// Quem aparece no caminho. A onça-pintada só vem para quem já está na estrada há uma semana.
Tex Feras::quem_vem(Int dia, Bol no_mato, Bol na_agua, Flu sorte) {
	if (na_agua) {
		return "jacare"_t;
	}
	if (dia < 2) {
		return (sorte < 0.4 ? Var("teiu"_t) : Var("caititu"_t));
	}
	Fixo fila = (no_mato ? Var(Var::lista({"caititu"_t, "caititu"_t, "onca"_t, "cobra"_t, "teiu"_t})) : Var(Var::lista({"onca"_t, "onca"_t, "caititu"_t})));
	if (dia >= 7) {
		fila.append("pintada"_t);
	}
	return fila.at(mini_(floori_(sorte * fila.size()), fila.size() - 1));
}

static const Classe::Registro registro_Feras("feras", {
	{"porte_de", [](const Args& a) -> Var { return Var(Feras::porte_de(a[0])); }},
	{"ficha", [](const Args& a) -> Var { return Var(Feras::ficha(a[0], a[1])); }},
	{"dano", [](const Args& a) -> Var { return Var(Feras::dano(a[0], a[1])); }},
	{"entende", [](const Args& a) -> Var { return Var(Feras::entende(a[0], a[1])); }},
	{"chance", [](const Args& a) -> Var { return a.size() <= 4 ? Var(Feras::chance(a[0], a[1], a[2], a[3])) : a.size() <= 5 ? Var(Feras::chance(a[0], a[1], a[2], a[3], a[4])) : Var(Feras::chance(a[0], a[1], a[2], a[3], a[4], a[5])); }},
	{"quem_vem", [](const Args& a) -> Var { return Var(Feras::quem_vem(a[0], a[1], a[2], a[3])); }},
}, &Feras::preparar);

}  // namespace doutor
