#include "Motor/Jogo.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>

#include "Jogo/Passada.h"
#include "Jogo/Tempo.h"
#include "Motor/Tela.h"

namespace doutor {

// --- O jogo aberto agora -----------------------------------------------------------------

static Var aldeia, painel, consulta, lugares;
static uint64_t dias = 0;
static double falta_da_legenda = 0;
static std::string legenda_de_agora;
static bool exausto = false;

static double (*falar_de_fora)(const std::vector<std::string>&) = nullptr;
static void (*calar_de_fora)() = nullptr;
static void (*tocar_de_fora)(const std::string&) = nullptr;
static void (*avisar_de_fora)(const std::string&) = nullptr;

static std::shared_ptr<No> no_de(const Var& v) { return std::static_pointer_cast<No>(v.objeto()); }
static Medidas medidas(const Var& lista) {
	Medidas m{};
	for (size_t i = 0; i < 12; ++i) {
		m[i] = lista.at(static_cast<int64_t>(i)).f();
	}
	return m;
}
static Cor cor(const Var& c) { return {c.at("r").f(), c.at("g").f(), c.at("b").f()}; }

static void abrir_consulta() {
	consulta = Classe::de("consulta").chama("new", {});
	consulta["na_vila"] = true;
	consulta["caminho_do_diario"] = "user://consultas.jsonl";
	consulta.at("terminou").chama("connect", {funcao([](const Var&) {
		consulta = Var();
		aldeia.chama("acabou_a_consulta", {});
		++dias;
	})});
	do_jogo("root").chama("add_child", {consulta});
}

static double falar(const std::vector<std::string>& gravacoes, const std::string&, const std::string&) {
	std::vector<std::string> arquivos;
	for (const std::string& g : gravacoes) {
		arquivos.push_back(Pastas::traduzir(g));
	}
	return falar_de_fora ? falar_de_fora(arquivos) : 0.0;
}
static void calar() {
	if (calar_de_fora) {
		calar_de_fora();
	}
}
static void tocar(const std::string& som) {
	if (tocar_de_fora) {
		tocar_de_fora(Pastas::traduzir("res://som/arquivos/" + som + ".ogg"));
	}
}

bool Jogo::comecar(const std::string& pasta_do_jogo, const std::string& pasta_do_jogador, bool partida_nova) {
	Pastas::do_jogo = pasta_do_jogo;
	Pastas::do_jogador = pasta_do_jogador;
	if (!FileAccess::file_exists("res://lugares.json") || !FileAccess::file_exists("res://textos/vila.json")) {
		return false;
	}
	acabar();
	comecar_regras();
	Motor::falar = falar;
	Motor::calar = calar;
	Motor::tocar = tocar;
	lugares = JSON::parse_string(FileAccess::get_file_as_string("res://lugares.json"));
	Var partida = do_jogo("Partida");
	// Sem isto, todo mundo teria a mesma sorte em toda partida nova. No Godot, quem faz é partida._ready().
	for (const char* dado : {"corpo", "clinica", "sina", "destino", "urna", "rumo"}) {
		partida.at(dado).chama("randomize", {});
	}
	if (partida_nova || !partida.chama("carregar", {})) {
		partida.chama("comecar", {});
	}
	painel = Classe::de("painel").chama("new", {});
	painel.chama("hide", {});
	aldeia = Classe::de("aldeia").chama("new", {});
	do_jogo("root").chama("add_child", {painel});
	do_jogo("root").chama("add_child", {aldeia});
	aldeia.at("abriu_consulta").chama("connect", {funcao([]() { abrir_consulta(); })});
	aldeia.at("amanheceu").chama("connect", {funcao([]() { ++dias; })});
	aldeia.at("mudou_a_rua").chama("connect", {funcao([]() { ++dias; })});
	aldeia.chama("comecar", {lugares, painel});
	return erros() == 0;
}

void Jogo::acabar() {
	consulta = painel = aldeia = Var();
	largar_o_jogo();
	legenda_de_agora.clear();
	falta_da_legenda = 0;
	exausto = false;
}

void Jogo::guardar() {
	if (!aldeia.nulo()) {
		do_jogo("Partida").chama("guardar", {});
	}
}

void Jogo::passar(double segundos, double x, double z) {
	if (aldeia.nulo()) {
		return;
	}
	aldeia["doutor"] = Var::vector3(x, 0, z);
	if (painel.at("visible")) {
		painel.chama("passar", {segundos});
	}
	aldeia.chama("passar", {segundos});
	// A legenda dura o tempo da fala.
	const std::string legenda = aldeia.at("legenda").chama("get_meta", {"texto"}).s();
	if (legenda != legenda_de_agora) {
		legenda_de_agora = legenda;
		falta_da_legenda = legenda.empty() ? 0 : aldeia.at("legenda").chama("get_meta", {"segundos", 4.0}).f();
	} else if (falta_da_legenda > 0 && (falta_da_legenda -= segundos) <= 0) {
		aldeia.at("legenda").chama("set_meta", {"texto", ""});
		legenda_de_agora.clear();
	}
}

// Como em vila/jogador.gd: quem corre até o fim perde o fôlego, e só volta a correr depois de recuperar um terço.
double Jogo::rapidez(double segundos, bool anda, bool quer_correr) {
	constexpr double ANDAR_ = 3.0, CORRER_ = 6.0;
	if (aldeia.nulo() || aldeia.at("conversando")) {
		return 0;
	}
	Var partida = do_jogo("Partida");
	double vai = ANDAR_;
	if (quer_correr && anda && !exausto) {
		exausto = !partida.chama("correr", {segundos});
		vai = CORRER_ * partida.at("Habilidades").chama("pressa", {partida.chama("nivel", {"vigor"})}).f();
	} else {
		partida.chama("descansar", {segundos});
		exausto = exausto && partida.at("folego").f() <= 0.33;
	}
	const Var itens = partida.at("itens");
	return vai * (itens.contem("botas") ? 1.1 : 1.0) * (itens.contem("xale") ? 1.1 : 1.0);
}

void Jogo::dormir() {
	if (!aldeia.nulo() && !aldeia.at("conversando")) {
		aldeia.chama("dormir", {});
	}
}

void Jogo::agir() {
	if (!aldeia.nulo() && !aldeia.at("conversando")) {
		aldeia.chama("agir", {});
	}
}

// --- Botões ---------------------------------------------------------------------------------

static bool aparece(const std::shared_ptr<No>& n) { return n->liga("visible"); }

// Os botões na ordem em que aparecem. Na consulta eles vêm de três listas e de três botões fixos.
static std::vector<std::shared_ptr<No>> botoes() {
	std::vector<std::shared_ptr<No>> lista;
	auto juntar = [&lista](const std::shared_ptr<No>& n) {
		if (aparece(n)) {
			lista.push_back(n);
		}
	};
	if (!consulta.nulo()) {
		const std::shared_ptr<No> tela = no_de(consulta);
		for (const char* qual : {"Perguntas", "Remedios"}) {
			if (aparece(tela->achar(qual))) {
				for (const auto& filho : tela->achar(qual)->filhos) {
					juntar(filho);
				}
			}
		}
		if (aparece(tela->achar("Opcoes"))) {
			for (const char* qual : {"Tratar", "Admitir", "Tonico"}) {
				juntar(tela->achar(qual));
			}
		}
		juntar(tela->achar("Recomecar"));
	} else if (!painel.nulo() && painel.at("visible")) {
		for (const auto& filho : no_de(painel)->achar("Opcoes")->filhos) {
			juntar(filho);
		}
	}
	return lista;
}

static void apertar_no(const std::shared_ptr<No>& n) {
	if (!n->liga("disabled")) {
		n->le("pressed").chama("emit", {});
	}
}

void Jogo::apertar(int qual) {
	const auto lista = botoes();
	if (qual >= 0 && qual < static_cast<int>(lista.size())) {
		apertar_no(lista[static_cast<size_t>(qual)]);
	}
}

void Jogo::desistir() {
	if (consulta.nulo() && !painel.nulo() && painel.at("visible") && !painel.at("saida").nulo()) {
		apertar_no(no_de(painel.at("saida")));
	}
}

void Jogo::escrever(const std::string& nome) { no_de(painel)->achar("Nome")->por("text", nome); }
void Jogo::confirmar() {
	const std::shared_ptr<No> campo = no_de(painel)->achar("Nome");
	campo->le("text_submitted").chama("emit", {campo->le("text")});
}

// --- O que se vê ----------------------------------------------------------------------------

uint64_t Jogo::versao() { return mudancas(); }
uint64_t Jogo::dia() { return dias; }

void Jogo::acertar_hora(double hora) { do_jogo("Partida")["relogio"] = hora; }

Quadro Jogo::quadro() {
	Quadro q;
	if (aldeia.nulo()) {
		return q;
	}
	const Var partida = do_jogo("Partida");
	q.objetivo = aldeia.at("objetivo").s();
	q.noticias = aldeia.at("noticias").chama("get_meta", {"texto"}).s();
	q.legenda = aldeia.at("legenda").chama("get_meta", {"texto"}).s();
	q.contas = "Dia " + partida.at("dia").texto() + "     " + partida.at("dinheiro").texto() + " moedas";
	const Var alvo = aldeia.chama("alvo_perto", {});
	q.dica = alvo ? alvo.at("dica").s() : "";
	auto texto_de = [](const std::shared_ptr<No>& tela, const char* qual) { return aparece(tela->achar(qual)) ? tela->achar(qual)->texto() : ""; };
	if (!consulta.nulo()) {
		const std::shared_ptr<No> tela = no_de(consulta);
		q.aberto = true;
		q.titulo = texto_de(tela, "Titulo");
		q.lugar = texto_de(tela, "Lugar");
		q.texto = texto_de(tela, "Historia");
		q.caderno = texto_de(tela, "Caderno");
		for (const char* qual : {"Resultado", "Aviso"}) {
			if (const std::string t = texto_de(tela, qual); !t.empty()) {
				q.texto += "\n\n" + t;
			}
		}
	} else if (painel.at("visible")) {
		const std::shared_ptr<No> tela = no_de(painel);
		q.aberto = true;
		q.titulo = texto_de(tela, "Titulo");
		q.texto = texto_de(tela, "Texto");
		q.ajuda = texto_de(tela, "Ajuda");
		if (aparece(tela->achar("Paciencia")) && painel.at("espera").f() > 0) {
			q.paciencia = tela->achar("Paciencia")->le("value").f();
		}
		q.pede_nome = aparece(tela->achar("Nome"));
		q.nome_escrito = texto_de(tela, "Nome");
	}
	for (const auto& b : botoes()) {
		q.botoes.push_back({b->texto(), !b->liga("disabled")});
	}
	return q;
}

bool Jogo::tirar_destino(double& x, double& y, double& z, double& giro) {
	if (aldeia.nulo() || !aldeia.at("leva_para")) {
		return false;
	}
	const Var par = aldeia.at("leva_para"), onde = par.at(0);
	x = onde.at("x").f();
	y = onde.at("y").f();
	z = onde.at("z").f();
	giro = par.at(1).f();
	aldeia["leva_para"] = Var::lista({});
	return true;
}

// "Nicolau, o mascate" está em mundo.json como Nicolau.
static std::string nome_do_corpo(const Var& nome) { return nome.get_slice(",", 0).s(); }

std::vector<Gente> Jogo::na_rua() {
	std::vector<Gente> todos;
	if (aldeia.nulo()) {
		return todos;
	}
	const Var partida = do_jogo("Partida"), moradas = aldeia.at("moradas"), nomes = aldeia.at("textos").at("nomes");
	for (const Var& quem : cada(lugares.at("moradores").keys())) {
		if (nomes.contem(quem) && partida.chama("vivo", {quem}) && !moradas.chama("em_casa", {quem})) {
			todos.push_back({nome_do_corpo(nomes.at(quem)), medidas(lugares.at("moradores").at(quem))});
		}
	}
	if (partida.chama("tem_paciente", {})) {
		const Var ficha = aldeia.at("textos_da_consulta").at("pacientes").at(partida.at("fila").at(0));
		todos.push_back({ficha.at("nome").s(), medidas(lugares.at("doente"))});
	}
	return todos;
}

std::string Jogo::falando_com() {
	if (!consulta.nulo()) {
		return consulta.at("ficha").at("nome").s();
	}
	if (!painel.nulo() && painel.at("visible")) {
		return nome_do_corpo(no_de(painel)->achar("Titulo")->le("text"));
	}
	return "";
}

bool Jogo::em_consulta(Medidas& camera, Medidas& medico) {
	if (consulta.nulo()) {
		return false;
	}
	camera = medidas(lugares.at("camera"));
	medico = medidas(lugares.at("medico"));
	return true;
}

Ceu Jogo::ceu() {
	const Var partida = do_jogo("Partida");
	const Var hora = aldeia.nulo() ? Var(8.0) : aldeia.chama("hora_de_agora", {});
	const Var c = Tempo::ceu(hora);
	const Var t = Tempo::TEMPOS.at(Tempo::tempo_do_dia(partida.at("dia"), partida.at("ano")));
	// As contas são as de pintar(), em vila/ceu.gd: o tempo de chuva ou de seca tinge tudo.
	const Cor tinge = cor(Var::color(t.at("tinge"))), horizonte = cor(c.at("horizonte"));
	Cor nevoa = cor(Var::color(t.at("nevoa")));
	if (Tempo::de_noite(hora)) {
		const double claro = std::fmax(0.18, std::fmin(1.0, std::fmax(horizonte.r, std::fmax(horizonte.g, horizonte.b)) * 1.05));
		nevoa = {nevoa.r * claro, nevoa.g * claro, nevoa.b * claro};
	} else {
		nevoa = {nevoa.r * 0.6 + horizonte.r * 0.4, nevoa.g * 0.6 + horizonte.g * 0.4, nevoa.b * 0.6 + horizonte.b * 0.4};
	}
	const auto tingir = [&tinge](const Cor& a) { return Cor{a.r * tinge.r, a.g * tinge.g, a.b * tinge.b}; };
	return {hora.f(), c.at("altura").f(), c.at("forca").f() * t.at("sol").f(), t.at("longe").f(), tingir(cor(c.at("alto"))), tingir(horizonte),
		tingir(cor(c.at("luz"))), tingir(cor(c.at("ambiente"))), nevoa};
}

void Jogo::ligar_som(double (*falar_)(const std::vector<std::string>&), void (*calar_)(), void (*tocar_)(const std::string&)) {
	falar_de_fora = falar_;
	calar_de_fora = calar_;
	tocar_de_fora = tocar_;
}
void Jogo::ligar_avisos(void (*avisar)(const std::string&)) {
	avisar_de_fora = avisar;
	ao_errar = avisar ? +[](const std::string& t) { avisar_de_fora(t); } : nullptr;
}

// --- A passada --------------------------------------------------------------------------------

constexpr double QUADRIL = 0.82;  // a altura do quadril, em metros

static double perto(double de, double ate, double passo) { return std::abs(ate - de) <= passo ? ate : de + (ate > de ? passo : -passo); }

Andar::Andar(const std::string& jeito, double altura, bool comum, double sorte) : altura_(altura), sorte_(sorte), comum_(comum) {
	comecar_regras();
	const Var j = Passada::JEITOS.get(jeito, Passada::JEITOS.at("comum"));
	auto ler = [&j](const char* nome) { return j.get(nome, 0.0).f(); };
	abre = ler("abre");
	bracos = ler("bracos");
	ginga = ler("ginga");
	torce = ler("torce");
	inclina = ler("inclina");
	pula = ler("pula");
	manca = ler("manca");
	arqueia = ler("arqueia");
	tomba = ler("tomba");
}

Pose Andar::passar(double dt, double v) {
	tempo_ += dt;
	Pose p{};
	double balanco;
	if (comum_) {  // o doutor: o boneco simples, sem jeito próprio
		fase_ += v * 3.6 * dt;
		balanco = std::sin(fase_) * 0.6 * std::clamp(v / 3.0, 0.0, 1.3);
		p.perna_d_x = -balanco;
		p.braco_e_x = -balanco * 0.7;
		p.braco_d_x = balanco * 0.7;
	} else {
		const double a = abre * std::clamp(v / 1.4, 0.0, 1.75);
		passo_ = perto(passo_, std::clamp(v, 0.0, 1.0), dt * 4.0);
		fase_ += v * (2.0 * 3.14159265358979 / (4.0 * QUADRIL * altura_ * std::sin(std::max(a, 0.08)))) * dt;
		balanco = std::sin(fase_) * a;
		baixou_ = QUADRIL * (1.0 - std::cos(balanco)) - pula * std::abs(std::cos(fase_)) * passo_;
		p.perna_e_z = arqueia * passo_;
		p.perna_d_z = -p.perna_e_z;
		p.perna_d_x = -balanco * (1.0 - 0.45 * manca);
		p.braco_e_x = -balanco * bracos;
		p.braco_d_x = balanco * bracos;
		p.tronco_x = inclina * passo_;
		p.tronco_giro = -torce * std::sin(fase_) * passo_;
		p.tronco_z = 0.018 * std::sin(tempo_ * 0.7 + sorte_) * (1.0 - passo_)
			+ passo_ * (-ginga * std::cos(fase_) + 0.09 * manca * std::max(0.0, -std::cos(fase_)) + tomba * std::sin(tempo_ * 1.9 + sorte_));
	}
	p.perna_e_x = balanco;
	p.quadril = QUADRIL - baixou_;
	p.tronco_y = p.quadril + 0.01 * std::sin(tempo_ * 2.0);  // respirar: 1 cm, devagar
	return p;
}

}  // namespace doutor
