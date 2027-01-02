// Escrito por ferramentas/gd_para_cpp.py a partir de regras/cantoria.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Cantoria.h"


namespace doutor {

// Quem canta na rua, o quê e quando. Só contas, para dar para testar sem abrir o jogo.
// As letras estão em textos/cantorias.json. Quem põe a pessoa para tocar é vila/cantoria.gd.

Var Cantoria::ESPERA;
// segundos entre uma cantoria e outra, sorteados
Var Cantoria::PRIMEIRA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Cantoria::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ESPERA = Var::vector2(60.0, 150.0);
	PRIMEIRA = Var::vector2(20.0, 50.0);
}

// e até a primeira do dia
// A música serve para esta pessoa, a esta hora? "lida" é o trabalho que ela faz, ou "" para quem só passa.
Bol Cantoria::serve(Var musica, Bol mulher, Tex lida, Tex periodo) {
	if (!musica.at("horas").contem(periodo)) {
		return false;
	}
	if (musica.at("quem") != "qualquer"_t && (musica.at("quem") == "mulher"_t) != mulher) {
		return false;
	}
	if (lida == "tocar"_t) {
		return musica.at("instrumento") == "rabeca"_t;  // já está com a rabeca na mão
	}
	return musica.get("na_lida"_t, Var::lista({""_t})).contem(lida);
}

// O que esta pessoa pode cantar agora. Nunca a que acabou de tocar, se houver outra.
Var Cantoria::repertorio(Var musicas, Bol mulher, Tex lida, Tex periodo, Tex ultima) {
	Fixo lista = musicas.filter(funcao([=](Var musica) -> Var { return serve(musica, mulher, lida, periodo); }));
	Fixo novas = lista.filter(funcao([=](Var musica) -> Var { return musica.at("arquivo") != ultima; }));
	return (novas.is_empty() ? Var(lista) : Var(novas));
}

// De 0 a 1: quanto as mãos estão abertas. Zero na batida, quando elas se encontram.
Flu Cantoria::abertura(Flu batida) {
	return absf_(sin_(PI_ * batida));
}

static const Classe::Registro registro_Cantoria("cantoria", {
	{"serve", [](const Args& a) -> Var { return Var(Cantoria::serve(a[0], a[1], a[2], a[3])); }},
	{"repertorio", [](const Args& a) -> Var { return a.size() <= 4 ? Var(Cantoria::repertorio(a[0], a[1], a[2], a[3])) : Var(Cantoria::repertorio(a[0], a[1], a[2], a[3], a[4])); }},
	{"abertura", [](const Args& a) -> Var { return Var(Cantoria::abertura(a[0])); }},
}, &Cantoria::preparar);

}  // namespace doutor
