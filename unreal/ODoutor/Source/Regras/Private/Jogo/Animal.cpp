// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/animal.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Animal.h"

#include "Jogo/Habilidades.h"
#include "Jogo/Movimento.h"

namespace doutor {

// Um bicho da rua ou do terreiro: passeia, foge de quem chega perto e segue o dono. As contas são as de vila/bicho.gd.
// As feras, a mordida e a briga vêm com a etapa das lutas. Até lá elas passeiam longe da vila, e não atacam.

// recorta vila/bicho.gd: JEITOS PASSOS
Var Animal::ALTO;
// metros que a asa-branca sobe quando foge
Var Animal::PERTO_DO_DONO;
Var Animal::SUSTO;
// o gato só foge de quem chega mais rápido que isto
// o meio da cidade onde ele mora
// se for maior que zero, ele não se afasta do centro mais que isto
// segundos até decidir de novo
// de 0 (no chão) a 1 (lá em cima)
// larga a rua dele e vai aonde você for
// Para o lado oposto, com um desvio sorteado.
// minf: nunca passa do ponto
// O urubu não bate asa: sobe na coluna de ar quente e gira nela. Onze segundos por volta.
// --- O corpo ------------------------------------------------------------------
// Quanto cada junta gira agora: [x, y, z] em radianos. A quarta medida, quando existe, é quanto ela sobe, em metros.
// Patas em diagonal andam juntas: 0 com 3, 1 com 2.
// Parado, o calango balança a cabeça para cima e para baixo.
// Parada, ela bica o chão. Assustada, a asa-branca sobe e a galinha só bate as asas.
// Velocidades em metros por segundo. "medo" é a distância que faz fugir.
Var Animal::JEITOS;
Var Animal::PASSOS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Animal::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ALTO = 5.0;
	PERTO_DO_DONO = 1.7;
	SUSTO = 4.0;
	JEITOS = Var::dicio({
		{"calango", Var::dicio({{"andar", 2.6}, {"correr", 6.5}, {"medo", 2.4}, {"passeio", 1.6}, {"pausa", 3.5}})},
		{"cachorro", Var::dicio({{"andar", 1.3}, {"correr", 4.6}, {"medo", 0.0}, {"passeio", 6.0}, {"pausa", 4.0}})},
		{"gato", Var::dicio({{"andar", 0.9}, {"correr", 5.5}, {"medo", 2.0}, {"passeio", 4.0}, {"pausa", 7.0}})},
		{"galinha", Var::dicio({{"andar", 0.7}, {"correr", 3.6}, {"medo", 1.5}, {"passeio", 2.5}, {"pausa", 2.5}})},
		{"cabra", Var::dicio({{"andar", 0.8}, {"correr", 4.0}, {"medo", 0.0}, {"passeio", 3.0}, {"pausa", 6.0}})},
		{"jumento", Var::dicio({{"andar", 0.7}, {"correr", 3.0}, {"medo", 0.0}, {"passeio", 3.0}, {"pausa", 12.0}})},
		{"caititu", Var::dicio({{"andar", 1.1}, {"correr", 6.0}, {"medo", 6.0}, {"passeio", 5.0}, {"pausa", 4.0}})},
		{"asa_branca", Var::dicio({{"andar", 0.4}, {"correr", 7.0}, {"medo", 6.0}, {"passeio", 1.5}, {"pausa", 3.0}})},
		{"urubu", Var::dicio({{"andar", 4.0}, {"correr", 4.0}, {"medo", 0.0}, {"passeio", 0.0}, {"pausa", 1.0}})},
		{"bode", Var::dicio({{"andar", 0.9}, {"correr", 4.5}, {"medo", 0.0}, {"passeio", 4.0}, {"pausa", 5.0}})},
		{"ovelha", Var::dicio({{"andar", 0.7}, {"correr", 4.0}, {"medo", 1.6}, {"passeio", 3.0}, {"pausa", 7.0}})},
		{"porco", Var::dicio({{"andar", 0.7}, {"correr", 4.2}, {"medo", 0.0}, {"passeio", 3.0}, {"pausa", 6.0}})},
		{"onca", Var::dicio({{"andar", 1.2}, {"correr", 5.4}, {"medo", 0.0}, {"passeio", 6.0}, {"pausa", 8.0}})},
		{"cobra", Var::dicio({{"andar", 0.4}, {"correr", 2.6}, {"medo", 0.0}, {"passeio", 1.5}, {"pausa", 12.0}})},
		{"raposa", Var::dicio({{"andar", 1.4}, {"correr", 6.5}, {"medo", 7.0}, {"passeio", 6.0}, {"pausa", 4.0}})},
		{"tatu", Var::dicio({{"andar", 0.6}, {"correr", 4.0}, {"medo", 4.0}, {"passeio", 3.0}, {"pausa", 4.0}})},
		{"pintada", Var::dicio({{"andar", 1.2}, {"correr", 5.8}, {"medo", 0.0}, {"passeio", 6.0}, {"pausa", 8.0}})},
		{"jacare", Var::dicio({{"andar", 0.5}, {"correr", 4.0}, {"medo", 0.0}, {"passeio", 1.5}, {"pausa", 14.0}})},
		{"teiu", Var::dicio({{"andar", 0.9}, {"correr", 5.0}, {"medo", 0.0}, {"passeio", 3.0}, {"pausa", 5.0}})},
		{"veado", Var::dicio({{"andar", 1.2}, {"correr", 8.5}, {"medo", 10.0}, {"passeio", 6.0}, {"pausa", 5.0}})}
	});
	PASSOS = Var::dicio({
		{"calango", 26.0},
		{"cachorro", 8.0},
		{"gato", 13.0},
		{"galinha", 16.0},
		{"jumento", 3.5},
		{"cabra", 9.0},
		{"caititu", 12.0},
		{"asa_branca", 18.0},
		{"urubu", 0.0},
		{"bode", 6.5},
		{"ovelha", 8.0},
		{"porco", 11.0},
		{"onca", 5.0},
		{"cobra", 9.0},
		{"raposa", 10.0},
		{"tatu", 16.0},
		{"veado", 4.5},
		{"pintada", 4.6},
		{"jacare", 7.0},
		{"teiu", 12.0}
	});
}

void Animal::passar(Flu segundos, Var doutor, Flu pressa) {
	tempo += segundos;
	if (tipo == "urubu"_t) {
		planar();
		return;
	}
	falta -= segundos;
	contente -= segundos;
	decidir(doutor, pressa);
	mover(segundos, doutor);
	fase += velocidade * segundos * PASSOS.at(tipo);
	if (tipo == "asa_branca"_t) {
		Fixo foge = estado == "fugindo"_t;
		voo = move_toward_(voo, (foge ? Var(1.0) : Var(0.0)), segundos * (foge ? Var(0.8) : Var(0.25)));
	}
}

Bol Animal::amigo() {
	return do_jogo("Partida").at("amigos").contem(nome);
}

Var Animal::na_rua(Var ponto) {
	if (tipo == "cachorro"_t && amigo()) {
		return ponto;
	}
	if (cercado > 0.0) {
		return centro + (ponto - centro).limit_length(cercado);
	}
	return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, centro, Movimento::dentro_da_rua(ponto - centro)}.valor();
}

void Animal::decidir(Var doutor, Flu pressa) {
	if (estado == "carinho"_t && falta > 0) {
		return;
	}
	Var jeito = JEITOS.at(tipo);
	Fixo ate_ele = doutor - onde;
	ate_ele["y"] = 0;
	Fixo longe = ate_ele.length();
	if (longe < EmOrdem{[&](const Var& o1, const Var& o2) { return Habilidades::distancia_do_medo(o1, o2); }, jeito.at("medo"), do_jogo("Partida").chama("nivel", {"animais"_t})}.valor() && (tipo != "gato"_t || pressa > SUSTO)) {
		if (estado != "fugindo"_t || falta <= 0) {
			fugir(0.8, ate_ele, 5.0);
		}
	} else if (tipo == "cachorro"_t && amigo() && longe < 25.0) {
		estado = (longe > PERTO_DO_DONO ? Var("seguindo"_t) : Var("parado"_t));
		destino = na_rua(doutor);
		falta = 1.0;
	} else if (falta <= 0) {
		if (estado == "parado"_t) {
			estado = "andando"_t;
			Var passeio = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, EmOrdem{[&](const Var& o1, const Var& o3) { return Var::vector3(o1, 0, o3); }, dado.chama("randf_range", {-1, 1}), dado.chama("randf_range", {-1, 1})}.valor(), jeito.at("passeio")}.valor();
			destino = na_rua(onde + passeio);
			falta = 6.0;
		} else {
			estado = "parado"_t;
			falta = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, dado.chama("randf_range", {0.4, 1.0}), jeito.at("pausa")}.valor();
		}
	}
}

void Animal::fugir(Flu segundos, Var de_quem, Flu metros) {
	estado = "fugindo"_t;
	falta = segundos;
	destino = na_rua(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, onde, EmOrdem{[&](const Var& o1, const Var& o2) { return de_quem.normalized().rotated(o1, o2); }, Vector3::UP_, dado.chama("randf_range", {-0.7, 0.7})}.valor() * metros}.valor());
}

void Animal::receber_carinho() {
	estado = "carinho"_t;
	falta = 4.0;
	contente = 8.0;
}

void Animal::mover(Flu segundos, Var doutor) {
	Var jeito = JEITOS.at(tipo);
	Fixo caminho = destino - onde;
	caminho["y"] = 0;
	Fixo longe = caminho.length();
	Fixo quer = 0.0;
	if (estado == "fugindo"_t || (estado == "seguindo"_t && longe > 4.0)) {
		quer = jeito.at("correr");
	} else if (estado == "andando"_t || estado == "seguindo"_t) {
		quer = (longe < 2.5 ? Var(jeito.at("andar")) : Var(jeito.at("andar") * 2.0));
	}
	if (longe < 0.1) {
		quer = 0.0;
		if (estado == "andando"_t) {
			falta = 0.0;
		}
	}
	velocidade = move_toward_(velocidade, quer, 14.0 * segundos);
	if (velocidade > 0.01 && longe > 0.02) {
		onde = na_rua(onde + caminho.normalized() * minf_(velocidade * segundos, longe));
		rumo = lerp_angle_(rumo, Movimento::giro_para(caminho), Movimento::suavizar(10.0, segundos));
	} else if (estado == "carinho"_t) {
		rumo = lerp_angle_(rumo, Movimento::giro_para(doutor - onde), Movimento::suavizar(6.0, segundos));
	}
}

void Animal::planar() {
	Fixo angulo = Var(tempo * TAU_) / 11.0;
	onde = centro + Var::vector3(cos_(angulo) * cercado, 13.0 + cercado * 0.4 + sin_(tempo * 0.3), sin_(angulo) * cercado);
	rumo = -angulo;
}

Bol Animal::de_asa_aberta() {
	return tipo == "urubu"_t || (Var::lista({"galinha"_t, "asa_branca"_t}).contem(tipo) && (estado == "fugindo"_t || voo > 0.05));
}

Var Animal::pose() {
	Fixo juntas = Var::dicio({});
	if (tipo == "urubu"_t) {
		return Var::dicio({{"Corpo", Var::lista({0.0, 0.0, 0.35})}});
	}
	Fixo passada = clampf_(velocidade / 2.0, 0.0, 1.0);
	for (Var i : cada((Var::lista({"galinha"_t, "asa_branca"_t}).contem(tipo) ? Var(2) : Var(4)))) {
		Fixo giro = sin_(fase) * 0.6 * (Var::lista({0, 3}).contem(i) ? Var(1.0) : Var(-1.0)) * passada;
		juntas["Pata%d"_t % i] = (tipo == "calango"_t ? Var(Var::lista({0.0, giro, 0.0})) : Var(Var::lista({giro, 0.0, 0.0})));
	}
	if (tipo == "calango"_t) {
		juntas["Rabo"] = Var::lista({0.0, sin_(fase * 0.5) * 0.5 * passada, 0.0});
		juntas["Corpo"] = Var::lista({-0.18 * maxf_(0.0, sin_(tempo * 1.3)) * (1.0 - passada) * absf_(sin_(tempo * 9.0)), 0.0, 0.0});
	} else if (tipo == "cachorro"_t) {
		juntas["Rabo"] = Var::lista({0.0, sin_(tempo * (contente > 0 ? Var(16.0) : Var(5.0))) * (contente > 0 ? Var(0.7) : Var(0.25)), 0.0});
		juntas["Cabeca"] = Var::lista({(contente > 0 ? Var(-0.25) : Var(0.05 * sin_(tempo))), 0.0, 0.0});
	} else if (Var::lista({"galinha"_t, "asa_branca"_t}).contem(tipo)) {
		juntas["Cabeca"] = Var::lista({1.5 * maxf_(0.0, sin_(tempo * 1.4)) * absf_(sin_(tempo * 7.0)) * (1.0 - passada), 0.0, 0.0});
		Fixo asa = (de_asa_aberta() ? Var(0.9 * sin_(tempo * 26.0)) : Var(0.0));
		juntas["Asa0"] = Var::lista({0.0, 0.0, asa});
		juntas["Asa1"] = Var::lista({0.0, 0.0, -asa});
		juntas["Corpo"] = Var::lista({0.0, 0.0, 0.0, ALTO * smoothstep_(0.0, 1.0, voo)});
	} else {
		juntas["Rabo"] = Var::lista({0.0, 0.0, sin_(tempo * 1.7) * 0.35});
		juntas["Cabeca"] = Var::lista({0.0, sin_(tempo * 0.6) * 0.5 * (1.0 - passada), 0.0});
	}
	return juntas;
}

static const Classe::Registro registro_Animal("animal", {
	{"new", [](const Args&) -> Var { return novo<Animal>(); }},
}, &Animal::preparar);

Animal::Animal() {
	preparar();
}

static const Campos<Animal>& campos_Animal() {
	static const Campos<Animal> tabela = {
		{"nome", campo<&Animal::nome>()},
		{"tipo", campo<&Animal::tipo>()},
		{"centro", campo<&Animal::centro>()},
		{"cercado", campo<&Animal::cercado>()},
		{"onde", campo<&Animal::onde>()},
		{"rumo", campo<&Animal::rumo>()},
		{"estado", campo<&Animal::estado>()},
		{"destino", campo<&Animal::destino>()},
		{"falta", campo<&Animal::falta>()},
		{"velocidade", campo<&Animal::velocidade>()},
		{"fase", campo<&Animal::fase>()},
		{"tempo", campo<&Animal::tempo>()},
		{"contente", campo<&Animal::contente>()},
		{"voo", campo<&Animal::voo>()},
		{"dado", campo<&Animal::dado>()},
		{"ALTO", {[](const Animal&) -> Var { return Animal::ALTO; }, nullptr}},
		{"PERTO_DO_DONO", {[](const Animal&) -> Var { return Animal::PERTO_DO_DONO; }, nullptr}},
		{"SUSTO", {[](const Animal&) -> Var { return Animal::SUSTO; }, nullptr}},
		{"JEITOS", {[](const Animal&) -> Var { return Animal::JEITOS; }, nullptr}},
		{"PASSOS", {[](const Animal&) -> Var { return Animal::PASSOS; }, nullptr}},
		{"Movimento", {[](const Animal&) -> Var { return Classe::de("movimento"); }, nullptr}},
		{"Habilidades", {[](const Animal&) -> Var { return Classe::de("habilidades"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Animal>& metodos_Animal() {
	static const Metodos<Animal> tabela = {
		{"passar", [](Animal& e, const Args& a) -> Var { return (e.passar(a[0], a[1], a[2]), Var()); }},
		{"amigo", [](Animal& e, const Args& a) -> Var { return Var(e.amigo()); }},
		{"na_rua", [](Animal& e, const Args& a) -> Var { return Var(e.na_rua(a[0])); }},
		{"decidir", [](Animal& e, const Args& a) -> Var { return (e.decidir(a[0], a[1]), Var()); }},
		{"fugir", [](Animal& e, const Args& a) -> Var { return (e.fugir(a[0], a[1], a[2]), Var()); }},
		{"receber_carinho", [](Animal& e, const Args& a) -> Var { return (e.receber_carinho(), Var()); }},
		{"mover", [](Animal& e, const Args& a) -> Var { return (e.mover(a[0], a[1]), Var()); }},
		{"planar", [](Animal& e, const Args& a) -> Var { return (e.planar(), Var()); }},
		{"de_asa_aberta", [](Animal& e, const Args& a) -> Var { return Var(e.de_asa_aberta()); }},
		{"pose", [](Animal& e, const Args& a) -> Var { return Var(e.pose()); }},
	};
	return tabela;
}

Var Animal::le(const Var& nome) const { if (!campos_Animal().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Animal(), *this, nome); }
void Animal::por(const Var& nome, const Var& valor) { if (!campos_Animal().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Animal(), *this, nome, valor); }
Var Animal::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Animal(), *this, nome, a); }
bool Animal::tem(const std::string& nome) const { return campos_Animal().count(nome) > 0 || No::tem(nome); }
bool Animal::tem_metodo(const std::string& nome) const { return metodos_Animal().count(nome) > 0; }

}  // namespace doutor
