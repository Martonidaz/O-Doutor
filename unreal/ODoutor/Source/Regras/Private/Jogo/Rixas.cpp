// Escrito por ferramentas/gd_para_cpp.py a partir de regras/rixas.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Rixas.h"


namespace doutor {

// As contas de quem briga por conta própria: o morador com raiva, o valente da cidade e a coisa que quebra.
// Só números e listas, para dar para testar sem abrir o jogo.

Var Rixas::ADULTO;
// metros: abaixo disto é menino, e em menino não se bate
Var Rixas::INACIA_CRESCE;
// o ano em que ela volta moça
Var Rixas::FAMA_DO_VALENTE;
// Onde cada valente fica, contado do centro da cidade.
Var Rixas::LUGAR_DO_VALENTE;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Rixas::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ADULTO = 1.49;
	INACIA_CRESCE = 1885;
	FAMA_DO_VALENTE = 6;
	LUGAR_DO_VALENTE = Var::lista({
		Var::vector3(-4.8, 0, 18.4),
		Var::vector3(-4.2, 0, 20.5),
		Var::vector3(-4.2, 0, 20.5),
		Var::vector3(-4.2, 0, 20.5),
		Var::vector3(-4.2, 0, 20.5)
	});
}

// Mulher ou homem, para escolher a frase e a voz. Batina parece saia, mas quem está dentro é o padre.
Bol Rixas::dela(Var boneco) {
	return boneco.at("usa_saia") && !boneco.at("feicoes").get("pecas"_t, Var::lista({})).contem("batina"_t);
}

// A chance, em cem, de quem tem raiva vir tirar satisfação ao ver o doutor passar. Uma vez por dia.
// Com afinidade −15 são 25. Cada ponto a menos soma 1, até 85.
Int Rixas::chance_de_cobrar(Int afinidade) {
	if (afinidade > -15) {
		return 0;
	}
	return mini_(25 + (-15 - afinidade), 85);
}

// O que o golpe tira de uma coisa. A mão nua contra a madeira perde metade, e a arma vale inteira.
Int Rixas::estrago(Int dano, Bol com_arma) {
	return (com_arma ? Var(dano) : Var(maxi_(1, floori_(dano / 2.0))));
}

static const Classe::Registro registro_Rixas("rixas", {
	{"dela", [](const Args& a) -> Var { return Var(Rixas::dela(a[0])); }},
	{"chance_de_cobrar", [](const Args& a) -> Var { return Var(Rixas::chance_de_cobrar(a[0])); }},
	{"estrago", [](const Args& a) -> Var { return Var(Rixas::estrago(a[0], a[1])); }},
}, &Rixas::preparar);

}  // namespace doutor
