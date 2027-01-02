// A vila em 3D, lida de mundo.json e mundo.bin e já nas medidas do Unreal: centímetros, com z para cima e x para a frente.
// O Godot usa metros, com y para cima e -z para a frente. Aqui um ponto (x, y, z) do Godot vira (-z, x, y) vezes 100.
#pragma once

#include <map>

#include "Motor/Jogo.h"
#include "Motor/Var.h"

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
struct Copias { int forma, tinta; bool sombra; double ate; std::vector<Eixos> onde; std::string muda; };  // muda: "copa" perde a folha na seca, e "agua" encolhe com ela. tinta -1: cada parte usa a sua. ate: some depois disso, em cm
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
	bool varia; Cor seca, verde;  // a cor no pior da seca e no melhor da chuva
};
struct Junta { std::string nome; int pai, forma, tinta; Medidas base; int nova = -1; };  // forma -1: só uma dobra, sem nada para ver. nova: a forma é esta de Manequim::novas
// O corpo de alguém e o que ele faz sozinho. Uma pose são 14 giros: ombro (x, y, z) e cotovelo esquerdos, os mesmos do lado
// direito, pescoço (x, y, z) e tronco (x, y, z). A primeira é a de descanso, e as outras são os 2,6 segundos do cacoete.
using Giros = std::array<double, 14>;
struct Manequim {
	std::vector<Junta> juntas;
	double tamanho;
	Var passo;
	double de_quanto, torto;
	bool ocupado;
	std::vector<Giros> poses;
	double postura = 0;  // a curva das costas, em radianos
	std::string ficha;  // as feições e as roupas, como vila/corpo.gd as junta: dela sai o corpo inteiro de novo
	// Só em quem está doente:
	std::vector<Forma> novas;
	double tremor = 0, tom = 1;  // tom: o do gemido e da tosse
	std::string tique;  // tossir, espirrar, calafrio... Vazio é o cacoete de sempre
	Var medida;  // o que as mãos precisam saber do corpo: vila/jeitos.gd
};

struct Mundo {
	std::vector<Forma> formas;
	std::vector<Copias> copias;  // as peças iguais vêm juntas, para a placa desenhar todas de uma vez
	std::vector<Parede> paredes;
	std::vector<Lampada> lampadas;
	std::vector<Letreiro> letreiros;
	std::vector<Tinta> tintas;
	std::map<std::string, Manequim> pessoas;
	std::map<std::string, std::vector<Junta>> bichos;
};

REGRAS_API bool ler_mundo(const std::string& pasta, Mundo& mundo);

Giros tique_de(const Var& medida, const std::string& qual, double vez, const Giros& descanso, bool ocupado);  // o que o corpo faz no segundo "vez" do tique
REGRAS_API Manequim adoecer(const Manequim& sao, const Var& quadro);  // quadro: o de regras/quadro.gd

REGRAS_API Eixos para_o_unreal(const Medidas& godot);
// Os três giros de uma junta (em radianos, na ordem do Godot: y, x, z) e a mesma junta com outros giros.
REGRAS_API std::array<double, 3> giros_de(const Medidas& junta);
REGRAS_API Medidas com_giros(const Medidas& junta, double x, double y, double z);

// A passada de cada um: quanto cada junta gira agora, em radianos. As contas são de vila/pessoa.gd e regras/passada.gd.
struct Pose { double tronco_y, tronco_x, tronco_giro, tronco_z, quadril, perna_e[3], perna_d[3], braco_e[3], cotovelo_e, braco_d[3], cotovelo_d, pescoco[3]; };
class REGRAS_API Andar {
public:
	Andar(const Manequim& corpo, double sorte);
	Pose passar(double segundos, double metros_por_segundo);
	std::string tirar_barulho();  // o nome do som que o tique pede, uma vez só. Vazio é silêncio
private:
	Giros gesto(double vez) const;
	double abre, bracos, ginga, torce, inclina, pula, manca, arqueia, tomba, cabeca, abertos, cotovelo, um_lado, pontas, postura, tremor;
	double altura_, sorte_, de_quanto_, torto_, fase_ = 0, passo_ = 0, baixou_ = 0, tempo_ = 0, sossego_ = 1;
	bool ocupado_, soou_ = false;
	std::vector<Giros> poses_;
	std::string tique_, barulho_;
	Var medida_;
};

}  // namespace doutor
