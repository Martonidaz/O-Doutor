// Escrito por ferramentas/gd_para_cpp.py a partir de regras/posse.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Posse.h"

#include "Jogo/Bichos.h"

namespace doutor {

// De quem é cada animal de montar e cada veículo. Só monta quem é dono ou quem recebeu emprestado.
// O preço, a pechincha e as moedas são da loja: aqui só muda o nome do dono.

// "exige" é o nível de montaria. "preco" zero é o que não se vende. "aluguel" é por um dia.
// "pasto" é onde ele fica enquanto não é do médico.
Var Posse::LISTA;
Var Posse::VEICULOS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Posse::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LISTA = Var::dicio({
		{"alazao", Var::dicio({
			{"nome", "Alazão"_t},
			{"tipo", "cavalo"_t},
			{"dono", "Bento"_t},
			{"exige", 1},
			{"preco", 0},
			{"aluguel", 0},
			{"pasto", Var::vector3(-2.8, 0, 14)}
		})},
		{"canela", Var::dicio({
			{"nome", "Canela"_t},
			{"tipo", "jumento"_t},
			{"dono", "Seu Gerôncio"_t},
			{"exige", 1},
			{"preco", 12},
			{"aluguel", 1},
			{"cor", "8a8078"_t},
			{"pasto", Var::vector3(38.6, 0, -4)}
		})},
		{"sereno", Var::dicio({
			{"nome", "Sereno"_t},
			{"tipo", "jumento"_t},
			{"dono", "Seu Crispim"_t},
			{"exige", 1},
			{"preco", 0},
			{"aluguel", 1},
			{"cor", "6b5a4a"_t},
			{"pasto", Var::vector3(-15, 0, 266)}
		})},
		{"cuia", Var::dicio({
			{"nome", "Cuia"_t},
			{"tipo", "jumento"_t},
			{"dono", "Vó Jandira"_t},
			{"exige", 1},
			{"preco", 0},
			{"aluguel", 1},
			{"cor", "9a8c7c"_t},
			{"pasto", Var::vector3(13.5, 0, 386)}
		})},
		{"mansinha", Var::dicio({
			{"nome", "Mansinha"_t},
			{"tipo", "cavalo"_t},
			{"dono", "Seu Gerôncio"_t},
			{"exige", 1},
			{"preco", 25},
			{"aluguel", 2},
			{"cor", "cbbfae"_t},
			{"pasto", Var::vector3(43, 0, -13)}
		})},
		{"corisco", Var::dicio({
			{"nome", "Corisco"_t},
			{"tipo", "cavalo"_t},
			{"dono", "Seu Gerôncio"_t},
			{"exige", 3},
			{"preco", 40},
			{"aluguel", 4},
			{"rapidez", 1.2},
			{"cor", "231c1a"_t},
			{"pasto", Var::vector3(51.3, 0, -8.4)}
		})},
		{"carro_de_boi", Var::dicio({
			{"nome", "o carro de boi"_t},
			{"tipo", "carro_de_boi"_t},
			{"dono", "Seu Crispim"_t},
			{"exige", 1},
			{"preco", 45},
			{"aluguel", 3},
			{"pasto", Var::vector3(-12.5, 0, 276)}
		})},
		{"jangada", Var::dicio({
			{"nome", "a jangada"_t},
			{"tipo", "jangada"_t},
			{"dono", "Mestre Libânio"_t},
			{"exige", 1},
			{"preco", 35},
			{"aluguel", 2},
			{"pasto", Var::vector3(8, 0, 613.6)}
		})}
	});
	VEICULOS = Var::lista({"carro_de_boi"_t, "jangada"_t});
}

Tex Posse::especie(Tex id) {
	return (VEICULOS.contem(LISTA.at(id).at("tipo")) ? Var("veiculo"_t) : Var("animal"_t));
}

// Quem puxa o carro também come. A jangada só precisa de vento.
Tex Posse::come(Tex id) {
	return Var::dicio({{"carro_de_boi", "boi"_t}, {"jangada", ""_t}}).get(LISTA.at(id).at("tipo"), LISTA.at(id).at("tipo"));
}

Bol Posse::e_seu(Tex id, Var partida) {
	return partida.at("posses").contem(id);
}

Bol Posse::pode_usar(Tex id, Var partida) {
	return e_seu(id, partida) || partida.at("emprestados").contem(id);
}

// Este animal está com a pessoa ou a carga de uma missão.
Bol Posse::levando(Tex id, Var partida) {
	return partida.at("levando").get("animal"_t, ""_t) != ""_t && partida.at("levando").get("id"_t, ""_t) == id;
}

// --- Para a loja: [{id, nome, preco, especie}] --------------------------------
Var Posse::a_venda(Var partida) {
	Var lista = Var::lista({});
	for (Tex id : cada(LISTA)) {
		if (LISTA.at(id).at("preco") > 0 && !e_seu(id, partida)) {
			lista.append(Var::dicio({{"id", id}, {"nome", LISTA.at(id).at("nome")}, {"preco", Int(LISTA.at(id).at("preco"))}, {"especie", especie(id)}}));
		}
	}
	return lista;
}

Var Posse::meus(Var partida) {
	Var lista = Var::lista({});
	for (Tex id : cada(partida.at("posses"))) {
		if (LISTA.at(id).at("preco") > 0 && !levando(id, partida)) {  // o que não se pode vender nem entra na lista
			lista.append(Var::dicio({{"id", id}, {"nome", LISTA.at(id).at("nome")}, {"preco", Int(LISTA.at(id).at("preco"))}, {"especie", especie(id)}}));
		}
	}
	return lista;
}

Bol Posse::comprar(Tex id, Var partida) {
	if (!LISTA.has(id) || LISTA.at(id).at("preco") <= 0 || e_seu(id, partida)) {
		return false;
	}
	partida.at("posses").append(id);
	partida.at("emprestados").erase(id);
	return true;
}

// O Alazão veio com Bento e não se vende. Nem o animal que está carregando alguém.
Bol Posse::vender(Tex id, Var partida) {
	if (!e_seu(id, partida) || LISTA.at(id).at("preco") <= 0 || levando(id, partida)) {
		return false;
	}
	partida.at("posses").erase(id);
	return true;
}

// --- Emprestar ---------------------------------------------------------------
// Quem está com um recado de missão leva de graça. Nos outros dias o dono decide pela conversa.
Bol Posse::missao_espera(Var partida, Var leva) {
	return !partida.at("levando").is_empty() && partida.at("levando").at("animal") == ""_t && leva.contem(partida.at("levando").at("tipo"));
}

// Uma tentativa por dia para cada animal. Devolve se o dono deixou.
Bol Posse::pedir(Tex id, Var partida) {
	if (partida.at("feito_hoje").contem("pediu:"_t + id)) {
		return false;
	}
	partida.at("feito_hoje").append("pediu:"_t + id);
	if (partida.chama("convencer", {LISTA.at(id).at("dono")})) {
		partida.at("emprestados").append(id);
		return true;
	}
	return false;
}

Bol Posse::alugar(Tex id, Var partida) {
	if (partida.at("dinheiro") < LISTA.at(id).at("aluguel") || pode_usar(id, partida)) {
		return false;
	}
	partida["dinheiro"] -= LISTA.at(id).at("aluguel");
	partida.at("emprestados").append(id);
	return true;
}

// De noite o emprestado volta para o dono, e o que é do médico sente fome.
// Quem fica magoado demais foge para o pasto antigo, menos o Alazão.
void Posse::passar_a_noite(Var partida) {
	partida.at("emprestados").clear();
	for (Tex id : cada(partida.at("posses").duplicate())) {
		if (come(id) == ""_t) {
			continue;
		}
		Bichos::passar_a_noite(partida, id, come(id));
		if (Bichos::fome(partida, id) >= Bichos::FRACO && !partida.at("avisos").contem("fome_no_curral"_t)) {
			partida.at("avisos").append("fome_no_curral"_t);
		}
		if (Bichos::amizade(partida, id) <= -45 && LISTA.at(id).at("preco") > 0 && especie(id) == "animal"_t) {
			partida.at("posses").erase(id);
			partida.at("bichos").erase(id);
			partida.at("avisos").append("bicho_fugiu"_t);
		}
	}
	for (Tex nome : cada(partida.at("amigos").duplicate())) {
		Fixo tipo = (nome.begins_with("gato"_t) || Var::lista({"Mimi"_t, "Fumaca"_t}).contem(nome) ? Var("gato"_t) : Var("cachorro"_t));
		Bichos::passar_a_noite(partida, nome, tipo);
		if (Bichos::amizade(partida, nome) < 0) {
			partida.at("amigos").erase(nome);
			partida.at("avisos").append("amigo_se_foi"_t);
		}
	}
}

static const Classe::Registro registro_Posse("posse", {
	{"especie", [](const Args& a) -> Var { return Var(Posse::especie(a[0])); }},
	{"come", [](const Args& a) -> Var { return Var(Posse::come(a[0])); }},
	{"e_seu", [](const Args& a) -> Var { return Var(Posse::e_seu(a[0], a[1])); }},
	{"pode_usar", [](const Args& a) -> Var { return Var(Posse::pode_usar(a[0], a[1])); }},
	{"levando", [](const Args& a) -> Var { return Var(Posse::levando(a[0], a[1])); }},
	{"a_venda", [](const Args& a) -> Var { return Var(Posse::a_venda(a[0])); }},
	{"meus", [](const Args& a) -> Var { return Var(Posse::meus(a[0])); }},
	{"comprar", [](const Args& a) -> Var { return Var(Posse::comprar(a[0], a[1])); }},
	{"vender", [](const Args& a) -> Var { return Var(Posse::vender(a[0], a[1])); }},
	{"missao_espera", [](const Args& a) -> Var { return Var(Posse::missao_espera(a[0], a[1])); }},
	{"pedir", [](const Args& a) -> Var { return Var(Posse::pedir(a[0], a[1])); }},
	{"alugar", [](const Args& a) -> Var { return Var(Posse::alugar(a[0], a[1])); }},
	{"passar_a_noite", [](const Args& a) -> Var { return (Posse::passar_a_noite(a[0]), Var()); }},
}, &Posse::preparar);

}  // namespace doutor
