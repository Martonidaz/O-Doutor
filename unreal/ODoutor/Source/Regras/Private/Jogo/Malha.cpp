// Escrito por ferramentas/gd_para_cpp.py a partir de vila/malha.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Malha.h"


namespace doutor {

// Um caderno de triângulos. Cada forma entra aqui já pintada, e no fim sai uma peça só.
// Uma peça é um pedido à placa de vídeo, tenha ela uma cor ou vinte: por isso juntar deixa o jogo leve.

Var Malha::detalhe;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Malha::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	detalhe = 1;
}

// quantas vezes mais redonda sai cada forma: 2 na versão do Unreal
// A forma pronta. Sem nenhum ponto, devolve null: a peça não existe.
Var Malha::fechar() {
	return (pontos.is_empty() ? Var(Var()) : Var(eu()));
}

void Malha::ponto(Var lugar, Var normal, Var cor) {
	pontos.append(lugar);
	normais.append(normal);
	cores.append(cor);
}

// Um elipsoide: uma bola com um raio para cada eixo. Os pontos andam em latitude (i) e longitude (j).
void Malha::bola(Var centro, Var raios, Var cor, Int lados, Int aneis, Var giro) {
	lados *= detalhe;
	aneis *= detalhe;
	Fixo base = pontos.size();
	Fixo volta = Var::lista({});
	for (Var j : cada(lados + 1)) {
		volta.append(Var::vector2(sin_(TAU_ * j / lados), cos_(TAU_ * j / lados)));
	}
	for (Var i : cada(aneis + 1)) {
		Fixo latitude = PI_ * i / aneis;
		Fixo baixo = sin_(latitude);
		Fixo alto = cos_(latitude);
		for (Var longitude : cada(volta)) {
			Fixo direcao = Var::vector3(baixo * longitude.at("x"), alto, baixo * longitude.at("y"));
			// Na superfície esticada, a normal divide pelo raio onde a posição multiplica.
			pontos.append(centro + giro * (direcao * raios));
			normais.append(giro * (direcao / raios).normalized());
			cores.append(cor);
		}
	}
	costurar(base, aneis, lados);
}

// Uma grade de pontos vira triângulos: cada quadradinho são dois.
void Malha::costurar(Int base, Int linhas, Int colunas) {
	for (Var i : cada(linhas)) {
		for (Var j : cada(colunas)) {
			Fixo a = base + i * (colunas + 1) + j;
			Fixo b = Var(a + colunas) + 1;
			// Um por um, e não numa lista: criar a lista custa mais do que guardar os seis.
			indices.append(a);
			indices.append(a + 1);
			indices.append(b);
			indices.append(a + 1);
			indices.append(b + 1);
			indices.append(b);
		}
	}
}

// Um torno de oleiro: cada anel é [altura, raio dos lados, raio da frente, quanto vai para a frente].
// Vai de "de" até "ate", em radianos, com o zero bem na frente. "tinta" dá a cor de cada quadradinho.
void Malha::torno(Var aneis, Var tinta, Int lados, Flu de, Var ate, Var centro) {
	Fixo em_cada = detalhe;  // a estampa não muda: cada quadradinho dela vira quatro
	lados *= em_cada;
	aneis = alisar(aneis, em_cada);
	Fixo direcoes = Var::lista({});
	for (Var j : cada(lados + 1)) {
		Fixo angulo = lerpf_(de, ate, Flu(j) / lados);
		direcoes.append(Var::vector2(sin_(angulo), cos_(angulo)));
	}
	// Primeiro a posição e a normal de cada ponto da grade; depois os quadradinhos, cada um com a sua cor.
	Fixo lugares = Var::lista({});
	Fixo setas = Var::lista({});
	Fixo ultimo = aneis.size() - 1;
	for (Var i : cada(aneis.size())) {
		Var anel = aneis.at(i);
		Var antes = aneis.at(maxi_(i - 1, 0));
		Var depois = aneis.at(mini_(i + 1, ultimo));
		Flu largo = anel.at(1);
		Flu fundo = anel.at(2);
		Fixo eixo = centro + Var::vector3(0, anel.at(0), anel.at(3));
		// A inclinação da parede: se ela abre para baixo, a normal aponta um pouco para cima.
		Flu sobe = (is_equal_approx_(antes.at(0), depois.at(0)) ? Var(0.0) : Var((depois.at(1) - antes.at(1)) / (antes.at(0) - depois.at(0))));
		for (Var direcao : cada(direcoes)) {
			lugares.append(eixo + Var::vector3(direcao.at("x") * largo, 0, direcao.at("y") * fundo));
			setas.append(Var::vector3(direcao.at("x") * fundo, sobe * fundo, direcao.at("y") * largo).normalized());
		}
	}
	for (Var i : cada(ultimo)) {
		for (Var j : cada(lados)) {
			Var cor = tinta.call(i / em_cada, j / em_cada);
			Fixo base = pontos.size();
			Fixo a = i * (lados + 1) + j;
			Fixo b = Var(a + lados) + 1;
			pontos.append_array(Var::lista({lugares.at(a), lugares.at(a + 1), lugares.at(b), lugares.at(b + 1)}));
			normais.append_array(Var::lista({setas.at(a), setas.at(a + 1), setas.at(b), setas.at(b + 1)}));
			cores.append_array(Var::lista({cor, cor, cor, cor}));
			indices.append_array(Var::lista({base, base + 1, base + 2, base + 1, base + 3, base + 2}));
		}
	}
}

// Põe anéis entre os anéis, por uma curva que passa por todos eles. Onde há quina de propósito, a curva a respeita.
Var Malha::alisar(Var aneis, Int vezes) {
	if (vezes == 1 || aneis.size() < 3) {
		if (vezes > 1) {
			return range_(vezes + 1).map(funcao([=](Int i) -> Var { return range_(4).map(funcao([=](Int n) -> Var { return lerpf_(aneis.at(0).at(n), aneis.at(1).at(n), Flu(i) / vezes); })); }));
		}
		return aneis;
	}
	Fixo novos = Var::lista({});
	for (Var i : cada(aneis.size() - 1)) {
		for (Var passo : cada(vezes)) {
			Fixo t = Flu(passo) / vezes;
			Fixo novo_ = Var::lista({});
			for (Var n : cada(4)) {
				Flu de = aneis.at(i).at(n);
				Flu ate = aneis.at(i + 1).at(n);
				Flu antes = aneis.at(maxi_(i - 1, 0)).at(n);
				Flu depois = aneis.at(mini_(i + 2, aneis.size() - 1)).at(n);
				novo_.append((n ? Var(clampf_(cubic_interpolate_(de, ate, antes, depois, t), minf_(de, ate), maxf_(de, ate))) : Var(lerpf_(de, ate, t))));
			}
			novos.append(novo_);
		}
	}
	novos.append(aneis.at(-1));
	return novos;
}

// Um cano entre dois pontos, com as pontas fechadas.
void Malha::cano(Var de, Var ate, Flu raio_de, Flu raio_ate, Var cor, Int lados) {
	lados *= detalhe;
	Fixo eixo = (ate - de).normalized();
	Fixo lado = eixo.cross((absf_(eixo.at("x")) < 0.9 ? Var(Vector3::RIGHT_) : Var(Vector3::UP_))).normalized();
	Fixo outro = lado.cross(eixo);
	Fixo base = pontos.size();
	for (Var ponta : cada(2)) {
		for (Var j : cada(lados + 1)) {
			Fixo volta = lado * cos_(TAU_ * j / lados) + outro * sin_(TAU_ * j / lados);
			ponto((ponta == 0 ? Var(de) : Var(ate)) + volta * (ponta == 0 ? Var(raio_de) : Var(raio_ate)), volta, cor);
		}
	}
	costurar(base, 1, lados);
	for (Var ponta : cada(2)) {
		Fixo tampa = pontos.size();
		Fixo para_fora = (ponta == 0 ? Var(-eixo) : Var(eixo));
		for (Var j : cada(lados)) {
			Fixo volta = lado * cos_(TAU_ * j / lados) + outro * sin_(TAU_ * j / lados);
			ponto((ponta == 0 ? Var(de) : Var(ate)) + volta * (ponta == 0 ? Var(raio_de) : Var(raio_ate)), para_fora, cor);
		}
		for (Var j : cada(lados - 2)) {
			indices.append_array((ponta == 0 ? Var(Var::lista({tampa, Var(tampa + j) + 2, Var(tampa + j) + 1})) : Var(Var::lista({tampa, Var(tampa + j) + 1, Var(tampa + j) + 2}))));
		}
	}
}

// A aba virada para cima na frente: alta no meio e sumindo para os lados. Tem frente e verso.
void Malha::meia_lua(Flu raio_embaixo, Flu raio_em_cima, Flu altura, Var cor) {
	for (Flu face : cada(Var::lista({1.0, -1.0}))) {
		Fixo base = pontos.size();
		for (Var i : cada(2)) {
			for (Var j : cada(15)) {
				Fixo angulo = lerpf_(-1.45, 1.45, j / 14.0);
				Fixo raio = (i == 0 ? Var(raio_em_cima) : Var(raio_embaixo));
				Fixo sobe = (i == 0 ? Var(altura * cos_(Var(angulo * PI_) / 2.9)) : Var(0.0));
				ponto(Var::vector3(sin_(angulo) * raio, sobe, cos_(angulo) * lerpf_(raio_embaixo, raio, 0.6)), Var::vector3(sin_(angulo), -0.3, cos_(angulo)).normalized() * face, (face > 0 ? Var(cor) : Var(cor.darkened(0.12))));
			}
		}
		for (Var j : cada(14)) {
			Fixo a = base + j;
			Fixo b = a + 15;
			indices.append_array((face > 0 ? Var(Var::lista({a, a + 1, b, a + 1, b + 1, b})) : Var(Var::lista({a, b, a + 1, a + 1, b, b + 1}))));
		}
	}
}

void Malha::caixa(Var centro, Var tamanho, Var cor, Var giro) {
	Fixo meio = tamanho / 2;
	for (Var eixo : cada(3)) {
		for (Flu sentido : cada(Var::lista({-1.0, 1.0}))) {
			Fixo normal = Vector3::ZERO_;
			normal[eixo] = sentido;
			Fixo u = Vector3::ZERO_;
			u[Var(eixo + 1) % 3] = 1.0;
			Fixo v = normal.cross(u);
			Fixo base = pontos.size();
			for (Var canto : cada(Var::lista({Var::vector2(-1, -1), Var::vector2(1, -1), Var::vector2(1, 1), Var::vector2(-1, 1)}))) {
				ponto(centro + giro * ((normal + u * canto.at("x") + v * canto.at("y")) * meio), giro * normal, cor);
			}
			indices.append_array(Var::lista({base, base + 2, base + 1, base, base + 3, base + 2}));
		}
	}
}

static const Classe::Registro registro_Malha("malha", {
	{"alisar", [](const Args& a) -> Var { return Var(Malha::alisar(a[0], a[1])); }},
	{"new", [](const Args&) -> Var { return novo<Malha>(); }},
}, &Malha::preparar);

Malha::Malha() {
	preparar();
}

static const Campos<Malha>& campos_Malha() {
	static const Campos<Malha> tabela = {
		{"pontos", campo<&Malha::pontos>()},
		{"normais", campo<&Malha::normais>()},
		{"cores", campo<&Malha::cores>()},
		{"indices", campo<&Malha::indices>()},
	};
	return tabela;
}

static const Metodos<Malha>& metodos_Malha() {
	static const Metodos<Malha> tabela = {
		{"fechar", [](Malha& e, const Args& a) -> Var { return Var(e.fechar()); }},
		{"ponto", [](Malha& e, const Args& a) -> Var { return (e.ponto(a[0], a[1], a[2]), Var()); }},
		{"bola", [](Malha& e, const Args& a) -> Var { return a.size() <= 3 ? (e.bola(a[0], a[1], a[2]), Var()) : a.size() <= 4 ? (e.bola(a[0], a[1], a[2], a[3]), Var()) : a.size() <= 5 ? (e.bola(a[0], a[1], a[2], a[3], a[4]), Var()) : (e.bola(a[0], a[1], a[2], a[3], a[4], a[5]), Var()); }},
		{"costurar", [](Malha& e, const Args& a) -> Var { return (e.costurar(a[0], a[1], a[2]), Var()); }},
		{"torno", [](Malha& e, const Args& a) -> Var { return a.size() <= 2 ? (e.torno(a[0], a[1]), Var()) : a.size() <= 3 ? (e.torno(a[0], a[1], a[2]), Var()) : a.size() <= 4 ? (e.torno(a[0], a[1], a[2], a[3]), Var()) : a.size() <= 5 ? (e.torno(a[0], a[1], a[2], a[3], a[4]), Var()) : (e.torno(a[0], a[1], a[2], a[3], a[4], a[5]), Var()); }},
		{"alisar", [](Malha& e, const Args& a) -> Var { return Var(e.alisar(a[0], a[1])); }},
		{"cano", [](Malha& e, const Args& a) -> Var { return a.size() <= 5 ? (e.cano(a[0], a[1], a[2], a[3], a[4]), Var()) : (e.cano(a[0], a[1], a[2], a[3], a[4], a[5]), Var()); }},
		{"meia_lua", [](Malha& e, const Args& a) -> Var { return (e.meia_lua(a[0], a[1], a[2], a[3]), Var()); }},
		{"caixa", [](Malha& e, const Args& a) -> Var { return a.size() <= 3 ? (e.caixa(a[0], a[1], a[2]), Var()) : (e.caixa(a[0], a[1], a[2], a[3]), Var()); }},
	};
	return tabela;
}

Var Malha::le(const Var& nome) const { return ler_campo(campos_Malha(), *this, nome); }
void Malha::por(const Var& nome, const Var& valor) { por_campo(campos_Malha(), *this, nome, valor); }
Var Malha::chama(const std::string& nome, const Args& a) { return chamar_metodo(metodos_Malha(), *this, nome, a); }
bool Malha::tem(const std::string& nome) const { return campos_Malha().count(nome) > 0; }
bool Malha::tem_metodo(const std::string& nome) const { return metodos_Malha().count(nome) > 0; }

}  // namespace doutor
