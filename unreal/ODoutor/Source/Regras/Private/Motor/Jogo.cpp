#include "Motor/Jogo.h"
#include "Motor/Mundo.h"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <utility>

#include "Jogo/Jeitos.h"
#include "Jogo/Passada.h"
#include "Jogo/Quadro.h"
#include "Jogo/Tempo.h"
#include "Jogo/Trilha.h"
#include "Motor/Tela.h"

namespace doutor {

// --- O jogo aberto agora -----------------------------------------------------------------

static Var aldeia, painel, consulta, lugares;
static uint64_t dias = 0;
static double falta_da_legenda = 0;
static std::string legenda_de_agora;
static bool exausto = false;

static double (*falar_de_fora)(const std::vector<std::string>&, const Voz&) = nullptr;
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
	consulta["encenar"] = funcao([](const Var& acao, const Var& quem) { aldeia.chama("encenar", {acao, quem}); });
	consulta.at("terminou").chama("connect", {funcao([](const Var&) {
		consulta = Var();
		aldeia.chama("acabou_a_consulta", {});
		++dias;
	})});
	do_jogo("root").chama("add_child", {consulta});
}

static Var quadro_de(const std::string& nome) { return aldeia.nulo() ? Var::dicio({}) : aldeia.at("quadros").get(nome, Var::dicio({})); }

static double falar(const std::vector<std::string>& gravacoes, const std::string& quem, const std::string&) {
	std::vector<std::string> arquivos;
	for (const std::string& g : gravacoes) {
		arquivos.push_back(Pastas::traduzir(g));
	}
	const Var v = quadro_de(quem).get("voz", Var::dicio({}));
	const Voz voz{v.get("tom", 1.0).f(), v.get("baixa", 0.0).f(), v.get("rouca", 0.0).f(), v.get("entupida", 0.0).f()};
	return falar_de_fora ? falar_de_fora(arquivos, voz) : 0.0;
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

void Jogo::mostrar_doenca(const std::string& doenca) {
	const Var partida = do_jogo("Partida");
	if (partida.chama("tem_paciente", {})) {
		const Var ficha = aldeia.at("textos_da_consulta").at("pacientes").at(partida.at("fila").at(0));
		aldeia.chama("anotar", {ficha.at("nome"), Quadro::de(Var(doenca), Var::dicio({}), 2, ficha.at("id"))});
		++dias;
	}
}

NaTela Jogo::quadro() {
	NaTela q;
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

// Um número que muda quando o quadro muda: assim o motor só refaz o corpo de quem piorou ou melhorou.
static uint32_t cara_de_hoje(const std::string& nome) {
	const Var q = quadro_de(nome);
	return q.is_empty() ? 0 : Var(q.texto()).resumo() | 1;
}

Manequim Jogo::corpo_de_hoje(const std::string& nome, const Manequim& sao) { return adoecer(sao, quadro_de(nome)); }

std::vector<Gente> Jogo::na_rua() {
	std::vector<Gente> todos;
	if (aldeia.nulo()) {
		return todos;
	}
	const Var partida = do_jogo("Partida"), moradas = aldeia.at("moradas"), nomes = aldeia.at("textos").at("nomes");
	for (const Var& quem : cada(lugares.at("moradores").keys())) {
		if (nomes.contem(quem) && partida.chama("vivo", {quem}) && !moradas.chama("em_casa", {quem})) {
			const std::string nome = nome_do_corpo(nomes.at(quem));
			todos.push_back({nome, medidas(lugares.at("moradores").at(quem)), cara_de_hoje(nome)});
		}
	}
	if (partida.chama("tem_paciente", {})) {
		const Var ficha = aldeia.at("textos_da_consulta").at("pacientes").at(partida.at("fila").at(0));
		todos.push_back({ficha.at("nome").s(), medidas(lugares.at("doente")), cara_de_hoje(ficha.at("nome").s())});
	}
	return todos;
}

static Medidas em_pe(const Var& onde, double rumo) {
	const double s = std::sin(rumo), c = std::cos(rumo);
	return {c, 0, -s, 0, 1, 0, s, 0, c, onde.eixo(0), onde.eixo(1), onde.eixo(2)};
}

std::vector<Bicho> Jogo::bichos() {
	std::vector<Bicho> todos;
	if (aldeia.nulo()) {
		return todos;
	}
	for (const Var& b : cada(aldeia.at("rua").chama("mais_perto", {aldeia.at("doutor")}))) {
		Bicho novo{b.at("nome").s(), em_pe(b.at("onde"), b.at("rumo").f()), {}, false};
		const Var pose = b.chama("pose", {});
		for (const Var& junta : cada(pose.keys())) {
			const Var g = pose.at(junta);
			novo.giros.push_back({junta.s(), g.at(0).f(), g.at(1).f(), g.at(2).f(), g.size().i() > 3 ? g.at(3).f() : 0.0});
		}
		novo.abertas = static_cast<bool>(b.chama("de_asa_aberta", {}));
		todos.push_back(std::move(novo));
	}
	return todos;
}

std::vector<Andante> Jogo::andantes() {
	std::vector<Andante> todos;
	if (!aldeia.nulo()) {
		for (const Var& a : cada(aldeia.at("rua").chama("na_rua", {aldeia.chama("hora_de_agora", {})}))) {
			todos.push_back({a.at("nome").s(), em_pe(a.at("onde"), a.at("rumo").f()), a.at("velocidade").length().f()});
		}
	}
	return todos;
}

void Jogo::esbarrou(const std::string& nome, double x, double z, double nx, double nz) {
	if (!aldeia.nulo()) {
		aldeia.at("rua").chama("ficou_em", {nome, Var::vector3(x, 0, z), Var::vector3(nx, 0, nz)});
	}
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

static double suave(double de, double ate, double x) { const double t = std::clamp((x - de) / (ate - de), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }

static std::string tempo_do_roteiro;
static std::string tempo_de_hoje() {
	const Var partida = do_jogo("Partida");
	return tempo_do_roteiro.empty() ? Tempo::tempo_do_dia(partida.at("dia"), partida.at("ano")).s() : tempo_do_roteiro;
}
void Jogo::mudar_tempo(const std::string& qual) { tempo_do_roteiro = Tempo::TEMPOS.contem(qual) ? qual : ""; }

std::string Jogo::musica() {
	if (aldeia.nulo()) {
		return "";
	}
	return Trilha::do_momento(Var::dicio({{"consulta", !consulta.nulo()}, {"perseguido", false}, {"forro", false}, {"roda", false},
		{"em_casa", aldeia.at("moradas").at("dentro") != Var("") || aldeia.at("doutor").at("x").f() >= 60.0},
		{"noite", Tempo::de_noite(aldeia.chama("hora_de_agora", {}))}, {"tempo", tempo_de_hoje()}, {"cidade", do_jogo("Partida").at("cidade")}})).s();
}
std::vector<std::string> Jogo::musicas_de(const std::string& momento) {
	static const Var todas = JSON::parse_string(FileAccess::get_file_as_string("res://textos/musicas.json"));
	std::vector<std::string> lista;
	for (const Var& nome : cada(todas.at("lugares").get(momento, Var::lista({})))) {
		lista.push_back(arquivo_do_som("musica_" + nome.s()));
	}
	return lista;
}
std::string Jogo::ambiente() {
	const bool noite = !aldeia.nulo() && static_cast<bool>(Tempo::de_noite(aldeia.chama("hora_de_agora", {})));
	return arquivo_do_som(tempo_de_hoje() == "chuva" ? "ambiente_chuva" : noite ? "ambiente_noite" : "ambiente_dia");
}
std::string Jogo::arquivo_do_som(const std::string& nome) { return Pastas::traduzir("res://som/arquivos/" + nome + ".ogg"); }

Ceu Jogo::ceu() {
	const Var partida = do_jogo("Partida");
	const Var hora = aldeia.nulo() ? Var(8.0) : aldeia.chama("hora_de_agora", {});
	// Perto do equador o crepúsculo é curto: pouco mais de uma hora entre o sol sumir e a noite fechar. A tabela do Godot
	// mistura as cores até a meia-noite, e deixava o céu roxo às oito. Aqui a hora das cores corre mais do que o relógio.
	const double h = std::fmod(hora.f(), 24.0);
	const double das_cores = h > 18.6 ? 18.6 + 5.4 * std::fmin(1.0, (h - 18.6) / 1.1) : h < 4.8 ? 4.8 * std::fmax(0.0, (h - 3.9) / 0.9) : h;
	const double escuro = h > 12 ? suave(18.5, 19.5, h) : 1.0 - suave(4.2, 5.4, h);
	const Var c = Tempo::ceu(das_cores);
	const std::string tempo = tempo_de_hoje();
	const Var t = Tempo::TEMPOS.at(tempo);
	// Na Grande Seca o céu passa semanas quase limpo.
	const double nuvens = tempo == "chuva" ? 0.95 : tempo == "verde" ? 0.5 : tempo == "seca" ? 0.12 : 0.28;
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
	return {hora.f(), Tempo::ceu(hora).at("altura").f(), c.at("forca").f() * t.at("sol").f(), t.at("longe").f(), tingir(cor(c.at("alto"))), tingir(horizonte),
		tingir(cor(c.at("luz"))), tingir(cor(c.at("ambiente"))), nevoa, nuvens, escuro, partida.at("dia").f() + hora.f() / 24.0, tempo == "chuva", tempo == "seca" || tempo == "estio", t.at("verde").f()};
}

void Jogo::ligar_som(double (*falar_)(const std::vector<std::string>&, const Voz&), void (*calar_)(), void (*tocar_)(const std::string&)) {
	falar_de_fora = falar_;
	calar_de_fora = calar_;
	tocar_de_fora = tocar_;
}
void Jogo::ligar_avisos(void (*avisar)(const std::string&)) {
	avisar_de_fora = avisar;
	ao_errar = avisar ? +[](const std::string& t) { avisar_de_fora(t); } : nullptr;
}

// --- A voz de quem está doente ------------------------------------------------------------------

// Um filtro de segunda ordem (as contas são as do "Audio EQ Cookbook", de Robert Bristow-Johnson). Cada amostra que sai é uma
// soma das três últimas que entraram e das duas últimas que saíram, com pesos que dependem da frequência do corte.
struct Filtro {
	double b0, b1, b2, a1, a2, x1 = 0, x2 = 0, y1 = 0, y2 = 0;
	Filtro(bool passa_agudo, double corte, double por_segundo) {
		const double w = TAU_ * corte / por_segundo, c = std::cos(w), alfa = std::sin(w) / (2.0 * 0.75), a0 = 1.0 + alfa;
		b0 = b2 = (passa_agudo ? 1.0 + c : 1.0 - c) / 2.0 / a0;
		b1 = (passa_agudo ? -(1.0 + c) : 1.0 - c) / a0;
		a1 = -2.0 * c / a0;
		a2 = (1.0 - alfa) / a0;
	}
	double passar(double x) {
		const double y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
		x2 = std::exchange(x1, x);
		y2 = std::exchange(y1, y);
		return y;
	}
};

// As mesmas escolhas de som/som.gd: a voz entupida ganha da rouca, e um fiapo de rouquidão não se ouve.
void estragar(Gravacao& g, const Voz& voz) {
	if (g.canais <= 0) {
		return;
	}
	const bool entupida = voz.entupida > 0.5, rouca = !entupida && voz.rouca > 0.28;
	const double volume = std::pow(10.0, -voz.baixa / 20.0);  // 20 decibéis a menos é um décimo do tamanho da onda
	if (entupida || rouca || voz.baixa != 0) {
		std::vector<Filtro> filtros(static_cast<size_t>(g.canais), Filtro(rouca, rouca ? 240.0 : 1500.0, g.por_segundo));
		for (size_t i = 0; i < g.ondas.size(); ++i) {
			double x = g.ondas[i] / 32768.0;
			if (rouca) {
				x = std::tanh(x * 4.5) * 0.42;  // a onda que bate no teto e fica quadrada: é isso que raspa
			}
			if (rouca || entupida) {
				x = filtros[i % filtros.size()].passar(x);
			}
			g.ondas[i] = static_cast<int16_t>(std::clamp(x * volume, -1.0, 1.0) * 32767.0);
		}
	}
	g.por_segundo = static_cast<int>(g.por_segundo * voz.tom);  // tocar mais devagar engrossa a voz
}

// --- A passada --------------------------------------------------------------------------------

constexpr double QUADRIL = 0.82;  // a altura do quadril, em metros

static double perto(double de, double ate, double passo) { return std::abs(ate - de) <= passo ? ate : de + (ate > de ? passo : -passo); }

static double entre(double a, double b, double t) { return a + (b - a) * t; }

Andar::Andar(const Manequim& corpo, double sorte)
	: altura_(corpo.tamanho), sorte_(sorte), de_quanto_(corpo.de_quanto), torto_(corpo.torto), ocupado_(corpo.ocupado), poses_(corpo.poses), tique_(corpo.tique), medida_(corpo.medida) {
	auto ler = [&corpo](const char* nome, double padrao) { return corpo.passo.get(nome, padrao).f(); };
	abre = ler("abre", 0.4);
	bracos = ler("bracos", 0.8);
	ginga = ler("ginga", 0);
	torce = ler("torce", 0);
	inclina = ler("inclina", 0);
	pula = ler("pula", 0);
	manca = ler("manca", 0);
	arqueia = ler("arqueia", 0);
	tomba = ler("tomba", 0);
	cabeca = ler("cabeca", 0);
	abertos = ler("abertos", 0.105);
	cotovelo = ler("cotovelo", 0);
	um_lado = ler("um_lado", 0);
	pontas = ler("pontas", 0);
	postura = corpo.postura;
	tremor = corpo.tremor;
}

// A pose do cacoete no segundo "vez": entre duas poses gravadas, a reta que liga uma à outra.
Giros Andar::gesto(double vez) const {
	const double onde = vez / 2.6 * static_cast<double>(poses_.size() - 2);
	const size_t i = std::min(static_cast<size_t>(onde), poses_.size() - 3);
	Giros g;
	for (size_t k = 0; k < g.size(); ++k) g[k] = entre(poses_[1 + i][k], poses_[2 + i][k], onde - static_cast<double>(i));
	return g;
}

Pose Andar::passar(double dt, double v) {
	tempo_ += dt;
	Pose p{};
	const double a = abre * std::clamp(v / 1.4, 0.0, 1.75);
	passo_ = perto(passo_, std::clamp(v, 0.0, 1.0), dt * 4.0);
	sossego_ = perto(sossego_, 1.0 - passo_, dt * 2.2);
	fase_ += v * (2.0 * 3.14159265358979 / (4.0 * QUADRIL * altura_ * std::sin(std::max(a, 0.08)))) * dt;
	const double balanco = std::sin(fase_) * a;
	baixou_ = QUADRIL * (1.0 - std::cos(balanco)) - pula * std::abs(std::cos(fase_)) * passo_;
	p.quadril = QUADRIL - baixou_;
	p.perna_e[0] = balanco;
	p.perna_d[0] = -balanco * (1.0 - 0.45 * manca);
	p.perna_e[1] = pontas;
	p.perna_d[1] = -pontas;
	p.perna_e[2] = arqueia * passo_;
	p.perna_d[2] = -p.perna_e[2];

	// O cacoete vem de tantos em tantos segundos, dura 2,6 e só aparece em quem está à toa.
	const double s = suave(0, 1, sossego_), tempo = tempo_ + sorte_ * 3.0;
	const double vez = std::fmod(tempo, tique_.empty() ? de_quanto_ : 4.0 + 0.25 * de_quanto_);  // a doença não espera tanto
	const bool coca = vez < 2.6 && poses_.size() > 2;
	const double c = coca ? suave(0, 0.75, std::sin(3.14159265358979 * vez / 2.6)) * s : 0.0;
	const Giros tique = !coca ? Giros{} : tique_.empty() ? gesto(vez) : tique_de(medida_, tique_, vez, poses_[0], ocupado_);
	const bool agora = c > 0 && vez > 0.25;
	if (agora && !soou_ && !tique_.empty()) barulho_ = Jeitos::SONS.get(tique_, "").s();
	soou_ = agora;
	for (int i = 0; i < 2; ++i) {
		const double espelho = i == 0 ? 1.0 : -1.0;
		const bool preso = i == 1 && ocupado_;
		const double andando = (i == 0 ? -balanco : balanco) * bracos * (preso ? 0.3 : 1.0);
		const double alvo[4] = {andando * (1.0 - um_lado * espelho), 0.0, abertos * espelho, preso ? 0.0 : -cotovelo * passo_};
		double* ombro = i == 0 ? p.braco_e : p.braco_d;
		for (int k = 0; k < 4; ++k) {
			double giro = alvo[k];
			if (!poses_.empty()) giro = entre(giro, poses_[0][4 * i + k], s);
			if (c > 0) giro = entre(giro, tique[4 * i + k], c);
			if (k < 3) ombro[k] = giro;
			else (i == 0 ? p.cotovelo_e : p.cotovelo_d) = giro;
		}
	}
	p.pescoco[0] = 0.02 * std::sin(tempo * 0.5) * s * (1.0 - c) + cabeca * std::sin(fase_ * 2.0) * passo_ + tique[8] * c;
	p.pescoco[1] = 0.16 * std::sin(tempo * 0.23) * std::sin(tempo * 0.11 + 1.0) * s * (1.0 - c) + tique[9] * c;
	p.pescoco[2] = 0.05 * torto_ * s * (1.0 - c) + cabeca * std::cos(fase_) * passo_ + tique[10] * c;
	p.tronco_x = postura + inclina * passo_ + tique[11] * c;
	p.tronco_giro = -torce * std::sin(fase_) * passo_;
	p.tronco_z = 0.012 * tremor * std::sin(tempo_ * 38.0) + 0.018 * std::sin(tempo_ * 0.7 + sorte_) * (1.0 - passo_) + tique[13] * c
		+ passo_ * (-ginga * std::cos(fase_) + 0.09 * manca * std::max(0.0, -std::cos(fase_)) + tomba * std::sin(tempo_ * 1.9 + sorte_));
	p.tronco_y = p.quadril + 0.01 * std::sin(tempo_ * 2.0);  // respirar: 1 cm, devagar
	return p;
}

std::string Andar::tirar_barulho() { return std::exchange(barulho_, {}); }

}  // namespace doutor
