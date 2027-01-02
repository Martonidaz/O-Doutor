#include "Motor/Mundo.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <tuple>
#include <utility>

#include "Jogo/Corpo.h"
#include "Jogo/Jeitos.h"
#include "Jogo/Malha.h"
#include "Jogo/Passada.h"
#include "Jogo/Rosto.h"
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

// Um ponto em metros do Godot, com a normal e a cor dele, entra na superfície em centímetros do Unreal.
static void por_ponto(Superficie& s, const double* lugar, const double* normal, const uint8_t* cor) {
	double u[3];
	virar(lugar, u, CM);
	s.pontos.insert(s.pontos.end(), {static_cast<float>(u[0]), static_cast<float>(u[1]), static_cast<float>(u[2])});
	virar(normal, u, 1.0);
	s.normais.insert(s.normais.end(), {static_cast<float>(u[0]), static_cast<float>(u[1]), static_cast<float>(u[2])});
	s.cores.insert(s.cores.end(), cor, cor + 4);
	// A textura é colada pelo lado para o qual o ponto olha mais: de cima, de frente ou de lado.
	const double ax = std::fabs(normal[0]), ay = std::fabs(normal[1]), az = std::fabs(normal[2]);
	s.voltas.insert(s.voltas.end(), {static_cast<float>(ax > ay && ax > az ? lugar[2] : lugar[0]), static_cast<float>(ay >= ax && ay >= az ? lugar[2] : -lugar[1])});
}

static void por_triangulo(Superficie& s, uint32_t a, uint32_t b, uint32_t c) {
	const size_t n = s.pontos.size() / 3;
	if (a >= n || b >= n || c >= n || a == b || b == c || a == c) {
		return;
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
		double g[3], normal[3];
		uint8_t cor[4];
		for (size_t e = 0; e < 3; ++e) {
			g[e] = ler<float>(dados, onde + e * 4);
			normal[e] = ler<float>(dados, onde + 12 + e * 4);
		}
		for (size_t e = 0; e < 4; ++e) {
			cor[e] = ler<uint8_t>(dados, onde + 24 + e);
		}
		por_ponto(s, g, normal, cor);
	}
	for (size_t t = 0; t + 2 < k; t += 3) {
		por_triangulo(s, ler<uint32_t>(dados, i + t * 4), ler<uint32_t>(dados, i + t * 4 + 4), ler<uint32_t>(dados, i + t * 4 + 8));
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
	t.varia = f.contem("seca");
	if (t.varia) {
		t.seca = cor_linear(f.at("seca"));
		t.verde = cor_linear(f.at("verde"));
	}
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

static std::vector<Junta> juntas(const Var& lista) {
	std::vector<Junta> todas;
	for (const Var& j : cada(lista)) {
		todas.push_back({j.at("nome").s(), static_cast<int>(j.at("pai").i()), static_cast<int>(j.get("m", -1).i()),
			static_cast<int>(j.get("c", -1).i()), medidas(j.at("t"))});
	}
	return todas;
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
	std::map<std::tuple<int, int, bool, int, std::string>, size_t> grupos;
	auto grupo = [&](const Var& f) -> Copias& {
		const auto chave = std::make_tuple(static_cast<int>(f.at("m").i()), static_cast<int>(f.at("c").i()), f.at("s").i() != 0, static_cast<int>(f.at("ate").f()), f.get("muda", "").s());
		const auto achado = grupos.find(chave);
		if (achado != grupos.end()) {
			return m.copias[achado->second];
		}
		grupos[chave] = m.copias.size();
		m.copias.push_back({std::get<0>(chave), std::get<1>(chave), std::get<2>(chave), f.at("ate").f() * CM, {}, std::get<4>(chave)});
		return m.copias.back();
	};
	auto por = [&](const Var& f, const Eixos& onde) {
		if (!fora_do_esquadro(onde)) {
			grupo(f).onde.push_back(onde);
			return;
		}
		m.formas.push_back(entortar(m.formas[static_cast<size_t>(f.at("m").i())], onde));
		const Eixos reto{{1, 0, 0}, {0, 1, 0}, {0, 0, 1}, {onde.lugar[0], onde.lugar[1], onde.lugar[2]}};
		m.copias.push_back({static_cast<int>(m.formas.size()) - 1, static_cast<int>(f.at("c").i()), f.at("s").i() != 0, f.at("ate").f() * CM, {reto}, f.get("muda", "").s()});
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
		Manequim c;
		c.tamanho = f.at("tamanho").at(0).f();
		c.passo = f.at("passo");
		c.de_quanto = f.at("de_quanto").f();
		c.torto = f.at("torto").f();
		c.ocupado = f.at("ocupado").i() != 0;
		c.postura = f.get("postura", 0.0).f();
		for (size_t i = 0; f.contem("ficha") && i + 1 < f.at("ficha").s().size(); i += 2) {
			c.ficha += static_cast<char>(std::stoi(f.at("ficha").s().substr(i, 2), nullptr, 16));
		}
		for (const Var& pose : cada(f.at("poses"))) {
			Giros g{};
			for (size_t i = 0; i < g.size(); ++i) g[i] = pose.at(static_cast<int64_t>(i)).f();
			c.poses.push_back(g);
		}
		c.juntas = juntas(f.at("juntas"));
		m.pessoas[nome.s()] = std::move(c);
	}
	for (const Var& nome : cada(tudo.at("bichos").keys())) {
		m.bichos[nome.s()] = juntas(tudo.at("bichos").at(nome));
	}
	return erros() == 0;
}

// --- Quem adoece no meio do jogo ------------------------------------------------------------------
// O corpo são já vem pronto em mundo.bin. O doente depende do que foi sorteado, e é esculpido na hora, com as mesmas contas.

// Uma Malha de vila/malha.gd, com os triângulos já nas medidas do Unreal.
static Superficie da_malha(const Var& malha) {
	Superficie s;
	const std::vector<Var>&pontos = malha.at("pontos").itens(), &normais = malha.at("normais").itens(), &cores = malha.at("cores").itens();
	for (size_t i = 0; i < pontos.size(); ++i) {
		const double g[3] = {pontos[i].eixo(0), pontos[i].eixo(1), pontos[i].eixo(2)}, n[3] = {normais[i].eixo(0), normais[i].eixo(1), normais[i].eixo(2)};
		uint8_t cor[4];
		for (int e = 0; e < 4; ++e) {
			cor[e] = static_cast<uint8_t>(std::lround(std::fmax(0.0, std::fmin(1.0, cores[i].eixo(e))) * 255.0));
		}
		por_ponto(s, g, n, cor);
	}
	const std::vector<Var>& indices = malha.at("indices").itens();
	for (size_t i = 0; i + 2 < indices.size(); i += 3) {
		por_triangulo(s, static_cast<uint32_t>(indices[i].i()), static_cast<uint32_t>(indices[i + 1].i()), static_cast<uint32_t>(indices[i + 2].i()));
	}
	return s;
}

// Os 14 giros de uma pose. "gesto" é o que vila/jeitos.gd devolve; o braço que não está nele fica com o da pose de descanso.
static Giros em_giros(const Var& gesto, const Giros& descanso) {
	Giros g = descanso;
	for (int i = 0; i < 2; ++i) {
		const Var braco = gesto.get(i, Var::lista({}));
		if (braco) {
			const double espelho = i == 0 ? 1.0 : -1.0;
			const Var ombro = braco.at(0);
			g[4 * i] = ombro.eixo(0);
			g[4 * i + 1] = ombro.eixo(1) * espelho;
			g[4 * i + 2] = ombro.eixo(2) * espelho;
			g[4 * i + 3] = braco.at(1).f();
		}
	}
	const Var cabeca = gesto.get("cabeca", Vector3::ZERO_), tronco = gesto.get("tronco", Vector3::ZERO_);
	for (int e = 0; e < 3; ++e) {
		g[8 + e] = cabeca.eixo(e);
		g[11 + e] = tronco.eixo(e);
	}
	return g;
}

Giros tique_de(const Var& medida, const std::string& qual, double vez, const Giros& descanso, bool ocupado) {
	Giros g = em_giros(Jeitos::doer(medida, Var(qual), vez), descanso);
	if (ocupado) {  // a mão da maleta ou da bengala não vai a lugar nenhum
		std::copy(descanso.begin() + 4, descanso.begin() + 8, g.begin() + 4);
	}
	return g;
}

Manequim adoecer(const Manequim& sao, const Var& quadro) {
	Var f;
	size_t i = 0;
	if (quadro.is_empty() || !desembrulhar(sao.ficha, i, f)) {
		return sao;
	}
	// Os mesmos números de unreal/exportar_mundo.gd: o doente não pode ter outro acabamento.
	Rosto::detalhe = 2;
	Malha::detalhe = 2;
	Corpo::proporcao = 0.8;
	Manequim m = sao;
	f["quadro"] = quadro;
	Corpo::so_dele(f);

	const Var formas = Corpo::fazer(f), juntas = Corpo::juntas(f);
	std::map<const Objeto*, int> feitas;  // as duas mangas são a mesma forma: uma conta só
	for (Junta& j : m.juntas) {
		const Var malha = formas.get(j.nome);
		if (j.forma >= 0 && !malha.nulo()) {
			const auto [achada, nova] = feitas.emplace(malha.objeto().get(), static_cast<int>(m.novas.size()));
			if (nova) {
				m.novas.push_back({{da_malha(malha)}});
			}
			j.nova = achada->second;
		} else if (j.nome == "BracoE" || j.nome == "BracoD") {  // quem emagrece ou incha tem o ombro noutro lugar
			j.base[9] = juntas.at("ombro").f() * (j.nome == "BracoE" ? 1.0 : -1.0);
			j.base[10] = juntas.at("caido").f();
		}
	}

	// O andar: o da doença, se ela impõe um, mas sempre com os traços da pessoa. Quem está fraco abre menos a perna.
	const Var tracos = f.at("tracos");
	m.passo = quadro.contem("andar") ? Passada::pessoal(Passada::JEITOS.at(quadro.at("andar")), tracos.at("andar")) : sao.passo.duplicate();
	m.passo["abre"] = m.passo.at("abre").f() * (1.0 - 0.35 * std::fmin(quadro.get("fraqueza", 0.0).f(), 1.0));
	m.postura = std::fmin(sao.postura + quadro.get("curva", 0.0).f(), 0.55);
	m.tremor = std::fmin(quadro.get("tremor", 0.0).f(), 1.0);
	m.tique = quadro.get("tique", "").s();
	m.tom = (f.at("de_saia") ? 1.22 : 1.0) * (1.0 - 0.12 * tracos.at("mandibula").f());

	// Onde as mãos descansam: na barriga que dói, na testa, no braço quebrado. Braço solto é lista vazia.
	m.medida = Jeitos::medidas(f);
	const Var maos = Jeitos::DOENTE.get(quadro.get("mao", ""), Jeitos::PARADO.at(tracos.at("repouso")));
	const double abertos = m.passo.get("abertos", 0.105).f();
	Giros solto{0, 0, abertos, -0.12, 0, 0, -abertos, sao.ocupado ? 0.0 : -0.12};
	Var gesto = Var::dicio({});
	for (int mao = 0; mao < (sao.ocupado ? 1 : 2); ++mao) {
		if (maos.at(mao)) {
			gesto[mao] = Jeitos::giros(maos.at(mao), m.medida);
		}
	}
	if (!m.poses.empty()) {
		m.poses[0] = em_giros(gesto, solto);
	}
	return m;
}

}  // namespace doutor
