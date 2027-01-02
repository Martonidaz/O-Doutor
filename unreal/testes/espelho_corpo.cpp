// Esculpe em C++ as pessoas que unreal/testes/espelho_corpo.gd esculpiu no Godot, e mede a maior diferença.
#include <chrono>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <iterator>

#include "Jogo/Corpo.h"
#include "Jogo/Jeitos.h"
#include "Jogo/Malha.h"
#include "Jogo/Rosto.h"
#include "Motor/Var.h"

using namespace doutor;

static std::string dados;
static size_t onde = 0;
static int falhas = 0;

static uint32_t inteiro() {
	uint32_t n;
	std::memcpy(&n, &dados[onde], 4);
	onde += 4;
	return n;
}
static Var valor() {
	const size_t n = inteiro();
	size_t i = 0;
	Var v;
	if (!desembrulhar(dados.substr(onde, n), i, v)) {
		std::printf("FALHOU: não li a ficha\n");
		std::exit(1);
	}
	onde += n;
	return v;
}
static void conferir(bool certo, const std::string& oque) {
	if (!certo && ++falhas < 12) {
		std::printf("FALHOU: %s\n", oque.c_str());
	}
}

// A maior distância entre dois valores, entrando nas listas e nos dicionários.
static double longe(const Var& a, const Var& b) {
	double maior = 0;
	if (a.tipo() == Tipo::LISTA && b.tipo() == Tipo::LISTA && a.size() == b.size()) {
		for (int64_t i = 0; i < a.size().i(); ++i) maior = std::fmax(maior, longe(a.at(i), b.at(i)));
	} else if (a.tipo() == Tipo::DICIONARIO && b.tipo() == Tipo::DICIONARIO && a.size() == b.size()) {
		for (const Var& k : cada(a.keys())) maior = std::fmax(maior, b.contem(k) ? longe(a.at(k), b.at(k)) : 9);
	} else if (a.numero() && b.numero()) {
		maior = std::fabs(a.f() - b.f());
	} else if (a.tipo() == Tipo::VETOR3 && b.tipo() == Tipo::VETOR3) {
		for (int i = 0; i < 3; ++i) maior = std::fmax(maior, std::fabs(a.eixo(i) - b.eixo(i)));
	} else {
		return 9;
	}
	return maior;
}

// Lê "n" grupos de números do arquivo e compara com a lista feita aqui.
static double comparar(const Var& lista, uint32_t n, int eixos) {
	double maior = 0;
	for (uint32_t i = 0; i < n; ++i) {
		for (int e = 0; e < eixos; ++e, onde += 4) {
			float x;
			std::memcpy(&x, &dados[onde], 4);
			maior = std::fmax(maior, std::fabs(x - lista.itens()[i].eixo(e)));
		}
	}
	return maior;
}

int main(int, char** v) {
	Pastas::do_jogo = v[1];
	std::ifstream arquivo(v[2], std::ios::binary);
	dados.assign(std::istreambuf_iterator<char>(arquivo), std::istreambuf_iterator<char>());
	comecar_regras();
	Rosto::detalhe = 2;
	Malha::detalhe = 2;
	Corpo::proporcao = 0.8;
	double maior[5] = {0, 0, 0, 0, 0}, tempo = 0;
	int pessoas = 0;
	size_t pontos = 0;
	while (onde < dados.size()) {
		const Var caso = valor(), numeros = valor();
		const Var f = caso.at("ficha");
		const std::string nome = caso.at("nome").s();
		const auto antes = std::chrono::steady_clock::now();
		Corpo::so_dele(f);
		const Var formas = Corpo::fazer(f);
		tempo += std::chrono::duration<double>(std::chrono::steady_clock::now() - antes).count();
		++pessoas;
		const Var medida = Jeitos::medidas(f);
		Var meus = Var::lista({Corpo::juntas(f), medida, Jeitos::giros("barriga", medida)});
		for (const double vez : {0.4, 1.1, 1.9}) {
			meus.append(Jeitos::doer(medida, f.get("quadro", Var::dicio({})).get("tique", ""), vez));
		}
		const double d = longe(numeros, meus);
		maior[4] = std::fmax(maior[4], d);
		conferir(d < 1e-3, nome + ": as juntas e os gestos diferem");
		for (const Var& parte : cada(Corpo::PARTES)) {
			const Var m = formas.at(parte);
			const std::string qual = nome + ", " + parte.s();
			const uint32_t n = inteiro();
			conferir((n == 0) == m.nulo(), qual + ": só um dos dois tem esta peça");
			if (n == 0) {
				continue;
			}
			const uint32_t k = inteiro();
			const Var p = m.at("pontos"), q = m.at("indices");
			if (p.size() != Var(n) || q.size() != Var(k)) {
				conferir(false, qual + ": " + std::to_string(n) + " pontos lá e " + p.size().texto() + " aqui");
				onde += static_cast<size_t>(n) * 40 + static_cast<size_t>(k) * 4;
				continue;
			}
			pontos += n;
			const double a = comparar(p, n, 3), b = comparar(m.at("normais"), n, 3), c = comparar(m.at("cores"), n, 4);
			conferir(a < 1e-4, qual + ": um ponto está a " + std::to_string(a) + " m do outro");
			conferir(b < 1e-2, qual + ": a normal difere " + std::to_string(b));
			conferir(c < 5e-3, qual + ": a cor difere " + std::to_string(c));
			maior[0] = std::fmax(maior[0], a);
			maior[1] = std::fmax(maior[1], b);
			maior[2] = std::fmax(maior[2], c);
			for (uint32_t i = 0; i < k; ++i) {
				if (static_cast<int64_t>(inteiro()) != q.itens()[i].i()) maior[3] = 1;
			}
			conferir(maior[3] == 0, qual + ": os triângulos ligam outros pontos");
		}
	}
	std::printf("   %d corpos, %zu pontos. Maior diferença: %.6f m nos pontos, %.4f nas normais, %.4f nas cores, %.5f nos gestos. %.0f ms por corpo\n",
		pessoas, pontos, maior[0], maior[1], maior[2], maior[4], 1000 * tempo / pessoas);
	return falhas || erros() ? 1 : 0;
}
