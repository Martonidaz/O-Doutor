// A porta entre as regras e o motor. O Unreal só inclui este arquivo: aqui não há nada das regras nem da cena,
// só textos e números. Todos os lugares estão em metros, com y para cima, como no Godot.
#pragma once

#include <array>
#include <cstdint>
#include <string>
#include <vector>

#include "Motor/Api.h"

namespace doutor {

using Medidas = std::array<double, 12>;  // os três eixos e o lugar, como o Godot guarda

struct Botao { std::string texto; bool ativo; };
struct Gente { std::string nome; Medidas onde; };  // o nome é o da lista "pessoas" de mundo.json
struct Cor { double r, g, b; };

// Tudo o que se lê na tela neste instante.
struct Quadro {
	bool aberto = false;  // há um painel ou uma consulta
	std::string titulo, lugar, texto, caderno, ajuda;
	std::vector<Botao> botoes;
	double paciencia = -1;  // de 0 a 1. Negativo: ninguém está esperando
	bool pede_nome = false;
	std::string nome_escrito;
	std::string objetivo, noticias, legenda, dica, contas;
};

struct Ceu { double hora, altura_do_sol, forca, longe; Cor alto, horizonte, luz, ambiente, nevoa; };

class REGRAS_API Jogo {
public:
	// pasta_do_jogo tem "textos", "som" e "lugares.json". Devolve falso se falta algum arquivo.
	static bool comecar(const std::string& pasta_do_jogo, const std::string& pasta_do_jogador, bool partida_nova);
	static void acabar();
	static void guardar();

	static void passar(double segundos, double x, double z);  // a cada quadro, com o lugar do doutor
	static double rapidez(double segundos, bool anda, bool quer_correr);  // em metros por segundo
	static void agir();  // a tecla E
	static void dormir();  // a tecla N: de qualquer lugar, se não há mais doente
	static void apertar(int qual);  // um botão do painel, a partir de 0
	static void desistir();  // Esc: aperta o botão de ir embora, se houver um
	static void escrever(const std::string& nome);  // o que está no campo de texto
	static void confirmar();  // Enter no campo de texto

	static uint64_t versao();  // muda quando há algo novo na tela
	static Quadro quadro();
	static bool tirar_destino(double& x, double& y, double& z, double& giro);  // verdadeiro uma vez, quando o doutor deve mudar de lugar
	static void acertar_hora(double hora);  // só para os roteiros de teste: esperar a noite levaria dez minutos
	static uint64_t dia();  // muda quando a noite passa ou um doente vai embora: hora de rever quem está na rua
	static std::vector<Gente> na_rua();
	static std::string falando_com();  // o nome em mundo.json, ou ""
	static bool em_consulta(Medidas& camera, Medidas& medico);  // de onde se vê a consulta, e onde o doutor fica
	static Ceu ceu();

	// O motor liga estas três. falar recebe os arquivos .ogg e devolve quantos segundos eles duram.
	static void ligar_som(double (*falar)(const std::vector<std::string>& arquivos), void (*calar)(), void (*tocar)(const std::string& arquivo));
	static void ligar_avisos(void (*avisar)(const std::string& erro));
};

struct Gravacao { int canais = 0, por_segundo = 0; std::vector<int16_t> ondas; };
REGRAS_API Gravacao ler_ogg(const std::string& arquivo);  // sem canais se o arquivo não existe

// A passada de cada um: quanto cada junta gira agora, em radianos. As contas são de vila/pessoa.gd e regras/passada.gd.
struct Pose { double tronco_y, tronco_x, tronco_giro, tronco_z, quadril, perna_e_x, perna_e_z, perna_d_x, perna_d_z, braco_e_x, braco_d_x; };
class REGRAS_API Andar {
public:
	Andar(const std::string& jeito, double altura, bool comum, double sorte);
	Pose passar(double segundos, double metros_por_segundo);
private:
	double abre, bracos, ginga, torce, inclina, pula, manca, arqueia, tomba;
	double altura_, sorte_, fase_ = 0, passo_ = 0, baixou_ = 0, tempo_ = 0;
	bool comum_;
};

}  // namespace doutor
