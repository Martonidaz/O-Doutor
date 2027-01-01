// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/painel.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Painel.h"


namespace doutor {

// O painel de conversa, sem as teclas e sem o tamanho das letras, que são do motor.
// recorta telas/painel.gd: esperar ajudar mostrar pedir_nome nome_escrito


// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Painel::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
}

// O motor chama a cada quadro, enquanto o painel está aberto.
void Painel::passar(Flu delta) {
	if (espera <= 0.0 || !le("visible")) {
		return;
	}
	espera -= delta;
	chama("get_node", {"Paciencia"_t})["value"] = espera / espera_toda;
	if (espera <= 0.0) {
		ao_cansar.call();
	}
}

// A pessoa espera estes segundos pela resposta. Depois, acontece "acao".
void Painel::esperar(Flu segundos, Var acao) {
	if (do_jogo("Preferencias").at("valores").at("conversas") == "calma"_t) {
		return;
	}
	espera = segundos;
	espera_toda = segundos;
	ao_cansar = acao;
	chama("get_node", {"Paciencia"_t})["value"] = 1.0;
	chama("get_node", {"Paciencia"_t}).chama("show", {});
}

void Painel::ajudar(Tex texto) {
	chama("get_node", {"Ajuda"_t})["text"] = texto;
	chama("get_node", {"Ajuda"_t})["visible"] = !do_jogo("Toque").chama("get_node", {"Controles"_t}).at("ligado");
}

// Cada opção é um dicionário: "texto", "acao" (a função do botão), "ativa" e "sai" (é o botão de ir embora).
// "foco" é o botão que já começa escolhido, para o teclado não voltar ao primeiro a cada clique.
void Painel::mostrar(Tex titulo, Tex texto, Var opcoes, Int colunas, Int foco) {
	chama("get_node", {"Nome"_t}).chama("hide", {});
	chama("get_node", {"Paciencia"_t}).chama("hide", {});
	chama("get_node", {"Ajuda"_t}).chama("hide", {});
	espera = 0.0;
	saida = Var();
	// Botão para o dedo é mais alto: no celular, lista comprida vai em duas colunas.
	if (colunas == 1 && opcoes.size() > 8 && do_jogo("Toque").chama("get_node", {"Controles"_t}).at("ligado")) {
		colunas = 2;
	}
	chama("get_node", {"Opcoes"_t})["columns"] = colunas;
	// Lista comprida em uma coluna só: os botões encostam um no outro, para o último não sair da tela.
	Fixo cheio = opcoes.size() > 9 && colunas == 1;
	chama("get_node", {"Opcoes"_t}).chama("add_theme_constant_override", {"v_separation"_t, (cheio ? Var(3) : Var(8))});
	chama("get_node", {"Titulo"_t})["text"] = titulo;
	chama("get_node", {"Texto"_t})["text"] = texto;
	chama("get_node", {"Texto"_t})["visible"] = texto != ""_t;
	for (Var antigo : cada(chama("get_node", {"Opcoes"_t}).chama("get_children", {}))) {
		chama("get_node", {"Opcoes"_t}).chama("remove_child", {antigo});
		antigo.chama("queue_free", {});
	}
	for (Var opcao : cada(opcoes)) {
		Var botao = chama("get_node", {"Modelo"_t}).duplicate();
		botao["text"] = opcao.at("texto");
		botao["disabled"] = !opcao.get("ativa"_t, true);
		botao.at("pressed").chama("connect", {opcao.at("acao")});
		botao.chama("show", {});
		chama("get_node", {"Opcoes"_t}).chama("add_child", {botao});
		if (opcao.get("sai"_t, false) || opcoes.size() == 1) {
			saida = botao;
		}
	}
	chama("show", {});
	Fixo botoes = chama("get_node", {"Opcoes"_t}).chama("get_children", {});
	for (Var i : cada(botoes.size())) {
		Var candidato = botoes.at((foco + i) % botoes.size());
		if (!candidato.at("disabled")) {
			candidato.chama("grab_focus", {});
			break;
		}
	}
}

// Abre o lugar de escrever. Vem depois de mostrar(), que o esconde. Enter chama "confirmar".
void Painel::pedir_nome(Tex sugestao, Int limite, Var confirmar) {
	chama("get_node", {"Nome"_t})["max_length"] = limite;
	chama("get_node", {"Nome"_t})["text"] = sugestao;
	for (Var ligacao : cada(chama("get_node", {"Nome"_t}).at("text_submitted").chama("get_connections", {}))) {
		chama("get_node", {"Nome"_t}).at("text_submitted").chama("disconnect", {ligacao.at("callable")});
	}
	chama("get_node", {"Nome"_t}).at("text_submitted").chama("connect", {confirmar.unbind(1)});
	chama("get_node", {"Nome"_t}).chama("show", {});
}

Tex Painel::nome_escrito() {
	return chama("get_node", {"Nome"_t}).at("text");
}

static const Classe::Registro registro_Painel("painel", {
	{"new", [](const Args&) -> Var { return novo<Painel>(); }},
}, &Painel::preparar);

Painel::Painel() {
	preparar();
}

static const Campos<Painel>& campos_Painel() {
	static const Campos<Painel> tabela = {
		{"saida", campo<&Painel::saida>()},
		{"espera", campo<&Painel::espera>()},
		{"espera_toda", campo<&Painel::espera_toda>()},
		{"ao_cansar", campo<&Painel::ao_cansar>()},
	};
	return tabela;
}

static const Metodos<Painel>& metodos_Painel() {
	static const Metodos<Painel> tabela = {
		{"passar", [](Painel& e, const Args& a) -> Var { return (e.passar(a[0]), Var()); }},
		{"esperar", [](Painel& e, const Args& a) -> Var { return (e.esperar(a[0], a[1]), Var()); }},
		{"ajudar", [](Painel& e, const Args& a) -> Var { return (e.ajudar(a[0]), Var()); }},
		{"mostrar", [](Painel& e, const Args& a) -> Var { return a.size() <= 3 ? (e.mostrar(a[0], a[1], a[2]), Var()) : a.size() <= 4 ? (e.mostrar(a[0], a[1], a[2], a[3]), Var()) : (e.mostrar(a[0], a[1], a[2], a[3], a[4]), Var()); }},
		{"pedir_nome", [](Painel& e, const Args& a) -> Var { return (e.pedir_nome(a[0], a[1], a[2]), Var()); }},
		{"nome_escrito", [](Painel& e, const Args& a) -> Var { return Var(e.nome_escrito()); }},
	};
	return tabela;
}

Var Painel::le(const Var& nome) const { if (!campos_Painel().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Painel(), *this, nome); }
void Painel::por(const Var& nome, const Var& valor) { if (!campos_Painel().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Painel(), *this, nome, valor); }
Var Painel::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Painel(), *this, nome, a); }
bool Painel::tem(const std::string& nome) const { return campos_Painel().count(nome) > 0 || No::tem(nome); }
bool Painel::tem_metodo(const std::string& nome) const { return metodos_Painel().count(nome) > 0; }

}  // namespace doutor
