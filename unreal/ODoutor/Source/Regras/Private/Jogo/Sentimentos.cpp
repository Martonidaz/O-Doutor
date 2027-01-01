// Escrito por ferramentas/gd_para_cpp.py a partir de regras/sentimentos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Sentimentos.h"


namespace doutor {

// O que cada pessoa sente pelo doutor, e o que ela faz por causa disso.
// Só números, para dar para testar sem abrir o jogo. As falas estão em textos/sentimentos.json.

// Estes não deixam para lá: quem chega ao ódio e mora aqui, manda alguém.
Var Sentimentos::VINGATIVOS;
// E estes não aguentam ver ninguém subir.
Var Sentimentos::INVEJOSOS;
Var Sentimentos::GOSTA;
// de afinidade, daqui para cima
Var Sentimentos::AMIGO;
// amigo de verdade não tem inveja
Var Sentimentos::RAIVA;
// daqui para baixo
Var Sentimentos::ODIO;
Var Sentimentos::MORTE;
Var Sentimentos::PAZES;
// onde fica quem perdoou ou já se vingou: ainda com raiva, sem ódio
Var Sentimentos::HONRA_QUE_ADMIRA;
Var Sentimentos::FAMA_QUE_INCOMODA;
Var Sentimentos::DINHEIRO_QUE_INCOMODA;
Var Sentimentos::VISITAS_POR_DIA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Sentimentos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	VINGATIVOS = Var::lista({
		"Juca"_t,
		"Honorio"_t,
		"Tonho"_t,
		"Firmino"_t,
		"Bastiao"_t,
		"Januario"_t,
		"Tiao"_t,
		"Osorio"_t,
		"Damasio"_t,
		"Teodorico"_t,
		"Hermengarda"_t,
		"Florencio"_t
	});
	INVEJOSOS = Var::lista({"Honorio"_t, "Nicolau"_t, "Salustiano"_t, "Firmino"_t, "Belmira"_t, "Luzia"_t, "Ambrosio"_t});
	GOSTA = 15;
	AMIGO = 45;
	RAIVA = -15;
	ODIO = -45;
	MORTE = -75;
	PAZES = -40;
	HONRA_QUE_ADMIRA = 30;
	FAMA_QUE_INCOMODA = 70;
	DINHEIRO_QUE_INCOMODA = 80;
	VISITAS_POR_DIA = 3;
}

// "gosta", "admira", "ignora", "inveja", "raiva", "odeia" ou "quer_matar".
// A ordem importa: a primeira linha que serve é a que vale.
Tex Sentimentos::sentimento(Tex id, Int afinidade, Int honra, Int fama, Int dinheiro) {
	if (afinidade <= MORTE && VINGATIVOS.contem(id)) {
		return "quer_matar"_t;
	}
	if (afinidade <= ODIO) {
		return "odeia"_t;
	}
	if (afinidade < RAIVA) {
		return "raiva"_t;
	}
	if (INVEJOSOS.contem(id) && afinidade < AMIGO && (fama >= FAMA_QUE_INCOMODA || dinheiro >= DINHEIRO_QUE_INCOMODA)) {
		return "inveja"_t;
	}
	if (afinidade < GOSTA) {
		return "ignora"_t;
	}
	return (honra >= HONRA_QUE_ADMIRA ? Var("admira"_t) : Var("gosta"_t));
}

// Duas moedas, e mais uma a cada 25 de honra.
Int Sentimentos::gorjeta(Int honra) {
	return 2 + floori_(maxi_(0, honra) / 25.0);
}

// Cada pessoa tem o seu costume: a soma das letras do id escolhe um da lista, sempre o mesmo.
// ferramentas/gerar_vozes.py faz a mesma conta, para gravar só o que cada um vai dizer.
Int Sentimentos::costume(Tex id, Int quantos) {
	Fixo soma = 0;
	for (Var letra : cada(id.to_utf8_buffer())) {
		soma += letra;
	}
	return soma % quantos;
}

static const Classe::Registro registro_Sentimentos("sentimentos", {
	{"sentimento", [](const Args& a) -> Var { return Var(Sentimentos::sentimento(a[0], a[1], a[2], a[3], a[4])); }},
	{"gorjeta", [](const Args& a) -> Var { return Var(Sentimentos::gorjeta(a[0])); }},
	{"costume", [](const Args& a) -> Var { return Var(Sentimentos::costume(a[0], a[1])); }},
}, &Sentimentos::preparar);

}  // namespace doutor
