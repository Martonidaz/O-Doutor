// Joga pela mesma porta que o Unreal usa (Motor/Jogo.h), sem o Unreal: anda até as pessoas, aperta botões, dorme,
// guarda e abre de novo. Quem compila e roda é unreal/testes/conferir.sh. Precisa de unreal/exportar.sh antes.
#include <cstdio>
#include <fstream>
#include <iterator>
#include <random>

#include "Motor/Jogo.h"

using doutor::Jogo;

static int erros = 0, falas = 0;

static void conferir(bool certo, const std::string& oque) {
	if (!certo) {
		std::printf("FALHOU: %s\n", oque.c_str());
		++erros;
	}
}

int main(int, char** v) {
	const std::string dados = v[1], jogador = v[2];
	Jogo::ligar_avisos([](const std::string& t) { conferir(false, t); });
	Jogo::ligar_som(
		[](const std::vector<std::string>& arquivos) {
			for (const std::string& a : arquivos) {
				falas += std::ifstream(a).good();
			}
			return 2.0;
		},
		[]() {}, [](const std::string& a) { conferir(std::ifstream(a).good(), "som que não existe: " + a); });
	conferir(Jogo::comecar(dados, jogador, true), "abrir o jogo");

	std::ifstream arquivo(dados + "/mundo.json");
	const std::string mundo((std::istreambuf_iterator<char>(arquivo)), std::istreambuf_iterator<char>());
	conferir(!mundo.empty(), "mundo.json");

	std::mt19937 dado(7);
	int apertados = 0, dicas = 0;
	uint64_t dia = Jogo::dia();
	double x = 0, y = 0, z = 0, giro = 0;
	conferir(Jogo::tirar_destino(x, y, z, giro), "o doutor nasce em algum lugar");
	conferir(!Jogo::tirar_destino(x, y, z, giro), "o lugar de nascer vale uma vez só");
	for (int passo = 0; passo < 3000; ++passo) {
		if (!Jogo::quadro().aberto) {
			for (const doutor::Gente& g : Jogo::na_rua()) {
				if (Jogo::dia() != dia || passo == 0) {
					conferir(mundo.find("\"" + g.nome + "\":{") != std::string::npos, "sem corpo em mundo.json: " + g.nome);
				}
				if (dado() % 8 == 0) {  // vai até alguém
					x = g.onde[9];
					z = g.onde[11];
				}
			}
			if (dado() % 3 == 0) {  // ou anda sem rumo
				x = static_cast<int>(dado() % 30) - 15.0;
				z = static_cast<int>(dado() % 60) - 30.0;
			}
			if (dado() % 12 == 0) {  // ou vai para a cama
				x = 82.2;
				z = -2.2;
			}
			dia = Jogo::dia();
		}
		Jogo::passar(0.1, x, z);
		const doutor::Quadro q = Jogo::quadro();
		if (q.aberto) {
			conferir(!q.botoes.empty() && !q.titulo.empty(), "painel sem título ou sem botão: " + q.titulo + q.texto);
			Jogo::apertar(static_cast<int>(dado() % q.botoes.size()));
			++apertados;
		} else if (!q.dica.empty()) {
			++dicas;
			Jogo::agir();
		}
		Jogo::tirar_destino(x, y, z, giro);
	}
	const std::string antes = Jogo::quadro().contas;
	Jogo::guardar();
	conferir(Jogo::comecar(dados, jogador, false), "abrir a partida guardada");
	conferir(Jogo::quadro().contas == antes, "a partida guardada volta igual: " + antes + " e " + Jogo::quadro().contas);
	const doutor::Ceu ceu = Jogo::ceu();
	conferir(ceu.hora >= 0 && ceu.hora < 30 && ceu.longe > 10, "a hora do céu");

	const doutor::Gravacao g = doutor::ler_ogg(dados + "/som/arquivos/moeda.ogg");
	conferir(g.canais > 0 && g.ondas.size() > 1000, "ler um .ogg");

	// Andando a 1,4 m/s, a passada vai e volta, e o pé não sobe mais do que uma perna alcança.
	doutor::Andar andar("vaqueiro", 1.0, false, 0.0);
	double maior = 0, menor = 0;
	for (int i = 0; i < 200; ++i) {
		const doutor::Pose p = andar.passar(0.016, 1.4);
		maior = p.perna_e_x > maior ? p.perna_e_x : maior;
		menor = p.perna_e_x < menor ? p.perna_e_x : menor;
		conferir(p.quadril > 0.7 && p.quadril < 0.83, "a altura do quadril");
	}
	conferir(maior > 0.3 && menor < -0.3, "a perna vai e volta");

	std::printf("   %s: %d botões, %d ações na rua, %d falas com gravação, %d falhas\n", antes.c_str(), apertados, dicas, falas, erros);
	return erros ? 1 : 0;
}
