// Escrito por ferramentas/gd_para_cpp.py a partir de regras/dificuldade.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Dificuldade.h"


namespace doutor {

// A dificuldade de cada pessoa: como ela briga, o quanto resiste a cada conversa e o que traz no bolso.
// Só números, para dar para testar sem abrir o jogo. A dos bichos está em regras/feras.gd.
// 
// De qualquer parte do jogo:
// Dificuldade.de("Zefa").intimidar     quantos pontos ela tira da chance de meter medo nela
// Dificuldade.briga(ficha)             os números de briga de uma ficha
// 
// "persuadir", "convencer", "mentir" e "intimidar" são pontos de cem que saem da chance do médico.
// Com número negativo, a pessoa é mais fácil do que as outras. "persuadir" vale no meio de uma briga,
// e "convencer", numa conversa.
// "forca" soma na vida e no dano. "bolso" são as moedas, da menor à maior, e "leva" vai para a despensa.
// "luta" é o estilo. A lista é a mesma da animação, em textos/tracos.json.

// Os estilos mudam o que o jogador precisa fazer. "vida" soma. "dano", "espera" e "passo" multiplicam.
// "preparo": segundos entre armar o golpe e bater, que é o tempo de se defender.
// "emenda": a chance de um golpe puxar outro. "guarda": soma na chance de ele segurar o seu.
Var Dificuldade::ESTILOS;
Var Dificuldade::POR_FORCA;
// cada ponto de força muda o dano em um décimo
Var Dificuldade::JEITOS;
// Quem ninguém conhece. Serve para as contas que não são com uma pessoa só, como um discurso.
Var Dificuldade::NEUTRA;
Var Dificuldade::ESTRANHO;
// quem não está na lista varia até isto, para mais ou para menos
// Quem é mandado para matar não briga feito menino, e o rapaz nervoso não briga feito touro. As chaves são os humores de regras/briga.gd.
Var Dificuldade::ESTILOS_DO_HUMOR;
Var Dificuldade::BOLSOS;
// A chave é o id que o jogo usa. "apelidos", em textos/aparencias.json, liga o id ao nome inteiro.
Var Dificuldade::GENTE;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Dificuldade::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ESTILOS = Var::dicio({
		{"murro", Var::dicio({
			{"vida", 0},
			{"dano", 1.0},
			{"preparo", 0.55},
			{"espera", 1.0},
			{"emenda", 0.35},
			{"guarda", 0.0},
			{"passo", 1.0}
		})},
		{"touro", Var::dicio({
			{"vida", 2},
			{"dano", 1.35},
			{"preparo", 0.7},
			{"espera", 1.3},
			{"emenda", 0.15},
			{"guarda", -0.05},
			{"passo", 0.85}
		})},
		{"galo", Var::dicio({
			{"vida", -1},
			{"dano", 0.8},
			{"preparo", 0.45},
			{"espera", 0.75},
			{"emenda", 0.5},
			{"guarda", -0.05},
			{"passo", 1.1}
		})},
		{"gato", Var::dicio({
			{"vida", -1},
			{"dano", 0.9},
			{"preparo", 0.45},
			{"espera", 0.9},
			{"emenda", 0.35},
			{"guarda", 0.12},
			{"passo", 1.15}
		})},
		{"capoeira", Var::dicio({
			{"vida", 0},
			{"dano", 1.1},
			{"preparo", 0.48},
			{"espera", 0.9},
			{"emenda", 0.5},
			{"guarda", 0.05},
			{"passo", 1.1}
		})},
		{"encolhido", Var::dicio({
			{"vida", -1},
			{"dano", 0.7},
			{"preparo", 0.65},
			{"espera", 1.5},
			{"emenda", 0.1},
			{"guarda", 0.2},
			{"passo", 0.9}
		})},
		{"faca", Var::dicio({
			{"vida", 0},
			{"dano", 1.25},
			{"preparo", 0.5},
			{"espera", 1.0},
			{"emenda", 0.25},
			{"guarda", 0.0},
			{"passo", 1.05}
		})},
		{"bengala", Var::dicio({
			{"vida", -1},
			{"dano", 1.0},
			{"preparo", 0.65},
			{"espera", 1.25},
			{"emenda", 0.1},
			{"guarda", 0.1},
			{"passo", 0.75}
		})},
		{"matuto", Var::dicio({
			{"vida", 1},
			{"dano", 1.1},
			{"preparo", 0.62},
			{"espera", 1.1},
			{"emenda", 0.2},
			{"guarda", 0.0},
			{"passo", 0.95}
		})},
		{"manso", Var::dicio({
			{"vida", 0},
			{"dano", 0.6},
			{"preparo", 0.68},
			{"espera", 1.6},
			{"emenda", 0.05},
			{"guarda", 0.1},
			{"passo", 0.9}
		})},
		{"moleque", Var::dicio({
			{"vida", -1},
			{"dano", 0.7},
			{"preparo", 0.42},
			{"espera", 0.7},
			{"emenda", 0.45},
			{"guarda", -0.1},
			{"passo", 1.15}
		})}
	});
	POR_FORCA = 0.1;
	JEITOS = Var::lista({"persuadir"_t, "convencer"_t, "mentir"_t, "intimidar"_t});
	NEUTRA = Var::dicio({
		{"luta", "murro"_t},
		{"forca", 0},
		{"persuadir", 0},
		{"convencer", 0},
		{"mentir", 0},
		{"intimidar", 0},
		{"bolso", Var::vector2i(1, 6)}
	});
	ESTRANHO = 10;
	ESTILOS_DO_HUMOR = Var::dicio({
		{"frio", Var::lista({"murro"_t, "touro"_t, "faca"_t, "capoeira"_t, "gato"_t})},
		{"medroso", Var::lista({"encolhido"_t, "manso"_t, "moleque"_t, "matuto"_t, "galo"_t})}
	});
	BOLSOS = Var::lista({Var::vector2i(0, 2), Var::vector2i(1, 4), Var::vector2i(1, 6), Var::vector2i(2, 7), Var::vector2i(4, 10)});
	GENTE = Var::dicio({
		{"Juca", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", 0},
			{"persuadir", -10},
			{"convencer", -8},
			{"mentir", -10},
			{"intimidar", 0},
			{"bolso", Var::vector2i(2, 7)}
		})},
		{"Joao", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", -1},
			{"persuadir", -12},
			{"convencer", -12},
			{"mentir", 15},
			{"intimidar", -5},
			{"bolso", Var::vector2i(0, 3)}
		})},
		{"Zefa", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 1},
			{"persuadir", 0},
			{"convencer", 6},
			{"mentir", 12},
			{"intimidar", 18},
			{"bolso", Var::vector2i(1, 4)},
			{"leva", Var::dicio({{"ervas", 2}})}
		})},
		{"Inacia", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", -1},
			{"persuadir", -4},
			{"convencer", 4},
			{"mentir", 18},
			{"intimidar", 6},
			{"bolso", Var::vector2i(0, 2)}
		})},
		{"Inácia, moça", Var::dicio({
			{"luta", "gato"_t},
			{"forca", 0},
			{"persuadir", -2},
			{"convencer", 6},
			{"mentir", 20},
			{"intimidar", 10},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Doutora Inácia", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 0},
			{"persuadir", 0},
			{"convencer", 8},
			{"mentir", 24},
			{"intimidar", 14},
			{"bolso", Var::vector2i(4, 10)},
			{"leva", Var::dicio({{"ervas", 1}})}
		})},
		{"Elias", Var::dicio({
			{"luta", "manso"_t},
			{"forca", 0},
			{"persuadir", -14},
			{"convencer", 4},
			{"mentir", 10},
			{"intimidar", 12},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Cônego Teles", Var::dicio({
			{"luta", "encolhido"_t},
			{"forca", 0},
			{"persuadir", 6},
			{"convencer", 14},
			{"mentir", 16},
			{"intimidar", 2},
			{"bolso", Var::vector2i(8, 18)}
		})},
		{"Honorio", Var::dicio({
			{"luta", "galo"_t},
			{"forca", 1},
			{"persuadir", 16},
			{"convencer", 20},
			{"mentir", 14},
			{"intimidar", 22},
			{"bolso", Var::vector2i(12, 24)}
		})},
		{"Teodorico", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 2},
			{"persuadir", 20},
			{"convencer", 22},
			{"mentir", 18},
			{"intimidar", 24},
			{"bolso", Var::vector2i(12, 26)}
		})},
		{"Hermengarda", Var::dicio({
			{"luta", "manso"_t},
			{"forca", 0},
			{"persuadir", 18},
			{"convencer", 18},
			{"mentir", 25},
			{"intimidar", 25},
			{"bolso", Var::vector2i(14, 28)}
		})},
		{"Florencio", Var::dicio({
			{"luta", "galo"_t},
			{"forca", -1},
			{"persuadir", -10},
			{"convencer", -12},
			{"mentir", -6},
			{"intimidar", -14},
			{"bolso", Var::vector2i(6, 14)}
		})},
		{"Tiburcio", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", -1},
			{"persuadir", -8},
			{"convencer", -4},
			{"mentir", 16},
			{"intimidar", -16},
			{"bolso", Var::vector2i(3, 9)}
		})},
		{"Nicolau", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 0},
			{"persuadir", -6},
			{"convencer", 10},
			{"mentir", 20},
			{"intimidar", -4},
			{"bolso", Var::vector2i(6, 15)},
			{"leva", Var::dicio({{"acucar", 1}})}
		})},
		{"Celeste", Var::dicio({
			{"luta", "manso"_t},
			{"forca", 0},
			{"persuadir", -12},
			{"convencer", 12},
			{"mentir", 22},
			{"intimidar", 20},
			{"bolso", Var::vector2i(0, 2)}
		})},
		{"Salustiano", Var::dicio({
			{"luta", "gato"_t},
			{"forca", -1},
			{"persuadir", -8},
			{"convencer", 8},
			{"mentir", 25},
			{"intimidar", -10},
			{"bolso", Var::vector2i(3, 10)},
			{"leva", Var::dicio({{"aguardente", 1}})}
		})},
		{"Tonho", Var::dicio({
			{"luta", "matuto"_t},
			{"forca", 0},
			{"persuadir", -10},
			{"convencer", -12},
			{"mentir", -6},
			{"intimidar", 2},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Rita", Var::dicio({
			{"luta", "matuto"_t},
			{"forca", 1},
			{"persuadir", 0},
			{"convencer", 4},
			{"mentir", 14},
			{"intimidar", 8},
			{"bolso", Var::vector2i(1, 5)},
			{"leva", Var::dicio({{"sebo", 1}})}
		})},
		{"Firmino", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 3},
			{"persuadir", 14},
			{"convencer", 18},
			{"mentir", 10},
			{"intimidar", 20},
			{"bolso", Var::vector2i(2, 7)}
		})},
		{"Belmira", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 0},
			{"persuadir", -8},
			{"convencer", -10},
			{"mentir", 8},
			{"intimidar", -2},
			{"bolso", Var::vector2i(2, 6)},
			{"leva", Var::dicio({{"acucar", 1}})}
		})},
		{"Chico", Var::dicio({
			{"luta", "encolhido"_t},
			{"forca", -1},
			{"persuadir", -6},
			{"convencer", -6},
			{"mentir", -12},
			{"intimidar", -12},
			{"bolso", Var::vector2i(0, 1)}
		})},
		{"Quiteria", Var::dicio({
			{"luta", "bengala"_t},
			{"forca", 0},
			{"persuadir", 4},
			{"convencer", 10},
			{"mentir", 10},
			{"intimidar", 16},
			{"bolso", Var::vector2i(0, 3)},
			{"leva", Var::dicio({{"ervas", 2}})}
		})},
		{"Bastiao", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 2},
			{"persuadir", 0},
			{"convencer", 2},
			{"mentir", 14},
			{"intimidar", 10},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Luzia", Var::dicio({
			{"luta", "gato"_t},
			{"forca", 0},
			{"persuadir", 4},
			{"convencer", 12},
			{"mentir", 20},
			{"intimidar", 10},
			{"bolso", Var::vector2i(2, 6)}
		})},
		{"Januario", Var::dicio({
			{"luta", "galo"_t},
			{"forca", 1},
			{"persuadir", 8},
			{"convencer", 10},
			{"mentir", 6},
			{"intimidar", -8},
			{"bolso", Var::vector2i(3, 9)},
			{"leva", Var::dicio({{"couro_miudo", 1}})}
		})},
		{"Nazinha", Var::dicio({
			{"luta", "bengala"_t},
			{"forca", -1},
			{"persuadir", -10},
			{"convencer", -4},
			{"mentir", 6},
			{"intimidar", 20},
			{"bolso", Var::vector2i(0, 2)}
		})},
		{"Zulmira", Var::dicio({
			{"luta", "matuto"_t},
			{"forca", 0},
			{"persuadir", 0},
			{"convencer", 4},
			{"mentir", 10},
			{"intimidar", 4},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Tiao", Var::dicio({
			{"luta", "capoeira"_t},
			{"forca", 1},
			{"persuadir", -2},
			{"convencer", -6},
			{"mentir", -4},
			{"intimidar", 0},
			{"bolso", Var::vector2i(0, 3)},
			{"leva", Var::dicio({{"acucar", 1}})}
		})},
		{"Perpetua", Var::dicio({
			{"luta", "manso"_t},
			{"forca", 0},
			{"persuadir", 4},
			{"convencer", 8},
			{"mentir", 8},
			{"intimidar", 4},
			{"bolso", Var::vector2i(1, 4)}
		})},
		{"Osorio", Var::dicio({
			{"luta", "encolhido"_t},
			{"forca", -1},
			{"persuadir", -6},
			{"convencer", -14},
			{"mentir", -8},
			{"intimidar", -6},
			{"bolso", Var::vector2i(0, 12)}
		})},
		{"Filo", Var::dicio({
			{"luta", "gato"_t},
			{"forca", 0},
			{"persuadir", -4},
			{"convencer", -6},
			{"mentir", -10},
			{"intimidar", -4},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Damasio", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 2},
			{"persuadir", 16},
			{"convencer", 16},
			{"mentir", 6},
			{"intimidar", 18},
			{"bolso", Var::vector2i(2, 6)},
			{"leva", Var::dicio({{"couro_miudo", 2}})}
		})},
		{"Iria", Var::dicio({
			{"luta", "encolhido"_t},
			{"forca", -1},
			{"persuadir", -6},
			{"convencer", 0},
			{"mentir", 4},
			{"intimidar", -14},
			{"bolso", Var::vector2i(0, 2)}
		})},
		{"Seu Amaro, o marido", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 2},
			{"persuadir", 18},
			{"convencer", 20},
			{"mentir", 10},
			{"intimidar", 6},
			{"bolso", Var::vector2i(2, 7)},
			{"leva", Var::dicio({{"aguardente", 1}})}
		})},
		{"Venancio", Var::dicio({
			{"luta", "capoeira"_t},
			{"forca", 0},
			{"persuadir", -10},
			{"convencer", -8},
			{"mentir", -4},
			{"intimidar", 0},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Socorro", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 2},
			{"persuadir", -2},
			{"convencer", 2},
			{"mentir", 6},
			{"intimidar", 8},
			{"bolso", Var::vector2i(0, 3)}
		})},
		{"Ambrosio", Var::dicio({
			{"luta", "manso"_t},
			{"forca", -1},
			{"persuadir", -8},
			{"convencer", -2},
			{"mentir", 4},
			{"intimidar", -12},
			{"bolso", Var::vector2i(1, 4)},
			{"leva", Var::dicio({{"aguardente", 1}})}
		})},
		{"Ze", Var::dicio({
			{"luta", "galo"_t},
			{"forca", -1},
			{"persuadir", -4},
			{"convencer", -10},
			{"mentir", -14},
			{"intimidar", 4},
			{"bolso", Var::vector2i(0, 2)},
			{"leva", Var::dicio({{"aguardente", 1}})}
		})},
		{"Neves", Var::dicio({
			{"luta", "matuto"_t},
			{"forca", 0},
			{"persuadir", 6},
			{"convencer", 8},
			{"mentir", 12},
			{"intimidar", 10},
			{"bolso", Var::vector2i(2, 6)}
		})},
		{"Cravina", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 1},
			{"persuadir", 6},
			{"convencer", 6},
			{"mentir", 14},
			{"intimidar", 12},
			{"bolso", Var::vector2i(3, 9)}
		})},
		{"Vintém", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", -1},
			{"persuadir", -6},
			{"convencer", -6},
			{"mentir", 8},
			{"intimidar", -4},
			{"bolso", Var::vector2i(0, 2)}
		})},
		{"Faísca", Var::dicio({
			{"luta", "capoeira"_t},
			{"forca", 0},
			{"persuadir", 0},
			{"convencer", -2},
			{"mentir", 10},
			{"intimidar", 4},
			{"bolso", Var::vector2i(0, 2)}
		})},
		{"Gravura", Var::dicio({
			{"luta", "encolhido"_t},
			{"forca", -1},
			{"persuadir", -8},
			{"convencer", -4},
			{"mentir", 2},
			{"intimidar", -12},
			{"bolso", Var::vector2i(0, 1)}
		})},
		{"Sete-Bolsos", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 0},
			{"persuadir", -4},
			{"convencer", 0},
			{"mentir", 12},
			{"intimidar", 0},
			{"bolso", Var::vector2i(1, 7)}
		})},
		{"Raimundo", Var::dicio({
			{"luta", "matuto"_t},
			{"forca", 0},
			{"persuadir", -8},
			{"convencer", -4},
			{"mentir", -4},
			{"intimidar", -6},
			{"bolso", Var::vector2i(0, 3)}
		})},
		{"Raimundo, doente", Var::dicio({
			{"luta", "matuto"_t},
			{"forca", -1},
			{"persuadir", -12},
			{"convencer", -10},
			{"mentir", -6},
			{"intimidar", -12},
			{"bolso", Var::vector2i(0, 2)}
		})},
		{"Das Dores, menina", Var::dicio({
			{"luta", "encolhido"_t},
			{"forca", -1},
			{"persuadir", -8},
			{"convencer", -4},
			{"mentir", 0},
			{"intimidar", -12},
			{"bolso", Var::vector2i(0, 0)}
		})},
		{"Das Dores", Var::dicio({
			{"luta", "gato"_t},
			{"forca", 0},
			{"persuadir", 0},
			{"convencer", 2},
			{"mentir", 8},
			{"intimidar", 4},
			{"bolso", Var::vector2i(1, 4)}
		})},
		{"Ismael, menino", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", -1},
			{"persuadir", -10},
			{"convencer", -8},
			{"mentir", -8},
			{"intimidar", -8},
			{"bolso", Var::vector2i(0, 0)}
		})},
		{"Ismael, 12 anos", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", -1},
			{"persuadir", -4},
			{"convencer", -2},
			{"mentir", 2},
			{"intimidar", -4},
			{"bolso", Var::vector2i(0, 1)}
		})},
		{"Ismael", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 1},
			{"persuadir", 2},
			{"convencer", 4},
			{"mentir", 10},
			{"intimidar", 8},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"O menino", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", -1},
			{"persuadir", -10},
			{"convencer", -10},
			{"mentir", -10},
			{"intimidar", -12},
			{"bolso", Var::vector2i(0, 0)}
		})},
		{"Um tropeiro", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 1},
			{"persuadir", 4},
			{"convencer", 6},
			{"mentir", 12},
			{"intimidar", 10},
			{"bolso", Var::vector2i(3, 10)},
			{"leva", Var::dicio({{"couro_miudo", 1}})}
		})},
		{"Capitão Sereno", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 2},
			{"persuadir", 8},
			{"convencer", 12},
			{"mentir", 20},
			{"intimidar", 25},
			{"bolso", Var::vector2i(10, 22)},
			{"leva", Var::dicio({{"couro_de_veado", 1}})}
		})},
		{"Rosa Punhal", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 1},
			{"persuadir", 12},
			{"convencer", 10},
			{"mentir", 18},
			{"intimidar", 22},
			{"bolso", Var::vector2i(5, 14)}
		})},
		{"Pé-de-Vento", Var::dicio({
			{"luta", "gato"_t},
			{"forca", 0},
			{"persuadir", -4},
			{"convencer", 0},
			{"mentir", 6},
			{"intimidar", 2},
			{"bolso", Var::vector2i(2, 8)}
		})},
		{"Boca-Miúda", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 3},
			{"persuadir", 10},
			{"convencer", 4},
			{"mentir", -6},
			{"intimidar", 18},
			{"bolso", Var::vector2i(2, 8)}
		})},
		{"Tião Navalha", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 1},
			{"persuadir", 18},
			{"convencer", 16},
			{"mentir", 14},
			{"intimidar", 20},
			{"bolso", Var::vector2i(4, 12)}
		})},
		{"Cabo Nonato", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 1},
			{"persuadir", 2},
			{"convencer", 6},
			{"mentir", 4},
			{"intimidar", 8},
			{"bolso", Var::vector2i(2, 7)}
		})},
		{"Comendador Eustáquio", Var::dicio({
			{"luta", "galo"_t},
			{"forca", 0},
			{"persuadir", 12},
			{"convencer", 18},
			{"mentir", 12},
			{"intimidar", 4},
			{"bolso", Var::vector2i(14, 28)}
		})},
		{"Leôncio Brandão", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 0},
			{"persuadir", 14},
			{"convencer", 20},
			{"mentir", 24},
			{"intimidar", 12},
			{"bolso", Var::vector2i(10, 22)}
		})},
		{"Doutor Anselmo", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 0},
			{"persuadir", 6},
			{"convencer", 14},
			{"mentir", 22},
			{"intimidar", 4},
			{"bolso", Var::vector2i(6, 16)},
			{"leva", Var::dicio({{"ervas", 1}})}
		})},
		{"Teresa, aos doze anos", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", -1},
			{"persuadir", -4},
			{"convencer", 0},
			{"mentir", 8},
			{"intimidar", 2},
			{"bolso", Var::vector2i(0, 1)}
		})},
		{"Bento, aos doze anos", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", -1},
			{"persuadir", -4},
			{"convencer", 0},
			{"mentir", 8},
			{"intimidar", 2},
			{"bolso", Var::vector2i(0, 1)}
		})},
		{"Uma moça de bigode", Var::dicio({
			{"luta", "galo"_t},
			{"forca", 0},
			{"persuadir", -2},
			{"convencer", 2},
			{"mentir", 14},
			{"intimidar", 8},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Clara Vidal", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 0},
			{"persuadir", 4},
			{"convencer", 10},
			{"mentir", 18},
			{"intimidar", 12},
			{"bolso", Var::vector2i(4, 10)}
		})},
		{"Uma velha", Var::dicio({
			{"luta", "bengala"_t},
			{"forca", -1},
			{"persuadir", -6},
			{"convencer", -2},
			{"mentir", 4},
			{"intimidar", 10},
			{"bolso", Var::vector2i(0, 2)}
		})},
		{"Um romeiro", Var::dicio({
			{"luta", "encolhido"_t},
			{"forca", 0},
			{"persuadir", -12},
			{"convencer", -8},
			{"mentir", -12},
			{"intimidar", 4},
			{"bolso", Var::vector2i(0, 3)}
		})},
		{"O tenente", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 1},
			{"persuadir", 10},
			{"convencer", 14},
			{"mentir", 12},
			{"intimidar", 20},
			{"bolso", Var::vector2i(4, 11)}
		})},
		{"Uma mãe", Var::dicio({
			{"luta", "matuto"_t},
			{"forca", 0},
			{"persuadir", -4},
			{"convencer", 0},
			{"mentir", 2},
			{"intimidar", 6},
			{"bolso", Var::vector2i(0, 3)}
		})},
		{"Mestre Quirino", Var::dicio({
			{"luta", "capoeira"_t},
			{"forca", 0},
			{"persuadir", -8},
			{"convencer", 0},
			{"mentir", 14},
			{"intimidar", 18},
			{"bolso", Var::vector2i(0, 4)}
		})},
		{"Tia Bernarda", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 1},
			{"persuadir", 0},
			{"convencer", 4},
			{"mentir", 12},
			{"intimidar", 14},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Seu Anselmo", Var::dicio({
			{"luta", "gato"_t},
			{"forca", 0},
			{"persuadir", 0},
			{"convencer", 4},
			{"mentir", 8},
			{"intimidar", 4},
			{"bolso", Var::vector2i(2, 6)}
		})},
		{"Rufina", Var::dicio({
			{"luta", "capoeira"_t},
			{"forca", 1},
			{"persuadir", 2},
			{"convencer", 4},
			{"mentir", 10},
			{"intimidar", 12},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Sabino", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 2},
			{"persuadir", 8},
			{"convencer", 8},
			{"mentir", 6},
			{"intimidar", 14},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Rodolfo Teófilo", Var::dicio({
			{"luta", "encolhido"_t},
			{"forca", -1},
			{"persuadir", 2},
			{"convencer", 16},
			{"mentir", 22},
			{"intimidar", 14},
			{"bolso", Var::vector2i(3, 8)}
		})},
		{"José Napoleão", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 2},
			{"persuadir", 6},
			{"convencer", 10},
			{"mentir", 12},
			{"intimidar", 22},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Tia Simoa", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 1},
			{"persuadir", 4},
			{"convencer", 10},
			{"mentir", 14},
			{"intimidar", 20},
			{"bolso", Var::vector2i(1, 4)}
		})},
		{"Chico da Matilde", Var::dicio({
			{"luta", "capoeira"_t},
			{"forca", 2},
			{"persuadir", 4},
			{"convencer", 8},
			{"mentir", 12},
			{"intimidar", 24},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Joana", Var::dicio({
			{"luta", "gato"_t},
			{"forca", 0},
			{"persuadir", 2},
			{"convencer", 4},
			{"mentir", 6},
			{"intimidar", 4},
			{"bolso", Var::vector2i(0, 3)}
		})},
		{"O filho de Joana", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", -1},
			{"persuadir", -8},
			{"convencer", -8},
			{"mentir", -6},
			{"intimidar", -10},
			{"bolso", Var::vector2i(0, 0)}
		})},
		{"um vaqueiro", Var::dicio({
			{"luta", "matuto"_t},
			{"forca", 1},
			{"persuadir", 0},
			{"convencer", 0},
			{"mentir", -2},
			{"intimidar", 6},
			{"bolso", Var::vector2i(1, 5)},
			{"leva", Var::dicio({{"couro_miudo", 1}})}
		})},
		{"uma moça", Var::dicio({
			{"luta", "gato"_t},
			{"forca", 0},
			{"persuadir", 0},
			{"convencer", 2},
			{"mentir", 4},
			{"intimidar", 0},
			{"bolso", Var::vector2i(0, 3)}
		})},
		{"Seu Libório", Var::dicio({
			{"luta", "encolhido"_t},
			{"forca", -1},
			{"persuadir", -6},
			{"convencer", -4},
			{"mentir", -4},
			{"intimidar", -4},
			{"bolso", Var::vector2i(0, 3)}
		})},
		{"Gaudêncio", Var::dicio({
			{"luta", "galo"_t},
			{"forca", 1},
			{"persuadir", 8},
			{"convencer", 6},
			{"mentir", 0},
			{"intimidar", 2},
			{"bolso", Var::vector2i(3, 9)}
		})},
		{"Major Cipriano", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 1},
			{"persuadir", 12},
			{"convencer", 14},
			{"mentir", 10},
			{"intimidar", 14},
			{"bolso", Var::vector2i(8, 18)}
		})},
		{"Beata Umbelina", Var::dicio({
			{"luta", "encolhido"_t},
			{"forca", -1},
			{"persuadir", 10},
			{"convencer", 16},
			{"mentir", -6},
			{"intimidar", 12},
			{"bolso", Var::vector2i(1, 4)}
		})},
		{"Zé Mandacaru", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 2},
			{"persuadir", 14},
			{"convencer", 10},
			{"mentir", 10},
			{"intimidar", 20},
			{"bolso", Var::vector2i(3, 10)},
			{"leva", Var::dicio({{"couro_miudo", 1}})}
		})},
		{"Sem-Sombra", Var::dicio({
			{"luta", "gato"_t},
			{"forca", 0},
			{"persuadir", 20},
			{"convencer", 18},
			{"mentir", 20},
			{"intimidar", 25},
			{"bolso", Var::vector2i(4, 12)}
		})},
		{"Dona Cicuta", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 0},
			{"persuadir", 12},
			{"convencer", 14},
			{"mentir", 24},
			{"intimidar", 16},
			{"bolso", Var::vector2i(4, 12)},
			{"leva", Var::dicio({{"ervas", 3}})}
		})},
		{"Gonçalo", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 1},
			{"persuadir", -2},
			{"convencer", 2},
			{"mentir", 4},
			{"intimidar", 8},
			{"bolso", Var::vector2i(1, 5)},
			{"leva", Var::dicio({{"couro_miudo", 1}})}
		})},
		{"Dimas", Var::dicio({
			{"luta", "matuto"_t},
			{"forca", -1},
			{"persuadir", -8},
			{"convencer", -8},
			{"mentir", -12},
			{"intimidar", -6},
			{"bolso", Var::vector2i(0, 2)}
		})},
		{"Beppe Rossi", Var::dicio({
			{"luta", "galo"_t},
			{"forca", 0},
			{"persuadir", -6},
			{"convencer", -4},
			{"mentir", 4},
			{"intimidar", 2},
			{"bolso", Var::vector2i(3, 8)}
		})},
		{"Dona Chiquinha do Serro", Var::dicio({
			{"luta", "matuto"_t},
			{"forca", 1},
			{"persuadir", -4},
			{"convencer", 0},
			{"mentir", 6},
			{"intimidar", 6},
			{"bolso", Var::vector2i(2, 7)}
		})},
		{"Mestre Bilal", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 0},
			{"persuadir", 4},
			{"convencer", 10},
			{"mentir", 18},
			{"intimidar", 16},
			{"bolso", Var::vector2i(2, 6)}
		})},
		{"Dona Ifigênia", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 2},
			{"persuadir", 2},
			{"convencer", 4},
			{"mentir", 8},
			{"intimidar", 14},
			{"bolso", Var::vector2i(2, 6)}
		})},
		{"Seu Jacó Benchimol", Var::dicio({
			{"luta", "manso"_t},
			{"forca", 0},
			{"persuadir", -4},
			{"convencer", 8},
			{"mentir", 16},
			{"intimidar", 0},
			{"bolso", Var::vector2i(6, 15)}
		})},
		{"Dona Genoveva Prates", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 0},
			{"persuadir", 8},
			{"convencer", 12},
			{"mentir", 14},
			{"intimidar", 12},
			{"bolso", Var::vector2i(5, 12)}
		})},
		{"Mister Reed", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 0},
			{"persuadir", 4},
			{"convencer", 6},
			{"mentir", 2},
			{"intimidar", 6},
			{"bolso", Var::vector2i(8, 18)}
		})},
		{"Dona Jaci Kariri", Var::dicio({
			{"luta", "gato"_t},
			{"forca", 0},
			{"persuadir", 0},
			{"convencer", 6},
			{"mentir", 16},
			{"intimidar", 16},
			{"bolso", Var::vector2i(0, 3)},
			{"leva", Var::dicio({{"ervas", 2}})}
		})},
		{"Seu Manuel Padeiro", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 1},
			{"persuadir", -4},
			{"convencer", -2},
			{"mentir", 2},
			{"intimidar", 4},
			{"bolso", Var::vector2i(2, 7)},
			{"leva", Var::dicio({{"acucar", 1}})}
		})},
		{"Dona Zoraide", Var::dicio({
			{"luta", "gato"_t},
			{"forca", 0},
			{"persuadir", 4},
			{"convencer", 6},
			{"mentir", 24},
			{"intimidar", 4},
			{"bolso", Var::vector2i(3, 9)}
		})},
		{"Seu Zeferino", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 1},
			{"persuadir", 4},
			{"convencer", 4},
			{"mentir", 8},
			{"intimidar", 10},
			{"bolso", Var::vector2i(2, 7)},
			{"leva", Var::dicio({{"couro_miudo", 2}})}
		})},
		{"Donana", Var::dicio({
			{"luta", "bengala"_t},
			{"forca", -1},
			{"persuadir", -4},
			{"convencer", 2},
			{"mentir", 8},
			{"intimidar", 12},
			{"bolso", Var::vector2i(0, 3)}
		})},
		{"Zabelê", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 0},
			{"persuadir", 2},
			{"convencer", 4},
			{"mentir", 10},
			{"intimidar", 12},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Mestra Amália", Var::dicio({
			{"luta", "manso"_t},
			{"forca", 0},
			{"persuadir", -2},
			{"convencer", 4},
			{"mentir", 10},
			{"intimidar", 6},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"Mestre Aniceto", Var::dicio({
			{"luta", "capoeira"_t},
			{"forca", 1},
			{"persuadir", -4},
			{"convencer", 0},
			{"mentir", 8},
			{"intimidar", 14},
			{"bolso", Var::vector2i(1, 4)}
		})},
		{"Um homem de longe", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 1},
			{"persuadir", 14},
			{"convencer", 14},
			{"mentir", 18},
			{"intimidar", 20},
			{"bolso", Var::vector2i(6, 14)}
		})},
		{"trovoada", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 2},
			{"persuadir", 8},
			{"convencer", 8},
			{"mentir", -4},
			{"intimidar", 22},
			{"bolso", Var::vector2i(3, 9)}
		})},
		{"ferro", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 3},
			{"persuadir", 10},
			{"convencer", 10},
			{"mentir", 6},
			{"intimidar", 24},
			{"bolso", Var::vector2i(3, 8)}
		})},
		{"sete", Var::dicio({
			{"luta", "faca"_t},
			{"forca", 1},
			{"persuadir", 14},
			{"convencer", 12},
			{"mentir", 16},
			{"intimidar", 20},
			{"bolso", Var::vector2i(4, 11)}
		})},
		{"mare", Var::dicio({
			{"luta", "galo"_t},
			{"forca", 1},
			{"persuadir", 4},
			{"convencer", 2},
			{"mentir", -6},
			{"intimidar", 12},
			{"bolso", Var::vector2i(1, 7)},
			{"leva", Var::dicio({{"aguardente", 1}})}
		})},
		{"canhao", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 3},
			{"persuadir", 18},
			{"convencer", 16},
			{"mentir", 12},
			{"intimidar", 25},
			{"bolso", Var::vector2i(5, 12)}
		})},
		{"o guarda", Var::dicio({
			{"luta", "murro"_t},
			{"forca", 1},
			{"persuadir", 8},
			{"convencer", 12},
			{"mentir", 4},
			{"intimidar", 16},
			{"bolso", Var::vector2i(2, 7)}
		})},
		{"um feirante", Var::dicio({
			{"luta", "matuto"_t},
			{"forca", 0},
			{"persuadir", -4},
			{"convencer", 0},
			{"mentir", 12},
			{"intimidar", -2},
			{"bolso", Var::vector2i(4, 11)}
		})},
		{"um menino", Var::dicio({
			{"luta", "moleque"_t},
			{"forca", -1},
			{"persuadir", -8},
			{"convencer", -8},
			{"mentir", -4},
			{"intimidar", -8},
			{"bolso", Var::vector2i(0, 1)}
		})},
		{"um músico", Var::dicio({
			{"luta", "gato"_t},
			{"forca", -1},
			{"persuadir", -8},
			{"convencer", -6},
			{"mentir", -4},
			{"intimidar", -6},
			{"bolso", Var::vector2i(1, 5)}
		})},
		{"quem dança", Var::dicio({
			{"luta", "capoeira"_t},
			{"forca", 0},
			{"persuadir", -10},
			{"convencer", -8},
			{"mentir", -6},
			{"intimidar", -2},
			{"bolso", Var::vector2i(1, 4)}
		})},
		{"Gaspar", Var::dicio({
			{"luta", "galo"_t},
			{"forca", 0},
			{"persuadir", -6},
			{"convencer", -4},
			{"mentir", -10},
			{"intimidar", 6},
			{"bolso", Var::vector2i(0, 3)},
			{"leva", Var::dicio({{"aguardente", 1}})}
		})},
		{"Belarmino", Var::dicio({
			{"luta", "encolhido"_t},
			{"forca", -1},
			{"persuadir", -12},
			{"convencer", -8},
			{"mentir", -6},
			{"intimidar", -10},
			{"bolso", Var::vector2i(1, 4)}
		})},
		{"Deodato", Var::dicio({
			{"luta", "touro"_t},
			{"forca", 2},
			{"persuadir", 8},
			{"convencer", 4},
			{"mentir", -12},
			{"intimidar", 16},
			{"bolso", Var::vector2i(0, 2)}
		})}
	});
}

// tropeiro, bom de conversa
// mentiroso conhece mentira
// rezadeira não tem medo de doutor
// pergunta tudo duas vezes
// perdoa depressa, mas tem fé
// manda mais do que escuta
// foi à guerra
// a mais difícil do sertão
// concorda com o último que falou
// vende opinião e tem medo de dono
// negociante
// só teme a Deus
// quem engana não se engana
// deve a vida ao doutor
// sabe da roupa suja de todos
// ferreiro, não confia em médico
// troca tudo por uma notícia
// retirante, tem medo da rua
// conhece gente falsa pelo cheiro
// professora
// vive com medo do patrão
// na idade dela, medo de quê
// aposta até na sua palavra
// noiva, quer acreditar
// vaqueiro, trata-se com pólvora
// vive assustada
// carrega água para três famílias
// sacristão
// o nome já diz
// tropeiro
// chefe de cangaço
// forte e fácil de enganar
// fechou um porto
// Os valentes de cada cidade, pelo id de textos/rixas.json.
// Quem só tem ofício.
// Os bêbados do boteco, pelo id de textos/acasos.json. Zé está lá em cima.
// A ficha de alguém. Um nome que não está na lista ganha uma ficha própria, sempre a mesma.
Var Dificuldade::de(Tex quem) {
	if (quem == ""_t) {
		return NEUTRA;
	}
	return (GENTE.has(quem) ? Var(GENTE.at(quem)) : Var(de_estranho(hash_(quem))));
}

// Cada conta lê um pedaço diferente do mesmo número: é como tirar vários dados de uma semente só.
Var Dificuldade::de_estranho(Int semente, Tex humor) {
	Var estilos = ESTILOS_DO_HUMOR.get(humor, ESTILOS.keys());
	Fixo ficha = Var::dicio({{"luta", estilos.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, sorteio(semente, 0), estilos.size()}.valor())}, {"forca", Var(sorteio(semente, 1) % 4) - 1}});
	for (Var i : cada(JEITOS.size())) {
		ficha[JEITOS.at(i)] = sorteio(semente, 2 + i) % (Var(2 * ESTRANHO) + 1) - ESTRANHO;
	}
	ficha["bolso"] = BOLSOS.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, sorteio(semente, 6), BOLSOS.size()}.valor());
	return ficha;
}

// Um gerador congruente: multiplica, divide por um número primo e fica com o resto. Cada volta embaralha mais,
// e a mesma semente dá sempre os mesmos números.
Int Dificuldade::sorteio(Int semente, Int qual) {
	Fixo n = Var(absi_(semente) % 2147483646) + 1;
	for (Var volta : cada(qual + 4)) {
		n = Var(n * 48271) % 2147483647;
	}
	return n;
}

// Os números do estilo, já com a força. "fraqueza" vai de 0, com saúde, a 1, muito doente:
// tira até 2 de vida, 40% do dano e 30% do passo, e deixa a espera entre os golpes até 50% maior.
Var Dificuldade::briga(Var ficha, Flu fraqueza) {
	Var estilo = ESTILOS.at(ficha.at("luta"));
	return estilo.merged(Var::dicio({{"vida", Int(estilo.at("vida")) + Int(ficha.at("forca")) - roundi_(2.0 * fraqueza)}, {"dano", Flu(estilo.at("dano")) * (1.0 + POR_FORCA * Int(ficha.at("forca"))) * (1.0 - 0.4 * fraqueza)}, {"espera", Flu(estilo.at("espera")) * (1.0 + 0.5 * fraqueza)}, {"passo", Flu(estilo.at("passo")) * (1.0 - 0.3 * fraqueza)}}), true);
}

// A vida de quem tem "vida" num dia comum. Ninguém cai com menos de dois golpes.
Int Dificuldade::vida(Int base, Var ficha, Flu fraqueza) {
	return maxi_(2, base + Int(briga(ficha, fraqueza).at("vida")));
}

// "jeito" pode ser o de uma conversa ou o de uma briga. Pedir desculpa é um modo de persuadir.
Int Dificuldade::resiste(Var ficha, Tex jeito) {
	return Int(ficha.get((jeito == "desculpar"_t ? Var("persuadir"_t) : Var(jeito)), 0));
}

// Quem foi roubado há pouco não juntou nada de novo. De quem ninguém conhece não há como saber.
Bol Dificuldade::tem_no_bolso(Tex quem, Var partida) {
	return quem == ""_t || partida.chama("aconteceu", {"cometeu_roubo"_t, quem, partida.at("Crimes").at("DIAS_ENTRE_ROUBOS")}) == 0;
}

// Esvazia o bolso de quem caiu. As moedas são sorteadas entre os dois números da ficha, e o resto vai para a despensa.
Var Dificuldade::esvaziar(Var ficha, Var partida) {
	Int moedas = partida.at("dado").chama("randi_range", {ficha.at("bolso").at("x"), ficha.at("bolso").at("y")});
	partida["dinheiro"] += moedas;
	for (Tex coisa : cada(ficha.get("leva"_t, Var::dicio({})))) {
		partida.at("Oficio").chama("por", {coisa, ficha.at("leva").at(coisa), partida});
	}
	return Var::dicio({{"moedas", moedas}, {"leva", ficha.get("leva"_t, Var::dicio({}))}});
}

static const Classe::Registro registro_Dificuldade("dificuldade", {
	{"de", [](const Args& a) -> Var { return Var(Dificuldade::de(a[0])); }},
	{"de_estranho", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Dificuldade::de_estranho(a[0])) : Var(Dificuldade::de_estranho(a[0], a[1])); }},
	{"sorteio", [](const Args& a) -> Var { return Var(Dificuldade::sorteio(a[0], a[1])); }},
	{"briga", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Dificuldade::briga(a[0])) : Var(Dificuldade::briga(a[0], a[1])); }},
	{"vida", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Dificuldade::vida(a[0], a[1])) : Var(Dificuldade::vida(a[0], a[1], a[2])); }},
	{"resiste", [](const Args& a) -> Var { return Var(Dificuldade::resiste(a[0], a[1])); }},
	{"tem_no_bolso", [](const Args& a) -> Var { return Var(Dificuldade::tem_no_bolso(a[0], a[1])); }},
	{"esvaziar", [](const Args& a) -> Var { return Var(Dificuldade::esvaziar(a[0], a[1])); }},
}, &Dificuldade::preparar);

}  // namespace doutor
