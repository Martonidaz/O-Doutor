// Escrito por ferramentas/gd_para_cpp.py a partir de regras/roca.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Roca.h"

#include "Jogo/Oficio.h"

namespace doutor {

// A roça do doutor: o que se planta, quanto demora, o que a seca mata e quem traz cada semente.
// Aqui só há contas. O que fica guardado está em Partida.campo.roca, e o desenho, em vila/roca.gd.
// 
// Para criar uma planta: uma linha em PLANTAS, uma em QUEM_TRAZ, os textos em textos/campo.json e o desenho em vila/lavoura.gd.

Var Roca::CANTEIROS;
Var Roca::SEDE;
// dias sem água, seguidos, que matam uma planta comum
Var Roca::NO_SECO;
// quanto a planta rústica cresce num dia sem água
Var Roca::CABACA;
// regas que cabem numa viagem até o açude
Var Roca::SEMENTES;
// quantas vêm de presente quando a planta chega
Var Roca::DE_VOLTA;
// cada colheita guarda semente para dois canteiros: o plantado e mais um
Var Roca::PRECO_DA_CERCA;
Var Roca::CHANCE_DO_GADO;
// por noite, sem cerca e com alguma coisa madura
Var Roca::DIVIDA_DO_GADO;
// moedas que o vaqueiro oferece pelo estrago
Var Roca::CESTA;
// quantas comidas enchem uma cesta
Var Roca::CESTA_DADA;
// uma vez por dia
// "dias" é quantos dias com água ela pede, "vira" é o que entra na despensa (ou na mala, se for erva)
// e "rende" é quanto. As rústicas aguentam a seca: crescem devagar em vez de morrer.
Var Roca::PLANTAS;
Var Roca::NO_COMECO;
// O que libera cada semente. Basta uma condição: "marca" é uma cena vivida, "nivel" é o de plantas,
// "amigo" é alguém que chegou a esse degrau de regras/convivio.gd e "cidades" é quantas estão abertas.
Var Roca::QUEM_TRAZ;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Roca::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	CANTEIROS = 8;
	SEDE = 3;
	NO_SECO = 0.5;
	CABACA = 4;
	SEMENTES = 4;
	DE_VOLTA = 2;
	PRECO_DA_CERCA = 25;
	CHANCE_DO_GADO = 0.3;
	DIVIDA_DO_GADO = 6;
	CESTA = 3;
	CESTA_DADA = Var::dicio({{"honra", 4}, {"fama", 1}});
	PLANTAS = Var::dicio({
		{"feijao", Var::dicio({{"dias", 3}, {"rustica", false}, {"vira", "feijao"_t}, {"rende", 3}})},
		{"milho", Var::dicio({{"dias", 4}, {"rustica", false}, {"vira", "milho"_t}, {"rende", 4}})},
		{"mandioca", Var::dicio({{"dias", 5}, {"rustica", true}, {"vira", "mandioca"_t}, {"rende", 4}})},
		{"jerimum", Var::dicio({{"dias", 4}, {"rustica", false}, {"vira", "jerimum"_t}, {"rende", 3}})},
		{"mastruz", Var::dicio({{"dias", 3}, {"rustica", false}, {"vira", "ervas"_t}, {"rende", 3}})},
		{"capim_santo", Var::dicio({{"dias", 3}, {"rustica", false}, {"vira", "ervas"_t}, {"rende", 3}})},
		{"babosa", Var::dicio({{"dias", 5}, {"rustica", true}, {"vira", "ervas"_t}, {"rende", 4}})},
		{"gergelim", Var::dicio({{"dias", 4}, {"rustica", true}, {"vira", "gergelim"_t}, {"rende", 3}})},
		{"melancia", Var::dicio({{"dias", 4}, {"rustica", false}, {"vira", "fruta"_t}, {"rende", 4}})},
		{"cana", Var::dicio({{"dias", 6}, {"rustica", false}, {"vira", "acucar"_t}, {"rende", 5}})},
		{"algodao", Var::dicio({{"dias", 6}, {"rustica", true}, {"vira", "algodao"_t}, {"rende", 4}})}
	});
	NO_COMECO = Var::lista({"feijao"_t, "milho"_t, "mandioca"_t});
	QUEM_TRAZ = Var::dicio({
		{"jerimum", Var::dicio({{"marca", "cena_retirantes"_t}})},
		{"mastruz", Var::dicio({{"amigo", Var::lista({"Zefa"_t, "amigo"_t})}, {"marca", "cena_meninos"_t}})},
		{"capim_santo", Var::dicio({{"nivel", 2}})},
		{"babosa", Var::dicio({{"nivel", 3}, {"marca", "cena_bexiga"_t}})},
		{"gergelim", Var::dicio({{"marca", "cena_damiao"_t}})},
		{"melancia", Var::dicio({{"marca", "cena_chuva_potes"_t}})},
		{"cana", Var::dicio({{"cidades", 2}})},
		{"algodao", Var::dicio({{"cidades", 3}})}
	});
}

Var Roca::nova() {
	Var canteiros = Var::lista({});
	for (Var i : cada(CANTEIROS)) {
		canteiros.append(vazio());
	}
	Fixo sementes = Var::dicio({});
	for (Var planta : cada(NO_COMECO)) {
		sementes[planta] = SEMENTES;
	}
	return Var::dicio({{"canteiros", canteiros}, {"sementes", sementes}, {"cerca", false}, {"deve", 0}});
}

Var Roca::vazio() {
	return Var::dicio({{"planta", ""_t}, {"cresceu", 0.0}, {"regado", false}, {"seco", 0}});
}

// Um número de 0 a 1 que depende só do dia e do "sal". O mesmo dia dá sempre o mesmo número:
// fechar e abrir o jogo não muda a sorte, e os outros sorteios da partida continuam como eram.
Flu Roca::sorte(Int dia, Int sal) {
	Fixo dado = novo<Dado>();
	dado["seed"] = hash_(Var::lista({dia, sal}));
	return dado.chama("randf", {});
}

// --- Plantar, regar e colher -------------------------------------------------
Bol Roca::semear(Var roca, Int onde, Tex planta, Bol chove) {
	if (roca.at("canteiros").at(onde).at("planta") != ""_t || Int(roca.at("sementes").get(planta, 0)) <= 0) {
		return false;
	}
	roca.at("sementes")[planta] -= 1;
	roca.at("canteiros")[onde] = Var::dicio({{"planta", planta}, {"cresceu", 0.0}, {"regado", chove}, {"seco", 0}});
	return true;
}

// De 0 (acabou de plantar) a 1 (madura).
Flu Roca::tamanho(Var canteiro) {
	return (canteiro.at("planta") == ""_t ? Var(0.0) : Var(minf_(canteiro.at("cresceu") / PLANTAS.at(canteiro.at("planta")).at("dias"), 1.0)));
}

Bol Roca::madura(Var canteiro) {
	return canteiro.at("planta") != ""_t && tamanho(canteiro) >= 1.0;
}

Bol Roca::quer_agua(Var canteiro) {
	return canteiro.at("planta") != ""_t && !canteiro.at("regado") && !madura(canteiro);
}

// Quantos dias faltam se não faltar água. Arredonda para cima: meio dia ainda é uma noite de espera.
Int Roca::faltam(Var canteiro) {
	return ceili_(PLANTAS.at(canteiro.at("planta")).at("dias") - canteiro.at("cresceu"));
}

// Quem estudou plantas perde menos na colheita: uma unidade a mais no nível 3 e outra no 5.
Int Roca::rende(Tex planta, Int nivel) {
	return PLANTAS.at(planta).at("rende") + floori_(Var(nivel - 1) / 2.0);
}

// Devolve {"coisa", "quanto"}, ou vazio se ainda não é hora.
Var Roca::colher(Var partida, Int onde) {
	Var roca = partida.at("campo").at("roca");
	Var canteiro = roca.at("canteiros").at(onde);
	if (!madura(canteiro)) {
		return Var::dicio({});
	}
	Tex planta = canteiro.at("planta");
	Fixo quanto = rende(planta, partida.chama("nivel", {"plantas"_t}));
	Oficio::por(PLANTAS.at(planta).at("vira"), quanto, partida);
	roca.at("sementes")[planta] = Int(roca.at("sementes").get(planta, 0)) + DE_VOLTA;
	roca.at("canteiros")[onde] = vazio();
	partida.chama("praticar", {"plantas"_t, partida.at("PONTOS_POR_USO")});
	return Var::dicio({{"coisa", PLANTAS.at(planta).at("vira")}, {"quanto", quanto}});
}

// --- A noite -----------------------------------------------------------------
// Uma noite na vida de um canteiro. Devolve "" ou "morreu".
Tex Roca::anoitecer(Var canteiro) {
	if (canteiro.at("planta") == ""_t) {
		return ""_t;
	}
	Var regra = PLANTAS.at(canteiro.at("planta"));
	if (canteiro.at("regado")) {
		canteiro["cresceu"] = minf_(canteiro.at("cresceu") + 1.0, regra.at("dias"));
		canteiro["seco"] = 0;
	} else if (!madura(canteiro)) {
		canteiro["seco"] += 1;
		if (regra.at("rustica")) {
			canteiro["cresceu"] = minf_(canteiro.at("cresceu") + NO_SECO, regra.at("dias"));
		} else if (canteiro.at("seco") >= SEDE) {
			canteiro.merge(vazio(), true);
			return "morreu"_t;
		}
	}
	return ""_t;
}

// Roda em Partida.dormir(), com o dia já virado. Os avisos são chaves de textos/campo.json.
Var Roca::amanhecer(Var partida) {
	Var roca = partida.at("campo").at("roca");
	Var avisos = Var::lista({});
	Fixo mortas = 0;
	Var estavam_verdes = roca.at("canteiros").filter(funcao([=](Var um) -> Var { return !madura(um); }));
	for (Var canteiro : cada(roca.at("canteiros"))) {
		mortas += Int(anoitecer(canteiro) == "morreu"_t);
		canteiro["regado"] = canteiro.at("planta") != ""_t && partida.chama("chove", {});  // se amanhece chovendo, hoje ninguém rega
	}
	if (mortas > 0) {
		avisos.append("roca_secou"_t);
	}
	if (comeram(partida)) {
		avisos.append("roca_gado"_t);
	}
	if (estavam_verdes.any(funcao([](Var a0) -> Var { return madura(a0); }))) {
		avisos.append("roca_madura"_t);
	}
	avisos.append_array(liberar(partida));
	repor(roca);
	return avisos;
}

// No sertão de 1878 quem se cercava era a roça, e o gado andava solto. Sem cerca, um dia ele acha a sua.
Bol Roca::comeram(Var partida) {
	Var roca = partida.at("campo").at("roca");
	if (roca.at("cerca") || sorte(partida.at("dia"), 1) >= CHANCE_DO_GADO) {
		return false;
	}
	for (Var canteiro : cada(roca.at("canteiros"))) {
		if (madura(canteiro)) {
			canteiro.merge(vazio(), true);
			roca["deve"] += DIVIDA_DO_GADO;
			return true;
		}
	}
	return false;
}

// Ninguém fica sem semente: um vizinho sempre guardou um punhado da que você perdeu.
void Roca::repor(Var roca) {
	for (Tex planta : cada(roca.at("sementes"))) {
		if (roca.at("sementes").at(planta) <= 0 && !roca.at("canteiros").any(funcao([=](Var um) -> Var { return um.at("planta") == planta; }))) {
			roca.at("sementes")[planta] = 1;
		}
	}
}

// --- Sementes ----------------------------------------------------------------
Bol Roca::chegou(Tex planta, Var partida) {
	Var pede = QUEM_TRAZ.get(planta, Var::dicio({}));
	return pede.is_empty() || (pede.has("marca"_t) && partida.at("marcas").contem(pede.at("marca"))) || (pede.has("nivel"_t) && EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, partida.chama("nivel", {"plantas"_t}), pede.at("nivel")}.valor()) || (pede.has("cidades"_t) && partida.at("cidades_abertas") >= pede.at("cidades")) || (pede.has("amigo"_t) && partida.chama("tem_afinidade", {pede.at("amigo").at(0), pede.at("amigo").at(1)}));
}

// Uma semente nova por manhã, para cada chegada ter a sua notícia.
Var Roca::liberar(Var partida) {
	for (Tex planta : cada(PLANTAS)) {
		if (!partida.at("campo").at("roca").at("sementes").has(planta) && chegou(planta, partida)) {
			partida.at("campo").at("roca").at("sementes")[planta] = SEMENTES;
			return Var::lista({"semente_"_t + planta});
		}
	}
	return Var::lista({});
}

// --- Cerca e cesta -----------------------------------------------------------
Bol Roca::cercar(Var partida) {
	if (partida.at("campo").at("roca").at("cerca") || partida.at("dinheiro") < PRECO_DA_CERCA) {
		return false;
	}
	partida["dinheiro"] -= PRECO_DA_CERCA;
	partida.at("campo").at("roca")["cerca"] = true;
	return true;
}

Int Roca::comidas(Var partida) {
	Fixo tudo = 0;
	for (Tex coisa : cada(Oficio::COLHEITAS)) {
		if (Oficio::COLHEITAS.at(coisa).has("efeito"_t)) {
			tudo += Oficio::quanto_tem(coisa, partida);
		}
	}
	return tudo;
}

Bol Roca::pode_dar_cesta(Var partida) {
	return comidas(partida) >= CESTA && !partida.at("feito_hoje").contem("deu_cesta"_t);
}

// Tira sempre da comida que há mais, uma por uma: a cesta sai variada e nada acaba de repente.
Bol Roca::dar_cesta(Var partida) {
	if (!pode_dar_cesta(partida)) {
		return false;
	}
	for (Var i : cada(CESTA)) {
		Fixo maior = ""_t;
		for (Tex coisa : cada(Oficio::COLHEITAS)) {
			if (Oficio::COLHEITAS.at(coisa).has("efeito"_t) && (maior == ""_t || Oficio::quanto_tem(coisa, partida) > Oficio::quanto_tem(maior, partida))) {
				maior = coisa;
			}
		}
		Oficio::por(maior, -1, partida);
	}
	partida.at("feito_hoje").append("deu_cesta"_t);
	partida.chama("sentir_compra", {CESTA_DADA});
	return true;
}

static const Classe::Registro registro_Roca("roca", {
	{"nova", [](const Args& a) -> Var { return Var(Roca::nova()); }},
	{"vazio", [](const Args& a) -> Var { return Var(Roca::vazio()); }},
	{"sorte", [](const Args& a) -> Var { return Var(Roca::sorte(a[0], a[1])); }},
	{"semear", [](const Args& a) -> Var { return Var(Roca::semear(a[0], a[1], a[2], a[3])); }},
	{"tamanho", [](const Args& a) -> Var { return Var(Roca::tamanho(a[0])); }},
	{"madura", [](const Args& a) -> Var { return Var(Roca::madura(a[0])); }},
	{"quer_agua", [](const Args& a) -> Var { return Var(Roca::quer_agua(a[0])); }},
	{"faltam", [](const Args& a) -> Var { return Var(Roca::faltam(a[0])); }},
	{"rende", [](const Args& a) -> Var { return Var(Roca::rende(a[0], a[1])); }},
	{"colher", [](const Args& a) -> Var { return Var(Roca::colher(a[0], a[1])); }},
	{"anoitecer", [](const Args& a) -> Var { return Var(Roca::anoitecer(a[0])); }},
	{"amanhecer", [](const Args& a) -> Var { return Var(Roca::amanhecer(a[0])); }},
	{"comeram", [](const Args& a) -> Var { return Var(Roca::comeram(a[0])); }},
	{"repor", [](const Args& a) -> Var { return (Roca::repor(a[0]), Var()); }},
	{"chegou", [](const Args& a) -> Var { return Var(Roca::chegou(a[0], a[1])); }},
	{"liberar", [](const Args& a) -> Var { return Var(Roca::liberar(a[0])); }},
	{"cercar", [](const Args& a) -> Var { return Var(Roca::cercar(a[0])); }},
	{"comidas", [](const Args& a) -> Var { return Var(Roca::comidas(a[0])); }},
	{"pode_dar_cesta", [](const Args& a) -> Var { return Var(Roca::pode_dar_cesta(a[0])); }},
	{"dar_cesta", [](const Args& a) -> Var { return Var(Roca::dar_cesta(a[0])); }},
}, &Roca::preparar);

}  // namespace doutor
