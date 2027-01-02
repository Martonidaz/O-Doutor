// Um valor que pode ser de qualquer tipo, como as variáveis do GDScript.
// As regras do jogo nasceram numa linguagem em que a mesma lista guarda números, textos e outras listas.
// Este arquivo dá ao C++ um tipo assim, para a tradução ficar igual ao original, linha por linha.
// Nada aqui depende do Unreal: as regras compilam e são testadas sozinhas, sem abrir o motor.
#pragma once

#include <cmath>
#include <cstdint>
#include <functional>
#include <memory>
#include <string>
#include <type_traits>
#include <unordered_map>
#include <utility>
#include <vector>

#include "Motor/Api.h"

namespace doutor {

class Var;
struct Objeto;
class Lugar;
using Args = std::vector<Var>;
using Funcao = std::function<Var(const Args&)>;

// Os números são os mesmos do Godot: as partidas guardadas por um abrem no outro.
enum class Tipo : uint8_t { NADA = 0, BOOL = 1, INT = 2, FLOAT = 3, TEXTO = 4, VETOR2 = 5, VETOR2I = 6, RETANGULO = 7, VETOR3 = 9, COR = 20,
	OBJETO = 24, FUNCAO = 25, DICIONARIO = 27, LISTA = 28, BYTES = 29 };

struct Dicionario;

class REGRAS_API Var {
public:
	Var() {}
	Var(const char* texto) : Var(std::string(texto)) {}
	Var(std::string texto);
	// Um molde só para todos os números: bool vira BOOL, inteiros viram INT e os com vírgula viram FLOAT.
	template <class N, std::enable_if_t<std::is_arithmetic_v<N>, int> = 0>
	Var(N n) {
		if constexpr (std::is_same_v<N, bool>) {
			tipo_ = Tipo::BOOL;
			v_.i = n ? 1 : 0;
		} else if constexpr (std::is_integral_v<N>) {
			tipo_ = Tipo::INT;
			v_.i = static_cast<int64_t>(n);
		} else {
			tipo_ = Tipo::FLOAT;
			v_.d = static_cast<double>(n);
		}
	}
	Var(std::shared_ptr<Objeto> objeto);
	Var(const Lugar& lugar);

	static Var lista(std::vector<Var> itens);
	static Var lista_de(const Var& zero, std::vector<Var> itens = {});  // Array[int]: resize() enche de zeros, não de nada
	static Var dicio(std::vector<std::pair<Var, Var>> pares);
	static Var bytes(std::vector<uint8_t> dados = {});
	static Var vector2(const Var& x, const Var& y);
	static Var vector2(const Var& v);  // de Vector2i para Vector2
	static Var vector2i(const Var& x, const Var& y);
	static Var vector3(const Var& x, const Var& y, const Var& z);
	static Var rect2(const Var& x, const Var& y, const Var& largura, const Var& altura);
	static Var color(const Var& hexadecimal);
	static Var de_funcao(Funcao f);

	// --- que valor é este
	Tipo tipo() const { return tipo_; }
	bool nulo() const { return tipo_ == Tipo::NADA; }
	bool numero() const { return tipo_ == Tipo::INT || tipo_ == Tipo::FLOAT || tipo_ == Tipo::BOOL; }
	bool e_do_tipo(const std::string& nome) const;  // "x is String"
	explicit operator bool() const;  // zero, texto vazio e lista vazia são falsos
	int64_t i() const;
	double f() const;
	const std::string& s() const;
	std::string texto() const;  // como str() mostra
	float eixo(int qual) const;  // x, y, z de um vetor, ou r, g, b, a de uma cor
	std::vector<Var>& itens() const;
	Dicionario& dados() const;
	std::vector<uint8_t>& octetos() const;
	std::shared_ptr<Objeto> objeto() const;

	// --- ler e mudar por dentro: caso.at("dia") lê, caso["dia"] = 3 muda
	Var at(const Var& chave) const;
	Lugar operator[](const Var& chave);
	Lugar operator[](const Var& chave) const;  // listas e dicionários mudam mesmo vistos por uma cópia
	void por(const Var& chave, const Var& valor);
	bool contem(const Var& coisa) const;  // "coisa in isto"

	// --- as funções que listas, dicionários, textos e vetores têm no GDScript, com os mesmos nomes
	Var get(const Var& chave, const Var& senao = Var()) const;
	Var get_or_add(const Var& chave, const Var& senao = Var()) const;
	Var has(const Var& chave) const { return contem(chave); }
	Var has_all(const Var& chaves) const;
	Var has_method(const Var& nome) const;
	Var contains(const Var& coisa) const { return contem(coisa); }
	Var size() const;
	Var is_empty() const;
	Var keys() const;
	Var values() const;
	Var find_key(const Var& valor) const;
	Var erase(const Var& coisa) const;
	void clear() const;
	Var duplicate(const Var& fundo = false) const;
	void merge(const Var& outro, const Var& por_cima = false) const;
	Var merged(const Var& outro, const Var& por_cima = false) const;
	void append(const Var& coisa) const;
	void push_front(const Var& coisa) const;
	void insert(const Var& onde, const Var& coisa) const;
	void append_array(const Var& outra) const;
	void assign(const Var& outra) const;
	void resize(const Var& quantos) const;
	void remove_at(const Var& onde) const;
	Var pop_front() const;
	Var pop_back() const;
	Var front() const;
	Var back() const;
	Var slice(const Var& de, const Var& ate = int64_t(INT32_MAX)) const;
	Var find(const Var& coisa, const Var& de = 0) const;
	Var rfind(const Var& coisa) const;
	Var find_custom(const Var& serve) const;
	Var count(const Var& coisa) const;
	void reverse() const;
	void sort() const;
	void sort_custom(const Var& vem_antes) const;
	Var max() const;
	Var max(const Var& b) const;  // de dois vetores, o maior em cada eixo
	Var min() const;
	Var filter(const Var& f) const;
	Var map(const Var& f) const;
	Var any(const Var& f) const;
	Var all(const Var& f) const;
	Var reduce(const Var& f) const;
	Var reduce(const Var& f, const Var& comeco) const;
	Var join(const Var& partes) const;
	Var format(const Var& valores) const;
	Var begins_with(const Var& t) const;
	Var ends_with(const Var& t) const;
	Var split(const Var& por = "", const Var& vazios = true) const;
	Var get_slice(const Var& por, const Var& qual) const;
	Var get_slice_count(const Var& por) const;
	Var replace(const Var& de, const Var& para) const;
	Var to_upper() const;
	Var to_lower() const;
	Var capitalize() const;  // "cabra da peste" vira "Cabra Da Peste"
	Var strip_edges() const;
	Var left(const Var& n) const;
	Var right(const Var& n) const;
	Var substr(const Var& de, const Var& n = -1) const;
	Var trim_prefix(const Var& t) const;
	Var trim_suffix(const Var& t) const;
	Var repeat(const Var& vezes) const;
	Var hex_encode() const;
	Var md5_text() const;  // o nome do arquivo de cada fala gravada
	Var is_valid_int() const;
	Var to_int() const;
	Var to_utf8_buffer() const;
	Var unicode_at(const Var& i) const;
	Var get_base_dir() const;
	Var path_join(const Var& resto) const;
	Var hash() const;
	Var length() const;  // letras de um texto ou tamanho de um vetor
	Var length_squared() const;
	Var distance_to(const Var& b) const;
	Var dot(const Var& b) const;
	Var cross(const Var& b) const;
	Var orthogonal() const;
	Var cubic_interpolate(const Var& ate, const Var& antes, const Var& depois, const Var& t) const;
	Var move_toward(const Var& ate, const Var& passo) const;
	Var limit_length(const Var& maximo) const;
	Var normalized() const;
	Var rotated(const Var& eixo_ou_angulo, const Var& angulo = Var()) const;
	Var lerp(const Var& ate, const Var& t) const;
	Var lightened(const Var& quanto) const;
	Var darkened(const Var& quanto) const;
	Var get_luminance() const;
	Var to_html(const Var& com_transparencia = true) const;
	Var pick_random() const;
	Var has_point(const Var& ponto) const;
	Var clamp(const Var& de, const Var& ate) const;
	Var is_zero_approx() const;
	Var is_equal_approx(const Var& b) const;

	// --- chamar
	template <class... A>
	Var call(const A&... a) const { return chamar({Var(a)...}); }
	Var chamar(const Args& a) const;
	// f.bind(x): a mesma função, com x já posto no fim
	template <class... A>
	Var bind(const A&... a) const {
		return de_funcao([f = *this, fixos = Args{Var(a)...}](const Args& b) {
			Args tudo = b;
			tudo.insert(tudo.end(), fixos.begin(), fixos.end());
			return f.chamar(tudo);
		});
	}
	Var unbind(const Var& quantos) const;  // a mesma função, sem receber os últimos valores
	Var is_valid() const { return tipo_ == Tipo::FUNCAO; }
	Var chama(const std::string& nome, const Args& a) const;  // um método do objeto, pelo nome
	// Os objetos de sorteio: dado.randf()
	Var randf() const { return chama("randf", {}); }

	Var& operator+=(const Var& b);
	Var& operator-=(const Var& b);
	Var& operator*=(const Var& b);
	Var& operator/=(const Var& b);
	Var& operator%=(const Var& b);
	Var& operator|=(const Var& b);
	Var& operator&=(const Var& b);

	uint32_t resumo() const;  // o mesmo número que hash() dá no Godot

private:
	Tipo tipo_ = Tipo::NADA;
	// Nas listas, "i" diz o que resize() põe nos lugares novos: 0 é nada, os outros são o número de um Tipo.
	union { int64_t i; double d; float e[4]; int32_t n[2]; } v_ = {0};
	std::shared_ptr<void> ref_;  // texto, lista, dicionário, bytes, objeto ou função
};

REGRAS_API bool operator==(const Var& a, const Var& b);
REGRAS_API bool operator<(const Var& a, const Var& b);
inline bool operator!=(const Var& a, const Var& b) { return !(a == b); }
inline bool operator>(const Var& a, const Var& b) { return b < a; }
REGRAS_API bool operator<=(const Var& a, const Var& b);
inline bool operator>=(const Var& a, const Var& b) { return b <= a; }
REGRAS_API Var operator+(const Var& a, const Var& b);
REGRAS_API Var operator-(const Var& a, const Var& b);
REGRAS_API Var operator*(const Var& a, const Var& b);
REGRAS_API Var operator/(const Var& a, const Var& b);
REGRAS_API Var operator%(const Var& a, const Var& b);
REGRAS_API Var operator|(const Var& a, const Var& b);
REGRAS_API Var operator&(const Var& a, const Var& b);
REGRAS_API Var operator^(const Var& a, const Var& b);
REGRAS_API Var operator<<(const Var& a, const Var& b);
REGRAS_API Var operator>>(const Var& a, const Var& b);
REGRAS_API Var operator-(const Var& a);
REGRAS_API Var operator+(const Var& a);
REGRAS_API Var operator~(const Var& a);
inline Var operator""_t(const char* texto, size_t n) { return Var(std::string(texto, n)); }

// Um lugar dentro de outra coisa: o lado esquerdo de caso["dia"] = 3.
class REGRAS_API Lugar {
public:
	Lugar(Var* dono, const Var& chave) : dono_(dono), chave_(chave) {}
	Lugar(const Var& copia, const Var& chave) : copia_(copia), dono_(&copia_), chave_(chave) {}
	Lugar(const Lugar&) = delete;
	Var ler() const { return dono_->at(chave_); }
	void operator=(const Var& v) { dono_->por(chave_, v); }
	void operator=(const Lugar& v) { dono_->por(chave_, v.ler()); }
	void operator+=(const Var& v) { dono_->por(chave_, ler() + v); }
	void operator-=(const Var& v) { dono_->por(chave_, ler() - v); }
	void operator*=(const Var& v) { dono_->por(chave_, ler() * v); }
	void operator/=(const Var& v) { dono_->por(chave_, ler() / v); }
	void operator|=(const Var& v) { dono_->por(chave_, ler() | v); }
	void operator&=(const Var& v) { dono_->por(chave_, ler() & v); }

private:
	Var copia_;
	Var* dono_;  // vale até o fim da frase, e é só nela que um Lugar existe
	Var chave_;
};

// --- Variáveis que não mudam de tipo ------------------------------------------
// "var x: int" no GDScript: o que for guardado vira inteiro, mesmo que a conta tenha dado 3,7.

template <class Regra>
struct Tipada : Var {
	Tipada() : Var(Regra::converter(Var())) {}
	Tipada(const Var& v) : Var(Regra::converter(v)) {}
	Tipada(const Lugar& v) : Var(Regra::converter(v.ler())) {}
	Tipada(const char* v) : Var(Regra::converter(Var(v))) {}
	template <class N, std::enable_if_t<std::is_arithmetic_v<N>, int> = 0>
	Tipada(N v) : Var(Regra::converter(Var(v))) {}
	Tipada(const Tipada&) = default;
	Tipada& operator=(const Tipada&) = default;
	Tipada& operator=(const Var& v) { Var::operator=(Regra::converter(v)); return *this; }
	Tipada& operator=(const Lugar& v) { return *this = v.ler(); }
	Tipada& operator=(const char* v) { return *this = Var(v); }
	template <class N, std::enable_if_t<std::is_arithmetic_v<N>, int> = 0>
	Tipada& operator=(N v) { return *this = Var(v); }
	Tipada& operator+=(const Var& v) { return *this = *this + v; }
	Tipada& operator-=(const Var& v) { return *this = *this - v; }
	Tipada& operator*=(const Var& v) { return *this = *this * v; }
	Tipada& operator/=(const Var& v) { return *this = *this / v; }
};
struct ParaInt { static Var converter(const Var& v) { return v.i(); } };
struct ParaFlu { static Var converter(const Var& v) { return v.f(); } };
struct ParaBol { static Var converter(const Var& v) { return static_cast<bool>(v); } };
struct ParaTex { static Var converter(const Var& v) { return v.nulo() ? Var("") : v.tipo() == Tipo::TEXTO ? v : Var(v.texto()); } };
using Int = Tipada<ParaInt>;
using Flu = Tipada<ParaFlu>;
using Bol = Tipada<ParaBol>;
using Tex = Tipada<ParaTex>;

// "var x := conta": o tipo é o do primeiro valor.
struct REGRAS_API Fixo : Var {
	template <class T>
	Fixo(const T& v) : Var(v) {}
	Fixo(const Fixo&) = default;
	Fixo& operator=(const Fixo& v) { return *this = static_cast<const Var&>(v); }
	Fixo& operator=(const Var& v);
	Fixo& operator=(const Lugar& v) { return *this = v.ler(); }
	Fixo& operator=(const char* v) { return *this = Var(v); }
	template <class N, std::enable_if_t<std::is_arithmetic_v<N>, int> = 0>
	Fixo& operator=(N v) { return *this = Var(v); }
	Fixo& operator+=(const Var& v) { return *this = *this + v; }
	Fixo& operator-=(const Var& v) { return *this = *this - v; }
	Fixo& operator*=(const Var& v) { return *this = *this * v; }
	Fixo& operator/=(const Var& v) { return *this = *this / v; }
};

// --- Dicionário: guarda a ordem em que as chaves entraram, como no GDScript ------

struct ResumoDeVar { size_t operator()(const Var& v) const; };
struct MesmaChave { bool operator()(const Var& a, const Var& b) const { return a.tipo() == b.tipo() && a == b; } };

struct REGRAS_API Dicionario {
	std::vector<std::pair<Var, Var>> pares;
	std::unordered_map<Var, size_t, ResumoDeVar, MesmaChave> onde;
	Var* achar(const Var& chave);
	void por(const Var& chave, const Var& valor);
	bool tirar(const Var& chave);
};

// --- Objetos -------------------------------------------------------------------

struct REGRAS_API Objeto : std::enable_shared_from_this<Objeto> {
	Objeto();
	virtual ~Objeto() {}
	virtual Var le(const Var& nome) const;
	virtual void por(const Var& nome, const Var& valor);
	virtual Var chama(const std::string& nome, const Args& a);
	virtual bool tem(const std::string&) const { return false; }
	virtual bool tem_metodo(const std::string&) const { return false; }
	virtual Var vezes(const Var&) const { return Var(); }  // giro * vetor. Os outros objetos não entram em contas
	Var eu();
};

template <class T, class... A>
Var novo(A&&... a) { return Var(std::static_pointer_cast<Objeto>(std::make_shared<T>(std::forward<A>(a)...))); }

// O sorteio do Godot, número por número: a mesma semente dá a mesma partida nos dois motores.
struct REGRAS_API Dado : Objeto {
	uint64_t estado = 0, passo = 0, semente = 0;
	Dado();
	void semear(uint64_t s);
	uint32_t randi();
	uint32_t ate(uint32_t limite);
	float randf();
	float randfn(float media, float desvio);
	void embaralhar_a_semente();  // randomize(): a partir daqui a sorte é de verdade
	Var le(const Var& nome) const override;
	void por(const Var& nome, const Var& valor) override;
	Var chama(const std::string& nome, const Args& a) override;
	bool tem(const std::string& nome) const override { return nome == "seed" || nome == "state"; }
};

template <class T>
struct Campo { Var (*le)(const T&); void (*por)(T&, const Var&); };
template <class T>
using Campos = std::unordered_map<std::string, Campo<T>>;
template <class T>
using Metodos = std::unordered_map<std::string, Var (*)(T&, const Args&)>;

template <class M>
struct DonoDe;
template <class T, class V>
struct DonoDe<V T::*> { using tipo = T; };
template <auto M>
auto campo() {
	using T = typename DonoDe<decltype(M)>::tipo;
	return Campo<T>{[](const T& e) -> Var { return e.*M; }, [](T& e, const Var& v) { e.*M = v; }};
}

REGRAS_API void erro(const std::string& texto);
REGRAS_API int& erros();  // quantos já houve: os testes exigem zero
REGRAS_API extern void (*ao_errar)(const std::string& texto);  // no Unreal, escreve no registro do motor

template <class T>
Var ler_campo(const Campos<T>& tabela, const T& dono, const Var& nome) {
	auto achado = tabela.find(nome.s());
	if (achado == tabela.end()) {
		if (dono.tem_metodo(nome.s())) {  // uma função usada como valor: lista.filter(partida.vivo)
			Var quem = const_cast<T&>(dono).eu();
			return Var::de_funcao([quem, qual = nome.s()](const Args& a) { return quem.chama(qual, a); });
		}
		erro("campo que não existe: " + nome.s());
		return Var();
	}
	return achado->second.le(dono);
}
template <class T>
void por_campo(const Campos<T>& tabela, T& dono, const Var& nome, const Var& valor) {
	auto achado = tabela.find(nome.s());
	if (achado == tabela.end() || !achado->second.por) {
		erro("campo que não se muda: " + nome.s());
		return;
	}
	achado->second.por(dono, valor);
}
template <class T>
Var chamar_metodo(const Metodos<T>& tabela, T& dono, const std::string& nome, const Args& a) {
	auto achado = tabela.find(nome);
	if (achado == tabela.end()) {
		if (nome == "free" || nome == "queue_free") {  // aqui a memória se solta sozinha
			return Var();
		}
		erro("método que não existe: " + nome);
		return Var();
	}
	return achado->second(dono, a);
}

// Uma classe só de contas, usada como valor: load("res://regras/posse.gd").meus(partida)
struct REGRAS_API Classe : Objeto {
	using Tabela = std::unordered_map<std::string, Var (*)(const Args&)>;
	struct REGRAS_API Registro { Registro(const char* arquivo, Tabela tabela, void (*preparar)()); };
	Tabela tabela;
	static Var de(const Var& caminho);
	static bool existe(const Var& caminho);
	static void preparar_todas();
	Var chama(const std::string& nome, const Args& a) override;
	bool tem_metodo(const std::string& nome) const override { return tabela.count(nome) > 0; }
};

// Chame uma vez, antes de usar qualquer regra: dá o valor de todas as tabelas.
REGRAS_API void comecar_regras();

// Um aviso para quem estiver ouvindo.
struct REGRAS_API Sinal {
	struct Ligacao { Var funcao; bool uma_vez; };
	std::vector<Ligacao> quem_ouve;
	void connect(Funcao f) { quem_ouve.push_back({Var::de_funcao(std::move(f)), false}); }
	void emit(const Args& a);
	Var valor();  // para ligar pelo nome: partida.at("desistiu").chama("connect", {funcao})
};

// EmOrdem{f, a(), b()}: entre chaves, o C++ é obrigado a fazer a() antes de b(). Entre parênteses, não é.
template <class F, class... A>
struct EmOrdem {
	Var resposta;
	EmOrdem(const F& f, const A&... a) {
		if constexpr (std::is_void_v<decltype(f(a...))>) {
			f(a...);
		} else {
			resposta = Var(f(a...));
		}
	}
	Var valor() const { return resposta; }
};

// --- Funções como valor ----------------------------------------------------------

template <class F, class V, class... A, size_t... I>
Var chamar_com(const F& f, const Args& a, std::index_sequence<I...>) {
	static const Var nada;
	if constexpr (std::is_void_v<V>) {
		f(A(I < a.size() ? a[I] : nada)...);
		return Var();
	} else {
		return f(A(I < a.size() ? a[I] : nada)...);
	}
}
template <class F, class C, class V, class... A>
Var funcao_(F f, V (C::*)(A...) const) {
	return Var::de_funcao([f](const Args& a) -> Var { return chamar_com<F, V, A...>(f, a, std::index_sequence_for<A...>{}); });
}
template <class F>
Var funcao(F f) { return funcao_(f, &F::operator()); }

// --- for x in coisa --------------------------------------------------------------

class REGRAS_API Cada {
public:
	explicit Cada(const Var& coisa) : coisa_(coisa) {}
	struct Passo {
		const Cada* c;
		int64_t i;
		Var operator*() const { return c->item(i); }
		void operator++() { ++i; }
		bool operator!=(const Passo&) const { return i < c->quantos(); }  // olha o tamanho de agora: a lista pode mudar no meio
	};
	Passo begin() const { return {this, 0}; }
	Passo end() const { return {this, -1}; }
	Var item(int64_t i) const;
	int64_t quantos() const;

private:
	Var coisa_;
};
inline Cada cada(const Var& coisa) { return Cada(coisa); }

// --- As funções soltas do GDScript, com um _ no fim para não brigar com as do C++ ----

constexpr double PI_ = 3.1415926535897932384626433833;
constexpr double TAU_ = 6.2831853071795864769252867666;
constexpr double INF_ = HUGE_VAL;

REGRAS_API Var abs_(const Var& a);
REGRAS_API Var min_(const Var& a, const Var& b);
REGRAS_API Var max_(const Var& a, const Var& b);
inline Var absf_(const Var& a) { return std::fabs(a.f()); }
inline Var absi_(const Var& a) { return std::llabs(a.i()); }
inline Var maxi_(const Var& a, const Var& b) { return a.i() > b.i() ? a.i() : b.i(); }
inline Var mini_(const Var& a, const Var& b) { return a.i() < b.i() ? a.i() : b.i(); }
inline Var maxf_(const Var& a, const Var& b) { return a.f() > b.f() ? a.f() : b.f(); }
inline Var minf_(const Var& a, const Var& b) { return a.f() < b.f() ? a.f() : b.f(); }
inline Var clampi_(const Var& v, const Var& a, const Var& b) { return v.i() < a.i() ? a.i() : v.i() > b.i() ? b.i() : v.i(); }
inline Var clampf_(const Var& v, const Var& a, const Var& b) { return v.f() < a.f() ? a.f() : v.f() > b.f() ? b.f() : v.f(); }
inline Var floori_(const Var& a) { return static_cast<int64_t>(std::floor(a.f())); }
inline Var ceili_(const Var& a) { return static_cast<int64_t>(std::ceil(a.f())); }
inline Var roundi_(const Var& a) { return static_cast<int64_t>(std::round(a.f())); }
inline Var floorf_(const Var& a) { return std::floor(a.f()); }
inline Var ceilf_(const Var& a) { return std::ceil(a.f()); }
inline Var roundf_(const Var& a) { return std::round(a.f()); }
inline Var sin_(const Var& a) { return std::sin(a.f()); }
inline Var cos_(const Var& a) { return std::cos(a.f()); }
inline Var acos_(const Var& a) { return std::acos(a.f()); }
inline Var exp_(const Var& a) { return std::exp(a.f()); }
inline Var log_(const Var& a) { return std::log(a.f()); }
inline Var sqrt_(const Var& a) { return std::sqrt(a.f()); }
inline Var deg_to_rad_(const Var& a) { return a.f() * (PI_ / 180.0); }
inline Var rad_to_deg_(const Var& a) { return a.f() * (180.0 / PI_); }
inline Var pow_(const Var& a, const Var& b) { return std::pow(a.f(), b.f()); }
inline Var atan2_(const Var& a, const Var& b) { return std::atan2(a.f(), b.f()); }
inline Var signi_(const Var& a) { return a.i() > 0 ? 1 : a.i() < 0 ? -1 : 0; }
inline Var signf_(const Var& a) { return a.f() > 0 ? 1.0 : a.f() < 0 ? -1.0 : 0.0; }
// A curva que passa por quatro pontos: "antes" e "depois" dizem com que inclinação ela chega e sai.
template <class N>
N cubica(N de, N ate, N antes, N depois, N t) {
	return N(0.5) * ((de * N(2)) + (-antes + ate) * t + (N(2) * antes - N(5) * de + N(4) * ate - depois) * (t * t) + (-antes + N(3) * de - N(3) * ate + depois) * (t * t * t));
}
inline Var cubic_interpolate_(const Var& de, const Var& ate, const Var& antes, const Var& depois, const Var& t) {
	return cubica(de.f(), ate.f(), antes.f(), depois.f(), t.f());
}
inline Var move_toward_(const Var& de, const Var& ate, const Var& passo) {
	const double falta = ate.f() - de.f();
	return std::fabs(falta) <= passo.f() ? ate.f() : de.f() + (falta > 0 ? passo.f() : -passo.f());
}
REGRAS_API Var lerp_angle_(const Var& de, const Var& ate, const Var& t);
inline Var lerpf_(const Var& a, const Var& b, const Var& t) { return a.f() + (b.f() - a.f()) * t.f(); }
inline Var is_equal_approx_(const Var& a, const Var& b) {
	const double folga = 0.00001 * std::fabs(a.f());
	return a.f() == b.f() || std::fabs(a.f() - b.f()) < (folga < 0.00001 ? 0.00001 : folga);
}
REGRAS_API Var fposmod_(const Var& a, const Var& b);
REGRAS_API Var posmod_(const Var& a, const Var& b);
REGRAS_API Var smoothstep_(const Var& de, const Var& ate, const Var& x);
REGRAS_API Var snappedf_(const Var& a, const Var& passo);
REGRAS_API Var range_(const Var& a);
REGRAS_API Var range_(const Var& a, const Var& b, const Var& passo = 1);
REGRAS_API Var str_(const Var& a);
REGRAS_API Var hash_(const Var& a);
REGRAS_API Var typeof_(const Var& a);
REGRAS_API Var copia_de(const Var& a);
REGRAS_API Dado& dado_geral();  // o de randi() e randf() soltos
inline Var randi_() { return dado_geral().randi(); }
// seed(n) do GDScript: repete a sorte geral do motor
inline void seed_(const Var& n) { dado_geral().semear(static_cast<uint64_t>(n.i())); }
inline Var randf_() { return dado_geral().randf(); }
REGRAS_API Var rand_from_seed_(const Var& semente);
REGRAS_API Var error_string_(const Var& codigo);
REGRAS_API void push_warning_(const Var& texto);
REGRAS_API void push_error_(const Var& texto);
REGRAS_API void print_(const Var& a, const Var& b = "", const Var& c = "", const Var& d = "", const Var& e = "", const Var& f = "");

// --- Os vetores prontos e o que fala com o computador --------------------------------

struct REGRAS_API Vector2 {
	static const Var ZERO_, RIGHT_;
	static Var from_angle(const Var& angulo);
};
struct REGRAS_API Vector3 { static const Var ZERO_, ONE_, UP_, DOWN_, RIGHT_, INF_; };
struct REGRAS_API Color {
	static const Var WHITE_;
	static Var from_hsv(const Var& matiz, const Var& viva, const Var& clara);
	static Var html_is_valid(const Var& texto);
};
// Um giro: para onde vão os três eixos. giro * vetor gira o vetor.
struct REGRAS_API Basis : Objeto {
	static const Var IDENTITY_;
	static Var from_euler(const Var& giros);  // primeiro em z, depois em x, depois em y, como no Godot
	float x[3] = {1, 0, 0}, y[3] = {0, 1, 0}, z[3] = {0, 0, 1};
	Basis() {}
	Basis(const Var& ex, const Var& ey, const Var& ez);
	Var vezes(const Var& v) const override;
	Var chama(const std::string& nome, const Args& a) override;  // get_euler
};

struct REGRAS_API FileAccess {
	static const Var READ_, WRITE_, READ_WRITE_;
	static Var open(const Var& caminho, const Var& modo);
	static Var file_exists(const Var& caminho);
	static Var get_file_as_string(const Var& caminho);
	static Var get_modified_time(const Var& caminho);
	static Var get_open_error();
};
struct REGRAS_API DirAccess {
	static Var make_dir_recursive_absolute(const Var& caminho);
	static Var dir_exists_absolute(const Var& caminho);
	static Var remove_absolute(const Var& caminho);
	static Var rename_absolute(const Var& de, const Var& para);
};
struct REGRAS_API JSON {
	static Var parse_string(const Var& texto);
	static Var stringify(const Var& valor, const Var& recuo = "", const Var& em_ordem = true);
};
struct REGRAS_API Crypto : Objeto {
	static Var new_() { return novo<Crypto>(); }
	Var chama(const std::string& nome, const Args& a) override;  // generate_random_bytes
};
struct REGRAS_API ProjectSettings {
	static Var globalize_path(const Var& caminho);
};
struct REGRAS_API Time {
	static Var get_unix_time_from_datetime_string(const Var& texto);
	static Var get_date_dict_from_unix_time(const Var& segundos);
	static Var get_ticks_msec();
};
struct REGRAS_API ResourceLoader {
	static Var exists(const Var& caminho) { return Classe::existe(caminho) || FileAccess::file_exists(caminho); }
};

// Onde ficam, neste aparelho, a pasta do jogo (res://) e a do jogador (user://).
struct REGRAS_API Pastas {
	static std::string do_jogo, do_jogador;
	static bool (*ler_arquivo)(const std::string& caminho, std::string& conteudo);  // o Unreal troca por um que lê de dentro do pacote
	static std::string traduzir(const std::string& caminho);
};

// O formato binário do Godot, em que as partidas são guardadas.
REGRAS_API std::string embrulhar(const Var& valor);
REGRAS_API bool desembrulhar(const std::string& dados, size_t& onde, Var& valor);

}  // namespace doutor
