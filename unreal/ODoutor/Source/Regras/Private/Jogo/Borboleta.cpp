// Escrito por ferramentas/gd_para_cpp.py a partir de regras/borboleta.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Borboleta.h"

#include "Jogo/Vida.h"

namespace doutor {

// O efeito borboleta: o que o doutor faz, ou deixa de fazer, volta dias depois em outro lugar.
// 
// Para anotar um acontecimento, de qualquer parte do jogo:
// Partida.anotar("curou", "Rita")             o que aconteceu e com quem
// Partida.aconteceu("curou", "Rita") > 0      já aconteceu alguma vez?
// Partida.aconteceu("pedrada", "", 3)         quantas vezes nos últimos 3 dias, com qualquer um
// Um nome novo não precisa ser cadastrado. Para ele ter consequência, basta uma linha em "ondas",
// no arquivo textos/borboleta.json. Este arquivo só tem contas: quem desenha é vila/borboleta.gd.

Var Borboleta::ARQUIVO;
Var Borboleta::LEMBRA;
// acontecimentos guardados: o mais antigo sai
Var Borboleta::NA_TEIA;
// ligações de causa e efeito que o menu mostra
Var Borboleta::CHANCE_DE_ACASO;
// de o dia trazer algo que ninguém chamou
Var Borboleta::DESCANSO;
// dias até o mesmo acaso poder voltar
Var Borboleta::SO_CHAMUSCOU;
// de dano, de 0 a 1: abaixo disso não há o que consertar
Var Borboleta::PERDEU_TUDO;
Var Borboleta::ADIA;
// noites que a doença da noiva empurra o casamento
Var Borboleta::CASAS;
// as da primeira vila, na ordem de $Casas
Var Borboleta::CASA_DO_BENTO;
// Quantos dias de trabalho leva refazer cada coisa do zero. Um copo ou um pote não entram aqui:
// alguém varre os cacos na hora, em vila/borboleta.gd.
Var Borboleta::DIAS;
Var Borboleta::POR_AJUDA;
// dia de obra que o doutor adianta com o martelo
Var Borboleta::POR_MOEDAS;
// e com uma doação
Var Borboleta::DOACAO;
// moedas
// O desfecho de uma consulta, nas palavras da crônica.
Var Borboleta::DESFECHOS;
Var Borboleta::tudo;
// --- A crônica ---------------------------------------------------------------
// "vezes" é quantas vezes precisa ter acontecido. Uma onda só passa uma vez por pessoa, a não ser que tenha "sempre".
// As que contam vezes são da vila inteira. As outras são de cada pessoa.
// --- A noite -----------------------------------------------------------------
// Primeiro o que ficou sem resposta, depois as ondas que chegaram, as obras e o acaso de amanhã.
// A onda chega à praia: muda o que tem de mudar e vira notícia.
// era de uma versão antiga do jogo
// A onda conta o que alguém fez, e esse alguém já morreu ou foi embora. A do sino é a única que é de quem morreu.
// O dia do casamento quem marca é regras/vida.gd. Aqui a notícia espera por ele, ou o empurra para a frente.
// Devolve true se a onda não quebra hoje.
// Tudo o que uma onda ou uma resposta pode mudar.
// "casa": "ele" é a casa de quem a onda conta. Senão, vem o lugar e o dono.
// uma onda pode levantar outra
// --- Quem é quem -------------------------------------------------------------
Var Borboleta::nomes;
Var Borboleta::casas;
// de quem é cada casa da primeira vila, pelo número
// A mesma conta de vila/moradas.gd: as casas que sobram são dos vizinhos, na ordem.
// A casa de cada morador, como "casa:8". O número é o mesmo de textos/moradas.json. Vazio se não é da primeira vila.
// Com a partida, é a de agora: quem casou mora na do outro, e quem chegou depois também tem a sua.
// De quem é a casa hoje, ou "" se está vazia.
// --- Estragos e obras --------------------------------------------------------
// "feito" vai de 0 a "total", em dias de trabalho. "vai" é falso quando ninguém tem ânimo de recomeçar.
// "dano" vai de 0 a 1. Uma casa meio queimada é uma obra que já começa pela metade.
// a casa vazia não era de ninguém
// Quem tem com quem contar recomeça. De 25% a 95%.
// Quantos dias de obra cabem num dia.
// barro molhado não seca
// O doutor ajuda com as mãos, uma vez por dia em cada obra, ou com dinheiro.
// o último prego é do dono, à noite
// --- Pedra na casa dos outros ------------------------------------------------
// O que acontece quando uma pedra bate na parede de alguém. Depende de quem mora ali, da hora e de vocês dois.
// "quem" traz: em_casa, briga (se é de brigar), santo (se é de rezar), jeito (simpatia), intimidade e pedradas (hoje, com esta).
// O preço de cada resposta.
Var Borboleta::CUSTO_DA_PEDRA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Borboleta::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ARQUIVO = "res://textos/borboleta.json"_t;
	LEMBRA = 300;
	NA_TEIA = 60;
	CHANCE_DE_ACASO = 0.55;
	DESCANSO = 12;
	SO_CHAMUSCOU = 0.15;
	PERDEU_TUDO = 0.6;
	ADIA = 4;
	CASAS = 31;
	CASA_DO_BENTO = 6;
	DIAS = Var::dicio({{"janela", 1.0}, {"loja", 6.0}, {"casa", 8.0}, {"casa_nova", 7.0}});
	POR_AJUDA = 0.5;
	POR_MOEDAS = 1.0;
	DOACAO = 10;
	DESFECHOS = Var::dicio({
		{"certo", "curou"_t},
		{"serviu", "curou"_t},
		{"milagre", "milagre"_t},
		{"errado", "piorou"_t},
		{"doente", "piorou"_t},
		{"veneno", "envenenou"_t},
		{"outra", "sarou"_t}
	});
	tudo = Var::dicio({});
	nomes = Var::dicio({});
	casas = Var::dicio({});
	CUSTO_DA_PEDRA = Var::dicio({
		{"ninguem", Var::dicio({})},
		{"alguem_viu", Var::dicio({{"suspeita", 10}, {"fama", -1}})},
		{"ri", Var::dicio({{"sente", -2}})},
		{"reza", Var::dicio({{"sente", -8}, {"honra", -3}})},
		{"reclama", Var::dicio({{"sente", -10}, {"honra", -1}, {"fama", -1}})},
		{"sai_para_brigar", Var::dicio({{"sente", -15}, {"honra", -2}, {"fama", -1}})},
		{"tiro", Var::dicio({{"sente", -15}, {"honra", -2}, {"suspeita", 5}})},
		{"chama_o_soldado", Var::dicio({{"sente", -12}, {"honra", -2}, {"suspeita", 28}})}
	});
}

Var Borboleta::textos() {
	if (tudo.is_empty()) {
		tudo = JSON::parse_string(FileAccess::get_file_as_string(ARQUIVO));
	}
	return tudo;
}

void Borboleta::anotar(Var p, Tex o_que, Tex quem, Tex nome) {
	p.at("cronica").append(Var::dicio({{"dia", p.at("dia")}, {"o_que", o_que}, {"quem", quem}}));
	if (p.at("cronica").size() > LEMBRA) {
		p.at("cronica").pop_front();
	}
	for (Var onda : cada(textos().at("ondas"))) {
		if (onda.at("quando") == o_que && onda.get("quem"_t, quem) == quem && serve(p, onda, quem)) {
			Var demora = onda.get("demora"_t, Var::lista({1, 2}));
			p.at("ondas").append(Var::dicio({{"dia", EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, p.at("dia"), p.at("acaso").chama("randi_range", {Int(demora.at(0)), Int(demora.at(1))})}.valor()}, {"id", onda.at("id")}, {"quem", quem}, {"nome", nome}, {"de", p.at("dia")}}));
		}
	}
}

Int Borboleta::aconteceu(Var p, Tex o_que, Tex quem, Int dias) {
	return p.at("cronica").filter(funcao([=](Var fato) -> Var { return fato.at("o_que") == o_que && (quem == ""_t || fato.at("quem") == quem) && (p.at("dia") - fato.at("dia")) < dias; })).size();
}

Bol Borboleta::serve(Var p, Var onda, Tex quem) {
	Fixo chave = chave_da_onda(onda, quem);
	if (!onda.get("sempre"_t, false) && p.at("passaram").contem(chave)) {
		return false;
	}
	if (onda.has("se"_t) && !(p.at("marcas").contem(onda.at("se")) || p.at("mudancas").contem(onda.at("se")))) {
		return false;
	}
	if (onda.has("se_nao"_t) && (p.at("marcas").contem(onda.at("se_nao")) || p.at("mudancas").contem(onda.at("se_nao")))) {
		return false;
	}
	if (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, aconteceu(p, onda.at("quando"), onda.get("quem"_t, ""_t), Int(onda.get("dias"_t, 9999))), Int(onda.get("vezes"_t, 1))}.valor()) {
		return false;
	}
	if (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, p.at("acaso").chama("randf", {}), Flu(onda.get("chance"_t, 1.0))}.valor()) {
		return false;
	}
	if (!onda.get("sempre"_t, false)) {
		p.at("passaram").append(chave);
	}
	return true;
}

Tex Borboleta::chave_da_onda(Var onda, Tex quem) {
	return "onda:"_t + onda.at("id") + (onda.has("vezes"_t) ? Var(""_t) : Var(":"_t + quem));
}

Var Borboleta::onda_de(Tex id) {
	for (Var onda : cada(textos().at("ondas"))) {
		if (onda.at("id") == id) {
			return onda;
		}
	}
	return Var::dicio({});
}

void Borboleta::passar_a_noite(Var p, Var de_ontem) {
	p.at("ecos").clear();
	for (Var caso : cada(de_ontem)) {
		if (!caso.get("visitado"_t, false) && Var::lista({"errado"_t, "doente"_t}).contem(caso.at("desfecho"))) {
			anotar(p, "nao_visitou"_t, caso.at("paciente"));
		}
	}
	for (Var caso : cada(p.at("noticias"))) {
		anotar(p, DESFECHOS.get(caso.at("desfecho"), caso.at("desfecho")), caso.at("paciente"));
		if (caso.get("descoberto"_t, false)) {
			anotar(p, "enganou"_t, caso.at("paciente"));
		}
	}
	if (p.at("acaso_de_hoje").get("aberto"_t, false)) {
		anotar(p, "ignorou"_t, p.at("acaso_de_hoje").at("id"));
	}
	Var chegaram = p.at("ondas").filter(funcao([=](Var onda) -> Var { return onda.at("dia") <= p.at("dia"); }));
	p["ondas"] = p.at("ondas").filter(funcao([=](Var onda) -> Var { return onda.at("dia") > p.at("dia"); }));
	for (Var onda : cada(chegaram)) {
		quebrar_onda(p, onda);
	}
	trabalhar(p);
	if (p.at("acasos_ligados")) {
		sortear(p);
	} else {
		p["acaso_de_hoje"] = Var::dicio({});
	}
}

void Borboleta::quebrar_onda(Var p, Var chegou) {
	Fixo onda = onda_de(chegou.at("id"));
	if (onda.is_empty()) {
		return;
	}
	if (perdeu_a_vez(p, onda, chegou.at("quem")) || (onda.has("casamento"_t) && p.at("vida_ligada") && mexer_no_casamento(p, onda, chegou))) {
		return;
	}
	Tex nome = (chegou.at("nome") != ""_t ? Var(chegou.at("nome")) : Var(nome_de(chegou.at("quem"))));
	aplicar(p, onda.at("efeito"), chegou.at("quem"));
	Tex frase = onda.get("noticia"_t, ""_t).format(Var::dicio({{"nome", nome}}));
	if (frase != ""_t) {
		p.at("ecos").append(frase);
		ligar(p, chegou.at("de"), onda.at("causa").format(Var::dicio({{"nome", nome}})), frase);
	}
}

Bol Borboleta::perdeu_a_vez(Var p, Var onda, Tex quem) {
	if (onda.at("quando") == "morreu"_t) {
		return false;
	}
	return !p.chama("vivo", {quem}) || onda.at("efeito").get("sente"_t, Var::dicio({})).keys().any(funcao([=](Tex id) -> Var {
		return id != "ele"_t && !p.chama("vivo", {id}) && EmOrdem{[&](const Var& o1, const Var& o2) { return o2.contem(o1); }, nome_de(id).get_slice(" "_t, nome_de(id).get_slice_count(" "_t) - 1), onda.get("noticia"_t, ""_t)}.valor();
	}));
}

Bol Borboleta::mexer_no_casamento(Var p, Var onda, Var chegou) {
	Bol casou = p.at("povo").at("gente").at(chegou.at("quem")).at("estado") == "casado"_t;
	if (onda.at("casamento") == "adia"_t) {
		for (Var par : cada(p.at("povo").at("noivos"))) {
			if (par.at("quem") == chegou.at("quem")) {
				par["falta"] += ADIA;
			}
		}
		return casou;
	}
	if (!casou) {
		p.at("ondas").append(chegou.merged(Var::dicio({{"dia", p.at("dia") + 1}}), true));
	}
	return !casou;
}

void Borboleta::ligar(Var p, Int de, Tex causa, Tex efeito) {
	p.at("teia").append(Var::dicio({{"de", de}, {"causa", causa}, {"dia", p.at("dia")}, {"efeito", efeito}}));
	if (p.at("teia").size() > NA_TEIA) {
		p.at("teia").pop_front();
	}
}

void Borboleta::aplicar(Var p, Var efeito, Tex quem) {
	p.chama("aplicar", {Var::dicio({{"dinheiro", maxi_(Int(efeito.get("dinheiro"_t, 0)), -p.at("dinheiro"))}, {"honra", Int(efeito.get("honra"_t, 0))}, {"fama", Int(efeito.get("fama"_t, 0))}})});
	p.chama("levantar_suspeita", {Int(efeito.get("suspeita"_t, 0)), efeito.get("crime"_t, "queixa"_t)});
	if (efeito.has("vida"_t)) {
		p["vida"] = clampi_(p.at("vida") + Int(efeito.at("vida")), mini_(p.at("vida"), 10), 100);
	}
	for (Tex item : cada(Var::lista({"ervas"_t, "garrafas"_t, "doses"_t}))) {
		p.at("mala")[item] = maxi_(0, p.at("mala").at(item) + Int(efeito.get(item, 0)));
	}
	for (Tex id : cada(efeito.get("sente"_t, Var::dicio({})))) {
		p.chama("aproximar", {(id == "ele"_t ? Var(quem) : Var(id)), Int(efeito.at("sente").at(id))});
	}
	if (efeito.has("pratica"_t)) {
		p.chama("praticar", {efeito.at("pratica"), p.at("PONTOS_POR_USO")});
	}
	if (efeito.has("marca"_t) && !p.at("marcas").contem(efeito.at("marca"))) {
		p.at("marcas").append(efeito.at("marca"));
	}
	for (Tex id : cada(efeito.get("muda"_t, Var::lista({})))) {
		if (!p.at("mudancas").contem(id)) {
			p.at("mudancas").append(id);
		}
	}
	for (Tex id : cada(efeito.get("desfaz"_t, Var::lista({})))) {
		p.at("mudancas").erase(id);
	}
	if (efeito.has("inimigo"_t) && !p.at("inimigos").contem(quem)) {
		p.at("inimigos").append(quem);
	}
	if (efeito.has("estraga"_t)) {
		Var estrago = efeito.at("estraga");
		Tex dono = (estrago.get("casa"_t, ""_t) == "ele"_t ? Var(quem) : Var(estrago.get("dono"_t, ""_t)));
		EmOrdem{[&](const Var& o2, const Var& o3, const Var& o4) { return danificar(p, o2, o3, o4, dono); }, estrago.get("lugar"_t, lugar_de(dono, p)), estrago.at("causa"), Flu(estrago.at("dano"))}.valor();
	}
	if (efeito.has("constroi"_t)) {
		p.at("obras")[efeito.at("constroi")] = nova_obra(p, efeito.at("constroi"), "nova"_t, ""_t, 0.0);
	}
	if (efeito.has("anota"_t)) {
		anotar(p, efeito.at("anota"), quem);
	}
}

Var Borboleta::ler(Tex arquivo) {
	return JSON::parse_string(FileAccess::get_file_as_string("res://textos/%s.json"_t % arquivo));
}

void Borboleta::conhecer() {
	if (!nomes.is_empty()) {
		return;
	}
	for (Var paciente : cada(ler("consulta"_t).at("pacientes"))) {
		nomes[paciente.at("id")] = paciente.at("nome");
	}
	nomes.merge(ler("vila"_t).at("nomes"), true);
	for (Tex id : cada(Vida::ler().at("vindos"))) {
		nomes[id] = Vida::ler().at("vindos").at(id).at("nome");
	}
	Fixo moradas = ler("moradas"_t);
	for (Tex id : cada(moradas.at("moradores"))) {
		casas[Int(moradas.at("moradores").at(id).at("casa"))] = id;
		nomes[id] = moradas.at("moradores").at(id).get("nome"_t, nomes.get(id, id));
	}
	Fixo n = 0;
	for (Var i : cada(CASAS)) {
		if (i == CASA_DO_BENTO || casas.has(i)) {
			continue;
		}
		casas[i] = "vizinho_%d"_t % i;
		Var modelo = moradas.at("vizinhos").at(n % moradas.at("vizinhos").size());
		nomes[casas.at(i)] = modelo.at("nomes").at(n / moradas.at("vizinhos").size() % modelo.at("nomes").size());
		n += 1;
	}
}

Tex Borboleta::nome_de(Tex id) {
	conhecer();
	return Tex(nomes.get(id, id)).split(","_t).at(0);
}

Tex Borboleta::lugar_de(Tex id, Var p) {
	conhecer();
	if (p && p.at("povo").get("gente"_t, Var::dicio({})).has(id)) {
		Tex mora = p.at("povo").at("gente").at(id).at("mora");
		Fixo casa = Vida::casa_de(p, (mora != ""_t ? Var(mora) : Var(id)));
		return (casa >= 0 ? Var("casa:%d"_t % casa) : Var(""_t));
	}
	Var qual = casas.find_key(id);
	return (qual == Var() ? Var(""_t) : Var("casa:%d"_t % qual));
}

Tex Borboleta::dono_da(Var p, Int qual) {
	conhecer();
	for (Tex id : cada(p.at("povo").get("gente"_t, Var::dicio({})))) {
		if (p.chama("vivo", {id}) && Vida::casa_de(p, id) == qual) {
			return id;
		}
	}
	Tex antigo = casas.at(qual);
	return (p.chama("vivo", {antigo}) && Vida::casa_de(p, antigo) == qual ? Var(antigo) : Var(""_t));
}

Tex Borboleta::tipo_de(Tex lugar) {
	return lugar.get_slice(":"_t, 0);
}

Var Borboleta::nova_obra(Var p, Tex lugar, Tex causa, Tex quem, Flu dano) {
	Flu total = DIAS.at(tipo_de(lugar));
	Flu inteiro = (causa != "nova"_t ? Var(1.0 - dano) : Var(0.0));
	return Var::dicio({{"causa", causa}, {"quem", quem}, {"total", total}, {"feito", total * inteiro}, {"vai", true}, {"ajuda", 0.0}, {"dia", p.at("dia")}});
}

Bol Borboleta::danificar(Var p, Tex lugar, Tex causa, Flu dano, Tex quem) {
	if (lugar == ""_t || dano < SO_CHAMUSCOU) {
		return false;
	}
	dano = minf_(dano, 1.0);
	if (p.at("obras").has(lugar)) {
		Var velha = p.at("obras").at(lugar);
		velha["feito"] = minf_(velha.at("feito"), velha.at("total") * (1.0 - dano));
	} else {
		p.at("obras")[lugar] = nova_obra(p, lugar, causa, quem, dano);
	}
	if (dano >= PERDEU_TUDO && Var::lista({"casa"_t, "loja"_t}).contem(tipo_de(lugar))) {
		p.at("obras").at(lugar)["vai"] = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, p.at("acaso").chama("randf", {}), chance_de_recomecar(p, quem)}.valor();
		if (quem != ""_t || tipo_de(lugar) == "loja"_t) {
			anotar(p, (tipo_de(lugar) == "casa"_t ? Var("perdeu_a_casa"_t) : Var("perdeu_a_loja"_t)), quem);
		}
	}
	return true;
}

Flu Borboleta::chance_de_recomecar(Var p, Tex quem) {
	Flu animo = 0.65 + p.at("honra") / 400.0 + p.at("intimidade").get(quem, 0) / 400.0;
	if (p.at("mudancas").contem("ferramentas"_t)) {
		animo += 0.15;
	}
	return clampf_(animo, 0.25, 0.95);
}

Flu Borboleta::ritmo(Var p, Var obra) {
	if (!obra.at("vai")) {
		return 0.0;
	}
	Fixo anda = 1.0;
	if (p.at("mudancas").contem("ferramentas"_t)) {
		anda += 0.5;
	}
	if (p.at("mudancas").contem("forja_fria"_t)) {
		anda -= 0.3;
	}
	if (p.chama("chove", {})) {
		anda -= 0.4;
	}
	return anda;
}

Int Borboleta::dias_que_faltam(Var p, Var obra) {
	return ceili_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 / o2; }, obra.at("total") - obra.at("feito"), maxf_(ritmo(p, obra), 0.3)}.valor());
}

void Borboleta::trabalhar(Var p) {
	for (Tex lugar : cada(p.at("obras").keys())) {
		Var obra = p.at("obras").at(lugar);
		if (!obra.at("vai")) {
			if (p.at("acaso").chama("randf", {}) < 0.07) {
				recomecar(p, lugar);
				p.at("ecos").append(textos().at("obras").at("recomecou").format(Var::dicio({{"nome", nome_da_obra(lugar, obra)}})));
			}
			continue;
		}
		obra["feito"] += ritmo(p, obra);
		if (obra.at("feito") >= obra.at("total")) {
			p.at("obras").erase(lugar);
			if (tipo_de(lugar) != "janela"_t) {
				Tex frase = textos().at("obras").at("pronta").format(Var::dicio({{"nome", nome_da_obra(lugar, obra)}}));
				p.at("ecos").append(frase);
				if (obra.at("ajuda") > 0) {
					EmOrdem{[&](const Var& o2, const Var& o3) { return ligar(p, o2, o3, frase); }, obra.at("dia"), textos().at("obras").at("ajudou").format(Var::dicio({{"nome", nome_da_obra(lugar, obra)}}))}.valor();
				}
			}
			if (obra.at("causa") == "nova"_t) {
				p.at("mudancas").append(lugar);
			}
			anotar(p, "reergueu"_t, obra.at("quem"));
		}
	}
}

void Borboleta::recomecar(Var p, Tex lugar) {
	p.at("obras").at(lugar)["vai"] = true;
}

Tex Borboleta::nome_da_obra(Tex lugar, Var obra) {
	Var frases = textos().at("obras");
	if (tipo_de(lugar) == "loja"_t) {
		return frases.at("lojas").get(lugar.get_slice(":"_t, 1), frases.at("loja"));
	}
	if (obra.at("causa") == "nova"_t) {
		return frases.at(lugar);
	}
	if (obra.at("quem") == ""_t) {
		return frases.at("casa_vazia");
	}
	return (tipo_de(lugar) == "janela"_t ? Var(frases.at("janela_de")) : Var(frases.at("casa_de"))).format(Var::dicio({{"nome", nome_de(obra.at("quem"))}}));
}

void Borboleta::ajudar(Var p, Tex lugar, Bol com_moedas) {
	Var obra = p.at("obras").at(lugar);
	Fixo quanto = (com_moedas ? Var(POR_MOEDAS) : Var(POR_AJUDA));
	if (com_moedas) {
		p["dinheiro"] -= DOACAO;
	} else {
		p.at("feito_hoje").append("obra:"_t + lugar);
		p.chama("praticar", {"vigor"_t, p.at("PONTOS_POR_USO")});
		p.chama("gastar_corpo", {Var::dicio({{"fome", 8}, {"sede", 12}})});
	}
	obra["feito"] = minf_(obra.at("feito") + quanto, obra.at("total") - 0.01);
	obra["ajuda"] += quanto;
	p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 2}, {"fama", 1}})});
	if (obra.at("quem") != ""_t) {
		p.chama("aproximar", {obra.at("quem"), 8});
	}
	anotar(p, "ajudou_na_obra"_t, obra.at("quem"));
}

Tex Borboleta::resposta_da_casa(Var quem, Tex periodo, Flu sorte) {
	if (!quem.at("em_casa")) {
		return (Var::lista({"manha"_t, "tarde"_t}).contem(periodo) && sorte < 0.5 ? Var("alguem_viu"_t) : Var("ninguem"_t));
	}
	Fixo de_noite = Var::lista({"noite"_t, "madrugada"_t}).contem(periodo);
	if (quem.at("briga")) {
		if (periodo == "madrugada"_t) {
			return "tiro"_t;
		}
		if (quem.at("intimidade") < -15 || quem.at("pedradas") > 1 || de_noite) {
			return "sai_para_brigar"_t;
		}
	}
	if (quem.at("intimidade") >= 45 && quem.at("pedradas") == 1) {
		return "ri"_t;
	}
	if (quem.at("santo") && quem.at("pedradas") == 1) {
		return "reza"_t;
	}
	if (de_noite || quem.at("pedradas") > 2) {
		return "chama_o_soldado"_t;
	}
	return (quem.at("jeito") >= 25 && quem.at("pedradas") == 1 ? Var("ri"_t) : Var("reclama"_t));
}

void Borboleta::pagar_pela_pedra(Var p, Tex id, Tex resposta, Bol quebrou_janela) {
	Var custo = CUSTO_DA_PEDRA.at(resposta);
	p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", Int(custo.get("honra"_t, 0)) - Int(quebrou_janela)}, {"fama", Int(custo.get("fama"_t, 0))}})});
	p.chama("levantar_suspeita", {Int(custo.get("suspeita"_t, 0)), "destruicao"_t});
	if (custo.has("sente"_t)) {
		p.chama("aproximar", {id, Int(custo.at("sente"))});
	}
}

// --- O acaso -----------------------------------------------------------------
// O que pode acontecer amanhã. "chuva" pede um dia de chuva, e "seca" um sem.
Var Borboleta::possiveis(Var p) {
	return textos().at("acasos").filter(funcao([=](Var caso) -> Var {
		if (p.at("dia") < Int(caso.get("dia"_t, 2)) || (p.at("dia") - Int(p.at("acasos_vistos").get(caso.at("id"), -99))) < Int(caso.get("descanso"_t, DESCANSO))) {
			return false;
		}
		if (caso.has("se"_t) && !(p.at("marcas").contem(caso.at("se")) || p.at("mudancas").contem(caso.at("se")))) {
			return false;
		}
		if (caso.has("se_nao"_t) && (p.at("marcas").contem(caso.at("se_nao")) || p.at("mudancas").contem(caso.at("se_nao")))) {
			return false;
		}
		return !caso.has("chuva"_t) || caso.at("chuva") == p.chama("chove", {});
	}));
}

void Borboleta::sortear(Var p) {
	p["acaso_de_hoje"] = Var::dicio({});
	Fixo lista = possiveis(p);
	if (lista.is_empty() || p.at("acaso").chama("randf", {}) >= CHANCE_DE_ACASO) {
		return;
	}
	comecar_acaso(p, lista.at(p.at("acaso").chama("randi_range", {0, lista.size() - 1})).at("id"));
}

void Borboleta::comecar_acaso(Var p, Tex id) {
	p.at("acasos_vistos")[id] = p.at("dia");
	Fixo caso = acaso(id);
	if (id == "vendaval"_t) {
		// O vento passa de noite: de manhã só resta ver o que ele levou.
		Fixo qual = casa_ao_acaso(p);
		EmOrdem{[&](const Var& o4, const Var& o5) { return danificar(p, "casa:%d"_t % qual, "vento"_t, o4, o5); }, p.at("acaso").chama("randf_range", {0.3, 0.5}), dono_da(p, qual)}.valor();
		p.at("ecos").append(caso.at("noticia").format(Var::dicio({{"nome", nome_da_obra("casa:%d"_t % qual, p.at("obras").at("casa:%d"_t % qual))}})));
		return;
	}
	p["acaso_de_hoje"] = Var::dicio({{"id", id}, {"aberto", !caso.get("fogo"_t, false)}});
	if (caso.get("fogo"_t, false)) {
		p.at("acaso_de_hoje")["casa"] = casa_ao_acaso(p);
	} else {
		p.at("ecos").append(caso.at("noticia"));
	}
}

Var Borboleta::acaso(Tex id) {
	for (Var caso : cada(textos().at("acasos"))) {
		if (caso.at("id") == id) {
			return caso;
		}
	}
	return Var::dicio({});
}

// Uma das casas da primeira vila, menos a do Bento e as que já estão em obra.
Int Borboleta::casa_ao_acaso(Var p) {
	conhecer();
	Fixo livres = casas.keys().filter(funcao([=](Int i) -> Var { return !p.at("obras").has("casa:%d"_t % i) && dono_da(p, i) != ""_t; }));
	livres.sort();
	return livres.at(p.at("acaso").chama("randi_range", {0, livres.size() - 1}));
}

// Quem parou para ouvir escolheu, mesmo que tenha escolhido não ajudar.
void Borboleta::responder(Var p, Var resposta) {
	Tex id = p.at("acaso_de_hoje").at("id");
	p.at("acaso_de_hoje")["aberto"] = false;
	aplicar(p, resposta.get("efeito"_t, Var::dicio({})));
	anotar(p, resposta.at("anota"), id);
}

static const Classe::Registro registro_Borboleta("borboleta", {
	{"textos", [](const Args& a) -> Var { return Var(Borboleta::textos()); }},
	{"anotar", [](const Args& a) -> Var { return a.size() <= 2 ? (Borboleta::anotar(a[0], a[1]), Var()) : a.size() <= 3 ? (Borboleta::anotar(a[0], a[1], a[2]), Var()) : (Borboleta::anotar(a[0], a[1], a[2], a[3]), Var()); }},
	{"aconteceu", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Borboleta::aconteceu(a[0], a[1])) : a.size() <= 3 ? Var(Borboleta::aconteceu(a[0], a[1], a[2])) : Var(Borboleta::aconteceu(a[0], a[1], a[2], a[3])); }},
	{"serve", [](const Args& a) -> Var { return Var(Borboleta::serve(a[0], a[1], a[2])); }},
	{"chave_da_onda", [](const Args& a) -> Var { return Var(Borboleta::chave_da_onda(a[0], a[1])); }},
	{"onda_de", [](const Args& a) -> Var { return Var(Borboleta::onda_de(a[0])); }},
	{"passar_a_noite", [](const Args& a) -> Var { return a.size() <= 1 ? (Borboleta::passar_a_noite(a[0]), Var()) : (Borboleta::passar_a_noite(a[0], a[1]), Var()); }},
	{"quebrar_onda", [](const Args& a) -> Var { return (Borboleta::quebrar_onda(a[0], a[1]), Var()); }},
	{"perdeu_a_vez", [](const Args& a) -> Var { return Var(Borboleta::perdeu_a_vez(a[0], a[1], a[2])); }},
	{"mexer_no_casamento", [](const Args& a) -> Var { return Var(Borboleta::mexer_no_casamento(a[0], a[1], a[2])); }},
	{"ligar", [](const Args& a) -> Var { return (Borboleta::ligar(a[0], a[1], a[2], a[3]), Var()); }},
	{"aplicar", [](const Args& a) -> Var { return a.size() <= 2 ? (Borboleta::aplicar(a[0], a[1]), Var()) : (Borboleta::aplicar(a[0], a[1], a[2]), Var()); }},
	{"ler", [](const Args& a) -> Var { return Var(Borboleta::ler(a[0])); }},
	{"conhecer", [](const Args& a) -> Var { return (Borboleta::conhecer(), Var()); }},
	{"nome_de", [](const Args& a) -> Var { return Var(Borboleta::nome_de(a[0])); }},
	{"lugar_de", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Borboleta::lugar_de(a[0])) : Var(Borboleta::lugar_de(a[0], a[1])); }},
	{"dono_da", [](const Args& a) -> Var { return Var(Borboleta::dono_da(a[0], a[1])); }},
	{"tipo_de", [](const Args& a) -> Var { return Var(Borboleta::tipo_de(a[0])); }},
	{"nova_obra", [](const Args& a) -> Var { return Var(Borboleta::nova_obra(a[0], a[1], a[2], a[3], a[4])); }},
	{"danificar", [](const Args& a) -> Var { return a.size() <= 4 ? Var(Borboleta::danificar(a[0], a[1], a[2], a[3])) : Var(Borboleta::danificar(a[0], a[1], a[2], a[3], a[4])); }},
	{"chance_de_recomecar", [](const Args& a) -> Var { return Var(Borboleta::chance_de_recomecar(a[0], a[1])); }},
	{"ritmo", [](const Args& a) -> Var { return Var(Borboleta::ritmo(a[0], a[1])); }},
	{"dias_que_faltam", [](const Args& a) -> Var { return Var(Borboleta::dias_que_faltam(a[0], a[1])); }},
	{"trabalhar", [](const Args& a) -> Var { return (Borboleta::trabalhar(a[0]), Var()); }},
	{"recomecar", [](const Args& a) -> Var { return (Borboleta::recomecar(a[0], a[1]), Var()); }},
	{"nome_da_obra", [](const Args& a) -> Var { return Var(Borboleta::nome_da_obra(a[0], a[1])); }},
	{"ajudar", [](const Args& a) -> Var { return (Borboleta::ajudar(a[0], a[1], a[2]), Var()); }},
	{"resposta_da_casa", [](const Args& a) -> Var { return Var(Borboleta::resposta_da_casa(a[0], a[1], a[2])); }},
	{"pagar_pela_pedra", [](const Args& a) -> Var { return (Borboleta::pagar_pela_pedra(a[0], a[1], a[2], a[3]), Var()); }},
	{"possiveis", [](const Args& a) -> Var { return Var(Borboleta::possiveis(a[0])); }},
	{"sortear", [](const Args& a) -> Var { return (Borboleta::sortear(a[0]), Var()); }},
	{"comecar_acaso", [](const Args& a) -> Var { return (Borboleta::comecar_acaso(a[0], a[1]), Var()); }},
	{"acaso", [](const Args& a) -> Var { return Var(Borboleta::acaso(a[0])); }},
	{"casa_ao_acaso", [](const Args& a) -> Var { return Var(Borboleta::casa_ao_acaso(a[0])); }},
	{"responder", [](const Args& a) -> Var { return (Borboleta::responder(a[0], a[1]), Var()); }},
}, &Borboleta::preparar);

}  // namespace doutor
