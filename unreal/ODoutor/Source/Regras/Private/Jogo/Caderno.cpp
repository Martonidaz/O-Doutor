// Escrito por ferramentas/gd_para_cpp.py a partir de vila/caderno.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Caderno.h"

#include "Jogo/Receitas.h"

namespace doutor {

// As telas da receita inventada: escolher os ingredientes, dar nome, guardar no caderno e preparar.
// As contas ficam em regras/receitas.gd e regras/partida.gd. As frases, em textos/receitas.json.


// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Caderno::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
}

void Caderno::comecar(Var dona) {
	vila = dona;
	textos = JSON::parse_string(FileAccess::get_file_as_string("res://textos/receitas.json"_t));
}

// O que a bancada mostra a mais, depois dos três preparos de sempre.
Var Caderno::opcoes_da_bancada() {
	return Var::lista({Var::dicio({{"texto", textos.at("bancada").at("criar")}, {"ativa", do_jogo("Partida").at("receitas").size() < Receitas::NO_CADERNO}, {"acao", funcao([=, this]() {
		escolhidos = Var::lista({});
		criar();
	})}}), Var::dicio({{"texto", textos.at("bancada").at("caderno").format(Var::dicio({{"quantas", do_jogo("Partida").at("receitas").size()}, {"cabem", Receitas::NO_CADERNO}}))}, {"acao", funcao([this]() { abrir(); })}})});
}

// --- Inventar ----------------------------------------------------------------
void Caderno::criar(Int foco) {
	Var frases = textos.at("criar");
	Var opcoes = Var::lista({});
	Fixo ids = do_jogo("Partida").chama("ingredientes_a_mao", {});
	for (Var i : cada(ids.size())) {
		Fixo nome = nome_do(ids.at(i));
		opcoes.append(Var::dicio({{"texto", (escolhidos.contem(ids.at(i)) ? Var(frases.at("marcado").format(Var::dicio({{"nome", nome}}))) : Var(nome))}, {"ativa", escolhidos.contem(ids.at(i)) || EmOrdem{[&](const Var& o1, const Var& o2) { return o1 != o2; }, Receitas::mexer(escolhidos, ids.at(i)), escolhidos}.valor()}, {"acao", funcao([=, this]() {
			escolhidos = Receitas::mexer(escolhidos, ids.at(i));
			criar(i);
		})}}));
	}
	opcoes.append(Var::dicio({{"texto", frases.at("misturar")}, {"ativa", do_jogo("Partida").chama("pode_misturar", {escolhidos})}, {"acao", funcao([this]() { dar_nome(); })}}));
	opcoes.append(Var::dicio({{"texto", frases.at("voltar")}, {"acao", vila.at("abrir_bancada")}}));
	Var linhas = (escolhidos ? Var(escolhidos.map(funcao([this](Var a0) -> Var { return dica_do(a0); }))) : Var(Var::lista({frases.at("vazio")})));
	Fixo custo = Receitas::custo(escolhidos);
	linhas.append(frases.at("custo").format(Var::dicio({{"custo", gasto(custo.at("moedas"), custo.at("ervas"))}, {"rende", quantos(do_jogo("Partida").chama("rendimento", {}), "garrafa"_t)}, {"tem", gasto(do_jogo("Partida").at("dinheiro"), do_jogo("Partida").at("mala").at("ervas"))}})));
	vila.at("painel").chama("mostrar", {frases.at("titulo"), "\n"_t.join(linhas), opcoes, 2, foco});
}

void Caderno::dar_nome() {
	Var frases = textos.at("nome");
	Var opcoes = Var::lista({Var::dicio({{"texto", frases.at("guardar")}, {"acao", funcao([this]() { guardar(); })}}), Var::dicio({{"texto", frases.at("outro")}, {"acao", funcao([=, this]() {
		sugestao += 1;
		dar_nome();
	})}}), Var::dicio({{"texto", frases.at("voltar")}, {"acao", Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 0 ? (criar(), Var()) : (criar(a[0]), Var()); })}})});
	vila.at("painel").chama("mostrar", {frases.at("titulo"), frases.at("texto").format(Var::dicio({{"ingredientes", lista(escolhidos)}})), opcoes});
	vila.at("painel").chama("pedir_nome", {textos.at("sugestoes").at(sugestao % textos.at("sugestoes").size()), Receitas::TAMANHO_DO_NOME, funcao([this]() { guardar(); })});
	if (do_jogo("Controle").at("ligado")) {
		vila.at("painel").chama("ajudar", {do_jogo("Controle").chama("no_aparelho", {"Para escrever outro nome, suba até ele e aperte A."_t})});
	}
}

void Caderno::guardar() {
	Fixo receita = do_jogo("Partida").chama("criar_receita", {vila.at("painel").chama("nome_escrito", {}), escolhidos});
	if (receita.is_empty()) {
		return;  // sem nome não há rótulo: a tela continua aberta
	}
	sugestao += 1;
	preparar(receita);
}

void Caderno::preparar(Var receita) {
	vila.chama("misturar_na_mesa", {Receitas::custo(receita.at("ingredientes")).at("ervas") > 0});
	do_jogo("Partida").chama("preparar_receita", {receita});
	vila.chama("arrumar_prateleira", {});
	ver(receita);
}

// --- O caderno ---------------------------------------------------------------
void Caderno::abrir() {
	Var frases = textos.at("caderno");
	Var opcoes = Var::lista({});
	for (Var receita : cada(do_jogo("Partida").at("receitas"))) {
		opcoes.append(Var::dicio({{"texto", com_nome(frases.at("linha").format(Var::dicio({{"garrafas", receita.at("garrafas")}})), receita)}, {"acao", Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 1 ? (ver(a[0]), Var()) : (ver(a[0], a[1]), Var()); }).bind(receita)}}));
	}
	opcoes.append(Var::dicio({{"texto", frases.at("voltar")}, {"acao", vila.at("abrir_bancada")}}));
	vila.at("painel").chama("mostrar", {frases.at("titulo"), (do_jogo("Partida").at("receitas") ? Var(frases.at("texto")) : Var(frases.at("vazio"))), opcoes});
}

void Caderno::ver(Var receita, Bol certeza) {
	Var frases = textos.at("receita");
	Fixo custo = Receitas::custo(receita.at("ingredientes"));
	Var opcoes = Var::lista({Var::dicio({{"texto", frases.at("preparar").format(Var::dicio({{"rende", quantos(do_jogo("Partida").chama("rendimento", {}), "garrafa"_t)}, {"custo", gasto(custo.at("moedas"), custo.at("ervas"))}}))}, {"ativa", do_jogo("Partida").chama("pode_misturar", {receita.at("ingredientes")})}, {"acao", funcao([this](Var a0) { preparar(a0); }).bind(receita)}}), Var::dicio({{"texto", frases.at("voltar")}, {"acao", funcao([this]() { abrir(); })}}), Var::dicio({{"texto", (certeza ? Var(frases.at("certeza")) : Var(frases.at("riscar")))}, {"acao", (certeza ? Var(funcao([this](Var a0) { riscar(a0); }).bind(receita)) : Var(Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 1 ? (ver(a[0]), Var()) : (ver(a[0], a[1]), Var()); }).bind(receita, true)))}})});
	Var linhas = Var::lista({frases.at("leva").format(Var::dicio({{"ingredientes", lista(receita.at("ingredientes"))}})), textos.at("efeitos").at(efeito_conhecido(receita)), (receita.at("usos") > 0 ? Var(frases.at("usos")) : Var(frases.at("sem_uso"))).format(receita), frases.at("contas").format(Var::dicio({{"garrafas", quantos(receita.at("garrafas"), "garrafa"_t)}, {"preco", do_jogo("Partida").chama("preco_da_receita", {receita})}}))});
	vila.at("painel").chama("mostrar", {receita.at("nome"), "\n\n"_t.join(linhas), opcoes, 1, (certeza ? Var(1) : Var(0))});
}

void Caderno::riscar(Var receita) {
	do_jogo("Partida").at("receitas").erase(receita);
	vila.chama("arrumar_prateleira", {});
	abrir();
}

// --- Palavras ----------------------------------------------------------------
Tex Caderno::efeito_conhecido(Var receita) {
	if (!do_jogo("Partida").chama("conhece", {receita})) {
		return "duvida"_t;
	}
	Fixo efeito = Receitas::efeito(receita.at("ingredientes"));
	return (efeito ? Var(efeito) : Var("nada"_t));
}

// Quem não estudou plantas chama as do sertão pelo que vê, e não pelo nome.
Bol Caderno::desconhece(Tex id) {
	return textos.at("ingredientes").at(id).has("duvida"_t) && do_jogo("Partida").chama("nivel", {"plantas"_t}) < 2;
}

Tex Caderno::nome_do(Tex id) {
	return textos.at("ingredientes").at(id).at((desconhece(id) ? Var("duvida"_t) : Var("nome"_t)));
}

Tex Caderno::dica_do(Tex id) {
	return (desconhece(id) ? Var(textos.at("dica_da_duvida")) : Var(textos.at("ingredientes").at(id).at("dica")));
}

Tex Caderno::lista(Var ids) {
	return ", "_t.join(ids.map(funcao([this](Var a0) -> Var { return nome_do(a0); }))).to_lower();
}

Tex Caderno::quantos(Int n, Tex coisa) {
	return "%d %s"_t % Var::lista({n, (n == 1 ? Var(coisa) : Var(coisa + "s"_t))});
}

Tex Caderno::gasto(Int moedas, Int ervas) {
	return quantos(moedas, "moeda"_t) + " e "_t + quantos(ervas, "erva"_t);
}

// O nome é do jogador e pode ter chaves: entra por último, para não ser lido como parte do modelo.
Tex Caderno::com_nome(Tex frase, Var receita) {
	return frase.replace("{nome}"_t, receita.at("nome"));
}

static const Classe::Registro registro_Caderno("caderno", {
	{"quantos", [](const Args& a) -> Var { return Var(Caderno::quantos(a[0], a[1])); }},
	{"gasto", [](const Args& a) -> Var { return Var(Caderno::gasto(a[0], a[1])); }},
	{"com_nome", [](const Args& a) -> Var { return Var(Caderno::com_nome(a[0], a[1])); }},
	{"new", [](const Args&) -> Var { return novo<Caderno>(); }},
}, &Caderno::preparar);

Caderno::Caderno() {
	preparar();
}

static const Campos<Caderno>& campos_Caderno() {
	static const Campos<Caderno> tabela = {
		{"vila", campo<&Caderno::vila>()},
		{"textos", campo<&Caderno::textos>()},
		{"escolhidos", campo<&Caderno::escolhidos>()},
		{"sugestao", campo<&Caderno::sugestao>()},
		{"Receitas", {[](const Caderno&) -> Var { return Classe::de("receitas"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Caderno>& metodos_Caderno() {
	static const Metodos<Caderno> tabela = {
		{"comecar", [](Caderno& e, const Args& a) -> Var { return (e.comecar(a[0]), Var()); }},
		{"opcoes_da_bancada", [](Caderno& e, const Args& a) -> Var { return Var(e.opcoes_da_bancada()); }},
		{"criar", [](Caderno& e, const Args& a) -> Var { return a.size() <= 0 ? (e.criar(), Var()) : (e.criar(a[0]), Var()); }},
		{"dar_nome", [](Caderno& e, const Args& a) -> Var { return (e.dar_nome(), Var()); }},
		{"guardar", [](Caderno& e, const Args& a) -> Var { return (e.guardar(), Var()); }},
		{"preparar", [](Caderno& e, const Args& a) -> Var { return (e.preparar(a[0]), Var()); }},
		{"abrir", [](Caderno& e, const Args& a) -> Var { return (e.abrir(), Var()); }},
		{"ver", [](Caderno& e, const Args& a) -> Var { return a.size() <= 1 ? (e.ver(a[0]), Var()) : (e.ver(a[0], a[1]), Var()); }},
		{"riscar", [](Caderno& e, const Args& a) -> Var { return (e.riscar(a[0]), Var()); }},
		{"efeito_conhecido", [](Caderno& e, const Args& a) -> Var { return Var(e.efeito_conhecido(a[0])); }},
		{"desconhece", [](Caderno& e, const Args& a) -> Var { return Var(e.desconhece(a[0])); }},
		{"nome_do", [](Caderno& e, const Args& a) -> Var { return Var(e.nome_do(a[0])); }},
		{"dica_do", [](Caderno& e, const Args& a) -> Var { return Var(e.dica_do(a[0])); }},
		{"lista", [](Caderno& e, const Args& a) -> Var { return Var(e.lista(a[0])); }},
		{"quantos", [](Caderno& e, const Args& a) -> Var { return Var(e.quantos(a[0], a[1])); }},
		{"gasto", [](Caderno& e, const Args& a) -> Var { return Var(e.gasto(a[0], a[1])); }},
		{"com_nome", [](Caderno& e, const Args& a) -> Var { return Var(e.com_nome(a[0], a[1])); }},
	};
	return tabela;
}

Var Caderno::le(const Var& nome) const { if (!campos_Caderno().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Caderno(), *this, nome); }
void Caderno::por(const Var& nome, const Var& valor) { if (!campos_Caderno().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Caderno(), *this, nome, valor); }
Var Caderno::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Caderno(), *this, nome, a); }
bool Caderno::tem(const std::string& nome) const { return campos_Caderno().count(nome) > 0 || No::tem(nome); }
bool Caderno::tem_metodo(const std::string& nome) const { return metodos_Caderno().count(nome) > 0; }

}  // namespace doutor
