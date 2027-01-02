#include "Motor/Var.h"

#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cstring>

namespace doutor {

// --- Erros -----------------------------------------------------------------------

void (*ao_errar)(const std::string& texto) = nullptr;

int& erros() {
	static int n = 0;
	return n;
}

void erro(const std::string& texto) {
	++erros();
	if (ao_errar) {
		ao_errar(texto);
	} else {
		std::fprintf(stderr, "ERRO: %s\n", texto.c_str());
	}
}

// --- Letras: os textos são UTF-8, em que um "ç" ocupa dois bytes ----------------------

static size_t passo_da_letra(unsigned char c) { return c < 0x80 ? 1 : c < 0xE0 ? 2 : c < 0xF0 ? 3 : 4; }

static std::vector<std::string> letras(const std::string& t) {
	std::vector<std::string> v;
	for (size_t i = 0; i < t.size();) {
		const size_t n = passo_da_letra(static_cast<unsigned char>(t[i]));
		v.push_back(t.substr(i, n));
		i += n;
	}
	return v;
}

static uint32_t codigo(const std::string& l) {
	const unsigned char c = static_cast<unsigned char>(l[0]);
	if (l.size() == 1) {
		return c;
	}
	uint32_t n = c & (0xFF >> (l.size() + 1));
	for (size_t i = 1; i < l.size(); ++i) {
		n = n << 6 | (static_cast<unsigned char>(l[i]) & 0x3F);
	}
	return n;
}

static std::string de_codigo(uint32_t n) {
	std::string t;
	if (n < 0x80) {
		t += static_cast<char>(n);
	} else if (n < 0x800) {
		t += static_cast<char>(0xC0 | n >> 6);
		t += static_cast<char>(0x80 | (n & 0x3F));
	} else if (n < 0x10000) {
		t += static_cast<char>(0xE0 | n >> 12);
		t += static_cast<char>(0x80 | (n >> 6 & 0x3F));
		t += static_cast<char>(0x80 | (n & 0x3F));
	} else {
		t += static_cast<char>(0xF0 | n >> 18);
		t += static_cast<char>(0x80 | (n >> 12 & 0x3F));
		t += static_cast<char>(0x80 | (n >> 6 & 0x3F));
		t += static_cast<char>(0x80 | (n & 0x3F));
	}
	return t;
}

static std::string caixa(const std::string& t, bool alta) {
	std::string r;
	for (const std::string& l : letras(t)) {
		uint32_t n = codigo(l);
		// O alfabeto comum e as letras com acento do português (de À a Þ e de à a þ), menos os sinais × e ÷.
		if (alta && ((n >= 'a' && n <= 'z') || (n >= 0xE0 && n <= 0xFE && n != 0xF7))) {
			n -= 32;
		} else if (!alta && ((n >= 'A' && n <= 'Z') || (n >= 0xC0 && n <= 0xDE && n != 0xD7))) {
			n += 32;
		}
		r += de_codigo(n);
	}
	return r;
}

// --- Criar -----------------------------------------------------------------------

Var::Var(std::string texto) : tipo_(Tipo::TEXTO), ref_(std::make_shared<std::string>(std::move(texto))) {}
Var::Var(std::shared_ptr<Objeto> objeto) : tipo_(objeto ? Tipo::OBJETO : Tipo::NADA), ref_(std::move(objeto)) {}
Var::Var(const Lugar& lugar) : Var(lugar.ler()) {}

Var Var::lista(std::vector<Var> itens) {
	Var v;
	v.tipo_ = Tipo::LISTA;
	v.ref_ = std::make_shared<std::vector<Var>>(std::move(itens));
	return v;
}

Var Var::lista_de(const Var& zero, std::vector<Var> itens) {
	Var v = lista(std::move(itens));
	v.v_.i = static_cast<int64_t>(zero.tipo());
	return v;
}

Var Var::dicio(std::vector<std::pair<Var, Var>> pares) {
	Var v;
	v.tipo_ = Tipo::DICIONARIO;
	auto d = std::make_shared<Dicionario>();
	for (auto& par : pares) {
		d->por(par.first, par.second);
	}
	v.ref_ = d;
	return v;
}

Var Var::bytes(std::vector<uint8_t> dados) {
	Var v;
	v.tipo_ = Tipo::BYTES;
	v.ref_ = std::make_shared<std::vector<uint8_t>>(std::move(dados));
	return v;
}

Var Var::vector2(const Var& x, const Var& y) {
	Var v;
	v.tipo_ = Tipo::VETOR2;
	v.v_.e[0] = static_cast<float>(x.f());
	v.v_.e[1] = static_cast<float>(y.f());
	return v;
}

Var Var::vector2(const Var& a) { return vector2(a.eixo(0), a.eixo(1)); }

Var Var::vector2i(const Var& x, const Var& y) {
	Var v;
	v.tipo_ = Tipo::VETOR2I;
	v.v_.n[0] = static_cast<int32_t>(x.i());
	v.v_.n[1] = static_cast<int32_t>(y.i());
	return v;
}

Var Var::vector3(const Var& x, const Var& y, const Var& z) {
	Var v;
	v.tipo_ = Tipo::VETOR3;
	v.v_.e[0] = static_cast<float>(x.f());
	v.v_.e[1] = static_cast<float>(y.f());
	v.v_.e[2] = static_cast<float>(z.f());
	return v;
}

Var Var::rect2(const Var& x, const Var& y, const Var& largura, const Var& altura) {
	Var v;
	v.tipo_ = Tipo::RETANGULO;
	v.v_.e[0] = static_cast<float>(x.f());
	v.v_.e[1] = static_cast<float>(y.f());
	v.v_.e[2] = static_cast<float>(largura.f());
	v.v_.e[3] = static_cast<float>(altura.f());
	return v;
}

// "f2b27c" são três números de 0 a 255, escritos com dois sinais cada: vermelho, verde e azul.
Var Var::color(const Var& hexadecimal) {
	if (hexadecimal.tipo() == Tipo::COR) {
		return hexadecimal;
	}
	Var v;
	v.tipo_ = Tipo::COR;
	std::string t = hexadecimal.s();
	if (!t.empty() && t[0] == '#') {
		t = t.substr(1);
	}
	v.v_.e[3] = 1.0f;
	for (size_t i = 0; i < 4 && i * 2 + 1 < t.size(); ++i) {
		v.v_.e[i] = static_cast<float>(std::strtol(t.substr(i * 2, 2).c_str(), nullptr, 16)) / 255.0f;
	}
	return v;
}

Var Var::de_funcao(Funcao f) {
	Var v;
	v.tipo_ = Tipo::FUNCAO;
	v.ref_ = std::make_shared<Funcao>(std::move(f));
	return v;
}

// --- Que valor é este ----------------------------------------------------------------

bool Var::e_do_tipo(const std::string& nome) const {
	switch (tipo_) {
		case Tipo::BOOL: return nome == "bool";
		case Tipo::INT: return nome == "int";
		case Tipo::FLOAT: return nome == "float";
		case Tipo::TEXTO: return nome == "String";
		case Tipo::LISTA: return nome.rfind("Array", 0) == 0;
		case Tipo::DICIONARIO: return nome.rfind("Dictionary", 0) == 0;
		case Tipo::VETOR2: return nome == "Vector2";
		case Tipo::VETOR2I: return nome == "Vector2i";
		case Tipo::VETOR3: return nome == "Vector3";
		case Tipo::OBJETO: return nome == "Object";
		default: return false;
	}
}

Var::operator bool() const {
	switch (tipo_) {
		case Tipo::NADA: return false;
		case Tipo::BOOL:
		case Tipo::INT: return v_.i != 0;
		case Tipo::FLOAT: return v_.d != 0.0;
		case Tipo::TEXTO: return !s().empty();
		case Tipo::LISTA: return !itens().empty();
		case Tipo::DICIONARIO: return !dados().pares.empty();
		case Tipo::BYTES: return !octetos().empty();
		case Tipo::VETOR2I: return v_.n[0] != 0 || v_.n[1] != 0;
		case Tipo::VETOR2: return v_.e[0] != 0 || v_.e[1] != 0;
		case Tipo::VETOR3: return v_.e[0] != 0 || v_.e[1] != 0 || v_.e[2] != 0;
		default: return true;
	}
}

int64_t Var::i() const {
	switch (tipo_) {
		case Tipo::NADA: return 0;
		case Tipo::BOOL:
		case Tipo::INT: return v_.i;
		case Tipo::FLOAT: return static_cast<int64_t>(v_.d);  // corta a parte depois da vírgula
		case Tipo::TEXTO: return to_int().v_.i;
		default: erro("isto não é um número: " + texto()); return 0;
	}
}

double Var::f() const {
	switch (tipo_) {
		case Tipo::NADA: return 0.0;
		case Tipo::BOOL:
		case Tipo::INT: return static_cast<double>(v_.i);
		case Tipo::FLOAT: return v_.d;
		case Tipo::TEXTO: return std::strtod(s().c_str(), nullptr);
		default: erro("isto não é um número: " + texto()); return 0.0;
	}
}

const std::string& Var::s() const {
	static const std::string vazio;
	if (tipo_ != Tipo::TEXTO) {
		if (tipo_ != Tipo::NADA) {
			erro("isto não é um texto: " + texto());
		}
		return vazio;
	}
	return *static_cast<const std::string*>(ref_.get());
}

float Var::eixo(int qual) const { return tipo_ == Tipo::VETOR2I ? static_cast<float>(v_.n[qual & 1]) : v_.e[qual & 3]; }

std::vector<Var>& Var::itens() const {
	static std::vector<Var> nada;
	if (tipo_ != Tipo::LISTA) {
		erro("isto não é uma lista: " + texto());
		nada.clear();
		return nada;
	}
	return *static_cast<std::vector<Var>*>(ref_.get());
}

Dicionario& Var::dados() const {
	static Dicionario nada;
	if (tipo_ != Tipo::DICIONARIO) {
		erro("isto não é um dicionário: " + texto());
		nada = Dicionario();
		return nada;
	}
	return *static_cast<Dicionario*>(ref_.get());
}

std::vector<uint8_t>& Var::octetos() const {
	static std::vector<uint8_t> nada;
	if (tipo_ != Tipo::BYTES) {
		erro("isto não são bytes: " + texto());
		nada.clear();
		return nada;
	}
	return *static_cast<std::vector<uint8_t>*>(ref_.get());
}

std::shared_ptr<Objeto> Var::objeto() const {
	return tipo_ == Tipo::OBJETO ? std::static_pointer_cast<Objeto>(ref_) : nullptr;
}

// Como o Godot escreve um número com vírgula: até 14 casas, sem zeros à toa.
static std::string numero_em_texto(double d) {
	if (std::isnan(d)) {
		return "nan";
	}
	if (std::isinf(d)) {
		return d < 0 ? "-inf" : "inf";
	}
	char b[400];
	if (std::fabs(d) < 9e18 && d == static_cast<double>(static_cast<int64_t>(d))) {
		std::snprintf(b, sizeof b, "%lld.0", static_cast<long long>(d));
		return b;
	}
	int casas = 14;
	if (std::fabs(d) > 10) {
		casas -= static_cast<int>(std::floor(std::log10(std::fabs(d))));
	}
	std::snprintf(b, sizeof b, "%.*f", std::max(casas, 0), d);
	std::string t = b;
	if (t.find('.') != std::string::npos) {
		t.erase(t.find_last_not_of('0') + 1);
		if (t.back() == '.') {
			t += '0';
		}
	}
	return t;
}

std::string Var::texto() const {
	auto entre_aspas = [](const Var& v) {
		if (v.tipo() != Tipo::TEXTO) {
			return v.texto();
		}
		std::string t = "\"";
		for (const char c : v.s()) {
			switch (c) {
				case '\n': t += "\\n"; break;
				case '\r': t += "\\r"; break;
				case '\t': t += "\\t"; break;
				case '\\': case '\'': case '"': t += '\\'; [[fallthrough]];
				default: t += c;
			}
		}
		return t + "\"";
	};
	switch (tipo_) {
		case Tipo::NADA: return "<null>";
		case Tipo::BOOL: return v_.i ? "true" : "false";
		case Tipo::INT: return std::to_string(v_.i);
		case Tipo::FLOAT: return numero_em_texto(v_.d);
		case Tipo::TEXTO: return s();
		case Tipo::VETOR2I: return "(" + std::to_string(v_.n[0]) + ", " + std::to_string(v_.n[1]) + ")";
		case Tipo::VETOR2: return "(" + numero_em_texto(v_.e[0]) + ", " + numero_em_texto(v_.e[1]) + ")";
		case Tipo::VETOR3: return "(" + numero_em_texto(v_.e[0]) + ", " + numero_em_texto(v_.e[1]) + ", " + numero_em_texto(v_.e[2]) + ")";
		case Tipo::LISTA: {
			std::string t = "[";
			for (const Var& v : itens()) {
				t += (t.size() > 1 ? ", " : "") + entre_aspas(v);
			}
			return t + "]";
		}
		case Tipo::DICIONARIO: {
			if (dados().pares.empty()) {
				return "{  }";
			}
			std::string t = "{ ";
			for (const auto& par : dados().pares) {
				t += (t.size() > 2 ? ", " : "") + entre_aspas(par.first) + ": " + entre_aspas(par.second);
			}
			return t + " }";
		}
		case Tipo::BYTES: return "bytes(" + std::to_string(octetos().size()) + ")";
		case Tipo::COR: return "cor";
		case Tipo::RETANGULO: return "retângulo";
		case Tipo::OBJETO: return "objeto";
		case Tipo::FUNCAO: return "função";
	}
	return "";
}

// --- Comparar ------------------------------------------------------------------------

bool operator==(const Var& a, const Var& b) {
	if (a.numero() && b.numero()) {
		return a.tipo() == Tipo::FLOAT || b.tipo() == Tipo::FLOAT ? a.f() == b.f() : a.i() == b.i();
	}
	if (a.tipo() != b.tipo()) {
		return false;
	}
	switch (a.tipo()) {
		case Tipo::NADA: return true;
		case Tipo::TEXTO: return a.s() == b.s();
		case Tipo::VETOR2:
		case Tipo::VETOR2I: return a.eixo(0) == b.eixo(0) && a.eixo(1) == b.eixo(1);
		case Tipo::VETOR3: return a.eixo(0) == b.eixo(0) && a.eixo(1) == b.eixo(1) && a.eixo(2) == b.eixo(2);
		case Tipo::RETANGULO:
		case Tipo::COR: return a.eixo(0) == b.eixo(0) && a.eixo(1) == b.eixo(1) && a.eixo(2) == b.eixo(2) && a.eixo(3) == b.eixo(3);
		case Tipo::LISTA: return &a.itens() == &b.itens() || a.itens() == b.itens();
		case Tipo::BYTES: return a.octetos() == b.octetos();
		case Tipo::DICIONARIO: {
			Dicionario &x = a.dados(), &y = b.dados();
			if (&x == &y) {
				return true;
			}
			if (x.pares.size() != y.pares.size()) {
				return false;
			}
			for (const auto& par : x.pares) {
				const Var* v = y.achar(par.first);
				if (!v || !(*v == par.second)) {
					return false;
				}
			}
			return true;
		}
		case Tipo::OBJETO: return a.objeto().get() == b.objeto().get();
		default: return false;
	}
}

static int comparar(const Var& a, const Var& b) {
	if (a.numero() && b.numero()) {
		if (a.tipo() == Tipo::FLOAT || b.tipo() == Tipo::FLOAT) {
			return a.f() < b.f() ? -1 : a.f() > b.f() ? 1 : 0;
		}
		return a.i() < b.i() ? -1 : a.i() > b.i() ? 1 : 0;
	}
	if (a.tipo() == Tipo::TEXTO && b.tipo() == Tipo::TEXTO) {
		const int c = a.s().compare(b.s());  // em UTF-8, a ordem dos bytes é a ordem das letras
		return c < 0 ? -1 : c > 0 ? 1 : 0;
	}
	erro("não dá para comparar " + a.texto() + " com " + b.texto());
	return 0;
}

bool operator<(const Var& a, const Var& b) { return comparar(a, b) < 0; }
bool operator<=(const Var& a, const Var& b) { return comparar(a, b) <= 0; }

// --- Contas --------------------------------------------------------------------------

static bool vetor(const Var& v) { return v.tipo() == Tipo::VETOR2 || v.tipo() == Tipo::VETOR3 || v.tipo() == Tipo::VETOR2I; }

template <class F>
static Var nos_eixos(const Var& a, const Var& b, F f) {
	const Var& forma = vetor(a) ? a : b;
	auto x = [](const Var& v, int i) { return vetor(v) ? v.eixo(i) : static_cast<float>(v.f()); };
	if (forma.tipo() == Tipo::VETOR3) {
		return Var::vector3(f(x(a, 0), x(b, 0)), f(x(a, 1), x(b, 1)), f(x(a, 2), x(b, 2)));
	}
	if (forma.tipo() == Tipo::VETOR2I && (!b.numero() || b.tipo() == Tipo::INT)) {
		return Var::vector2i(f(x(a, 0), x(b, 0)), f(x(a, 1), x(b, 1)));
	}
	return Var::vector2(f(x(a, 0), x(b, 0)), f(x(a, 1), x(b, 1)));
}

static bool com_virgula(const Var& a, const Var& b) { return a.tipo() == Tipo::FLOAT || b.tipo() == Tipo::FLOAT; }

static Var sem_conta(const char* sinal, const Var& a, const Var& b) {
	erro("conta que não existe: " + a.texto() + " " + sinal + " " + b.texto());
	return Var();
}

Var operator+(const Var& a, const Var& b) {
	if (a.numero() && b.numero()) {
		return com_virgula(a, b) ? Var(a.f() + b.f()) : Var(a.i() + b.i());
	}
	if (a.tipo() == Tipo::TEXTO && b.tipo() == Tipo::TEXTO) {
		return a.s() + b.s();
	}
	if (a.tipo() == Tipo::LISTA && b.tipo() == Tipo::LISTA) {
		std::vector<Var> tudo = a.itens();
		tudo.insert(tudo.end(), b.itens().begin(), b.itens().end());
		return Var::lista(std::move(tudo));
	}
	if (vetor(a) && vetor(b)) {
		return nos_eixos(a, b, [](float x, float y) { return x + y; });
	}
	return sem_conta("+", a, b);
}

Var operator-(const Var& a, const Var& b) {
	if (a.numero() && b.numero()) {
		return com_virgula(a, b) ? Var(a.f() - b.f()) : Var(a.i() - b.i());
	}
	if (vetor(a) && vetor(b)) {
		return nos_eixos(a, b, [](float x, float y) { return x - y; });
	}
	return sem_conta("-", a, b);
}

Var operator*(const Var& a, const Var& b) {
	if (a.numero() && b.numero()) {
		return com_virgula(a, b) ? Var(a.f() * b.f()) : Var(a.i() * b.i());
	}
	if ((vetor(a) && (vetor(b) || b.numero())) || (a.numero() && vetor(b))) {
		return nos_eixos(a, b, [](float x, float y) { return x * y; });
	}
	if (a.tipo() == Tipo::OBJETO && vetor(b)) {
		if (const Var girado = a.objeto()->vezes(b); !girado.nulo()) {
			return girado;
		}
	}
	return sem_conta("*", a, b);
}

// Inteiro dividido por inteiro dá inteiro: 7 / 2 é 3.
Var operator/(const Var& a, const Var& b) {
	if (a.numero() && b.numero()) {
		if (com_virgula(a, b)) {
			return a.f() / b.f();
		}
		if (b.i() == 0) {
			return sem_conta("/", a, b);
		}
		return a.i() / b.i();
	}
	if (vetor(a) && (vetor(b) || b.numero())) {
		return nos_eixos(a, b, [](float x, float y) { return x / y; });
	}
	return sem_conta("/", a, b);
}

// "Dia %d" % 3: o texto com as lacunas preenchidas.
static Var preencher(const std::string& molde, const Var& valores) {
	const std::vector<Var> v = valores.tipo() == Tipo::LISTA ? valores.itens() : std::vector<Var>{valores};
	std::string r;
	size_t qual = 0;
	for (size_t i = 0; i < molde.size(); ++i) {
		if (molde[i] != '%') {
			r += molde[i];
			continue;
		}
		if (++i < molde.size() && molde[i] == '%') {
			r += '%';
			continue;
		}
		std::string forma = "%";
		while (i < molde.size() && std::strchr("+-0 .123456789", molde[i])) {
			forma += molde[i++];
		}
		if (i >= molde.size() || qual >= v.size()) {
			return sem_conta("%", molde, valores);
		}
		char b[400];
		const Var& x = v[qual++];
		switch (molde[i]) {
			case 'd': std::snprintf(b, sizeof b, (forma + "lld").c_str(), static_cast<long long>(x.i())); r += b; break;
			case 'f': std::snprintf(b, sizeof b, (forma + "f").c_str(), x.f()); r += b; break;
			case 's': r += x.texto(); break;
			case 'x': std::snprintf(b, sizeof b, (forma + "llx").c_str(), static_cast<long long>(x.i())); r += b; break;
			default: return sem_conta("%", molde, valores);
		}
	}
	return r;
}

Var operator%(const Var& a, const Var& b) {
	if (a.tipo() == Tipo::TEXTO) {
		return preencher(a.s(), b);
	}
	if (a.numero() && b.numero() && !com_virgula(a, b) && b.i() != 0) {
		return a.i() % b.i();
	}
	return sem_conta("%", a, b);
}

Var operator|(const Var& a, const Var& b) { return a.i() | b.i(); }
Var operator&(const Var& a, const Var& b) { return a.i() & b.i(); }
Var operator^(const Var& a, const Var& b) { return a.i() ^ b.i(); }
Var operator<<(const Var& a, const Var& b) { return a.i() << b.i(); }
Var operator>>(const Var& a, const Var& b) { return a.i() >> b.i(); }
Var operator~(const Var& a) { return ~a.i(); }
Var operator+(const Var& a) { return a; }
Var operator-(const Var& a) { return vetor(a) ? a * Var(-1) : a.tipo() == Tipo::FLOAT ? Var(-a.f()) : Var(-a.i()); }

Var& Var::operator+=(const Var& b) { return *this = *this + b; }
Var& Var::operator-=(const Var& b) { return *this = *this - b; }
Var& Var::operator*=(const Var& b) { return *this = *this * b; }
Var& Var::operator/=(const Var& b) { return *this = *this / b; }
Var& Var::operator%=(const Var& b) { return *this = *this % b; }
Var& Var::operator|=(const Var& b) { return *this = *this | b; }
Var& Var::operator&=(const Var& b) { return *this = *this & b; }

Fixo& Fixo::operator=(const Var& v) {
	switch (tipo()) {
		case Tipo::INT: Var::operator=(Var(v.i())); break;
		case Tipo::FLOAT: Var::operator=(Var(v.f())); break;
		case Tipo::BOOL: Var::operator=(Var(static_cast<bool>(v))); break;
		default: Var::operator=(v);
	}
	return *this;
}

// --- Dicionário ----------------------------------------------------------------------

size_t ResumoDeVar::operator()(const Var& v) const {
	return v.tipo() == Tipo::TEXTO ? std::hash<std::string>{}(v.s()) : v.resumo();
}

Var* Dicionario::achar(const Var& chave) {
	auto achado = onde.find(chave);
	return achado == onde.end() ? nullptr : &pares[achado->second].second;
}

void Dicionario::por(const Var& chave, const Var& valor) {
	if (Var* v = achar(chave)) {
		*v = valor;
		return;
	}
	onde[chave] = pares.size();
	pares.emplace_back(chave, valor);
}

bool Dicionario::tirar(const Var& chave) {
	auto achado = onde.find(chave);
	if (achado == onde.end()) {
		return false;
	}
	const size_t i = achado->second;
	onde.erase(achado);
	pares.erase(pares.begin() + static_cast<std::ptrdiff_t>(i));
	for (auto& par : onde) {  // quem vinha depois andou uma casa
		if (par.second > i) {
			--par.second;
		}
	}
	return true;
}

// --- Ler e mudar por dentro --------------------------------------------------------------

static int eixo_de(const Var& chave) {
	if (chave.tipo() == Tipo::TEXTO) {
		const std::string& s = chave.s();
		return s == "x" || s == "r" ? 0 : s == "y" || s == "g" ? 1 : s == "z" || s == "b" ? 2 : s == "a" ? 3 : -1;
	}
	return static_cast<int>(chave.i());
}

// A cor vista de outro jeito: matiz (em que volta do arco-íris), viva (de cinza a pura) e clara (de preta a acesa).
static float matiz_de(const float* c, char qual) {
	const float menor = std::min(c[0], std::min(c[1], c[2])), maior = std::max(c[0], std::max(c[1], c[2])), faixa = maior - menor;
	if (qual == 'v') {
		return maior;
	}
	if (qual == 's') {
		return maior != 0.0f ? faixa / maior : 0.0f;
	}
	if (faixa == 0.0f) {
		return 0.0f;
	}
	float h = c[0] == maior ? (c[1] - c[2]) / faixa : c[1] == maior ? 2 + (c[2] - c[0]) / faixa : 4 + (c[0] - c[1]) / faixa;
	h /= 6.0f;
	return h < 0.0f ? h + 1.0f : h;
}

Var Var::at(const Var& chave) const {
	switch (tipo_) {
		case Tipo::DICIONARIO:
			if (const Var* v = dados().achar(chave)) {
				return *v;
			}
			erro("o dicionário não tem " + chave.texto());
			return Var();
		case Tipo::LISTA: {
			const std::vector<Var>& l = itens();
			int64_t i = chave.i();
			i += i < 0 ? static_cast<int64_t>(l.size()) : 0;  // -1 é o último
			if (i < 0 || i >= static_cast<int64_t>(l.size())) {
				erro("a lista de " + std::to_string(l.size()) + " não tem o item " + chave.texto());
				return Var();
			}
			return l[static_cast<size_t>(i)];
		}
		case Tipo::BYTES: {
			const size_t i = static_cast<size_t>(chave.i());
			if (i >= octetos().size()) {
				erro("fora dos bytes: " + chave.texto());
				return Var();
			}
			return octetos()[i];
		}
		case Tipo::TEXTO: return substr(chave, 1);
		case Tipo::VETOR2I: return v_.n[eixo_de(chave) & 1];
		case Tipo::VETOR2:
		case Tipo::VETOR3: return v_.e[eixo_de(chave) & 3];
		case Tipo::COR: {
			const int eixo = eixo_de(chave);
			return eixo >= 0 ? v_.e[eixo & 3] : matiz_de(v_.e, chave.s()[0]);
		}
		case Tipo::RETANGULO: {
			const bool fim = chave.s() == "end";
			return chave.s() == "position" ? vector2(v_.e[0], v_.e[1]) : vector2(v_.e[2] + (fim ? v_.e[0] : 0), v_.e[3] + (fim ? v_.e[1] : 0));
		}
		case Tipo::OBJETO: return objeto()->le(chave);
		default: erro("não há " + chave.texto() + " em " + texto()); return Var();
	}
}

Lugar Var::operator[](const Var& chave) { return Lugar(this, chave); }
Lugar Var::operator[](const Var& chave) const { return Lugar(*this, chave); }

void Var::por(const Var& chave, const Var& valor) {
	switch (tipo_) {
		case Tipo::DICIONARIO: dados().por(chave, valor); return;
		case Tipo::LISTA: {
			std::vector<Var>& l = itens();
			int64_t i = chave.i();
			i += i < 0 ? static_cast<int64_t>(l.size()) : 0;
			if (i < 0 || i >= static_cast<int64_t>(l.size())) {
				erro("a lista de " + std::to_string(l.size()) + " não tem o item " + chave.texto());
				return;
			}
			l[static_cast<size_t>(i)] = valor;
			return;
		}
		case Tipo::BYTES: octetos().at(static_cast<size_t>(chave.i())) = static_cast<uint8_t>(valor.i()); return;
		case Tipo::VETOR2I: v_.n[eixo_de(chave) & 1] = static_cast<int32_t>(valor.i()); return;
		case Tipo::VETOR2:
		case Tipo::VETOR3:
		case Tipo::COR: v_.e[eixo_de(chave) & 3] = static_cast<float>(valor.f()); return;
		case Tipo::OBJETO: objeto()->por(chave, valor); return;
		default: erro("não dá para pôr " + chave.texto() + " em " + texto());
	}
}

// Numa lista, o Godot compara textos com textos e números com números do mesmo tipo.
static bool mesma_coisa(const Var& a, const Var& b) { return a.tipo() == b.tipo() && a == b; }

bool Var::contem(const Var& coisa) const {
	switch (tipo_) {
		case Tipo::DICIONARIO: return dados().achar(coisa) != nullptr;
		case Tipo::LISTA:
			for (const Var& v : itens()) {
				// "x in lista" aceita 1 igual a 1.0, ao contrário de find().
				if (v == coisa) {
					return true;
				}
			}
			return false;
		case Tipo::TEXTO: return s().find(coisa.s()) != std::string::npos;
		case Tipo::OBJETO: return objeto()->tem(coisa.s());
		case Tipo::BYTES: return std::find(octetos().begin(), octetos().end(), coisa.i()) != octetos().end();
		default: erro("não há o que procurar em " + texto()); return false;
	}
}

// --- Listas e dicionários --------------------------------------------------------------

Var Var::get(const Var& chave, const Var& senao) const {
	if (tipo_ == Tipo::OBJETO) {
		return objeto()->tem(chave.s()) ? objeto()->le(chave) : Var();
	}
	const Var* v = dados().achar(chave);
	return v ? *v : senao;
}

Var Var::get_or_add(const Var& chave, const Var& senao) const {
	if (!dados().achar(chave)) {
		dados().por(chave, senao);
	}
	return *dados().achar(chave);
}

Var Var::has_all(const Var& chaves) const {
	return chaves.all(funcao([this](Var chave) { return contem(chave); }));
}

Var Var::has_method(const Var& nome) const { return tipo_ == Tipo::OBJETO && objeto()->tem_metodo(nome.s()); }

Var Var::size() const {
	switch (tipo_) {
		case Tipo::LISTA: return itens().size();
		case Tipo::BYTES: return octetos().size();
		default: return dados().pares.size();
	}
}

Var Var::is_empty() const { return !static_cast<bool>(*this); }

Var Var::keys() const {
	std::vector<Var> l;
	for (const auto& par : dados().pares) {
		l.push_back(par.first);
	}
	return lista(std::move(l));
}

Var Var::values() const {
	std::vector<Var> l;
	for (const auto& par : dados().pares) {
		l.push_back(par.second);
	}
	return lista(std::move(l));
}

Var Var::find_key(const Var& valor) const {
	for (const auto& par : dados().pares) {
		if (par.second == valor) {
			return par.first;
		}
	}
	return Var();
}

Var Var::erase(const Var& coisa) const {
	if (tipo_ == Tipo::DICIONARIO) {
		return dados().tirar(coisa);
	}
	std::vector<Var>& l = itens();
	for (size_t i = 0; i < l.size(); ++i) {
		if (mesma_coisa(l[i], coisa)) {
			l.erase(l.begin() + static_cast<std::ptrdiff_t>(i));
			break;
		}
	}
	return Var();
}

void Var::clear() const {
	if (tipo_ == Tipo::DICIONARIO) {
		dados() = Dicionario();
	} else {
		itens().clear();
	}
}

Var Var::duplicate(const Var& fundo) const {
	if (tipo_ == Tipo::OBJETO) {
		return objeto()->chama("duplicate", {});
	}
	const bool tudo = static_cast<bool>(fundo);
	auto copiar = [tudo](const Var& v) { return tudo && (v.tipo() == Tipo::LISTA || v.tipo() == Tipo::DICIONARIO) ? v.duplicate(true) : v; };
	if (tipo_ == Tipo::BYTES) {
		return bytes(octetos());
	}
	if (tipo_ == Tipo::LISTA) {
		std::vector<Var> l;
		for (const Var& v : itens()) {
			l.push_back(copiar(v));
		}
		Var r = lista(std::move(l));
		r.v_.i = v_.i;
		return r;
	}
	std::vector<std::pair<Var, Var>> p;
	for (const auto& par : dados().pares) {
		p.emplace_back(par.first, copiar(par.second));
	}
	return dicio(std::move(p));
}

void Var::merge(const Var& outro, const Var& por_cima) const {
	for (const auto& par : std::vector<std::pair<Var, Var>>(outro.dados().pares)) {
		if (por_cima || !dados().achar(par.first)) {
			dados().por(par.first, par.second);
		}
	}
}

Var Var::merged(const Var& outro, const Var& por_cima) const {
	Var novo_ = duplicate();
	novo_.merge(outro, por_cima);
	return novo_;
}

void Var::append(const Var& coisa) const {
	if (tipo_ == Tipo::BYTES) {
		octetos().push_back(static_cast<uint8_t>(coisa.i()));
	} else {
		itens().push_back(coisa);
	}
}
void Var::push_front(const Var& coisa) const { itens().insert(itens().begin(), coisa); }
void Var::insert(const Var& onde, const Var& coisa) const { itens().insert(itens().begin() + static_cast<std::ptrdiff_t>(onde.i()), coisa); }

void Var::append_array(const Var& outra) const {
	const std::vector<Var> copia = outra.itens();
	itens().insert(itens().end(), copia.begin(), copia.end());
}

void Var::assign(const Var& outra) const {
	const std::vector<Var> copia = outra.itens();
	itens() = copia;
}

void Var::resize(const Var& quantos) const {
	const size_t n = static_cast<size_t>(std::max<int64_t>(0, quantos.i()));
	if (tipo_ == Tipo::BYTES) {
		octetos().resize(n);
	} else {
		const Tipo de = static_cast<Tipo>(v_.i);
		itens().resize(n, de == Tipo::INT ? Var(0) : de == Tipo::FLOAT ? Var(0.0) : de == Tipo::BOOL ? Var(false) : de == Tipo::TEXTO ? Var("") : Var());
	}
}

void Var::remove_at(const Var& onde) const {
	std::vector<Var>& l = itens();
	int64_t i = onde.i();
	i += i < 0 ? static_cast<int64_t>(l.size()) : 0;
	if (i < 0 || i >= static_cast<int64_t>(l.size())) {
		erro("remove_at fora da lista");
		return;
	}
	l.erase(l.begin() + static_cast<std::ptrdiff_t>(i));
}

Var Var::pop_front() const {
	if (itens().empty()) {
		return Var();
	}
	Var v = itens().front();
	itens().erase(itens().begin());
	return v;
}

Var Var::pop_back() const {
	if (itens().empty()) {
		return Var();
	}
	Var v = itens().back();
	itens().pop_back();
	return v;
}

Var Var::front() const { return at(0); }
Var Var::back() const { return at(-1); }

Var Var::slice(const Var& de, const Var& ate) const {
	const std::vector<Var>& l = itens();
	const int64_t n = static_cast<int64_t>(l.size());
	auto dentro = [n](int64_t i) { return std::min(std::max<int64_t>(i < 0 ? i + n : i, 0), n); };
	std::vector<Var> r;
	for (int64_t i = dentro(de.i()); i < dentro(ate.i()); ++i) {
		r.push_back(l[static_cast<size_t>(i)]);
	}
	return lista(std::move(r));
}

Var Var::find(const Var& coisa, const Var& de) const {
	if (tipo_ == Tipo::TEXTO) {
		const std::vector<std::string> t = letras(s()), p = letras(coisa.s());
		for (size_t i = static_cast<size_t>(de.i()); !p.empty() && i + p.size() <= t.size(); ++i) {
			if (std::equal(p.begin(), p.end(), t.begin() + static_cast<std::ptrdiff_t>(i))) {
				return i;
			}
		}
		return -1;
	}
	for (size_t i = static_cast<size_t>(de.i()); i < itens().size(); ++i) {
		if (mesma_coisa(itens()[i], coisa)) {
			return i;
		}
	}
	return -1;
}

Var Var::rfind(const Var& coisa) const {
	if (tipo_ == Tipo::TEXTO) {
		const size_t onde = s().rfind(coisa.s());
		return onde == std::string::npos ? Var(-1) : Var(letras(s().substr(0, onde)).size());
	}
	for (size_t i = itens().size(); i-- > 0;) {
		if (mesma_coisa(itens()[i], coisa)) {
			return i;
		}
	}
	return -1;
}

Var Var::count(const Var& coisa) const {
	int64_t n = 0;
	if (tipo_ == Tipo::BYTES) {
		return static_cast<int64_t>(std::count(octetos().begin(), octetos().end(), static_cast<uint8_t>(coisa.i())));
	}
	if (tipo_ == Tipo::TEXTO) {
		for (size_t i = s().find(coisa.s()); i != std::string::npos; i = s().find(coisa.s(), i + coisa.s().size())) {
			++n;
		}
		return n;
	}
	for (const Var& v : itens()) {
		n += mesma_coisa(v, coisa) ? 1 : 0;
	}
	return n;
}

void Var::reverse() const { std::reverse(itens().begin(), itens().end()); }

// A mesma ordenação do Godot (core/templates/sort_array.h, licença MIT), passo a passo.
// Quando dois itens empatam, cada algoritmo os deixa numa ordem. Para a partida ser igual, o algoritmo precisa ser igual.
template <class F>
class Ordenar {
	F antes;
	std::vector<Var>& v;
	static constexpr int64_t POUCOS = 16;

	int64_t do_meio(int64_t a, int64_t b, int64_t c) {
		if (antes(v[a], v[b])) {
			return antes(v[b], v[c]) ? b : antes(v[a], v[c]) ? c : a;
		}
		return antes(v[a], v[c]) ? a : antes(v[b], v[c]) ? c : b;
	}
	void subir(int64_t de, int64_t vaga, int64_t topo, Var valor) {
		int64_t pai = (vaga - 1) / 2;
		while (vaga > topo && antes(v[de + pai], valor)) {
			v[de + vaga] = v[de + pai];
			vaga = pai;
			pai = (vaga - 1) / 2;
		}
		v[de + vaga] = valor;
	}
	void ajeitar(int64_t de, int64_t vaga, int64_t n, Var valor) {
		const int64_t topo = vaga;
		int64_t filho = 2 * vaga + 2;
		while (filho < n) {
			if (antes(v[de + filho], v[de + filho - 1])) {
				filho--;
			}
			v[de + vaga] = v[de + filho];
			vaga = filho;
			filho = 2 * (filho + 1);
		}
		if (filho == n) {
			v[de + vaga] = v[de + filho - 1];
			vaga = filho - 1;
		}
		subir(de, vaga, topo, valor);
	}
	void monte(int64_t de, int64_t ate) {
		const int64_t n = ate - de;
		for (int64_t pai = (n - 2) / 2; n >= 2 && pai >= 0; pai--) {
			ajeitar(de, pai, n, v[de + pai]);
		}
		for (; ate - de > 1; ate--) {
			Var valor = v[ate - 1];
			v[ate - 1] = v[de];
			ajeitar(de, 0, ate - 1 - de, valor);
		}
	}
	int64_t separar(int64_t a, int64_t b, int64_t p) {
		while (true) {
			while (a != p && antes(v[a], v[p])) {
				a++;
			}
			b--;
			while (b != p && antes(v[p], v[b])) {
				b--;
			}
			if (a >= b) {
				return a;
			}
			p = p == a ? b : p == b ? a : p;
			std::swap(v[a], v[b]);
			a++;
		}
	}
	void dividir(int64_t de, int64_t ate, int64_t fundo) {
		while (ate - de > POUCOS) {
			if (fundo == 0) {
				monte(de, ate);
				return;
			}
			fundo--;
			const int64_t corte = separar(de, ate, do_meio(de, de + (ate - de) / 2, ate - 1));
			dividir(corte, ate, fundo);
			ate = corte;
		}
	}
	void encaixar(int64_t ultimo) {
		Var valor = v[ultimo];
		int64_t i = ultimo - 1;
		while (i >= 0 && antes(valor, v[i])) {
			v[ultimo] = v[i];
			ultimo = i--;
		}
		v[ultimo] = valor;
	}

public:
	Ordenar(F f, std::vector<Var>& lista) : antes(f), v(lista) {}
	void tudo() {
		const int64_t n = static_cast<int64_t>(v.size());
		if (n == 0) {
			return;
		}
		int64_t log = 0;
		for (int64_t k = n; k != 1; k >>= 1) {
			log++;
		}
		dividir(0, n, log * 2);
		const int64_t primeiros = std::min(n, n > POUCOS ? POUCOS : n);
		for (int64_t i = 1; i < primeiros; i++) {
			if (antes(v[i], v[0])) {
				Var valor = v[i];
				for (int64_t j = i; j > 0; j--) {
					v[j] = v[j - 1];
				}
				v[0] = valor;
			} else {
				encaixar(i);
			}
		}
		for (int64_t i = primeiros; i < n; i++) {
			encaixar(i);
		}
	}
};

void Var::sort() const {
	auto antes = [](const Var& a, const Var& b) { return a < b; };
	Ordenar<decltype(antes)>(antes, itens()).tudo();
}

void Var::sort_custom(const Var& vem_antes) const {
	auto antes = [&vem_antes](const Var& a, const Var& b) { return static_cast<bool>(vem_antes.chamar({a, b})); };
	Ordenar<decltype(antes)>(antes, itens()).tudo();
}

Var Var::max() const {
	Var m;
	for (const Var& v : itens()) {
		m = m.nulo() || m < v ? v : m;
	}
	return m;
}

Var Var::max(const Var& b) const { return nos_eixos(*this, b, [](float x, float y) { return std::max(x, y); }); }

Var Var::min() const {
	Var m;
	for (const Var& v : itens()) {
		m = m.nulo() || v < m ? v : m;
	}
	return m;
}

Var Var::filter(const Var& f) const {
	std::vector<Var> r;
	const std::vector<Var> l = itens();
	for (const Var& v : l) {
		if (f.chamar({v})) {
			r.push_back(v);
		}
	}
	return lista(std::move(r));
}

Var Var::map(const Var& f) const {
	std::vector<Var> r;
	const std::vector<Var> l = itens();
	for (const Var& v : l) {
		r.push_back(f.chamar({v}));
	}
	return lista(std::move(r));
}

Var Var::any(const Var& f) const {
	const std::vector<Var> l = itens();
	for (const Var& v : l) {
		if (f.chamar({v})) {
			return true;
		}
	}
	return false;
}

Var Var::all(const Var& f) const {
	const std::vector<Var> l = itens();
	for (const Var& v : l) {
		if (!f.chamar({v})) {
			return false;
		}
	}
	return true;
}

Var Var::reduce(const Var& f) const {
	const std::vector<Var> l = itens();
	Var junto;
	for (size_t i = 0; i < l.size(); ++i) {
		junto = i == 0 ? l[0] : f.chamar({junto, l[i]});
	}
	return junto;
}

Var Var::reduce(const Var& f, const Var& comeco) const {
	const std::vector<Var> l = itens();
	Var junto = comeco;
	for (const Var& v : l) {
		junto = f.chamar({junto, v});
	}
	return junto;
}

// --- Textos ------------------------------------------------------------------------------

Var Var::join(const Var& partes) const {
	std::string t;
	bool primeira = true;
	for (const Var& v : partes.itens()) {
		t += (primeira ? "" : s()) + v.s();
		primeira = false;
	}
	return t;
}

Var Var::format(const Var& valores) const {
	Var t = *this;
	for (const auto& par : valores.dados().pares) {
		t = t.replace("{" + par.first.texto() + "}", par.second.texto());
	}
	return t;
}

Var Var::begins_with(const Var& t) const { return s().compare(0, t.s().size(), t.s()) == 0; }
Var Var::ends_with(const Var& t) const { return s().size() >= t.s().size() && s().compare(s().size() - t.s().size(), std::string::npos, t.s()) == 0; }

Var Var::split(const Var& por, const Var& vazios) const {
	std::vector<Var> r;
	if (por.s().empty()) {
		for (const std::string& l : letras(s())) {
			r.push_back(l);
		}
		return lista(std::move(r));
	}
	size_t de = 0;
	while (true) {
		const size_t ate = s().find(por.s(), de);
		const std::string parte = s().substr(de, ate == std::string::npos ? ate : ate - de);
		if (vazios || !parte.empty()) {
			r.push_back(parte);
		}
		if (ate == std::string::npos) {
			return lista(std::move(r));
		}
		de = ate + por.s().size();
	}
}

Var Var::get_slice_count(const Var& por) const { return split(por).size(); }

Var Var::get_slice(const Var& por, const Var& qual) const {
	const Var partes = split(por);
	return qual.i() >= 0 && qual < partes.size() ? partes.at(qual) : Var("");
}

Var Var::replace(const Var& de, const Var& para) const {
	std::string t = s();
	const std::string velho = de.s(), novo_ = para.s();
	for (size_t i = t.find(velho); !velho.empty() && i != std::string::npos; i = t.find(velho, i + novo_.size())) {
		t.replace(i, velho.size(), novo_);
	}
	return t;
}

Var Var::to_upper() const { return caixa(s(), true); }
Var Var::to_lower() const { return caixa(s(), false); }

Var Var::find_custom(const Var& serve) const {
	for (size_t i = 0; i < itens().size(); ++i) {
		if (serve.call(itens()[i])) {
			return static_cast<int64_t>(i);
		}
	}
	return -1;
}
Var Var::capitalize() const {
	Var palavras = to_lower().replace("_", " ").strip_edges().split(" ", false);
	for (int64_t i = 0; i < palavras.size().i(); ++i) {
		const Var p = palavras.at(i);
		palavras.por(i, p.left(1).to_upper() + p.substr(1));
	}
	return Var(" ").join(palavras);
}
Var Var::strip_edges() const {
	size_t de = 0, ate = s().size();
	while (de < ate && static_cast<unsigned char>(s()[de]) <= 32) {
		++de;
	}
	while (ate > de && static_cast<unsigned char>(s()[ate - 1]) <= 32) {
		--ate;
	}
	return s().substr(de, ate - de);
}

Var Var::substr(const Var& de, const Var& n) const {
	const std::vector<std::string> l = letras(s());
	int64_t i = de.i();
	i += i < 0 ? static_cast<int64_t>(l.size()) : 0;
	const int64_t fim = n.i() < 0 ? static_cast<int64_t>(l.size()) : std::min<int64_t>(static_cast<int64_t>(l.size()), i + n.i());
	std::string t;
	for (; i < fim; ++i) {
		t += l[static_cast<size_t>(i)];
	}
	return t;
}

Var Var::left(const Var& n) const {
	return n.i() < 0 ? substr(0, max_(0, n + static_cast<int64_t>(letras(s()).size()))) : substr(0, n);
}

Var Var::right(const Var& n) const {
	const int64_t total = static_cast<int64_t>(letras(s()).size());
	const int64_t quantas = n.i() < 0 ? std::max<int64_t>(0, total + n.i()) : std::min(total, n.i());
	return substr(total - quantas, quantas);
}

Var Var::trim_prefix(const Var& t) const { return begins_with(t) ? Var(s().substr(t.s().size())) : *this; }

Var Var::trim_suffix(const Var& t) const { return ends_with(t) ? Var(s().substr(0, s().size() - t.s().size())) : *this; }

Var Var::repeat(const Var& vezes) const {
	std::string r;
	for (int64_t i = 0; i < vezes.i(); ++i) {
		r += s();
	}
	return r;
}

Var Var::hex_encode() const {
	std::string r;
	for (const uint8_t b : octetos()) {
		r += "0123456789abcdef"[b >> 4];
		r += "0123456789abcdef"[b & 15];
	}
	return r;
}

Var Var::is_valid_int() const {
	const std::string& t = s();
	size_t i = !t.empty() && (t[0] == '-' || t[0] == '+') ? 1 : 0;
	if (i == t.size()) {
		return false;
	}
	for (; i < t.size(); ++i) {
		if (t[i] < '0' || t[i] > '9') {
			return false;
		}
	}
	return true;
}

// Junta os algarismos até a primeira vírgula ou ponto, pulando o que não for número.
Var Var::to_int() const {
	int64_t n = 0, sinal = 1;
	for (const char c : s()) {
		if (c == '.') {
			break;
		}
		if (c >= '0' && c <= '9') {
			n = n * 10 + (c - '0');
		} else if (n == 0 && c == '-') {
			sinal = -sinal;
		}
	}
	return n * sinal;
}

Var Var::to_utf8_buffer() const { return bytes(std::vector<uint8_t>(s().begin(), s().end())); }
Var Var::unicode_at(const Var& i) const { return codigo(substr(i, 1).s()); }

Var Var::get_base_dir() const {
	const size_t comeco = s().find("://") == std::string::npos ? 0 : s().find("://") + 3;
	const size_t barra = s().find_last_of('/');
	return s().substr(0, barra == std::string::npos || barra < comeco ? comeco : barra);
}

Var Var::path_join(const Var& resto) const {
	return s().empty() ? resto : s().back() == '/' ? Var(s() + resto.s()) : Var(s() + "/" + resto.s());
}

// --- Vetores: em 32 bits, como no Godot ------------------------------------------------------

static int eixos_de(const Var& v) { return v.tipo() == Tipo::VETOR3 ? 3 : 2; }

static float produto(const Var& a, const Var& b) {
	float soma = 0;
	for (int i = 0; i < eixos_de(a); ++i) {
		soma += a.eixo(i) * b.eixo(i);
	}
	return soma;
}

Var Var::length() const {
	return tipo_ == Tipo::TEXTO ? Var(letras(s()).size()) : Var(std::sqrt(produto(*this, *this)));
}
Var Var::length_squared() const { return produto(*this, *this); }
Var Var::distance_to(const Var& b) const { return (b - *this).length(); }
Var Var::dot(const Var& b) const { return produto(*this, b); }
Var Var::cross(const Var& b) const {
	const float *p = v_.e, *q = b.v_.e;
	return vector3(p[1] * q[2] - p[2] * q[1], p[2] * q[0] - p[0] * q[2], p[0] * q[1] - p[1] * q[0]);
}
Var Var::orthogonal() const { return vector2(v_.e[1], -v_.e[0]); }
Var Var::cubic_interpolate(const Var& ate, const Var& antes, const Var& depois, const Var& t) const {
	Var r = *this;
	for (int i = 0; i < eixos_de(*this); ++i) {
		r.v_.e[i] = cubica(v_.e[i], ate.v_.e[i], antes.v_.e[i], depois.v_.e[i], static_cast<float>(t.f()));
	}
	return r;
}

Var Var::move_toward(const Var& ate, const Var& passo) const {
	const Var falta = ate - *this;
	const float longe = falta.length().f(), anda = passo.f();
	return longe <= anda || longe < 0.00001f ? ate : *this + falta / Var(longe) * Var(anda);
}
Var Var::limit_length(const Var& maximo) const {
	const float n = length().f();
	return n > 0 && static_cast<float>(maximo.f()) < n ? *this / Var(n) * maximo : *this;
}
// Pelo caminho mais curto: de 350 a 10 graus são 20 graus, e não 340.
Var lerp_angle_(const Var& de, const Var& ate, const Var& t) {
	constexpr double VOLTA = 6.283185307179586;
	const double falta = std::fmod(ate.f() - de.f(), VOLTA);
	return de.f() + (std::fmod(2.0 * falta, VOLTA) - falta) * t.f();
}

Var Var::normalized() const {
	const float n = std::sqrt(produto(*this, *this));
	return n == 0.0f ? *this : *this / Var(n);
}

Var Var::is_zero_approx() const {
	for (int i = 0; i < eixos_de(*this); ++i) {
		if (std::fabs(eixo(i)) >= 0.00001f) {
			return false;
		}
	}
	return true;
}

Var Var::is_equal_approx(const Var& b) const {
	for (int i = 0; i < eixos_de(*this); ++i) {
		const float folga = std::max(0.00001f * std::fabs(eixo(i)), 0.00001f);
		if (std::fabs(eixo(i) - b.eixo(i)) >= folga) {
			return false;
		}
	}
	return true;
}

// Gira em torno de um eixo. No jogo, o eixo é sempre o que aponta para cima.
Var Var::rotated(const Var& eixo_ou_angulo, const Var& angulo) const {
	if (tipo_ == Tipo::VETOR2) {
		const float s_ = std::sin(static_cast<float>(eixo_ou_angulo.f())), c = std::cos(static_cast<float>(eixo_ou_angulo.f()));
		return vector2(v_.e[0] * c - v_.e[1] * s_, v_.e[0] * s_ + v_.e[1] * c);
	}
	// A mesma matriz que o Godot monta em Basis::set_axis_angle.
	const float x = eixo_ou_angulo.eixo(0), y = eixo_ou_angulo.eixo(1), z = eixo_ou_angulo.eixo(2);
	const float a = static_cast<float>(angulo.f()), c = std::cos(a), s_ = std::sin(a), t = 1 - c;
	const float m[3][3] = {
		{x * x + c * (1.0f - x * x), x * y * t - z * s_, x * z * t + y * s_},
		{x * y * t + z * s_, y * y + c * (1.0f - y * y), y * z * t - x * s_},
		{x * z * t - y * s_, y * z * t + x * s_, z * z + c * (1.0f - z * z)},
	};
	float r[3];
	for (int i = 0; i < 3; ++i) {
		r[i] = m[i][0] * v_.e[0] + m[i][1] * v_.e[1] + m[i][2] * v_.e[2];
	}
	return vector3(r[0], r[1], r[2]);
}

Var Var::lerp(const Var& ate, const Var& t) const {
	Var r = *this;
	for (int i = 0; i < 4; ++i) {
		r.v_.e[i] = v_.e[i] + (ate.v_.e[i] - v_.e[i]) * static_cast<float>(t.f());
	}
	return r;
}

Var Var::lightened(const Var& quanto) const {
	Var r = *this;
	for (int i = 0; i < 3; ++i) {
		r.v_.e[i] += (1.0f - r.v_.e[i]) * static_cast<float>(quanto.f());
	}
	return r;
}

Var Var::darkened(const Var& quanto) const {
	Var r = *this;
	for (int i = 0; i < 3; ++i) {
		r.v_.e[i] *= 1.0f - static_cast<float>(quanto.f());
	}
	return r;
}

Var Var::get_luminance() const { return 0.2126f * v_.e[0] + 0.7152f * v_.e[1] + 0.0722f * v_.e[2]; }

Var Var::to_html(const Var& com_transparencia) const {
	std::vector<uint8_t> partes;
	for (int i = 0; i < (com_transparencia ? 4 : 3); ++i) {
		partes.push_back(static_cast<uint8_t>(std::clamp(static_cast<int>(std::round(v_.e[i] * 255.0f)), 0, 255)));
	}
	return bytes(std::move(partes)).hex_encode();
}

Var Var::pick_random() const {
	const std::vector<Var>& l = itens();
	return l.empty() ? Var() : l[dado_geral().ate(static_cast<uint32_t>(l.size()))];
}

Var Var::has_point(const Var& p) const {
	return p.eixo(0) >= v_.e[0] && p.eixo(1) >= v_.e[1] && p.eixo(0) < v_.e[0] + v_.e[2] && p.eixo(1) < v_.e[1] + v_.e[3];
}

Var Var::clamp(const Var& de, const Var& ate) const {
	Var r = *this;
	for (int i = 0; i < eixos_de(*this); ++i) {
		r.v_.e[i] = std::min(std::max(v_.e[i], de.v_.e[i]), ate.v_.e[i]);
	}
	return r;
}

// --- Chamar -------------------------------------------------------------------------------

Var Var::chamar(const Args& a) const {
	if (tipo_ != Tipo::FUNCAO) {
		erro("isto não se chama: " + texto());
		return Var();
	}
	return (*static_cast<Funcao*>(ref_.get()))(a);
}

Var Var::unbind(const Var& quantos) const {
	return de_funcao([f = *this, n = static_cast<size_t>(quantos.i())](const Args& a) {
		return f.chamar(Args(a.begin(), a.end() - static_cast<std::ptrdiff_t>(std::min(n, a.size()))));
	});
}

Var Var::chama(const std::string& nome, const Args& a) const {
	if (tipo_ != Tipo::OBJETO) {
		erro("sem objeto para chamar " + nome);
		return Var();
	}
	if (nome == "set" && a.size() == 2) {  // partida.set("vida", 80): o campo é escolhido na hora
		objeto()->por(a[0], a[1]);
		return Var();
	}
	return objeto()->chama(nome, a);
}

// --- hash(): os mesmos números do Godot (core/templates/hashfuncs.h, licença MIT) ----------------

static uint32_t resumo_de_texto(const std::string& t) {
	uint32_t h = 5381;
	for (const std::string& l : letras(t)) {
		h = (h << 5) + h + codigo(l);
	}
	return h;
}

static uint32_t resumo_de_inteiro(uint64_t v) {
	v = (~v) + (v << 18);
	v ^= v >> 31;
	v *= 21;
	v ^= v >> 11;
	v += v << 6;
	v ^= v >> 22;
	return static_cast<uint32_t>(v);
}

static uint32_t misturar(uint32_t n, uint32_t semente = 0x7F07C65) {
	n *= 0xcc9e2d51;
	n = n << 15 | n >> 17;
	n *= 0x1b873593;
	semente ^= n;
	semente = semente << 13 | semente >> 19;
	return semente * 5 + 0xe6546b64;
}

static uint32_t arrematar(uint32_t h) {
	h ^= h >> 16;
	h *= 0x85ebca6b;
	h ^= h >> 13;
	h *= 0xc2b2ae35;
	return h ^ h >> 16;
}

uint32_t Var::resumo() const {
	switch (tipo_) {
		case Tipo::NADA: return 0;
		case Tipo::BOOL: return v_.i ? 1 : 0;
		case Tipo::INT: return resumo_de_inteiro(static_cast<uint64_t>(v_.i));
		case Tipo::TEXTO: return resumo_de_texto(s());
		case Tipo::FLOAT: {
			uint64_t n;
			const double d = v_.d + 0.0;  // -0 e 0 são o mesmo número
			std::memcpy(&n, &d, 8);
			return misturar(static_cast<uint32_t>(n >> 32), misturar(static_cast<uint32_t>(n)));
		}
		case Tipo::COR: {
			uint32_t h = 0x7F07C65;
			for (const float e : v_.e) {
				uint32_t n;
				const float mais = e + 0.0f;
				std::memcpy(&n, &mais, 4);
				h = misturar(n, h);
			}
			return arrematar(h);
		}
		case Tipo::LISTA: {
			uint32_t h = misturar(28);
			for (const Var& v : itens()) {
				h = misturar(v.resumo(), h);
			}
			return arrematar(h);
		}
		case Tipo::BYTES: {  // MurmurHash3 de 32 bits
			const std::vector<uint8_t>& b = octetos();
			if (b.empty()) {
				return misturar(0, misturar(0));
			}
			uint32_t h = 0x7F07C65, resto = 0;
			const size_t inteiros = b.size() / 4 * 4;
			for (size_t i = 0; i < inteiros; i += 4) {
				h = misturar(b[i] | b[i + 1] << 8 | b[i + 2] << 16 | static_cast<uint32_t>(b[i + 3]) << 24, h);
			}
			for (size_t i = inteiros; i < b.size(); ++i) {
				resto |= static_cast<uint32_t>(b[i]) << (8 * (i - inteiros));
			}
			resto *= 0xcc9e2d51;
			h ^= (resto << 15 | resto >> 17) * 0x1b873593;
			return arrematar(h ^ static_cast<uint32_t>(b.size()));
		}
		default: {
			// Serve para achar chaves neste programa. O Godot dá outro número a estes tipos, e as regras não usam.
			uint32_t h = misturar(static_cast<uint32_t>(tipo_));
			uint32_t partes[4];
			std::memcpy(partes, tipo_ == Tipo::FLOAT ? static_cast<const void*>(&v_.d) : v_.e, tipo_ == Tipo::FLOAT ? 8 : 16);
			for (int i = 0; i < (tipo_ == Tipo::VETOR3 ? 3 : 2); ++i) {
				h = misturar(partes[i], h);
			}
			return arrematar(h);
		}
	}
}

Var Var::hash() const { return resumo(); }
Var hash_(const Var& a) { return a.resumo(); }

// --- for x in coisa ------------------------------------------------------------------------

int64_t Cada::quantos() const {
	switch (coisa_.tipo()) {
		case Tipo::INT: return coisa_.i();
		case Tipo::FLOAT: return static_cast<int64_t>(std::ceil(coisa_.f()));
		case Tipo::TEXTO: return coisa_.length().i();
		default: return coisa_.size().i();
	}
}

Var Cada::item(int64_t i) const {
	switch (coisa_.tipo()) {
		case Tipo::INT: return i;
		case Tipo::FLOAT: return static_cast<double>(i);
		case Tipo::DICIONARIO: return coisa_.dados().pares[static_cast<size_t>(i)].first;
		default: return coisa_.at(i);
	}
}

// --- Funções soltas --------------------------------------------------------------------------

Var abs_(const Var& a) { return a.tipo() == Tipo::FLOAT ? Var(std::fabs(a.f())) : Var(std::llabs(a.i())); }
Var min_(const Var& a, const Var& b) { return b < a ? b : a; }
Var max_(const Var& a, const Var& b) { return a < b ? b : a; }

Var fposmod_(const Var& a, const Var& b) {
	double v = std::fmod(a.f(), b.f());
	if ((v < 0 && b.f() > 0) || (v > 0 && b.f() < 0)) {
		v += b.f();
	}
	return v + 0.0;
}

Var posmod_(const Var& a, const Var& b) {
	if (b.i() == 0) {
		return 0;
	}
	int64_t v = a.i() % b.i();
	if ((v < 0 && b.i() > 0) || (v > 0 && b.i() < 0)) {
		v += b.i();
	}
	return v;
}

Var smoothstep_(const Var& de, const Var& ate, const Var& x) {
	if (std::fabs(de.f() - ate.f()) < 0.00001) {
		return de <= ate ? (x <= de ? 0.0 : 1.0) : (x <= ate ? 1.0 : 0.0);
	}
	const double s = std::min(std::max((x.f() - de.f()) / (ate.f() - de.f()), 0.0), 1.0);
	return s * s * (3.0 - 2.0 * s);
}

Var snappedf_(const Var& a, const Var& passo) { return passo.f() != 0 ? std::floor(a.f() / passo.f() + 0.5) * passo.f() : a.f(); }

Var range_(const Var& a) { return range_(0, a); }
Var range_(const Var& a, const Var& b, const Var& passo) {
	std::vector<Var> r;
	for (int64_t i = a.i(); passo.i() > 0 ? i < b.i() : i > b.i(); i += passo.i()) {
		r.push_back(i);
	}
	return Var::lista(std::move(r));
}

Var str_(const Var& a) { return a.texto(); }
Var typeof_(const Var& a) { return static_cast<int>(a.tipo()); }
Var copia_de(const Var& a) { return a.duplicate(); }

Var error_string_(const Var& codigo_) { return "erro " + codigo_.texto(); }
void push_warning_(const Var& texto) {
	if (ao_errar) {
		ao_errar("aviso: " + texto.texto());
	} else {
		std::fprintf(stderr, "AVISO: %s\n", texto.texto().c_str());
	}
}
void push_error_(const Var& texto) { erro(texto.texto()); }
void print_(const Var& a, const Var& b, const Var& c, const Var& d, const Var& e, const Var& f) {
	std::printf("%s%s%s%s%s%s\n", a.texto().c_str(), b.texto().c_str(), c.texto().c_str(), d.texto().c_str(), e.texto().c_str(), f.texto().c_str());
}

// Um arquivo só, para nascerem nesta ordem.
const Var Vector2::ZERO_ = Var::vector2(0, 0), Vector2::RIGHT_ = Var::vector2(1, 0);
const Var Vector3::ZERO_ = Var::vector3(0, 0, 0), Vector3::ONE_ = Var::vector3(1, 1, 1), Vector3::UP_ = Var::vector3(0, 1, 0),
          Vector3::DOWN_ = Var::vector3(0, -1, 0), Vector3::RIGHT_ = Var::vector3(1, 0, 0),
          Vector3::INF_ = Var::vector3(doutor::INF_, doutor::INF_, doutor::INF_);
const Var Color::WHITE_ = Var::color("ffffff");
const Var Basis::IDENTITY_ = novo<Basis>();

Var Vector2::from_angle(const Var& angulo) {
	const float a = static_cast<float>(angulo.f());
	return Var::vector2(std::cos(a), std::sin(a));
}

Var Color::from_hsv(const Var& matiz, const Var& viva, const Var& clara) {
	float h = static_cast<float>(matiz.f());
	const float s = static_cast<float>(viva.f()), v = static_cast<float>(clara.f());
	Var c = WHITE_;
	h = std::fmod(h * 6.0f, 6.0f);
	const int fatia = static_cast<int>(std::floor(h));
	const float f = h - static_cast<float>(fatia), p = v * (1.0f - s), q = v * (1.0f - s * f), t = v * (1.0f - s * (1.0f - f));
	const float cores[6][3] = {{v, t, p}, {q, v, p}, {p, v, t}, {p, q, v}, {t, p, v}, {v, p, q}};
	for (int i = 0; i < 3; ++i) {
		c.por(i, s == 0.0f ? v : cores[fatia % 6][i]);
	}
	return c;
}

Var Color::html_is_valid(const Var& texto) {
	const std::string t = texto.trim_prefix("#").s();
	return (t.size() == 3 || t.size() == 4 || t.size() == 6 || t.size() == 8) && t.find_first_not_of("0123456789abcdefABCDEF") == std::string::npos;
}

Basis::Basis(const Var& ex, const Var& ey, const Var& ez) {
	for (int i = 0; i < 3; ++i) {
		x[i] = ex.eixo(i);
		y[i] = ey.eixo(i);
		z[i] = ez.eixo(i);
	}
}

Var Basis::vezes(const Var& v) const {
	float r[3];
	for (int i = 0; i < 3; ++i) {
		r[i] = x[i] * v.eixo(0) + y[i] * v.eixo(1) + z[i] * v.eixo(2);
	}
	return Var::vector3(r[0], r[1], r[2]);
}

Var Basis::from_euler(const Var& g) {
	const float cx = std::cos(g.eixo(0)), sx = std::sin(g.eixo(0)), cy = std::cos(g.eixo(1)), sy = std::sin(g.eixo(1)), cz = std::cos(g.eixo(2)), sz = std::sin(g.eixo(2));
	return novo<Basis>(Var::vector3(cy * cz + sy * sx * sz, cx * sz, -sy * cz + cy * sx * sz),
		Var::vector3(-cy * sz + sy * sx * cz, cx * cz, sy * sz + cy * sx * cz), Var::vector3(sy * cx, -sx, cy * cx));
}

Var Basis::chama(const std::string& nome, const Args& a) {
	if (nome != "get_euler") {
		return Objeto::chama(nome, a);
	}
	const float m = z[1];
	constexpr float QUASE = 1.0f - 0.00001f;
	if (m >= QUASE) {
		return Var::vector3(-PI_ / 2, -std::atan2(y[0], x[0]), 0);
	}
	if (m <= -QUASE) {
		return Var::vector3(PI_ / 2, std::atan2(y[0], x[0]), 0);
	}
	return Var::vector3(std::asin(-m), std::atan2(z[0], z[2]), std::atan2(x[1], y[1]));
}

}  // namespace doutor
