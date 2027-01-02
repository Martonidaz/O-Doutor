// O que as regras pedem ao computador: ler e guardar arquivos, ler JSON e fazer conta de datas.
#include "Motor/Var.h"

#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <random>

namespace doutor {

namespace fs = std::filesystem;

// Os nomes de arquivo têm acento: assim o Windows também os entende.
static fs::path pasta(const std::string& t) { return fs::path(std::u8string(t.begin(), t.end())); }

// --- Pastas ------------------------------------------------------------------------------

static bool ler_do_disco(const std::string& caminho, std::string& conteudo) {
	std::ifstream entrada(pasta(caminho), std::ios::binary);
	if (!entrada) {
		return false;
	}
	conteudo.assign(std::istreambuf_iterator<char>(entrada), std::istreambuf_iterator<char>());
	return true;
}

std::string Pastas::do_jogo = ".";
std::string Pastas::do_jogador = ".";
bool (*Pastas::ler_arquivo)(const std::string&, std::string&) = ler_do_disco;

std::string Pastas::traduzir(const std::string& caminho) {
	if (caminho.rfind("res://", 0) == 0) {
		return do_jogo + "/" + caminho.substr(6);
	}
	if (caminho.rfind("user://", 0) == 0) {
		return do_jogador + "/" + caminho.substr(7);
	}
	return caminho;
}

// --- O formato binário do Godot (core/io/marshalls.cpp, licença MIT) ------------------------
// Cada valor é um número de 32 bits que diz o tipo, seguido do conteúdo.

constexpr uint32_t DE_64 = 1u << 16;

static void escrever32(std::string& d, uint32_t n) {
	for (int i = 0; i < 4; ++i) {
		d += static_cast<char>(n >> (8 * i) & 0xFF);
	}
}
static void escrever64(std::string& d, uint64_t n) {
	escrever32(d, static_cast<uint32_t>(n));
	escrever32(d, static_cast<uint32_t>(n >> 32));
}
static void escrever_float(std::string& d, float f) {
	uint32_t n;
	std::memcpy(&n, &f, 4);
	escrever32(d, n);
}
static void escrever_bytes(std::string& d, const char* b, size_t n) {
	escrever32(d, static_cast<uint32_t>(n));
	d.append(b, n);
	while (n++ % 4) {  // completa até um múltiplo de quatro
		d += '\0';
	}
}

std::string embrulhar(const Var& v) {
	std::string d;
	const uint32_t tipo = static_cast<uint32_t>(v.tipo());
	switch (v.tipo()) {
		case Tipo::NADA: escrever32(d, tipo); break;
		case Tipo::BOOL: escrever32(d, tipo); escrever32(d, v ? 1 : 0); break;
		case Tipo::INT:
			if (v.i() >= INT32_MIN && v.i() <= INT32_MAX) {
				escrever32(d, tipo);
				escrever32(d, static_cast<uint32_t>(v.i()));
			} else {
				escrever32(d, tipo | DE_64);
				escrever64(d, static_cast<uint64_t>(v.i()));
			}
			break;
		case Tipo::FLOAT: {
			const double f = v.f();
			uint64_t n;
			std::memcpy(&n, &f, 8);
			escrever32(d, tipo | DE_64);
			escrever64(d, n);
			break;
		}
		case Tipo::TEXTO: escrever32(d, tipo); escrever_bytes(d, v.s().data(), v.s().size()); break;
		case Tipo::VETOR2: escrever32(d, tipo); escrever_float(d, v.eixo(0)); escrever_float(d, v.eixo(1)); break;
		case Tipo::VETOR2I: escrever32(d, tipo); escrever32(d, static_cast<uint32_t>(v.at(0).i())); escrever32(d, static_cast<uint32_t>(v.at(1).i())); break;
		case Tipo::VETOR3: escrever32(d, tipo); for (int i = 0; i < 3; ++i) { escrever_float(d, v.eixo(i)); } break;
		case Tipo::COR: escrever32(d, tipo); for (int i = 0; i < 4; ++i) { escrever_float(d, v.eixo(i)); } break;
		case Tipo::BYTES: escrever32(d, tipo); escrever_bytes(d, reinterpret_cast<const char*>(v.octetos().data()), v.octetos().size()); break;
		case Tipo::LISTA:
			escrever32(d, tipo);
			escrever32(d, static_cast<uint32_t>(v.itens().size()));
			for (const Var& item : v.itens()) {
				d += embrulhar(item);
			}
			break;
		case Tipo::DICIONARIO:
			escrever32(d, tipo);
			escrever32(d, static_cast<uint32_t>(v.dados().pares.size()));
			for (const auto& par : v.dados().pares) {
				d += embrulhar(par.first) + embrulhar(par.second);
			}
			break;
		default: erro("isto não se guarda: " + v.texto()); escrever32(d, 0);
	}
	return d;
}

static bool ler32(const std::string& d, size_t& i, uint32_t& n) {
	if (d.size() < 4 || i > d.size() - 4) {
		return false;
	}
	n = 0;
	for (int k = 0; k < 4; ++k) {
		n |= static_cast<uint32_t>(static_cast<unsigned char>(d[i++])) << (8 * k);
	}
	return true;
}
static bool ler64(const std::string& d, size_t& i, uint64_t& n) {
	uint32_t a, b;
	if (!ler32(d, i, a) || !ler32(d, i, b)) {
		return false;
	}
	n = static_cast<uint64_t>(b) << 32 | a;
	return true;
}
static bool ler_float(const std::string& d, size_t& i, float& f) {
	uint32_t n;
	if (!ler32(d, i, n)) {
		return false;
	}
	std::memcpy(&f, &n, 4);
	return true;
}
static bool ler_bytes(const std::string& d, size_t& i, std::string& b) {
	uint32_t n;
	if (!ler32(d, i, n) || n > d.size() - i) {
		return false;
	}
	b = d.substr(i, n);
	i += (static_cast<size_t>(n) + 3) / 4 * 4;
	return true;
}

// Uma lista "de textos" ou "de números" traz o tipo dos itens. Aqui ele só é pulado.
static bool pular_tipo(const std::string& d, size_t& i, uint32_t especie) {
	uint32_t n;
	std::string nome;
	return especie == 0 || (especie == 1 ? ler32(d, i, n) : ler_bytes(d, i, nome));
}

static bool desembrulhar_ate(const std::string& d, size_t& i, Var& v, int fundo) {
	uint32_t cabeca, n;
	uint64_t n64;
	std::string b;
	float f[4] = {0, 0, 0, 0};
	if (fundo > 64 || !ler32(d, i, cabeca)) {
		return false;
	}
	auto floats = [&](int quantos) {
		for (int k = 0; k < quantos; ++k) {
			if (!ler_float(d, i, f[k])) {
				return false;
			}
		}
		return true;
	};
	constexpr uint32_t TEXTO_CURTO = 21;  // &"Peito": para nós, um texto como os outros
	switch (static_cast<Tipo>((cabeca & 0xFF) == TEXTO_CURTO ? static_cast<uint32_t>(Tipo::TEXTO) : cabeca & 0xFF)) {
		case Tipo::NADA: v = Var(); return true;
		case Tipo::BOOL: if (!ler32(d, i, n)) { return false; } v = n != 0; return true;
		case Tipo::INT:
			if (cabeca & DE_64) {
				if (!ler64(d, i, n64)) { return false; }
				v = static_cast<int64_t>(n64);
			} else {
				if (!ler32(d, i, n)) { return false; }
				v = static_cast<int32_t>(n);
			}
			return true;
		case Tipo::FLOAT:
			if (cabeca & DE_64) {
				double x;
				if (!ler64(d, i, n64)) { return false; }
				std::memcpy(&x, &n64, 8);
				v = x;
			} else {
				if (!floats(1)) { return false; }
				v = f[0];
			}
			return true;
		case Tipo::TEXTO: if (!ler_bytes(d, i, b)) { return false; } v = b; return true;
		case Tipo::VETOR2: if (!floats(2)) { return false; } v = Var::vector2(f[0], f[1]); return true;
		case Tipo::VETOR2I: {
			uint32_t m;
			if (!ler32(d, i, n) || !ler32(d, i, m)) { return false; }
			v = Var::vector2i(static_cast<int32_t>(n), static_cast<int32_t>(m));
			return true;
		}
		case Tipo::VETOR3: if (!floats(3)) { return false; } v = Var::vector3(f[0], f[1], f[2]); return true;
		case Tipo::COR:
			if (!floats(4)) { return false; }
			v = Color::WHITE_;
			for (int k = 0; k < 4; ++k) { v.por(k, f[k]); }
			return true;
		case Tipo::BYTES: if (!ler_bytes(d, i, b)) { return false; } v = Var::bytes(std::vector<uint8_t>(b.begin(), b.end())); return true;
		case Tipo::LISTA: {
			if (!pular_tipo(d, i, cabeca >> 16 & 3) || !ler32(d, i, n)) { return false; }
			std::vector<Var> l;
			for (uint32_t k = 0; k < (n & 0x7FFFFFFF); ++k) {
				Var item;
				if (!desembrulhar_ate(d, i, item, fundo + 1)) { return false; }
				l.push_back(item);
			}
			v = Var::lista(std::move(l));
			return true;
		}
		case Tipo::DICIONARIO: {
			if (!pular_tipo(d, i, cabeca >> 16 & 3) || !pular_tipo(d, i, cabeca >> 18 & 3) || !ler32(d, i, n)) { return false; }
			std::vector<std::pair<Var, Var>> p;
			for (uint32_t k = 0; k < (n & 0x7FFFFFFF); ++k) {
				Var chave, valor;
				if (!desembrulhar_ate(d, i, chave, fundo + 1) || !desembrulhar_ate(d, i, valor, fundo + 1)) { return false; }
				p.emplace_back(chave, valor);
			}
			v = Var::dicio(std::move(p));
			return true;
		}
		default: return false;
	}
}

bool desembrulhar(const std::string& dados, size_t& onde, Var& valor) { return desembrulhar_ate(dados, onde, valor, 0); }

// --- Arquivos -------------------------------------------------------------------------------

struct Arquivo : Objeto {
	std::string caminho, dados;
	size_t onde = 0;
	bool escreve = false;
	int falha = 0;

	~Arquivo() override { fechar(); }

	void fechar() {
		if (!escreve) {
			return;
		}
		escreve = false;
		std::ofstream saida(pasta(caminho), std::ios::binary | std::ios::trunc);
		saida.write(dados.data(), static_cast<std::streamsize>(dados.size()));
		saida.flush();
		falha = saida ? 0 : 1;
	}

	Var chama(const std::string& nome, const Args& a) override {
		if (nome == "store_var") {
			const std::string b = embrulhar(a[0]);
			escrever32(dados, static_cast<uint32_t>(b.size()));
			dados += b;
			return true;
		}
		if (nome == "get_var") {
			uint32_t n;
			Var v;
			if (!ler32(dados, onde, n) || !desembrulhar(dados, onde, v)) {
				return Var();  // arquivo estragado
			}
			return v;
		}
		if (nome == "store_string") {
			const std::string& t = a[0].s();
			dados.resize(std::max(dados.size(), onde));
			dados.replace(onde, t.size(), t);
			onde += t.size();
			return true;
		}
		if (nome == "get_length") {
			return dados.size();
		}
		if (nome == "seek" || nome == "seek_end") {
			onde = nome == "seek" ? static_cast<size_t>(a[0].i()) : dados.size();
			return Var();
		}
		if (nome == "get_8") {
			return onde < dados.size() ? static_cast<int>(static_cast<unsigned char>(dados[onde++])) : 0;
		}
		if (nome == "flush") {
			fechar();
			escreve = true;
			return Var();
		}
		if (nome == "get_error") {
			return falha;
		}
		if (nome == "close") {
			fechar();
			return Var();
		}
		return Objeto::chama(nome, a);
	}
};

const Var FileAccess::READ_ = 1, FileAccess::WRITE_ = 2, FileAccess::READ_WRITE_ = 3;
static int ultimo_erro = 0;

Var FileAccess::open(const Var& caminho, const Var& modo) {
	auto arquivo = std::make_shared<Arquivo>();
	arquivo->caminho = Pastas::traduzir(caminho.s());
	ultimo_erro = 0;
	if (modo.i() == 2) {
		std::ofstream da_para_escrever(pasta(arquivo->caminho), std::ios::binary | std::ios::trunc);
		if (!da_para_escrever) {
			ultimo_erro = 12;
			return Var();
		}
		arquivo->escreve = true;
	} else if (!Pastas::ler_arquivo(arquivo->caminho, arquivo->dados)) {
		ultimo_erro = 7;
		return Var();
	} else if (modo.i() == 3) {  // ler e escrever: o que já estava no arquivo fica
		arquivo->escreve = true;
	}
	return Var(std::static_pointer_cast<Objeto>(arquivo));
}

Var FileAccess::get_open_error() { return ultimo_erro; }

Var FileAccess::file_exists(const Var& caminho) {
	std::error_code e;
	return fs::is_regular_file(pasta(Pastas::traduzir(caminho.s())), e);
}

Var FileAccess::get_file_as_string(const Var& caminho) {
	std::string t;
	if (!Pastas::ler_arquivo(Pastas::traduzir(caminho.s()), t)) {
		erro("não achei o arquivo " + caminho.s());
	}
	return t;
}

Var FileAccess::get_modified_time(const Var& caminho) {
	std::error_code e;
	const auto quando = fs::last_write_time(pasta(Pastas::traduzir(caminho.s())), e);
	return e ? int64_t(0) : static_cast<int64_t>(std::chrono::duration_cast<std::chrono::seconds>(quando.time_since_epoch()).count());
}

Var DirAccess::make_dir_recursive_absolute(const Var& caminho) {
	std::error_code e;
	fs::create_directories(pasta(Pastas::traduzir(caminho.s())), e);
	return e ? 1 : 0;
}
Var DirAccess::dir_exists_absolute(const Var& caminho) {
	std::error_code e;
	return fs::is_directory(pasta(Pastas::traduzir(caminho.s())), e);
}
Var DirAccess::remove_absolute(const Var& caminho) {
	std::error_code e;
	return fs::remove(pasta(Pastas::traduzir(caminho.s())), e) ? 0 : 1;
}
Var DirAccess::rename_absolute(const Var& de, const Var& para) {
	std::error_code e;
	fs::rename(pasta(Pastas::traduzir(de.s())), pasta(Pastas::traduzir(para.s())), e);
	return e ? 1 : 0;
}

Var ProjectSettings::globalize_path(const Var& caminho) { return Pastas::traduzir(caminho.s()); }

Var Crypto::chama(const std::string& nome, const Args& a) {
	if (nome == "generate_random_bytes") {
		std::random_device acaso;
		std::vector<uint8_t> b(static_cast<size_t>(a[0].i()));
		for (uint8_t& um : b) {
			um = static_cast<uint8_t>(acaso());
		}
		return Var::bytes(std::move(b));
	}
	return Objeto::chama(nome, a);
}

// --- MD5 (RFC 1321): 16 bytes que resumem um texto ------------------------------------------

Var Var::md5_text() const {
	static const int gira[4][4] = {{7, 12, 17, 22}, {5, 9, 14, 20}, {4, 11, 16, 23}, {6, 10, 15, 21}};
	std::string t = s();
	const uint64_t bits = t.size() * 8;
	t += static_cast<char>(0x80);
	t.append((120 - t.size() % 64) % 64, '\0');  // até faltarem 8 bytes para fechar um bloco de 64
	for (int i = 0; i < 8; ++i) {
		t += static_cast<char>(bits >> (8 * i) & 255);
	}
	uint32_t total[4] = {0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476};
	for (size_t bloco = 0; bloco < t.size(); bloco += 64) {
		uint32_t a = total[0], b = total[1], c = total[2], d = total[3];
		for (uint32_t i = 0; i < 64; ++i) {
			const uint32_t f = i < 16 ? (b & c) | (~b & d) : i < 32 ? (d & b) | (~d & c) : i < 48 ? b ^ c ^ d : c ^ (b | ~d);
			const uint32_t g = (i < 16 ? i : i < 32 ? 5 * i + 1 : i < 48 ? 3 * i + 5 : 7 * i) % 16;
			uint32_t palavra = 0;
			for (uint32_t k = 0; k < 4; ++k) {
				palavra |= static_cast<uint32_t>(static_cast<uint8_t>(t[bloco + g * 4 + k])) << (8 * k);
			}
			// A constante de cada passo é a parte inteira de 2 elevado a 32 vezes |seno(i + 1)|.
			const uint32_t soma = a + f + palavra + static_cast<uint32_t>(std::floor(std::fabs(std::sin(static_cast<double>(i + 1))) * 4294967296.0));
			const int n = gira[i / 16][i % 4];
			a = d;
			d = c;
			c = b;
			b += soma << n | soma >> (32 - n);
		}
		total[0] += a;
		total[1] += b;
		total[2] += c;
		total[3] += d;
	}
	std::vector<uint8_t> r;
	for (const uint32_t parte : total) {
		for (int k = 0; k < 4; ++k) {
			r.push_back(static_cast<uint8_t>(parte >> (8 * k)));
		}
	}
	return bytes(std::move(r)).hex_encode();
}

// --- JSON -----------------------------------------------------------------------------------

struct LeitorDeJson {
	const std::string& t;
	size_t i = 0;
	bool ruim = false;

	void espacos() {
		while (i < t.size() && static_cast<unsigned char>(t[i]) <= 32) {
			++i;
		}
	}
	bool e(char c) {
		espacos();
		if (i < t.size() && t[i] == c) {
			++i;
			return true;
		}
		return false;
	}
	uint32_t quatro() {
		const uint32_t n = static_cast<uint32_t>(std::strtoul(t.substr(i, 4).c_str(), nullptr, 16));
		i += 4;
		return n;
	}
	std::string texto() {
		std::string r;
		while (i < t.size() && t[i] != '"') {
			if (t[i] != '\\') {
				r += t[i++];
				continue;
			}
			const char c = ++i < t.size() ? t[i++] : '"';
			if (c == 'u') {
				uint32_t n = quatro();
				if (n >= 0xD800 && n < 0xDC00 && t.compare(i, 2, "\\u") == 0) {  // um desenho ocupa dois códigos
					i += 2;
					n = 0x10000 + ((n - 0xD800) << 10) + (quatro() - 0xDC00);
				}
				if (n < 0x80) {
					r += static_cast<char>(n);
				} else if (n < 0x800) {
					r += {static_cast<char>(0xC0 | n >> 6), static_cast<char>(0x80 | (n & 63))};
				} else if (n < 0x10000) {
					r += {static_cast<char>(0xE0 | n >> 12), static_cast<char>(0x80 | (n >> 6 & 63)), static_cast<char>(0x80 | (n & 63))};
				} else {
					r += {static_cast<char>(0xF0 | n >> 18), static_cast<char>(0x80 | (n >> 12 & 63)), static_cast<char>(0x80 | (n >> 6 & 63)), static_cast<char>(0x80 | (n & 63))};
				}
			} else {
				r += c == 'n' ? '\n' : c == 't' ? '\t' : c == 'r' ? '\r' : c == 'b' ? '\b' : c == 'f' ? '\f' : c;
			}
		}
		ruim = ruim || i >= t.size();
		++i;
		return r;
	}
	Var valor() {
		espacos();
		if (ruim || i >= t.size()) {
			ruim = true;
			return Var();
		}
		if (e('{')) {
			std::vector<std::pair<Var, Var>> p;
			while (!ruim && !e('}')) {
				if (!e('"')) {
					ruim = true;
					break;
				}
				const std::string chave = texto();
				ruim = ruim || !e(':');
				p.emplace_back(chave, valor());
				if (!e(',')) {
					ruim = ruim || !e('}');
					break;
				}
			}
			return Var::dicio(std::move(p));
		}
		if (e('[')) {
			std::vector<Var> l;
			while (!ruim && !e(']')) {
				l.push_back(valor());
				if (!e(',')) {
					ruim = ruim || !e(']');
					break;
				}
			}
			return Var::lista(std::move(l));
		}
		if (e('"')) {
			return texto();
		}
		for (const auto& par : {std::pair<const char*, Var>{"true", true}, {"false", false}, {"null", Var()}}) {
			if (t.compare(i, std::strlen(par.first), par.first) == 0) {
				i += std::strlen(par.first);
				return par.second;
			}
		}
		char* fim = nullptr;
		const double n = std::strtod(t.c_str() + i, &fim);  // no Godot, todo número de um JSON tem vírgula
		ruim = ruim || fim == t.c_str() + i;
		i = static_cast<size_t>(fim - t.c_str());
		return n;
	}
};

Var JSON::parse_string(const Var& texto) {
	LeitorDeJson leitor{texto.s()};
	const Var v = leitor.valor();
	leitor.espacos();
	if (leitor.ruim || leitor.i < texto.s().size()) {
		erro("JSON estragado perto da letra " + std::to_string(leitor.i));
		return Var();
	}
	return v;
}

Var JSON::stringify(const Var& v, const Var& recuo, const Var& em_ordem) {
	auto com_aspas = [](const std::string& t) {
		std::string r = "\"";
		for (const char c : t) {
			r += c == '"' ? "\\\"" : c == '\\' ? "\\\\" : c == '\n' ? "\\n" : c == '\t' ? "\\t" : std::string(1, c);
		}
		return r + "\"";
	};
	switch (v.tipo()) {
		case Tipo::NADA: return "null";
		case Tipo::TEXTO: return com_aspas(v.s());
		case Tipo::LISTA: {
			std::string r;
			for (const Var& item : v.itens()) {
				r += (r.empty() ? "" : ",") + stringify(item, recuo, em_ordem).s();
			}
			return "[" + r + "]";
		}
		case Tipo::DICIONARIO: {
			std::string r;
			const Var chaves = v.keys();
			if (em_ordem) {
				chaves.sort();
			}
			for (const Var& chave : chaves.itens()) {
				r += (r.empty() ? "" : ",") + com_aspas(chave.texto()) + ":" + stringify(v.at(chave), recuo, em_ordem).s();
			}
			return "{" + r + "}";
		}
		default: return v.texto();
	}
}

// --- Datas: quantos dias há entre uma data e 1º de janeiro de 1970 ------------------------------
// O ano começa em março, e assim o dia a mais do ano bissexto cai no fim dele.

static int64_t dias_desde_1970(int64_t ano, int64_t mes, int64_t dia) {
	ano -= mes <= 2 ? 1 : 0;
	const int64_t era = (ano >= 0 ? ano : ano - 399) / 400, no_ciclo = ano - era * 400;
	const int64_t no_ano = (153 * (mes + (mes > 2 ? -3 : 9)) + 2) / 5 + dia - 1;
	return era * 146097 + no_ciclo * 365 + no_ciclo / 4 - no_ciclo / 100 + no_ano - 719468;
}

Var Time::get_unix_time_from_datetime_string(const Var& texto) {
	int ano = 1970, mes = 1, dia = 1, h = 0, m = 0, s = 0;
	std::sscanf(texto.s().c_str(), "%d-%d-%d%*[T ]%d:%d:%d", &ano, &mes, &dia, &h, &m, &s);
	return dias_desde_1970(ano, mes, dia) * 86400 + h * 3600 + m * 60 + s;
}

Var Time::get_date_dict_from_unix_time(const Var& segundos) {
	const int64_t s = segundos.i(), dias = (s >= 0 ? s : s - 86399) / 86400;
	const int64_t z = dias + 719468, era = (z >= 0 ? z : z - 146096) / 146097, no_ciclo = z - era * 146097;
	const int64_t ano = (no_ciclo - no_ciclo / 1460 + no_ciclo / 36524 - no_ciclo / 146096) / 365;
	const int64_t no_ano = no_ciclo - (365 * ano + ano / 4 - ano / 100), mp = (5 * no_ano + 2) / 153;
	const int64_t mes = mp < 10 ? mp + 3 : mp - 9;
	return Var::dicio({{"year", ano + era * 400 + (mes <= 2 ? 1 : 0)}, {"month", mes}, {"day", no_ano - (153 * mp + 2) / 5 + 1},
		{"weekday", ((dias + 4) % 7 + 7) % 7}});
}

Var Time::get_ticks_msec() {
	static const auto comeco = std::chrono::steady_clock::now();
	return static_cast<int64_t>(std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now() - comeco).count());
}

}  // namespace doutor
