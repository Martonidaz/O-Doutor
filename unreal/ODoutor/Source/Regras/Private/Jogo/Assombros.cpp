// Escrito por ferramentas/gd_para_cpp.py a partir de regras/assombros.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Assombros.h"


namespace doutor {

// As assombrações: o que pode acontecer numa noite, e com que chance. Ninguém é obrigado a viver nenhuma:
// dá para passar direto, ir embora no meio ou desligar todas nas opções.

Var Assombros::IDS;
Var Assombros::LUGARES;
// ao lado da porta da capela
Var Assombros::BASE;
// de cada cem noites
Var Assombros::COM_CACHACA;
Var Assombros::COM_FRAQUEZA;
Var Assombros::POR_ESCOLHA;
// quem acredita vê mais; quem explica vê menos
Var Assombros::VIVEU;
Var Assombros::EXPLICOU;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Assombros::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	IDS = Var::lista({"sino"_t, "procissao"_t, "poco"_t, "tropel"_t, "rede"_t, "pegadas"_t});
	LUGARES = Var::dicio({
		{"sino", Var::vector3(1.4, 0, -24.4)},
		{"procissao", Var::vector3(0.6, 0, -2)},
		{"poco", Var::vector3(-1.6, 0, 112.5)},
		{"tropel", Var::vector3(3, 0, 232)},
		{"rede", Var::vector3(-45, 0, 430)},
		{"pegadas", Var::vector3(-40, 0, 609.2)}
	});
	BASE = 40;
	COM_CACHACA = 20;
	COM_FRAQUEZA = 15;
	POR_ESCOLHA = 5;
	VIVEU = "viveu"_t;
	EXPLICOU = "explicou"_t;
}

// A chance desta noite, de 10 a 90 em cem. Nunca é certeza, para um lado nem para o outro.
Int Assombros::chance(Var marcas, Bol bebado, Bol fraco) {
	return clampi_(BASE + (bebado ? Var(COM_CACHACA) : Var(0)) + (fraco ? Var(COM_FRAQUEZA) : Var(0)) + POR_ESCOLHA * (quantos(marcas, VIVEU) - quantos(marcas, EXPLICOU)), 10, 90);
}

Int Assombros::quantos(Var marcas, Tex como) {
	return IDS.filter(funcao([=](Tex id) -> Var { return marcas.contem(marca(id, como)); })).size();
}

Tex Assombros::marca(Tex id, Tex como) {
	return "assombro_%s_%s"_t % Var::lista({id, como});
}

Bol Assombros::resolvido(Tex id, Var marcas) {
	return marcas.contem(marca(id, VIVEU)) || marcas.contem(marca(id, EXPLICOU));
}

// Um número de 0 a 99 que depende só do lugar e da data. Fechar o jogo e abrir de novo não muda a sorte.
Int Assombros::sorte(Tex id, Int data) {
	Fixo dado = novo<Dado>();
	dado["seed"] = hash_("%s em %d"_t % Var::lista({id, data}));
	return dado.chama("randi_range", {0, 99});
}

// As que podem aparecer nesta noite. Na rua da capela, uma de cada vez.
Var Assombros::da_noite(Int data, Var marcas, Int cem) {
	Var lista = Var::lista({});
	for (Var id : cada(IDS)) {
		if (!resolvido(id, marcas) && sorte(id, data) < cem && !(id == "procissao"_t && lista.contem("sino"_t))) {
			lista.append(id);
		}
	}
	return lista;
}

// Quantos segundos a voz leva para bater no fundo e voltar. O som anda 340 metros por segundo.
Flu Assombros::eco(Flu metros) {
	return Var(2.0 * metros) / 340.0;
}

// Quantos segundos leva o vai e vem de uma corda pendurada, com este comprimento em metros.
Flu Assombros::vaivem(Flu comprimento) {
	return TAU_ * sqrt_(comprimento / 9.8);
}

// O que Bento pensa disso tudo, depois das seis.
Tex Assombros::fecho(Var marcas) {
	Fixo viveu = quantos(marcas, VIVEU);
	Fixo explicou = quantos(marcas, EXPLICOU);
	if ((viveu + explicou) < IDS.size()) {
		return ""_t;
	}
	return (viveu == explicou ? Var("meio"_t) : Var((viveu > explicou ? Var("crente"_t) : Var("cetico"_t))));
}

static const Classe::Registro registro_Assombros("assombros", {
	{"chance", [](const Args& a) -> Var { return Var(Assombros::chance(a[0], a[1], a[2])); }},
	{"quantos", [](const Args& a) -> Var { return Var(Assombros::quantos(a[0], a[1])); }},
	{"marca", [](const Args& a) -> Var { return Var(Assombros::marca(a[0], a[1])); }},
	{"resolvido", [](const Args& a) -> Var { return Var(Assombros::resolvido(a[0], a[1])); }},
	{"sorte", [](const Args& a) -> Var { return Var(Assombros::sorte(a[0], a[1])); }},
	{"da_noite", [](const Args& a) -> Var { return Var(Assombros::da_noite(a[0], a[1], a[2])); }},
	{"eco", [](const Args& a) -> Var { return Var(Assombros::eco(a[0])); }},
	{"vaivem", [](const Args& a) -> Var { return Var(Assombros::vaivem(a[0])); }},
	{"fecho", [](const Args& a) -> Var { return Var(Assombros::fecho(a[0])); }},
}, &Assombros::preparar);

}  // namespace doutor
