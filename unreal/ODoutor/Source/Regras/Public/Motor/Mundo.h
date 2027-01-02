// A vila em 3D, lida de mundo.json e mundo.bin e já nas medidas do Unreal: centímetros, com z para cima e x para a frente.
// O Godot usa metros, com y para cima e -z para a frente. Aqui um ponto (x, y, z) do Godot vira (-z, x, y) vezes 100.
#pragma once

#include <map>

#include "Motor/Jogo.h"

namespace doutor {

struct Eixos { double x[3], y[3], z[3], lugar[3]; };  // para onde vai cada eixo do objeto, e onde ele está

struct Superficie {
	std::vector<float> pontos, normais;  // três números por ponto
	std::vector<float> voltas;  // dois por ponto: em que metro do tecido, da palha ou da tábua ele está
	std::vector<uint8_t> cores;  // quatro por ponto: vermelho, verde, azul e transparência
	std::vector<uint32_t> cantos;  // três por triângulo
	int tinta = 0;
};
struct Forma { std::vector<Superficie> partes; };
struct Copias { int forma, tinta; bool sombra; double ate; std::vector<Eixos> onde; };  // tinta -1: cada parte usa a sua. ate: some depois disso, em cm
struct Parede { enum Tipo { CAIXA, CILINDRO, BOLA, PLANO } tipo; Eixos onde; double medidas[3]; };  // caixa: os lados. cilindro: raio e altura
struct Lampada { double lugar[3], alcance, forca; Cor cor; };
struct Letreiro { Eixos onde; std::string texto; Cor cor; double altura; bool vira; };
struct Tinta {
	Cor cor; double transparencia, aspereza, metal; Cor brilho; double forca;
	bool pintada, sem_luz, transparente, dois_lados, no_mundo;
	std::string textura;  // o nome do arquivo em Dados/texturas, ou ""
	double escala[3];
	std::string relevo;  // a textura que diz para onde cada ponto da superfície olha, ou ""
	double altura;  // quanto desse relevo aparece
};
struct Junta { std::string nome; int pai, forma, tinta; Medidas base; };  // forma -1: só uma dobra, sem nada para ver
struct Corpo { std::vector<Junta> juntas; double tamanho; std::string jeito; };

struct Mundo {
	std::vector<Forma> formas;
	std::vector<Copias> copias;  // as peças iguais vêm juntas, para a placa desenhar todas de uma vez
	std::vector<Parede> paredes;
	std::vector<Lampada> lampadas;
	std::vector<Letreiro> letreiros;
	std::vector<Tinta> tintas;
	std::map<std::string, Corpo> pessoas;
};

REGRAS_API bool ler_mundo(const std::string& pasta, Mundo& mundo);

REGRAS_API Eixos para_o_unreal(const Medidas& godot);
// Os três giros de uma junta (em radianos, na ordem do Godot: y, x, z) e a mesma junta com outros giros.
REGRAS_API std::array<double, 3> giros_de(const Medidas& junta);
REGRAS_API Medidas com_giros(const Medidas& junta, double x, double y, double z);

}  // namespace doutor
