// Objetos, sorteios e as classes procuradas pelo nome.
#include "Motor/Var.h"

#include <algorithm>
#include <chrono>
#include <cstring>

namespace doutor {

Objeto::Objeto() { Classe::preparar_todas(); }

Var Objeto::le(const Var& nome) const {
	erro("este objeto não tem " + nome.texto());
	return Var();
}
void Objeto::por(const Var& nome, const Var&) { erro("este objeto não tem " + nome.texto()); }
Var Objeto::chama(const std::string& nome, const Args&) {
	if (nome == "free" || nome == "queue_free") {  // aqui a memória se solta sozinha, quando ninguém mais usa o objeto
		return Var();
	}
	erro("este objeto não sabe " + nome);
	return Var();
}

// O próprio objeto, como valor. Quem foi criado solto, sem novo<>(), é emprestado e não é apagado por ninguém.
Var Objeto::eu() {
	if (std::shared_ptr<Objeto> meu = weak_from_this().lock()) {
		return Var(meu);
	}
	return Var(std::shared_ptr<Objeto>(this, [](Objeto*) {}));
}

// Vai sobre uma cópia da lista: quem ouve pode desligar a si mesmo, ou apagar o botão que avisou.
void Sinal::emit(const Args& a) {
	const std::vector<Ligacao> agora = quem_ouve;
	quem_ouve.erase(std::remove_if(quem_ouve.begin(), quem_ouve.end(), [](const Ligacao& l) { return l.uma_vez; }), quem_ouve.end());
	for (const Ligacao& l : agora) {
		l.funcao.chamar(a);
	}
}

struct LigarSinal : Objeto {
	Sinal* sinal;
	explicit LigarSinal(Sinal* s) : sinal(s) {}
	Var le(const Var& nome) const override {  // botao.pressed.connect(terminou.emit)
		return Var::de_funcao([s = sinal, qual = nome.s()](const Args& a) { return LigarSinal(s).chama(qual, a); });
	}
	Var chama(const std::string& nome, const Args& a) override {
		if (nome == "connect") {
			sinal->quem_ouve.push_back({a[0], a.size() > 1 && a[1].i() == 4});  // 4 é CONNECT_ONE_SHOT
			return Var();
		}
		if (nome == "emit") {
			sinal->emit(a);
			return Var();
		}
		if (nome == "disconnect") {
			auto& l = sinal->quem_ouve;
			l.erase(std::remove_if(l.begin(), l.end(), [&a](const Sinal::Ligacao& x) { return x.funcao == a[0]; }), l.end());
			return Var();
		}
		if (nome == "get_connections") {
			Var lista = Var::lista({});
			for (const Sinal::Ligacao& l : sinal->quem_ouve) {
				lista.append(Var::dicio({{"callable", l.funcao}}));
			}
			return lista;
		}
		return Objeto::chama(nome, a);
	}
};
Var Sinal::valor() { return novo<LigarSinal>(this); }

// --- O dado --------------------------------------------------------------------------
// PCG32, de M. E. O'Neill (pcg-random.org, licença Apache 2.0), como o Godot o usa em core/math/random_pcg.h (MIT).
// Cada número sai do estado atual, e o estado anda sempre pela mesma conta: por isso a mesma semente repete a sorte.

Dado::Dado() { embaralhar_a_semente(); }

void Dado::semear(uint64_t s) {
	semente = s;
	estado = 0;
	passo = (1442695040888963407ULL << 1) | 1;
	randi();
	estado += s;
	randi();
}

void Dado::embaralhar_a_semente() {
	static uint64_t mais = 0;
	semear(static_cast<uint64_t>(std::chrono::high_resolution_clock::now().time_since_epoch().count()) * 6364136223846793005ULL + ++mais);
}

uint32_t Dado::randi() {
	const uint64_t velho = estado;
	estado = velho * 6364136223846793005ULL + (passo | 1);
	const uint32_t x = static_cast<uint32_t>(((velho >> 18) ^ velho) >> 27);
	const uint32_t gira = static_cast<uint32_t>(velho >> 59);
	return x >> gira | x << ((32 - gira) & 31);
}

// De 0 a limite - 1. Joga fora os poucos números que fariam uns saírem mais do que outros.
uint32_t Dado::ate(uint32_t limite) {
	const uint32_t corte = (0u - limite) % limite;
	while (true) {
		const uint32_t n = randi();
		if (n >= corte) {
			return n % limite;
		}
	}
}

static int zeros_na_frente(uint32_t n) {
	int z = 0;
	for (uint32_t m = 0x80000000u; m && !(n & m); m >>= 1) {
		++z;
	}
	return z;
}

float Dado::randf() {
	const uint32_t a = randi();
	if (a == 0) {
		return 0;
	}
	return std::ldexp(static_cast<float>(randi() | 0x80000001u), -32 - zeros_na_frente(a));
}

// Sorteio em forma de sino (Box-Muller): perto da média quase sempre, longe dela quase nunca.
float Dado::randfn(float media, float desvio) {
	float a = randf();
	if (a < 0.00001f) {
		a += 0.00001f;
	}
	const float volta = std::cos(static_cast<float>(TAU_) * randf());
	return static_cast<float>(media + desvio * (volta * std::sqrt(-2.0 * std::log(a))));
}

Var Dado::le(const Var& nome) const { return static_cast<int64_t>(nome.s() == "state" ? estado : semente); }
void Dado::por(const Var& nome, const Var& valor) {
	if (nome.s() == "state") {
		estado = static_cast<uint64_t>(valor.i());
	} else {
		semear(static_cast<uint64_t>(valor.i()));
	}
}

Var Dado::chama(const std::string& nome, const Args& a) {
	if (nome == "randf") {
		return randf();
	}
	if (nome == "randi") {
		return randi();
	}
	if (nome == "randi_range") {
		const int64_t x = a[0].i(), y = a[1].i();
		if (x == y) {
			return x;
		}
		const int64_t menor = x < y ? x : y, maior = x < y ? y : x;
		return static_cast<int64_t>(ate(static_cast<uint32_t>(maior - menor) + 1)) + menor;
	}
	if (nome == "randf_range") {
		const float de = static_cast<float>(a[0].f()), para = static_cast<float>(a[1].f());
		return randf() * (para - de) + de;
	}
	if (nome == "randfn") {
		return randfn(a.size() > 0 ? static_cast<float>(a[0].f()) : 0.0f, a.size() > 1 ? static_cast<float>(a[1].f()) : 1.0f);
	}
	if (nome == "randomize") {
		embaralhar_a_semente();
		return Var();
	}
	return Objeto::chama(nome, a);
}

Dado& dado_geral() {
	static Dado d;
	return d;
}

Var rand_from_seed_(const Var& s) {
	Dado d;
	d.semear(static_cast<uint64_t>(s.i()));
	const uint32_t n = d.randi();
	return Var::lista({Var(n), Var(static_cast<int64_t>(d.semente))});
}

// --- As classes, pelo nome do arquivo ----------------------------------------------------

struct Registrada { std::shared_ptr<Classe> classe; void (*preparar)(); };
static std::unordered_map<std::string, Registrada>& registradas() {
	static std::unordered_map<std::string, Registrada> todas;
	return todas;
}

Classe::Registro::Registro(const char* arquivo, Tabela tabela, void (*preparar)()) {
	// Sem passar por Objeto::Objeto com tudo pronto: aqui o programa ainda está abrindo, e as tabelas ainda não existem.
	auto nova = std::make_shared<Classe>();
	nova->tabela = std::move(tabela);
	registradas()[arquivo] = {nova, preparar};
}

static bool aberto = false;  // vira verdadeiro quando alguém pede as tabelas pela primeira vez

void Classe::preparar_todas() {
	static bool pronto = false;
	if (pronto || !aberto) {
		return;
	}
	pronto = true;
	for (auto& par : registradas()) {
		par.second.preparar();
	}
}

void comecar_regras() {
	aberto = true;
	Classe::preparar_todas();
}

static std::string nome_do_arquivo(const std::string& caminho) {
	const size_t barra = caminho.find_last_of('/');
	const std::string nome = barra == std::string::npos ? caminho : caminho.substr(barra + 1);
	return nome.substr(0, nome.find('.'));
}

bool Classe::existe(const Var& caminho) { return registradas().count(nome_do_arquivo(caminho.s())) > 0; }

Var Classe::de(const Var& caminho) {
	auto achada = registradas().find(nome_do_arquivo(caminho.s()));
	if (achada == registradas().end()) {
		erro("classe que não existe: " + caminho.s());
		return Var();
	}
	return Var(std::static_pointer_cast<Objeto>(achada->second.classe));
}

Var Classe::chama(const std::string& nome, const Args& a) {
	auto achado = tabela.find(nome == "instantiate" ? "new" : nome);  // uma cena do Godot também vira uma classe
	return achado == tabela.end() ? Objeto::chama(nome, a) : achado->second(a);
}

}  // namespace doutor
