// Escrito por ferramentas/gd_para_cpp.py a partir de regras/quebraveis.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Quebraveis.h"


namespace doutor {

// As coisas da rua que quebram: quanto aguentam, quanto custam, de quem são e onde ficam.
// Só números e listas, para dar para testar sem abrir o jogo. Quem desenha e quebra é vila/quebravel.gd.

// "vida" é quanto golpe aguenta. "raio" é até onde ela chega, em metros, do meio à beirada.
// "caixa" é o tamanho do corpo. "custo" são as moedas que o dono perde.
Var Quebraveis::TIPOS;
// Em cada cidade: [tipo, onde (contado do centro), giro em graus, dono]. Sem dono, ninguém cobra.
// As pessoas andam em x = -2,2 e 2,2: nada fica a menos de um metro e meio dali.
Var Quebraveis::NA_VILA;
Var Quebraveis::NAS_OUTRAS;
Var Quebraveis::NA_CAPITAL;
Var Quebraveis::CHANCE_DE_MOEDA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Quebraveis::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	TIPOS = Var::dicio({
		{"mesa", Var::dicio({{"vida", 3}, {"raio", 0.5}, {"caixa", Var::vector3(1.0, 0.8, 0.7)}, {"custo", 4}})},
		{"banca", Var::dicio({{"vida", 4}, {"raio", 0.7}, {"caixa", Var::vector3(1.5, 0.9, 0.8)}, {"custo", 8}})},
		{"banco", Var::dicio({{"vida", 3}, {"raio", 0.6}, {"caixa", Var::vector3(1.4, 0.5, 0.4)}, {"custo", 3}})},
		{"cercado", Var::dicio({{"vida", 3}, {"raio", 0.8}, {"caixa", Var::vector3(2.0, 1.1, 0.15)}, {"custo", 3}})},
		{"vaso", Var::dicio({{"vida", 1}, {"raio", 0.3}, {"caixa", Var::vector3(0.5, 0.9, 0.5)}, {"custo", 2}})},
		{"placa", Var::dicio({{"vida", 2}, {"raio", 0.3}, {"caixa", Var::vector3(0.9, 1.7, 0.15)}, {"custo", 2}})},
		{"lenha", Var::dicio({{"vida", 4}, {"raio", 0.6}, {"caixa", Var::vector3(1.3, 0.8, 0.6)}, {"custo", 2}})},
		{"varal", Var::dicio({{"vida", 2}, {"raio", 0.8}, {"caixa", Var::vector3(2.2, 1.7, 0.12)}, {"custo", 3}})},
		{"espantalho", Var::dicio({{"vida", 2}, {"raio", 0.3}, {"caixa", Var::vector3(0.5, 1.7, 0.4)}, {"custo", 1}})},
		{"moringa", Var::dicio({{"vida", 2}, {"raio", 0.5}, {"caixa", Var::vector3(1.1, 1.3, 0.4)}, {"custo", 6}})},
		{"carrinho", Var::dicio({{"vida", 3}, {"raio", 0.6}, {"caixa", Var::vector3(0.8, 0.7, 1.2)}, {"custo", 5}})}
	});
	NA_VILA = Var::lista({
		Var::lista({"banca"_t, Var::vector3(-8.6, 0, 22.7), 0.0, "Zefa"_t}),
		Var::lista({"banco"_t, Var::vector3(4.8, 0, 25.4), -90.0, ""_t}),
		Var::lista({"cercado"_t, Var::vector3(-9.5, 0, 18.5), 0.0, "Juca"_t}),
		Var::lista({"vaso"_t, Var::vector3(4.4, 0, -20.8), 0.0, "Celeste"_t}),
		Var::lista({"placa"_t, Var::vector3(3.8, 0, 21.8), 180.0, ""_t}),
		Var::lista({"lenha"_t, Var::vector3(8.4, 0, 22.4), 0.0, "Juca"_t}),
		Var::lista({"varal"_t, Var::vector3(-6.5, 0, 28.2), 0.0, "Zefa"_t}),
		Var::lista({"espantalho"_t, Var::vector3(9.0, 0, 27.5), 180.0, ""_t}),
		Var::lista({"moringa"_t, Var::vector3(-4.3, 0, -12.4), 90.0, "Nicolau"_t}),
		Var::lista({"carrinho"_t, Var::vector3(6.6, 0, -21.0), 30.0, "Elias"_t})
	});
	NAS_OUTRAS = Var::lista({
		Var::lista({"banca"_t, Var::vector3(5.2, 0, -14.6), -90.0, ""_t}),
		Var::lista({"moringa"_t, Var::vector3(5.2, 0, -12.6), -90.0, ""_t}),
		Var::lista({"carrinho"_t, Var::vector3(8.6, 0, -14.8), 30.0, ""_t}),
		Var::lista({"mesa"_t, Var::vector3(-4.2, 0, -5.0), 90.0, ""_t}),
		Var::lista({"lenha"_t, Var::vector3(7.6, 0, -3.2), 0.0, ""_t}),
		Var::lista({"banco"_t, Var::vector3(-4.4, 0, 12.2), 90.0, ""_t}),
		Var::lista({"vaso"_t, Var::vector3(4.6, 0, -18.0), 0.0, ""_t}),
		Var::lista({"placa"_t, Var::vector3(4.8, 0, 18.6), 180.0, ""_t}),
		Var::lista({"cercado"_t, Var::vector3(9.0, 0, 29.6), 0.0, ""_t}),
		Var::lista({"varal"_t, Var::vector3(-9.0, 0, 29.6), 0.0, ""_t}),
		Var::lista({"espantalho"_t, Var::vector3(-9.5, 0, 32.4), 180.0, ""_t})
	});
	NA_CAPITAL = Var::lista({
		Var::lista({"mesa"_t, Var::vector3(-7.0, 0, 1.6), 0.0, ""_t}),
		Var::lista({"banca"_t, Var::vector3(-9.6, 0, 1.8), 90.0, ""_t}),
		Var::lista({"carrinho"_t, Var::vector3(-9.0, 0, -1.0), 60.0, ""_t}),
		Var::lista({"banco"_t, Var::vector3(5.2, 0, 14.2), 90.0, ""_t}),
		Var::lista({"moringa"_t, Var::vector3(8.0, 0, 14.0), 0.0, ""_t}),
		Var::lista({"lenha"_t, Var::vector3(10.6, 0, 14.0), 0.0, ""_t}),
		Var::lista({"vaso"_t, Var::vector3(-6.0, 0, 14.0), 0.0, ""_t}),
		Var::lista({"placa"_t, Var::vector3(4.8, 0, 25.6), 180.0, ""_t}),
		Var::lista({"varal"_t, Var::vector3(-9.0, 0, 28.6), 0.0, ""_t}),
		Var::lista({"cercado"_t, Var::vector3(9.0, 0, 28.6), 0.0, ""_t})
	});
	CHANCE_DE_MOEDA = 0.2;
}

Var Quebraveis::da_cidade(Int i, Int ultima) {
	return (i == 0 ? Var(NA_VILA) : Var((i == ultima ? Var(NA_CAPITAL) : Var(NAS_OUTRAS))));
}

// As moedas escondidas entre as tábuas: de 1 a 3, uma vez em cada cinco.
Int Quebraveis::achado(Flu sorte) {
	return (sorte >= CHANCE_DE_MOEDA ? Var(0) : Var(1 + floori_(Var(sorte / CHANCE_DE_MOEDA) * 3)));
}

static const Classe::Registro registro_Quebraveis("quebraveis", {
	{"da_cidade", [](const Args& a) -> Var { return Var(Quebraveis::da_cidade(a[0], a[1])); }},
	{"achado", [](const Args& a) -> Var { return Var(Quebraveis::achado(a[0])); }},
}, &Quebraveis::preparar);

}  // namespace doutor
