#include "Motor/Mundo.h"

#include <cmath>
#include <cstring>
#include <tuple>
#include <utility>

#include "Motor/Var.h"

namespace doutor {

constexpr double CM = 100.0;
constexpr size_t BYTES_POR_PONTO = 36;  // lugar, normal, cor e volta: o mesmo número de unreal/exportar_mundo.gd

// --- Medidas ---------------------------------------------------------------------------------

static void virar(const double* godot, double* unreal, double vezes) {
	unreal[0] = -godot[2] * vezes;
	unreal[1] = godot[0] * vezes;
	unreal[2] = godot[1] * vezes;
}

// O eixo x do Unreal é o -z do Godot, o y é o x, e o z é o y. Por isso as colunas trocam de lugar.
Eixos para_o_unreal(const Medidas& g) {
	Eixos e{};
	const double menos_z[3] = {-g[6], -g[7], -g[8]};
	virar(menos_z, e.x, 1.0);
	virar(&g[0], e.y, 1.0);
	virar(&g[3], e.z, 1.0);
	virar(&g[9], e.lugar, CM);
	return e;
}

static double tamanho(const double* v) { return std::sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]); }

std::array<double, 3> giros_de(const Medidas& j) {
	const double tx = tamanho(&j[0]), ty = tamanho(&j[3]), tz = tamanho(&j[6]);
	return {std::asin(std::fmax(-1.0, std::fmin(1.0, -j[7] / tz))), std::atan2(j[6] / tz, j[8] / tz), std::atan2(j[1] / tx, j[4] / ty)};
}

// Gira em z, depois em x e depois em y. Cada linha abaixo é uma coluna da conta Ry × Rx × Rz, feita à mão.
Medidas com_giros(const Medidas& j, double x, double y, double z) {
	const double tx = tamanho(&j[0]), ty = tamanho(&j[3]), tz = tamanho(&j[6]);
	const double sx = std::sin(x), cx = std::cos(x), sy = std::sin(y), cy = std::cos(y), sz = std::sin(z), cz = std::cos(z);
	return {(cy * cz + sy * sx * sz) * tx, cx * sz * tx, (-sy * cz + cy * sx * sz) * tx,
		(-cy * sz + sy * sx * cz) * ty, cx * cz * ty, (sy * sz + cy * sx * cz) * ty,
		sy * cx * tz, -sx * tz, cy * cx * tz,
		j[9], j[10], j[11]};
}

// --- Leitura ---------------------------------------------------------------------------------

static Medidas medidas(const Var& lista) {
	Medidas m{};
	for (size_t i = 0; i < m.size(); ++i) {
		m[i] = lista.at(static_cast<int64_t>(i)).f();
	}
	return m;
}

// O Godot guarda a cor como o olho a vê. A luz se soma noutra escala, a linear, e é nela que o material trabalha.
static double linear(double c) { return c <= 0.04045 ? c / 12.92 : std::pow((c + 0.055) / 1.055, 2.4); }
static Cor cor_linear(const Var& c) { return {linear(c.at(0).f()), linear(c.at(1).f()), linear(c.at(2).f())}; }

template <class T>
static T ler(const std::string& dados, size_t onde) {
	T v{};
	if (onde + sizeof(T) <= dados.size()) {
		std::memcpy(&v, dados.data() + onde, sizeof(T));
	}
	return v;
}

static Superficie ler_superficie(const std::string& dados, const Var& ficha) {
	Superficie s;
	s.tinta = static_cast<int>(ficha.at("t").i());
	const size_t p = static_cast<size_t>(ficha.at("p").i()), n = static_cast<size_t>(ficha.at("n").i());
	const size_t i = static_cast<size_t>(ficha.at("i").i()), k = static_cast<size_t>(ficha.at("k").i());
	if (p + n * BYTES_POR_PONTO > dados.size() || i + k * 4 > dados.size()) {
		erro("mundo.bin é mais curto do que mundo.json diz");
		return s;
	}
	for (size_t q = 0; q < n; ++q) {
		const size_t onde = p + q * BYTES_POR_PONTO;
		double g[3], normal[3], u[3];
		for (size_t e = 0; e < 3; ++e) {
			g[e] = ler<float>(dados, onde + e * 4);
			normal[e] = ler<float>(dados, onde + 12 + e * 4);
		}
		virar(g, u, CM);
		s.pontos.insert(s.pontos.end(), {static_cast<float>(u[0]), static_cast<float>(u[1]), static_cast<float>(u[2])});
		virar(normal, u, 1.0);
		s.normais.insert(s.normais.end(), {static_cast<float>(u[0]), static_cast<float>(u[1]), static_cast<float>(u[2])});
		for (size_t e = 0; e < 4; ++e) {
			s.cores.push_back(ler<uint8_t>(dados, onde + 24 + e));
		}
		// A textura é colada pelo lado para o qual o ponto olha mais: de cima, de frente ou de lado.
		const double ax = std::fabs(normal[0]), ay = std::fabs(normal[1]), az = std::fabs(normal[2]);
		const double volta[2] = {ax > ay && ax > az ? g[2] : g[0], ay >= ax && ay >= az ? g[2] : -g[1]};
		s.voltas.insert(s.voltas.end(), {static_cast<float>(volta[0]), static_cast<float>(volta[1])});
	}
	for (size_t t = 0; t + 2 < k; t += 3) {
		uint32_t a = ler<uint32_t>(dados, i + t * 4), b = ler<uint32_t>(dados, i + t * 4 + 4), c = ler<uint32_t>(dados, i + t * 4 + 8);
		if (a >= n || b >= n || c >= n || a == b || b == c || a == c) {
			continue;
		}
		// Troca dois cantos se o triângulo ficou de costas para a própria normal.
		const float *A = &s.pontos[a * 3], *B = &s.pontos[b * 3], *C = &s.pontos[c * 3], *N = &s.normais[a * 3];
		const double ca[3] = {C[0] - A[0], C[1] - A[1], C[2] - A[2]}, ba[3] = {B[0] - A[0], B[1] - A[1], B[2] - A[2]};
		const double frente = N[0] * (ca[1] * ba[2] - ca[2] * ba[1]) + N[1] * (ca[2] * ba[0] - ca[0] * ba[2]) + N[2] * (ca[0] * ba[1] - ca[1] * ba[0]);
		if (frente < 0) {
			std::swap(b, c);
		}
		s.cantos.insert(s.cantos.end(), {a, b, c});
	}
	return s;
}

static Tinta ler_tinta(const Var& f) {
	Tinta t{};
	t.cor = cor_linear(f.at("cor"));
	t.transparencia = f.at("cor").at(3).f();
	t.aspereza = f.at("aspereza").f();
	t.metal = f.get("metal", 0.0).f();
	if (f.contem("brilho")) {
		t.brilho = cor_linear(f.at("brilho"));
		t.forca = f.at("forca").f();
	}
	t.pintada = f.contem("pintada");
	t.sem_luz = f.contem("sem_luz");
	t.transparente = f.contem("transparente");
	t.dois_lados = f.contem("dois_lados");
	t.no_mundo = f.get("no_mundo", 0).i() != 0;
	t.textura = f.get("textura", "").s();
	t.relevo = f.get("relevo", "").s();
	t.altura = f.get("altura", 0.0).f();
	for (int i = 0; i < 3; ++i) {
		t.escala[i] = f.contem("escala") ? f.at("escala").at(i).f() : 1.0;
	}
	return t;
}

// O Unreal guarda de cada peça o lugar, o giro e o tamanho, e com isso não consegue entortar um quadrado em losango. O Godot consegue.
static bool fora_do_esquadro(const Eixos& e) {
	const auto torto = [](const double* p, const double* q) {
		return std::abs(p[0] * q[0] + p[1] * q[1] + p[2] * q[2]) > 0.02 * tamanho(p) * tamanho(q);  // em ângulo reto, a soma dá zero. Até 0,02, é pouco mais de 1 grau: não se vê
	};
	return torto(e.x, e.y) || torto(e.y, e.z) || torto(e.x, e.z);
}

// Para essas poucas, os pontos da forma já ficam tortos, e a peça só precisa ir para o lugar.
static Forma entortar(Forma f, const Eixos& e) {
	// Uma normal não acompanha os eixos: ela segue os lados do losango, e cada lado é o produto vetorial de dois eixos.
	const auto vetorial = [](const double* p, const double* q) {
		return std::array<double, 3>{p[1] * q[2] - p[2] * q[1], p[2] * q[0] - p[0] * q[2], p[0] * q[1] - p[1] * q[0]};
	};
	const std::array<double, 3> yz = vetorial(e.y, e.z), zx = vetorial(e.z, e.x), xy = vetorial(e.x, e.y);
	const double volume = e.x[0] * yz[0] + e.x[1] * yz[1] + e.x[2] * yz[2];  // negativo: a peça está virada do avesso, como num espelho
	for (Superficie& s : f.partes) {
		for (size_t i = 0; i < s.pontos.size(); i += 3) {
			const double p[3] = {s.pontos[i], s.pontos[i + 1], s.pontos[i + 2]}, n[3] = {s.normais[i], s.normais[i + 1], s.normais[i + 2]};
			double novo[3];
			for (size_t c = 0; c < 3; ++c) {
				s.pontos[i + c] = static_cast<float>(p[0] * e.x[c] + p[1] * e.y[c] + p[2] * e.z[c]);
				novo[c] = (n[0] * yz[c] + n[1] * zx[c] + n[2] * xy[c]) * (volume < 0 ? -1.0 : 1.0);
			}
			const double quanto = tamanho(novo);
			for (size_t c = 0; c < 3 && quanto > 0; ++c) {
				s.normais[i + c] = static_cast<float>(novo[c] / quanto);
			}
		}
		for (size_t i = 0; volume < 0 && i + 2 < s.cantos.size(); i += 3) {
			std::swap(s.cantos[i + 1], s.cantos[i + 2]);
		}
	}
	return f;
}

bool ler_mundo(const std::string& pasta, Mundo& m) {
	std::string dados, texto;
	if (!Pastas::ler_arquivo(pasta + "/mundo.json", texto) || !Pastas::ler_arquivo(pasta + "/mundo.bin", dados)) {
		return false;
	}
	comecar_regras();
	const Var tudo = JSON::parse_string(texto);
	if (tudo.nulo()) {
		return false;
	}
	for (const Var& f : cada(tudo.at("materiais"))) {
		m.tintas.push_back(ler_tinta(f));
	}
	for (const Var& f : cada(tudo.at("malhas"))) {
		Forma forma;
		for (const Var& s : cada(f.at("s"))) {
			forma.partes.push_back(ler_superficie(dados, s));
		}
		m.formas.push_back(std::move(forma));
	}
	// As peças iguais vão para o mesmo grupo: mesma forma, mesma tinta, mesma sombra, e sumindo na mesma distância.
	std::map<std::tuple<int, int, bool, int>, size_t> grupos;
	auto grupo = [&](const Var& f) -> Copias& {
		const auto chave = std::make_tuple(static_cast<int>(f.at("m").i()), static_cast<int>(f.at("c").i()), f.at("s").i() != 0, static_cast<int>(f.at("ate").f()));
		const auto achado = grupos.find(chave);
		if (achado != grupos.end()) {
			return m.copias[achado->second];
		}
		grupos[chave] = m.copias.size();
		m.copias.push_back({std::get<0>(chave), std::get<1>(chave), std::get<2>(chave), f.at("ate").f() * CM, {}});
		return m.copias.back();
	};
	auto por = [&](const Var& f, const Eixos& onde) {
		if (!fora_do_esquadro(onde)) {
			grupo(f).onde.push_back(onde);
			return;
		}
		m.formas.push_back(entortar(m.formas[static_cast<size_t>(f.at("m").i())], onde));
		const Eixos reto{{1, 0, 0}, {0, 1, 0}, {0, 0, 1}, {onde.lugar[0], onde.lugar[1], onde.lugar[2]}};
		m.copias.push_back({static_cast<int>(m.formas.size()) - 1, static_cast<int>(f.at("c").i()), f.at("s").i() != 0, f.at("ate").f() * CM, {reto}});
	};
	for (const Var& f : cada(tudo.at("pecas"))) {
		por(f, para_o_unreal(medidas(f.at("t"))));
	}
	for (const Var& f : cada(tudo.at("multidoes"))) {
		const size_t p = static_cast<size_t>(f.at("p").i());
		for (size_t i = 0; i < static_cast<size_t>(f.at("n").i()); ++i) {
			Medidas t{};
			for (size_t e = 0; e < 12; ++e) {
				t[e] = ler<float>(dados, p + (i * 12 + e) * 4);
			}
			por(f, para_o_unreal(t));
		}
	}
	for (const Var& f : cada(tudo.at("corpos"))) {
		Parede p{};
		p.onde = para_o_unreal(medidas(f.at("t")));
		if (f.contem("caixa")) {  // largura, altura e fundo do Godot são y, z e x aqui
			const Var c = f.at("caixa");
			p.tipo = Parede::CAIXA;
			p.medidas[0] = c.at(2).f() * CM;
			p.medidas[1] = c.at(0).f() * CM;
			p.medidas[2] = c.at(1).f() * CM;
		} else if (f.contem("cilindro")) {
			p.tipo = Parede::CILINDRO;
			p.medidas[0] = f.at("cilindro").at(0).f() * CM;
			p.medidas[1] = f.at("cilindro").at(1).f() * CM;
		} else if (f.contem("bola")) {
			p.tipo = Parede::BOLA;
			p.medidas[0] = f.at("bola").f() * CM;
		} else {
			p.tipo = Parede::PLANO;
		}
		m.paredes.push_back(p);
	}
	for (const Var& f : cada(tudo.at("luzes"))) {
		const Eixos e = para_o_unreal(medidas(f.at("t")));
		m.lampadas.push_back({{e.lugar[0], e.lugar[1], e.lugar[2]}, f.at("alcance").f() * CM, f.at("forca").f(), cor_linear(f.at("cor"))});
	}
	for (const Var& f : cada(tudo.at("letreiros"))) {
		m.letreiros.push_back({para_o_unreal(medidas(f.at("t"))), f.at("texto").s(), cor_linear(f.at("cor")), f.at("altura").f() * CM, static_cast<bool>(f.at("vira"))});
	}
	for (const Var& nome : cada(tudo.at("pessoas").keys())) {
		const Var f = tudo.at("pessoas").at(nome);
		Corpo c;
		c.tamanho = f.at("tamanho").at(0).f();
		c.passo = f.at("passo");
		c.de_quanto = f.at("de_quanto").f();
		c.torto = f.at("torto").f();
		c.ocupado = f.at("ocupado").i() != 0;
		for (const Var& pose : cada(f.at("poses"))) {
			Giros g{};
			for (size_t i = 0; i < g.size(); ++i) g[i] = pose.at(static_cast<int64_t>(i)).f();
			c.poses.push_back(g);
		}
		for (const Var& j : cada(f.at("juntas"))) {
			c.juntas.push_back({j.at("nome").s(), static_cast<int>(j.at("pai").i()), static_cast<int>(j.get("m", -1).i()),
				static_cast<int>(j.get("c", -1).i()), medidas(j.at("t"))});
		}
		m.pessoas[nome.s()] = std::move(c);
	}
	return erros() == 0;
}

}  // namespace doutor
