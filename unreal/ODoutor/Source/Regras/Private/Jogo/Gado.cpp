// Escrito por ferramentas/gd_para_cpp.py a partir de regras/gado.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Gado.h"


namespace doutor {

// O gado do coronel e quem cuida dele: a que horas a boiada vai para onde, e o que dá errado em cada dia.
// Aqui só há contas. Os bois e os vaqueiros estão em vila/gado.gd.

// O caminho: do curral, por trás dos animais de sela, para a trilha do leste, a rua do meio inteira, a trilha do oeste e o açude.
// A barriga no meio da rua é para dar a volta no cavalo do doutor.
Var Gado::CAMINHO;
Var Gado::PASSO;
// metros por segundo: boi não tem pressa
Var Gado::FILA;
// metros entre um boi e o de trás
Var Gado::BOIS;
Var Gado::MANHA;
Var Gado::MEIO_DO_DIA;
Var Gado::TARDE;
Var Gado::NOITE;
Var Gado::LEITE;
Var Gado::PRECO_DO_BEZERRO;
Var Gado::PAGA_DO_TRATO;
// o que o coronel paga por vaca curada
Var Gado::PRECO_DO_TONICO;
// De seis em seis dias a rotina se repete, sem cair sempre no mesmo dia da semana.
Var Gado::ACASOS;
// Onde o bezerro perdido pode estar. Todos a menos de uma rua do caminho.
Var Gado::SUMIDOUROS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Gado::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	CAMINHO = Var::lista({
		Var::vector3(34.9, 0, -9),
		Var::vector3(34.9, 0, 1),
		Var::vector3(37, 0, 5),
		Var::vector3(37, 0, 14.5),
		Var::vector3(3, 0, 14.5),
		Var::vector3(0.5, 0, 16.4),
		Var::vector3(-6, 0, 16.4),
		Var::vector3(-8.5, 0, 14.5),
		Var::vector3(-37, 0, 14.5),
		Var::vector3(-37, 0, -5)
	});
	PASSO = 0.9;
	FILA = 2.3;
	BOIS = 5;
	MANHA = 6.0;
	MEIO_DO_DIA = 10.0;
	TARDE = 15.0;
	NOITE = 18.2;
	LEITE = 1;
	PRECO_DO_BEZERRO = 5;
	PAGA_DO_TRATO = 6;
	PRECO_DO_TONICO = 10;
	ACASOS = Var::dicio({{2, "bezerro"_t}, {5, "vaca"_t}});
	SUMIDOUROS = Var::lista({Var::vector3(-30, 0, -14), Var::vector3(42, 0, -25), Var::vector3(-31, 0, 8), Var::vector3(12, 0, 46)});
}

// O comprimento de cada trecho somado: dá uns 118 metros, dois minutos de boi.
Flu Gado::comprimento() {
	Fixo metros = 0.0;
	for (Var i : cada(CAMINHO.size() - 1)) {
		metros += CAMINHO.at(i).distance_to(CAMINHO.at(i + 1));
	}
	return metros;
}

// O ponto a tantos metros do curral, andando pelo caminho. Antes do começo e depois do fim, segue reto.
Var Gado::ponto(Flu metros) {
	for (Var i : cada(CAMINHO.size() - 1)) {
		Flu trecho = CAMINHO.at(i).distance_to(CAMINHO.at(i + 1));
		if (metros <= trecho || i == (CAMINHO.size() - 2)) {
			return CAMINHO.at(i) + (CAMINHO.at(i + 1) - CAMINHO.at(i)) / trecho * metros;
		}
		metros -= trecho;
	}
	return CAMINHO.at(0);
}

// De onde a boiada sai e aonde quer chegar nesta hora, de 0 (curral) a 1 (açude).
Var Gado::rumo(Flu hora) {
	if (hora >= MANHA && hora < MEIO_DO_DIA) {
		return Var::dicio({{"de", 0.0}, {"ate", 1.0}, {"faz", "indo"_t}});
	}
	if (hora >= MEIO_DO_DIA && hora < TARDE) {
		return Var::dicio({{"de", 1.0}, {"ate", 1.0}, {"faz", "bebendo"_t}});
	}
	if (hora >= TARDE && hora < NOITE) {
		return Var::dicio({{"de", 1.0}, {"ate", 0.0}, {"faz", "voltando"_t}});
	}
	return Var::dicio({{"de", 0.0}, {"ate", 0.0}, {"faz", "dormindo"_t}});
}

// "bezerro", "vaca" ou "" se hoje está tudo em paz. O que já foi resolvido não volta no mesmo dia.
Tex Gado::acaso(Var partida) {
	Tex qual = ACASOS.get(partida.at("dia") % 6, ""_t);
	return (qual == ""_t || partida.at("feito_hoje").contem("gado_"_t + qual) ? Var(""_t) : Var(qual));
}

Var Gado::sumidouro(Int dia) {
	return SUMIDOUROS.at(floori_(dia / 6.0) % SUMIDOUROS.size());
}

void Gado::trazer_bezerro(Var partida) {
	partida.at("feito_hoje").append("gado_bezerro"_t);
	partida.chama("aplicar", {Var::dicio({{"dinheiro", PRECO_DO_BEZERRO}, {"honra", 3}, {"fama", 2}})});
	partida.chama("praticar", {"animais"_t, partida.at("PONTOS_POR_USO") * 2});
}

Bol Gado::pode_tratar(Var partida) {
	return partida.at("mala").at("ervas") > 0;
}

// A chance de a vaca sarar: metade para quem não entende de bicho, e 12% a mais por nível.
Int Gado::chance_do_trato(Int animais) {
	return mini_(50 + 12 * (animais - 1), 95);
}

// "erva" gasta uma erva, "tonico" vende garrafa a boi e "nao_sei" é a verdade. O resto se sabe de manhã.
void Gado::tratar_vaca(Tex como, Var partida) {
	partida.at("feito_hoje").append("gado_vaca"_t);
	if (const Var caso_ = como; true) {
		if (caso_ == "erva"_t) {
			partida.at("mala")["ervas"] -= 1;
			partida.at("campo").at("gado")["vaca"] = "erva"_t;
			partida.chama("praticar", {"animais"_t, partida.at("PONTOS_POR_USO")});
		} else if (caso_ == "tonico"_t) {
			partida.at("mala")["garrafas"] -= 1;
			partida.at("campo").at("gado")["vaca"] = "tonico"_t;
			partida.chama("aplicar", {Var::dicio({{"dinheiro", PRECO_DO_TONICO}, {"honra", -6}, {"fama", 0}})});
		} else if (caso_ == "nao_sei"_t) {
			partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 2}, {"fama", 0}})});
		}
	}
}

// O vaqueiro volta para contar. Boi não acredita em remédio: por isso o tônico não cura nenhum.
Var Gado::amanhecer(Var partida, Flu sorte) {
	Tex como = partida.at("campo").at("gado").at("vaca");
	partida.at("campo").at("gado")["vaca"] = ""_t;
	if (como == ""_t) {
		return Var::lista({});
	}
	if (como == "tonico"_t) {
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", -2}, {"fama", -6}})});
		return Var::lista({"vaca_tonico"_t});
	}
	if ((sorte * 100) < chance_do_trato(partida.chama("nivel", {"animais"_t}))) {
		partida.chama("aplicar", {Var::dicio({{"dinheiro", PAGA_DO_TRATO}, {"honra", 5}, {"fama", 4}})});
		return Var::lista({"vaca_sarou"_t});
	}
	return Var::lista({"vaca_piorou"_t});
}

// Pelo que o gado comeu na sua roça: receber as moedas ou perdoar.
void Gado::acertar(Bol perdoa, Var partida) {
	Int deve = partida.at("campo").at("roca").at("deve");
	partida.at("campo").at("roca")["deve"] = 0;
	partida.chama("aplicar", {Var::dicio({{"dinheiro", (perdoa ? Var(0) : Var(deve))}, {"honra", (perdoa ? Var(3) : Var(0))}, {"fama", (perdoa ? Var(1) : Var(0))}})});
}

static const Classe::Registro registro_Gado("gado", {
	{"comprimento", [](const Args& a) -> Var { return Var(Gado::comprimento()); }},
	{"ponto", [](const Args& a) -> Var { return Var(Gado::ponto(a[0])); }},
	{"rumo", [](const Args& a) -> Var { return Var(Gado::rumo(a[0])); }},
	{"acaso", [](const Args& a) -> Var { return Var(Gado::acaso(a[0])); }},
	{"sumidouro", [](const Args& a) -> Var { return Var(Gado::sumidouro(a[0])); }},
	{"trazer_bezerro", [](const Args& a) -> Var { return (Gado::trazer_bezerro(a[0]), Var()); }},
	{"pode_tratar", [](const Args& a) -> Var { return Var(Gado::pode_tratar(a[0])); }},
	{"chance_do_trato", [](const Args& a) -> Var { return Var(Gado::chance_do_trato(a[0])); }},
	{"tratar_vaca", [](const Args& a) -> Var { return (Gado::tratar_vaca(a[0], a[1]), Var()); }},
	{"amanhecer", [](const Args& a) -> Var { return Var(Gado::amanhecer(a[0], a[1])); }},
	{"acertar", [](const Args& a) -> Var { return (Gado::acertar(a[0], a[1]), Var()); }},
}, &Gado::preparar);

}  // namespace doutor
