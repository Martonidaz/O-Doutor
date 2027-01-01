// Escrito por ferramentas/gd_para_cpp.py a partir de regras/receitas.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Receitas.h"


namespace doutor {

// As receitas que o jogador inventa na bancada: o que cada ingrediente faz e o que sai da mistura.
// Tudo aqui é faz de conta. Não há dose, preparo nem planta tóxica com nome de uso: não serve de remédio.

Var Receitas::NO_CADERNO;
// quantas receitas cabem no caderno
Var Receitas::ALEM_DA_BASE;
// quantos ingredientes entram depois da base
Var Receitas::TAMANHO_DO_NOME;
// letras: o que cabe num rótulo e num botão
Var Receitas::FORCA;
// quantos pontos a mistura precisa juntar para valer como remédio
Var Receitas::PRECO_BASE;
Var Receitas::VENENO;
// "moedas" e "ervas" são o custo. "pontos" diz para que remédio a coisa puxa. "aspecto" é o quanto ela
// faz a garrafa parecer coisa de doutor: só mexe no preço de quem vende promessa.
Var Receitas::INGREDIENTES;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Receitas::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	NO_CADERNO = 6;
	ALEM_DA_BASE = 2;
	TAMANHO_DO_NOME = 28;
	FORCA = 3;
	PRECO_BASE = 8;
	VENENO = "veneno"_t;
	INGREDIENTES = Var::dicio({
		{"agua", Var::dicio({{"base", true}, {"moedas", 0}, {"pontos", Var::dicio({{"soro", 1}})}, {"aspecto", 0}})},
		{"cachaca", Var::dicio({{"base", true}, {"moedas", 1}, {"pontos", Var::dicio({{"soro", -1}})}, {"aspecto", 1}})},
		{"sal", Var::dicio({{"moedas", 1}, {"pontos", Var::dicio({{"soro", 1}})}, {"aspecto", 0}})},
		{"rapadura", Var::dicio({{"moedas", 1}, {"pontos", Var::dicio({{"soro", 1}, {"xarope", 1}})}, {"aspecto", 1}})},
		{"mel", Var::dicio({{"moedas", 2}, {"pontos", Var::dicio({{"xarope", 1}})}, {"aspecto", 1}})},
		{"limao", Var::dicio({{"moedas", 1}, {"pontos", Var::dicio({{"limao", 3}})}, {"aspecto", 0}})},
		{"quina", Var::dicio({{"moedas", 3}, {"pontos", Var::dicio({{"quinino", 3}})}, {"aspecto", 1}})},
		{"erva", Var::dicio({{"moedas", 0}, {"ervas", 1}, {"pontos", Var::dicio({{"xarope", 2}})}, {"aspecto", 2}})},
		{"aroeira", Var::dicio({{"moedas", 1}, {"planta", true}, {"pontos", Var::dicio({})}, {"aspecto", 2}})},
		{"cumaru", Var::dicio({{"moedas", 1}, {"planta", true}, {"pontos", Var::dicio({{"xarope", 2}})}, {"aspecto", 2}})},
		{"mamona", Var::dicio({{"moedas", 1}, {"planta", true}, {"veneno", true}, {"pontos", Var::dicio({})}, {"aspecto", 1}})},
		{"trombeta", Var::dicio({{"moedas", 1}, {"planta", true}, {"veneno", true}, {"pontos", Var::dicio({})}, {"aspecto", 1}})}
	});
}

// As de baixo só aparecem para quem já achou a planta no sertão.
Var Receitas::nova(Tex nome, Var ingredientes) {
	return Var::dicio({{"nome", nome}, {"ingredientes", ingredientes.duplicate()}, {"garrafas", 0}, {"usos", 0}, {"melhoras", 0}, {"sabida", false}});
}

// Uma base e pelo menos mais uma coisa, sem repetir.
Bol Receitas::vale(Var ingredientes) {
	Fixo bases = ingredientes.filter(funcao([](Var a0) -> Var { return e_base(a0); })).size();
	return bases == 1 && ingredientes.size() >= 2 && ingredientes.size() <= (1 + ALEM_DA_BASE);
}

Bol Receitas::e_base(Tex id) {
	return INGREDIENTES.at(id).get("base"_t, false);
}

// Marca ou desmarca um ingrediente. A base nova toma o lugar da antiga; o resto só entra se couber.
Var Receitas::mexer(Var ingredientes, Tex id) {
	Fixo lista = ingredientes.duplicate();
	if (lista.contem(id)) {
		lista.erase(id);
	} else if (e_base(id)) {
		lista = lista.filter(funcao([=](Tex outro) -> Var { return !e_base(outro); }));
		lista.push_front(id);
	} else if (lista.filter(funcao([=](Tex outro) -> Var { return !e_base(outro); })).size() < ALEM_DA_BASE) {
		lista.append(id);
	}
	return lista;
}

Var Receitas::custo(Var ingredientes) {
	Fixo total = Var::dicio({{"moedas", 0}, {"ervas", 0}});
	for (Tex id : cada(ingredientes)) {
		total["moedas"] += INGREDIENTES.at(id).at("moedas");
		total["ervas"] += INGREDIENTES.at(id).get("ervas"_t, 0);
	}
	return total;
}

// Soma os pontos de cada remédio. Devolve o remédio, "veneno" ou "" (não serve para nada).
Tex Receitas::efeito(Var ingredientes) {
	Fixo soma = Var::dicio({});
	for (Tex id : cada(ingredientes)) {
		if (INGREDIENTES.at(id).get("veneno"_t, false)) {
			return VENENO;
		}
		for (Tex remedio : cada(INGREDIENTES.at(id).at("pontos"))) {
			soma[remedio] = soma.get(remedio, 0) + INGREDIENTES.at(id).at("pontos").at(remedio);
		}
	}
	Fixo fortes = soma.keys().filter(funcao([=](Tex remedio) -> Var { return soma.at(remedio) >= FORCA; }));
	if (fortes.size() == 1) {
		return fortes.at(0);
	}
	// Sem força, ou com duas forças que se atrapalham. Água ao menos mata a sede, e resfriado passa sozinho.
	return (fortes.is_empty() && ingredientes.contem("agua"_t) ? Var("repouso"_t) : Var(""_t));
}

Int Receitas::preco(Var ingredientes) {
	Fixo aspecto = 0;
	for (Tex id : cada(ingredientes)) {
		aspecto += INGREDIENTES.at(id).at("aspecto");
	}
	return PRECO_BASE + 2 * aspecto;
}

// Tira espaços das pontas e corta o que não cabe. Nome igual ao de outra receita ganha um número.
Tex Receitas::acertar_nome(Tex nome, Var usados) {
	Fixo limpo = nome.replace("\n"_t, " "_t).strip_edges().left(TAMANHO_DO_NOME).strip_edges();
	if (limpo == ""_t || !usados.contem(limpo)) {
		return limpo;
	}
	Fixo n = 2;
	while (usados.contem("%s nº %d"_t % Var::lista({limpo, n}))) {
		n += 1;
	}
	return "%s nº %d"_t % Var::lista({limpo, n});
}

static const Classe::Registro registro_Receitas("receitas", {
	{"nova", [](const Args& a) -> Var { return Var(Receitas::nova(a[0], a[1])); }},
	{"vale", [](const Args& a) -> Var { return Var(Receitas::vale(a[0])); }},
	{"e_base", [](const Args& a) -> Var { return Var(Receitas::e_base(a[0])); }},
	{"mexer", [](const Args& a) -> Var { return Var(Receitas::mexer(a[0], a[1])); }},
	{"custo", [](const Args& a) -> Var { return Var(Receitas::custo(a[0])); }},
	{"efeito", [](const Args& a) -> Var { return Var(Receitas::efeito(a[0])); }},
	{"preco", [](const Args& a) -> Var { return Var(Receitas::preco(a[0])); }},
	{"acertar_nome", [](const Args& a) -> Var { return Var(Receitas::acertar_nome(a[0], a[1])); }},
}, &Receitas::preparar);

}  // namespace doutor
