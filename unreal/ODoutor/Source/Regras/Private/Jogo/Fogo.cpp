// Escrito por ferramentas/gd_para_cpp.py a partir de regras/fogo.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Fogo.h"

#include "Jogo/Borboleta.h"
#include "Jogo/Sentimentos.h"
#include "Jogo/Vida.h"

namespace doutor {

// O fogo e as pessoas: quem consegue sair, quanto o doutor aguenta, por que pegou fogo e o que cada um diz depois.
// Só contas e textos. Quem corre, grita e carrega está em vila/socorro.gd, e as frases em textos/incendio.json.
// 
// Uma pessoa é um id: "Rita" para quem tem casa, e "loja:bodega" para quem tem balcão.

Var Fogo::ARQUIVO;
// --- Quem está dentro
// Quantos segundos, em média, a pessoa leva para perceber o fogo e correr. Quem dorme demora mais.
Var Fogo::PERCEBE;
Var Fogo::COM_CACHACA;
Var Fogo::PASSAGEM;
// de estrago: daqui em diante a fumaça fecha a porta
Var Fogo::ROUPA_PEGA;
// quem sai depois disto sai com a roupa queimando
Var Fogo::VIZINHO_ENTRA;
// quando alguém arromba a porta por quem a história não pode perder
Var Fogo::MORRE;
// o telhado cai. É o mesmo número de Borboleta.PERDEU_TUDO
// --- O doutor
Var Fogo::RESPIRA;
// segundos de ar, com o fogo no máximo
Var Fogo::FUMACA_TIRA;
// de vida por segundo, sem ar
Var Fogo::CHAMA_TIRA;
// de vida por segundo, com a roupa queimando: a vida cheia dura 20 segundos
Var Fogo::ENCOSTA;
// metros da parede que queima
Var Fogo::ESQUENTA;
// por segundo, encostado: em 1 a roupa pega fogo
Var Fogo::ESFRIA;
Var Fogo::ROLAR;
// quanto cada rolada no chão apaga
Var Fogo::PESO;
// da velocidade, com uma pessoa nas costas
Var Fogo::TELHADO;
// de vida, se ele cai com o doutor embaixo
// --- Depois
Var Fogo::LEMBRAM;
// dias em que ainda se fala do incêndio
Var Fogo::QUEM_VE;
// metros
Var Fogo::tudo;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Fogo::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ARQUIVO = "res://textos/incendio.json"_t;
	PERCEBE = Var::dicio({{"manha", 12.0}, {"tarde", 12.0}, {"noite", 20.0}, {"madrugada", 45.0}});
	COM_CACHACA = 1.6;
	PASSAGEM = 0.15;
	ROUPA_PEGA = 0.06;
	VIZINHO_ENTRA = 0.45;
	MORRE = 0.6;
	RESPIRA = 26.0;
	FUMACA_TIRA = 9.0;
	CHAMA_TIRA = 5.0;
	ENCOSTA = 0.55;
	ESQUENTA = 0.8;
	ESFRIA = 0.5;
	ROLAR = 0.4;
	PESO = 0.62;
	TELHADO = 35;
	LEMBRAM = 30;
	QUEM_VE = 22.0;
	tudo = Var::dicio({});
}

Var Fogo::ler() {
	if (tudo.is_empty()) {
		tudo = JSON::parse_string(FileAccess::get_file_as_string(ARQUIVO));
	}
	return tudo;
}

// --- Quem está dentro --------------------------------------------------------
// Quantos segundos esta pessoa vai levar. "sorte" vai de 0 a 1.
// Esperas assim, em que cada segundo tem a mesma chance de ser o segundo, seguem a curva exponencial.
Flu Fogo::demora(Tex periodo, Flu sorte, Bol bebe) {
	return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, -media(periodo, bebe), log_(maxf_(1.0 - sorte, 0.0001))}.valor();
}

Flu Fogo::media(Tex periodo, Bol bebe) {
	return PERCEBE.at(periodo) * (bebe ? Var(COM_CACHACA) : Var(1.0));
}

// A chance de ainda estar lá dentro quando a fumaça fecha a porta, "segundos" depois do começo.
Flu Fogo::chance_de_ficar(Tex periodo, Flu segundos, Bol bebe) {
	return exp_(-segundos / media(periodo, bebe));
}

// A história ainda precisa destes. Alguém sempre os tira a tempo, feridos.
Bol Fogo::da_historia(Var p, Tex id) {
	if (id.begins_with("loja:"_t)) {
		return herdou(p, id);  // quem herdou o balcão já perdeu o que tinha de perder
	}
	return id == "Inacia"_t || Vida::NAO_SAEM.contem(id) || Vida::ficha(id).get("fica"_t, false) || Vida::ficha(id).has("parte"_t) || (!Vida::ler().at("gente").has(id) && !Vida::ler().at("vindos").has(id));
}

// --- Por que pegou fogo ------------------------------------------------------
// O peso de cada causa nesta casa, nesta hora e com este tempo. Só entram as que podem ter acontecido.
Var Fogo::pesos(Var enfeites, Bol bebe, Tex periodo, Tex tempo) {
	Fixo escuro = Var::lista({"noite"_t, "madrugada"_t}).contem(periodo);
	Fixo chances = Var::dicio({{"candeeiro", (escuro ? Var(5.0) : Var(0.5))}, {"fogao", (periodo == "manha"_t ? Var(4.0) : Var(2.0))}, {"gato", 1.0}});
	if (tempo == "seca"_t && !escuro) {
		chances["palha"] = 4.0;
	}
	if (enfeites.contem("santo"_t)) {
		chances["vela"] = (escuro ? Var(4.0) : Var(2.5));
	}
	if (enfeites.contem("ferro"_t)) {
		chances["forja"] = 5.0;
	}
	if (bebe || enfeites.contem("garrafas"_t)) {
		chances["cachimbo"] = 4.0;
	}
	return chances;
}

// Um sorteio em que cada causa ocupa um pedaço da régua do tamanho do seu peso. "sorte" aponta um lugar da régua.
Tex Fogo::causa(Var chances, Flu sorte) {
	Flu ponto = sorte * chances.values().reduce(funcao([=](Flu soma, Flu x) -> Var { return soma + x; }), 0.0);
	for (Tex qual : cada(chances)) {
		ponto -= chances.at(qual);
		if (ponto < 0) {
			return qual;
		}
	}
	return chances.keys().back();
}

// --- O que fica escrito ------------------------------------------------------
Var Fogo::anotar(Var p, Tex lugar, Tex porque, Var gente) {
	p.at("incendios")[lugar] = Var::dicio({{"causa", porque}, {"dia", p.at("dia")}, {"gente", gente}, {"mortos", Var::lista({})}, {"dano", 0.0}, {"salvos", Var::lista({})}});
	return p.at("incendios").at(lugar);
}

// O incêndio de que esta pessoa pode falar, ou {} se ela não perdeu nada nele. O mais novo vale.
Var Fogo::de_quem(Var p, Tex id) {
	Fixo achou = Var::dicio({});
	for (Tex lugar : cada(p.at("incendios"))) {
		Var ele = p.at("incendios").at(lugar);
		if (ele.at("gente").contem(id) && !ele.at("mortos").contem(id) && (p.at("dia") - ele.at("dia")) <= LEMBRAM && (achou.is_empty() || ele.at("dia") >= achou.at("dia"))) {
			achou = ele.merged(Var::dicio({{"lugar", lugar}}));
		}
	}
	return achou;
}

void Fogo::esquecer_os_velhos(Var p) {
	for (Tex lugar : cada(p.at("incendios").keys())) {
		if ((p.at("dia") - p.at("incendios").at(lugar).at("dia")) > LEMBRAM && !p.at("obras").has(lugar)) {
			p.at("incendios").erase(lugar);
		}
	}
}

// O fogo acabou: guarda o estrago e deixa o recado para a manhã.
void Fogo::fechar(Var p, Tex lugar, Flu dano) {
	Var ele = p.at("incendios").at(lugar);
	ele["dano"] = dano;
	if (ele.at("causa") != "viram"_t) {  // disso o doutor já sabe
		p.at("recados").append(ler().at("manha").at("causa").format(Var::dicio({{"lugar", nome_do_lugar(p, lugar, ele)}, {"causa", ler().at("causas").at(ele.at("causa")).at("aviso")}})));
	}
}

Tex Fogo::nome_do_lugar(Var p, Tex lugar, Var ele) {
	Tex dono = (lugar.begins_with("loja"_t) ? Var(""_t) : Var((!ele.at("gente").is_empty() ? Var(ele.at("gente").at(0)) : Var(""_t))));
	return Borboleta::nome_da_obra(lugar, p.at("obras").get(lugar, Var::dicio({{"quem", dono}, {"causa", "fogo"_t}})));
}

// Morreu no fogo. O velório é na manhã seguinte: hoje a vila ainda está com o balde na mão.
void Fogo::matar(Var p, Tex lugar, Tex id) {
	Var ele = p.at("incendios").at(lugar);
	Fixo nome = nome_de(p, id);
	ele.at("mortos").append(id);
	p.at("recados").append(ler().at("manha").at("morreram").format(Var::dicio({{"quem", nome}})));
	if (id.begins_with("loja:"_t)) {
		p.at("recados").append(ler().at("manha").at("herdeiro").format(Var::dicio({{"nome", loja(id).at("herdeiro")}, {"lugar", Borboleta::nome_da_obra(lugar, Var::dicio({{"causa", "fogo"_t}, {"quem", ""_t}}))}})));
		p.at("mudancas").append("herdou:"_t + id);
		return;
	}
	Vida::sair(p, id, "morreu"_t, true);
	for (Var cena : cada(p.at("povo").at("cenas"))) {
		if (cena.at("quem") == id && cena.at("tipo") == "velorio"_t) {
			cena["data"] = p.at("data") + 1;
		}
	}
	p.at("obitos").append(id);
}

// --- Quem é quem -------------------------------------------------------------
Var Fogo::loja(Tex id) {
	return ler().at("lojas").at(id.get_slice(":"_t, 1));
}

Bol Fogo::herdou(Var p, Tex id) {
	return p.at("mudancas").contem("herdou:"_t + id);
}

Tex Fogo::nome_de(Var p, Tex id) {
	if (id.begins_with("loja:"_t)) {
		return (herdou(p, id) ? Var(loja(id).at("herdeiro")) : Var(loja(id).at("dono")));
	}
	return (id == "Inacia"_t ? Var("Inácia"_t) : Var(Borboleta::nome_de(id)));
}

// "triste", "resiliente", "otimista" ou "pessimista". Quem não está na lista tem o do seu nome, e sempre o mesmo.
Tex Fogo::jeito(Tex id) {
	if (id.begins_with("loja:"_t)) {
		return loja(id).at("jeito");
	}
	return ler().at("quem").get(id, ler().at("jeitos").keys().at(Sentimentos::costume(id, 4)));
}

Tex Fogo::costume(Tex id, Var lista) {
	return lista.at(Sentimentos::costume(id, lista.size()));
}

// "logo" no dia e no seguinte, "obra" enquanto se levanta a parede, "erguida" depois. O luto passa na frente de tudo.
Tex Fogo::fase(Var p, Tex id, Var ele) {
	if (!ele.at("mortos").is_empty()) {
		return "luto"_t;
	}
	if (Var(p.at("dia") - ele.at("dia")) <= 1) {
		return "logo"_t;
	}
	return (p.at("obras").has(ele.at("lugar")) ? Var("obra"_t) : Var("erguida"_t));
}

// O que a pessoa diz quando o doutor pergunta: primeiro a causa, depois o que ela fez com aquilo por dentro.
Var Fogo::depoimento(Var p, Tex id) {
	Fixo ele = de_quem(p, id);
	if (ele.is_empty()) {
		return Var::lista({});
	}
	return Var::lista({costume(id, ler().at("causas").at(ele.at("causa")).at("falas")), costume(id, ler().at("jeitos").at(jeito(id)).at(fase(p, id, ele)))});
}

// --- O doutor ----------------------------------------------------------------
// Quanto ar resta depois de "delta" segundos. O fogo mais forte come mais ar.
Flu Fogo::respirar(Flu ar, Flu forca, Flu delta) {
	return clampf_(ar - (0.35 + 0.65 * forca) * delta / RESPIRA, 0.0, 1.0);
}

// A distância de um ponto até uma caixa no chão, medida de fora. Dentro dela, é zero.
Flu Fogo::distancia_da_parede(Var ponto, Var tamanho) {
	return Var::vector2(maxf_(absf_(ponto.at("x")) - tamanho.at("x") / 2, 0.0), maxf_(absf_(ponto.at("z")) - tamanho.at("z") / 2, 0.0)).length();
}

// Pôs fogo e foi visto: a suspeita, a raiva e, se alguém morreu, a jura.
void Fogo::acusar(Var p, Tex lugar) {
	Var ele = p.at("incendios").at(lugar);
	p.chama("levantar_suspeita", {35, "destruicao"_t});
	p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", -10 - 15 * ele.at("mortos").size()}, {"fama", -5}})});
	for (Tex id : cada(ele.at("gente"))) {
		if (id.begins_with("loja:"_t) || ele.at("mortos").contem(id)) {
			continue;
		}
		p.chama("aproximar", {id, -50});
		if (!ele.at("mortos").is_empty()) {
			p.chama("jurar", {id, "fogo"_t});
		}
	}
	p.at("recados").append(ler().at("manha").at("acusou").format(Var::dicio({{"lugar", nome_do_lugar(p, lugar, ele)}})));
}

// O doutor confessou na cara de quem perdeu. Dói menos na honra do que na amizade.
void Fogo::confessar(Var p, Tex id) {
	p.at("incendios").at(de_quem(p, id).at("lugar"))["causa"] = "viram"_t;
	p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 6}, {"fama", -4}})});
	p.chama("levantar_suspeita", {15, "destruicao"_t});
	if (!id.begins_with("loja:"_t)) {
		p.chama("aproximar", {id, -35});
	}
}

void Fogo::consolar(Var p, Tex id) {
	p.at("feito_hoje").append("consolou:"_t + id);
	p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 2}, {"fama", 0}})});
	if (!id.begins_with("loja:"_t)) {
		p.chama("aproximar", {id, 8});
	}
	Tex lugar = de_quem(p, id).at("lugar");
	if (p.at("obras").has(lugar) && p.at("acaso").chama("randf", {}) < 0.4) {
		Borboleta::recomecar(p, lugar);
	}
}

void Fogo::salvou(Var p, Tex lugar, Tex id) {
	p.at("incendios").at(lugar).at("salvos").append(id);
	p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 10}, {"fama", 8}})});
	p.chama("praticar", {"vigor"_t, p.at("PONTOS_POR_USO")});
	if (!id.begins_with("loja:"_t)) {
		p.chama("aproximar", {id, 45});
	}
	p.chama("anotar", {"salvou_do_fogo"_t, id});
}

static const Classe::Registro registro_Fogo("fogo", {
	{"ler", [](const Args& a) -> Var { return Var(Fogo::ler()); }},
	{"demora", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Fogo::demora(a[0], a[1])) : Var(Fogo::demora(a[0], a[1], a[2])); }},
	{"media", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Fogo::media(a[0])) : Var(Fogo::media(a[0], a[1])); }},
	{"chance_de_ficar", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Fogo::chance_de_ficar(a[0], a[1])) : Var(Fogo::chance_de_ficar(a[0], a[1], a[2])); }},
	{"da_historia", [](const Args& a) -> Var { return Var(Fogo::da_historia(a[0], a[1])); }},
	{"pesos", [](const Args& a) -> Var { return Var(Fogo::pesos(a[0], a[1], a[2], a[3])); }},
	{"causa", [](const Args& a) -> Var { return Var(Fogo::causa(a[0], a[1])); }},
	{"anotar", [](const Args& a) -> Var { return Var(Fogo::anotar(a[0], a[1], a[2], a[3])); }},
	{"de_quem", [](const Args& a) -> Var { return Var(Fogo::de_quem(a[0], a[1])); }},
	{"esquecer_os_velhos", [](const Args& a) -> Var { return (Fogo::esquecer_os_velhos(a[0]), Var()); }},
	{"fechar", [](const Args& a) -> Var { return (Fogo::fechar(a[0], a[1], a[2]), Var()); }},
	{"nome_do_lugar", [](const Args& a) -> Var { return Var(Fogo::nome_do_lugar(a[0], a[1], a[2])); }},
	{"matar", [](const Args& a) -> Var { return (Fogo::matar(a[0], a[1], a[2]), Var()); }},
	{"loja", [](const Args& a) -> Var { return Var(Fogo::loja(a[0])); }},
	{"herdou", [](const Args& a) -> Var { return Var(Fogo::herdou(a[0], a[1])); }},
	{"nome_de", [](const Args& a) -> Var { return Var(Fogo::nome_de(a[0], a[1])); }},
	{"jeito", [](const Args& a) -> Var { return Var(Fogo::jeito(a[0])); }},
	{"costume", [](const Args& a) -> Var { return Var(Fogo::costume(a[0], a[1])); }},
	{"fase", [](const Args& a) -> Var { return Var(Fogo::fase(a[0], a[1], a[2])); }},
	{"depoimento", [](const Args& a) -> Var { return Var(Fogo::depoimento(a[0], a[1])); }},
	{"respirar", [](const Args& a) -> Var { return Var(Fogo::respirar(a[0], a[1], a[2])); }},
	{"distancia_da_parede", [](const Args& a) -> Var { return Var(Fogo::distancia_da_parede(a[0], a[1])); }},
	{"acusar", [](const Args& a) -> Var { return (Fogo::acusar(a[0], a[1]), Var()); }},
	{"confessar", [](const Args& a) -> Var { return (Fogo::confessar(a[0], a[1]), Var()); }},
	{"consolar", [](const Args& a) -> Var { return (Fogo::consolar(a[0], a[1]), Var()); }},
	{"salvou", [](const Args& a) -> Var { return (Fogo::salvou(a[0], a[1], a[2]), Var()); }},
}, &Fogo::preparar);

}  // namespace doutor
