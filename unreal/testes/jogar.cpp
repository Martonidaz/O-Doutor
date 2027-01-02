// Joga pela mesma porta que o Unreal usa (Motor/Jogo.h), sem o Unreal: anda até as pessoas, aperta botões, dorme,
// guarda e abre de novo. Quem compila e roda é unreal/testes/conferir.sh. Precisa de unreal/exportar.sh antes.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <iterator>
#include <map>
#include <random>

#include "Motor/Jogo.h"
#include "Motor/Mundo.h"

using doutor::Jogo;

static int erros = 0, falas = 0, estragadas = 0;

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
		[](const std::vector<std::string>& arquivos, const doutor::Voz& voz) {
			estragadas += voz.rouca > 0.28 || voz.entupida > 0.5;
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
		const doutor::NaTela q = Jogo::quadro();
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
	// A hora anda sozinha: o doente cansa de esperar, a noite passa e o dia vira com o doutor acordado na rua.
	while (Jogo::quadro().aberto) {
		Jogo::desistir();
		if (Jogo::quadro().aberto) {
			Jogo::apertar(static_cast<int>(dado() % Jogo::quadro().botoes.size()));
		}
	}
	Jogo::acertar_hora(29.49);
	dia = Jogo::dia();
	Jogo::passar(0.1, 3, 5);
	conferir(Jogo::ceu().hora > 29.49 && Jogo::ceu().hora < 29.5, "a hora anda um pouco a cada quadro");
	Jogo::passar(1.0, 3, 5);
	conferir(Jogo::dia() != dia && Jogo::ceu().hora < 8, "o sol nasce e o dia vira");
	conferir(Jogo::tirar_destino(x, y, z, giro) && x == 3 && z == 5, "quem não dormiu continua onde estava");

	const std::string antes = Jogo::quadro().contas;
	Jogo::guardar();
	conferir(Jogo::comecar(dados, jogador, false), "abrir a partida guardada");
	conferir(Jogo::quadro().contas == antes, "a partida guardada volta igual: " + antes + " e " + Jogo::quadro().contas);
	const doutor::Ceu ceu = Jogo::ceu();
	conferir(ceu.hora >= 0 && ceu.hora < 30 && ceu.longe > 10, "a hora do céu");

	const doutor::Gravacao g = doutor::ler_ogg(dados + "/som/arquivos/moeda.ogg");
	conferir(g.canais > 0 && g.ondas.size() > 1000, "ler um .ogg");

	doutor::Gravacao rouca = g;
	doutor::estragar(rouca, {0.9, 3.0, 1.0, 0.0});
	conferir(rouca.ondas.size() == g.ondas.size() && rouca.ondas != g.ondas && rouca.por_segundo < g.por_segundo, "a voz rouca é outra, e mais grossa");

	// O mundo em 3D: nenhum triângulo de costas, tudo perto da vila, e cada junta volta ao lugar com os próprios giros.
	doutor::Mundo vila;
	conferir(doutor::ler_mundo(dados, vila), "ler mundo.json e mundo.bin");
	// Andando a 1,4 m/s, a passada vai e volta, e o pé não sobe mais do que uma perna alcança.
	doutor::Andar andar(vila.pessoas.at("Seu Tonho"), 0.0);
	double maior = 0, menor = 0;
	for (int i = 0; i < 200; ++i) {
		const doutor::Pose p = andar.passar(0.016, 1.4);
		maior = p.perna_e[0] > maior ? p.perna_e[0] : maior;
		menor = p.perna_e[0] < menor ? p.perna_e[0] : menor;
		conferir(p.quadril > 0.7 && p.quadril < 0.83, "a altura do quadril");
	}
	conferir(maior > 0.3 && menor < -0.3, "a perna vai e volta");
	// A rua sem ninguém mandando: em dois minutos de manhã, bicho e gente saem do lugar, e toda junta que gira existe no corpo.
	Jogo::acertar_hora(9.0);
	std::map<std::string, double> andou;
	std::map<std::string, doutor::Medidas> estava;
	size_t sem_junta = 0, perto = 0, passam = 0;
	for (int i = 0; i < 3600; ++i) {
		Jogo::passar(1.0 / 30.0, 3, 5);
		auto somar = [&](const std::string& nome, const doutor::Medidas& onde) {
			if (estava.count(nome)) {
				andou[nome] += std::hypot(onde[9] - estava[nome][9], onde[11] - estava[nome][11]);
			}
			estava[nome] = onde;
		};
		const auto bichos = Jogo::bichos();
		for (const doutor::Bicho& b : bichos) {
			somar(b.nome, b.onde);
			const auto corpo = vila.bichos.find(b.nome);
			for (const doutor::Giro& g : b.giros) {
				sem_junta += corpo == vila.bichos.end() || std::none_of(corpo->second.begin(), corpo->second.end(), [&g](const doutor::Junta& j) { return j.nome == g.junta; });
			}
		}
		const auto andantes = Jogo::andantes();
		for (const doutor::Andante& a : andantes) {
			somar(a.nome, a.onde);
			conferir(i > 0 || vila.pessoas.count(a.nome), "andante sem corpo: " + a.nome);
		}
		perto = bichos.size();
		passam = andantes.size();
	}
	size_t parados = 0;
	for (const auto& [nome, metros] : andou) {
		parados += metros < 1.0;
		conferir(metros < 1300, nome + " correu demais");
	}
	conferir(perto > 10 && passam == 9, "há bichos e nove andantes na rua");
	conferir(sem_junta == 0, std::to_string(sem_junta) + " giros para juntas que o corpo não tem");
	conferir(parados == 0, std::to_string(parados) + " não saíram do lugar em dois minutos");
	Jogo::acertar_hora(23.0);
	Jogo::passar(0.1, 3, 5);
	conferir(Jogo::andantes().size() == 3, "de noite quase todos estão em casa");
	std::printf("   %zu bichos e %zu pessoas andando na rua\n", perto, passam);

	// O tempo muda o céu, e cada hora do dia tem a sua música.
	for (const char* tempo : {"chuva", "verde", "seca", "estio"}) {
		Jogo::mudar_tempo(tempo);
		const doutor::Ceu c = Jogo::ceu();
		conferir(c.chove == (std::string(tempo) == "chuva") && c.verde >= 0 && c.verde <= 1, std::string("o céu de ") + tempo);
		conferir((Jogo::ambiente().find("ambiente_chuva") != std::string::npos) == c.chove, std::string("o som de fundo de ") + tempo);
	}
	Jogo::mudar_tempo("");
	for (const double hora : {9.0, 20.0}) {
		Jogo::acertar_hora(hora);
		const std::vector<std::string> musicas = Jogo::musicas_de(Jogo::musica());
		conferir(!musicas.empty(), "há música às " + std::to_string(hora));
		for (const std::string& m : musicas) {
			conferir(doutor::ler_ogg(m).canais > 0, "música que não abre: " + m);
		}
	}
	conferir(std::any_of(vila.copias.begin(), vila.copias.end(), [](const doutor::Copias& c) { return c.muda == "copa"; }), "copas que perdem a folha");
	conferir(std::count_if(vila.copias.begin(), vila.copias.end(), [](const doutor::Copias& c) { return c.muda == "agua"; }) == 1, "um açude só");

	// Quem adoece é esculpido de novo: as mesmas juntas, outras formas, e as mãos fazem o que a doença manda.
	doutor::Manequim doente;
	std::string quem;
	Jogo::acertar_hora(29.499);  // de manhã sempre há alguém no alpendre
	Jogo::passar(1.0, 3, 5);
	Jogo::mostrar_doenca("pneumonia");
	for (const doutor::Gente& g : Jogo::na_rua()) {
		if (g.doenca) {
			quem = g.nome;
			doente = Jogo::corpo_de_hoje(quem, vila.pessoas.at(quem));
		}
	}
	conferir(!doente.novas.empty(), "quem espera no alpendre mostra a doença");
	if (!doente.novas.empty()) {
		const doutor::Manequim& sao = vila.pessoas.at(quem);
		conferir(doente.juntas.size() == sao.juntas.size() && doente.novas.size() > 6, "as peças de quem adoeceu");
		doutor::Andar parado(doente, 0.0);
		int barulhos = 0;
		double curva = 0;
		for (int i = 0; i < 3000; ++i) {
			const doutor::Pose p = parado.passar(0.016, 0.0);
			barulhos += !parado.tirar_barulho().empty();
			curva = std::fmax(curva, std::fabs(p.tronco_x - doente.postura));
			conferir(std::isfinite(p.braco_e[0] + p.braco_d[0] + p.pescoco[0]) && std::fabs(p.tronco_x) < 1.3, "a pose de quem está doente");
		}
		conferir(barulhos > 3, "quem tem pneumonia tosse");
		std::printf("   %s adoeceu: %zu formas novas, tique \"%s\", %d barulhos em 48 segundos\n", quem.c_str(), doente.novas.size(), doente.tique.c_str(), barulhos);
	}
	size_t triangulos = 0, desenhados = 0, pecas = 0;
	vila.formas.insert(vila.formas.end(), doente.novas.begin(), doente.novas.end());  // as do doente passam pelas mesmas conferências
	for (const doutor::Forma& f : vila.formas) {
		for (const doutor::Superficie& s : f.partes) {
			triangulos += s.cantos.size() / 3;
			conferir(s.tinta >= 0 && s.tinta < static_cast<int>(vila.tintas.size()), "tinta que não existe");
			for (size_t i = 0; i < s.cantos.size(); i += 3) {
				const float *a = &s.pontos[s.cantos[i] * 3], *b = &s.pontos[s.cantos[i + 1] * 3], *c = &s.pontos[s.cantos[i + 2] * 3], *n = &s.normais[s.cantos[i] * 3];
				const double u[3] = {c[0] - a[0], c[1] - a[1], c[2] - a[2]}, w[3] = {b[0] - a[0], b[1] - a[1], b[2] - a[2]};
				const double frente = n[0] * (u[1] * w[2] - u[2] * w[1]) + n[1] * (u[2] * w[0] - u[0] * w[2]) + n[2] * (u[0] * w[1] - u[1] * w[0]);
				conferir(frente >= 0, "triângulo de costas");
			}
		}
	}
	for (const doutor::Copias& g : vila.copias) {
		pecas += g.onde.size();
		for (const doutor::Superficie& s : vila.formas[static_cast<size_t>(g.forma)].partes) {
			desenhados += s.cantos.size() / 3 * g.onde.size();
		}
		for (const doutor::Eixos& e : g.onde) {
			conferir(std::isfinite(e.lugar[0]) && std::abs(e.lugar[1]) < 1e5 && std::abs(e.lugar[2]) < 1e5, "peça longe demais");
			// O Unreal guarda lugar, giro e tamanho: uma peça entortada, com os eixos fora do esquadro, sairia errada.
			const auto torto = [](const double* p, const double* q) {
				const double tamanhos = std::hypot(p[0], p[1], p[2]) * std::hypot(q[0], q[1], q[2]);
				return tamanhos > 0 && std::abs(p[0] * q[0] + p[1] * q[1] + p[2] * q[2]) / tamanhos > 0.02;
			};
			conferir(!torto(e.x, e.y) && !torto(e.y, e.z) && !torto(e.x, e.z), "peça entortada");
		}
	}
	for (const auto& [nome, corpo] : vila.pessoas) {
		for (const doutor::Junta& j : corpo.juntas) {
			const auto giros = doutor::giros_de(j.base);
			const doutor::Medidas volta = doutor::com_giros(j.base, giros[0], giros[1], giros[2]);
			for (size_t i = 0; i < 12; ++i) {
				conferir(std::abs(volta[i] - j.base[i]) < 0.002, "giro da junta " + j.nome + " de " + nome);
			}
		}
	}
	const doutor::Eixos frente = doutor::para_o_unreal({1, 0, 0, 0, 1, 0, 0, 0, 1, 2, 3, -5});
	conferir(frente.lugar[0] == 500 && frente.lugar[1] == 200 && frente.lugar[2] == 300 && frente.x[0] == 1 && frente.y[1] == 1 && frente.z[2] == 1, "metros do Godot em centímetros do Unreal");
	std::printf("   %zu peças em %zu grupos, %zu mil triângulos diferentes, %zu mil ao todo, %zu pessoas\n", pecas, vila.copias.size(), triangulos / 1000, desenhados / 1000, vila.pessoas.size());

	std::printf("   %s: %d botões, %d ações na rua, %d falas com gravação, %d falhas\n", antes.c_str(), apertados, dicas, falas, erros);
	return erros ? 1 : 0;
}
