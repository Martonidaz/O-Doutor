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
struct Gente { std::string nome; Medidas onde; uint32_t doenca; };  // o nome é o da lista "pessoas" de mundo.json. doenca muda quando a cara dela muda; 0 é quem está bom
struct Manequim;  // em Motor/Mundo.h
struct Voz { double tom = 1, baixa = 0, rouca = 0, entupida = 0; };  // o que a doença faz com a voz. baixa vem em decibéis
struct Cor { double r, g, b; };

// Tudo o que se lê na tela neste instante.
struct NaTela {
	bool aberto = false;  // há um painel ou uma consulta
	std::string titulo, lugar, texto, caderno, ajuda;
	std::vector<Botao> botoes;
	double paciencia = -1;  // de 0 a 1. Negativo: ninguém está esperando
	bool pede_nome = false;
	std::string nome_escrito;
	std::string objetivo, noticias, legenda, dica, contas;
};

// "nuvens" é quanto do céu elas cobrem, de 0 a 1. "escuro" vai de 0, de dia, a 1, quando aparecem as estrelas.
// "verde" vai de 0, no pior da seca, a 1, depois da chuva. Há poeira no ar quando não chove há tempo.
// "dias" conta os dias desde o começo, com a fração da hora: move as nuvens e muda a lua.
struct Ceu { double hora, altura_do_sol, forca, longe; Cor alto, horizonte, luz, ambiente, nevoa; double nuvens, escuro, dias; bool chove, poeira; double verde; };

// Um bicho perto do doutor: onde está (metros do Godot) e quanto gira cada junta. O quarto número, se não for zero, é
// quantos metros a junta sobe. "abertas" diz se ele está de asa aberta.
struct Giro { std::string junta; double x, y, z, sobe; };
struct Bicho { std::string nome; Medidas onde; std::vector<Giro> giros; bool abertas; };
// Quem passa na rua. "anda" são metros por segundo.
struct Andante { std::string nome; Medidas onde; double anda; };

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
	static NaTela quadro();
	static bool tirar_destino(double& x, double& y, double& z, double& giro);  // verdadeiro uma vez, quando o doutor deve mudar de lugar
	static void acertar_hora(double hora);  // só para os roteiros de teste: esperar a noite levaria dez minutos
	static void mostrar_doenca(const std::string& doenca);  // idem: quem espera no alpendre passa a mostrar esta doença
	static uint64_t dia();  // muda quando a noite passa ou um doente vai embora: hora de rever quem está na rua
	static std::vector<Gente> na_rua();
	static std::vector<Bicho> bichos();
	static std::vector<Andante> andantes();
	static void esbarrou(const std::string& nome, double x, double z, double nx, double nz);  // o motor viu a parede: onde o andante ficou, e para onde ela aponta
	static Manequim corpo_de_hoje(const std::string& nome, const Manequim& sao);  // o mesmo corpo, com a doença que a pessoa tem agora
	static std::string falando_com();  // o nome em mundo.json, ou ""
	static bool em_consulta(Medidas& camera, Medidas& medico);  // de onde se vê a consulta, e onde o doutor fica
	static Ceu ceu();
	static void mudar_tempo(const std::string& qual);  // só para os roteiros: "chuva", "verde", "seca", "estio". Vazio volta ao tempo do dia
	static std::string musica();  // que música combina com o momento, como em regras/trilha.gd. Vazio é silêncio
	static std::vector<std::string> musicas_de(const std::string& momento);  // os arquivos .ogg dele
	static std::string ambiente();  // o arquivo do som de fundo: chuva, noite ou dia
	static std::string arquivo_do_som(const std::string& nome);

	// O motor liga estas três. falar recebe os arquivos .ogg e devolve quantos segundos eles duram.
	static void ligar_som(double (*falar)(const std::vector<std::string>& arquivos, const Voz& voz), void (*calar)(), void (*tocar)(const std::string& arquivo));
	static void ligar_avisos(void (*avisar)(const std::string& erro));
};

struct Gravacao { int canais = 0, por_segundo = 0; std::vector<int16_t> ondas; };
REGRAS_API Gravacao ler_ogg(const std::string& arquivo);  // sem canais se o arquivo não existe
REGRAS_API void estragar(Gravacao& gravacao, const Voz& voz);  // rouca: raspa e perde o grave. Entupida: o nariz fechado corta o agudo

}  // namespace doutor
