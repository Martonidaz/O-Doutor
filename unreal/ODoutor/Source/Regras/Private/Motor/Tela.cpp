#include "Motor/Tela.h"

#include <algorithm>

namespace doutor {

uint64_t& mudancas() {
	static uint64_t n = 0;
	return n;
}

// --- Nós -----------------------------------------------------------------------------

static const std::map<std::string, Var>& padroes() {
	static const std::map<std::string, Var> tabela = {{"text", ""}, {"visible", true}, {"disabled", false}, {"value", 0.0}, {"columns", 1},
		{"max_length", 0}, {"anchor_left", 0.0}};
	return tabela;
}

std::shared_ptr<No> No::meu() { return std::static_pointer_cast<No>(shared_from_this()); }
std::string No::texto() const { return le("text").s(); }
bool No::liga(const char* qual) const { return static_cast<bool>(le(qual)); }

Var No::le(const Var& qual) const {
	const std::string q = qual.s();
	if (q == "name") {
		return nome;
	}
	if (q == "pressed" || q == "text_submitted") {
		return const_cast<No*>(this)->sinais[q].valor();
	}
	if (auto achado = valores.find(q); achado != valores.end()) {
		return achado->second;
	}
	if (auto achado = padroes().find(q); achado != padroes().end()) {
		return achado->second;
	}
	return Objeto::le(qual);
}

void No::por(const Var& qual, const Var& valor) {
	++mudancas();
	if (qual.s() == "name") {
		nome = valor.s();
	} else {
		valores[qual.s()] = valor;
	}
}

bool No::tem(const std::string& qual) const { return valores.count(qual) || padroes().count(qual); }

void No::soltar(const No* filho) {
	++mudancas();
	filhos.erase(std::remove_if(filhos.begin(), filhos.end(), [filho](const auto& f) { return f.get() == filho; }), filhos.end());
}

void No::juntar(const std::shared_ptr<No>& filho) {
	++mudancas();
	if (filho->pai) {
		filho->pai->soltar(filho.get());
	}
	filho->pai = this;
	filhos.push_back(filho);
	if (!filho->em_cena) {
		filho->em_cena = true;
		if (filho->tem_metodo("_ready")) {
			filho->chama("_ready", {});
		}
	}
}

// "Interface/Painel" desce um nível por barra. Um nó pedido que ainda não existe nasce na hora: a cena não foi lida.
std::shared_ptr<No> No::achar(const std::string& caminho, bool criar) {
	const size_t barra = caminho.find('/');
	std::string primeiro = caminho.substr(0, barra);
	if (!primeiro.empty() && primeiro[0] == '%') {
		primeiro.erase(0, 1);
	}
	std::shared_ptr<No> achado;
	for (const auto& filho : filhos) {
		if (filho->nome == primeiro) {
			achado = filho;
			break;
		}
	}
	if (!achado) {
		if (!criar) {
			return nullptr;
		}
		achado = std::make_shared<No>();
		achado->nome = primeiro;
		juntar(achado);
	}
	return barra == std::string::npos ? achado : achado->achar(caminho.substr(barra + 1), criar);
}

static std::shared_ptr<No> no_de(const Var& v) { return std::static_pointer_cast<No>(v.objeto()->shared_from_this()); }

Var No::chama(const std::string& metodo, const Args& a) {
	if (metodo == "show" || metodo == "hide") {
		por("visible", metodo == "show");
		return Var();
	}
	if (metodo == "get_node") {
		return Var(std::static_pointer_cast<Objeto>(achar(a[0].s())));
	}
	if (metodo == "get_node_or_null") {
		std::shared_ptr<No> n = achar(a[0].s(), false);
		return n ? Var(std::static_pointer_cast<Objeto>(n)) : Var();
	}
	if (metodo == "add_child") {
		juntar(no_de(a[0]));
		return Var();
	}
	if (metodo == "remove_child") {
		no_de(a[0])->pai = nullptr;
		soltar(no_de(a[0]).get());
		return Var();
	}
	if (metodo == "get_children") {
		Var lista = Var::lista({});
		for (const auto& f : filhos) {
			lista.append(Var(std::static_pointer_cast<Objeto>(f)));
		}
		return lista;
	}
	if (metodo == "get_child_count") {
		return static_cast<int64_t>(filhos.size());
	}
	if (metodo == "get_child") {
		const int64_t i = a[0].i();
		if (i < 0 || i >= static_cast<int64_t>(filhos.size())) {
			erro("não há o filho " + a[0].texto());
			return Var();
		}
		return Var(std::static_pointer_cast<Objeto>(filhos[static_cast<size_t>(i)]));
	}
	if (metodo == "queue_free" || metodo == "free") {
		sinais.clear();  // a ação de um botão pode guardar o próprio botão: sem isto, ele nunca sairia da memória
		if (pai) {
			No* antes = pai;
			pai = nullptr;
			antes->soltar(this);
		}
		return Var();
	}
	if (metodo == "duplicate") {  // só a aparência, sem as ligações
		auto novo_ = std::make_shared<No>();
		novo_->nome = nome;
		novo_->valores = valores;
		return Var(std::static_pointer_cast<Objeto>(novo_));
	}
	if (metodo == "set_meta") {
		++mudancas();
		marcas[a[0].s()] = a[1];
		return Var();
	}
	if (metodo == "get_meta") {
		auto achada = marcas.find(a[0].s());
		return achada != marcas.end() ? achada->second : a.size() > 1 ? a[1] : Var();
	}
	if (metodo == "grab_focus" || metodo == "add_theme_constant_override") {
		return Var();  // a aparência é do motor
	}
	return Objeto::chama(metodo, a);
}

// --- Som -----------------------------------------------------------------------------

static double ninguem_fala(const std::vector<std::string>&, const std::string&, const std::string&) { return 0.0; }
static void nada() {}
static void nenhum_som(const std::string&) {}
double (*Motor::falar)(const std::vector<std::string>&, const std::string&, const std::string&) = ninguem_fala;
void (*Motor::calar)() = nada;
void (*Motor::tocar)(const std::string&) = nenhum_som;

std::string arquivo_da_fala(const std::string& quem, const std::string& texto) {
	return "res://som/falas/" + Var(quem + "|" + texto).md5_text().s() + ".ogg";
}

// As mesmas funções de som/som.gd, sem os tocadores do Godot.
struct SomDoJogo : Objeto {
	Var chama(const std::string& nome, const Args& a) override {
		if (nome == "falar" || nome == "falar_em_fila") {
			const Var textos = nome == "falar" ? Var::lista({a[1]}) : a[1];
			std::vector<std::string> arquivos;
			for (const Var& t : cada(textos)) {
				arquivos.push_back(arquivo_da_fala(a[0].s(), t.s()));
			}
			Motor::calar();
			return Motor::falar(arquivos, a[0].s(), arquivos.empty() ? "" : textos.at(0).s());
		}
		if (nome == "pedacos") {  // "Obrigado, {nome}. Até." vira três gravações: a frase, o nome e o resto
			Var lista = Var::lista({});
			for (const Var& parte : cada(a[0].replace("{nome}", Var("|") + a[1] + "|").split("|"))) {
				const std::string limpa = parte.strip_edges().s();
				const size_t comeco = limpa.find_first_not_of("., ");
				if (comeco != std::string::npos) {
					lista.append(limpa.substr(comeco));
				}
			}
			return lista;
		}
		if (nome == "tocar") {
			Motor::tocar(a[0].s());
			return Var();
		}
		if (nome == "calar") {
			Motor::calar();
			return Var();
		}
		return Objeto::chama(nome, a);
	}
};

// --- Os que existem uma vez só ------------------------------------------------------------

struct Raiz : No {  // get_tree().root.get_node("Partida")
	Var chama(const std::string& metodo, const Args& a) override {
		return metodo == "get_node" ? do_jogo(a[0].s()) : No::chama(metodo, a);
	}
};

static std::map<std::string, Var>& unicos() {
	static std::map<std::string, Var> todos;
	return todos;
}
void largar_o_jogo() { unicos().clear(); }

Var do_jogo(const std::string& nome) {
	if (auto achado = unicos().find(nome); achado != unicos().end()) {
		return achado->second;
	}
	Var novo_;
	if (nome == "Som") {
		novo_ = novo<SomDoJogo>();
	} else if (nome == "Partida") {
		novo_ = Classe::de("partida").chama("new", {});
	} else if (nome == "root") {
		novo_ = novo<Raiz>();
	} else {
		novo_ = novo<No>();
		if (nome == "Preferencias") {
			novo_["valores"] = Var::dicio({{"conversas", "viva"}});
		} else if (nome == "Toque") {
			novo_.chama("get_node", {"Controles"})["ligado"] = false;
		} else if (nome == "Controle") {
			novo_["ligado"] = false;
		}
	}
	unicos()[nome] = novo_;
	return novo_;
}

}  // namespace doutor
