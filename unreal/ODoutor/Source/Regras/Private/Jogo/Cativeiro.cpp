// Escrito por ferramentas/gd_para_cpp.py a partir de regras/cativeiro.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Cativeiro.h"


namespace doutor {

// As contas de quem vive cativo na vila e quer ser livre: o preço, o juiz, a fuga, a ação de liberdade e o castigo.
// Gente não se compra para o jogador em lugar nenhum deste arquivo. O que se paga aqui é a liberdade, e ela vai para quem a pediu.
// Os textos estão em textos/cativeiro.json, e quem põe as pessoas na rua é vila/cativeiro.gd.

// "valor" é o que um avaliador honesto diria, em mil-réis (1 moeda). "peculio" é o que a pessoa já juntou, e "noite",
// o que ela junta por noite. "aceita" são os caminhos que ela quer. "com" é quem só sai junto: a lei de 1871 proíbe separar.
Var Cativeiro::GENTE;
Var Cativeiro::CAMINHOS;
Var Cativeiro::PROVAS;
// as da ação de Malaquias
Var Cativeiro::PEDE_A_MAIS;
// o senhor pede metade a mais do que vale
Var Cativeiro::PARADOS;
// e aceita menos, quando ninguém pega na enxada
Var Cativeiro::PETICAO;
// moedas de papel selado e escrivão
Var Cativeiro::DIAS_DO_JUIZ;
Var Cativeiro::DIAS_DA_ACAO;
Var Cativeiro::DIAS_ENTRE_PEDIDOS;
Var Cativeiro::PRIMEIRO_CASTIGO;
// o dia
Var Cativeiro::DIAS_ENTRE_CASTIGOS;
Var Cativeiro::BASTA;
// castigos impedidos até o povo cruzar os braços
Var Cativeiro::SUSPENSO;
// dias sem feitor depois da queixa
Var Cativeiro::SUSPEITA_DA_FUGA;
Var Cativeiro::ABOLICAO;
// 25 de março de 1884, no Ceará
Var Cativeiro::GREVE;
// 27 de janeiro de 1881, a praia de Fortaleza
Var Cativeiro::PRAIA;
// os jangadeiros a convencer
// O que cada jeito de ajudar muda no nome do doutor.
Var Cativeiro::PAGA;
Var Cativeiro::LEMBRANCAS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Cativeiro::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	GENTE = Var::dicio({
		{"isidora", Var::dicio({
			{"senhor", "Honorio"_t},
			{"cidade", 0},
			{"valor", 600},
			{"peculio", 520},
			{"noite", 2},
			{"aceita", Var::lista({"completar"_t, "juiz"_t, "conversa"_t})}
		})},
		{"filomena", Var::dicio({
			{"senhor", "Teodorico"_t},
			{"cidade", 1},
			{"valor", 1200},
			{"peculio", 1060},
			{"noite", 3},
			{"com", "evaristo"_t},
			{"aceita", Var::lista({"completar"_t, "juiz"_t, "conversa"_t, "fuga"_t})}
		})},
		{"evaristo", Var::dicio({{"senhor", "Teodorico"_t}, {"cidade", 1}, {"conta_de", "filomena"_t}, {"com", "filomena"_t}})},
		{"malaquias", Var::dicio({
			{"senhor", "Hermengarda"_t},
			{"cidade", 2},
			{"valor", 0},
			{"peculio", 40},
			{"noite", 0},
			{"aceita", Var::lista({"acao"_t})}
		})},
		{"jeronimo", Var::dicio({
			{"senhor", "Florencio"_t},
			{"cidade", 3},
			{"valor", 800},
			{"peculio", 660},
			{"noite", 3},
			{"aceita", Var::lista({"completar"_t, "juiz"_t, "conversa"_t, "fuga"_t})}
		})}
	});
	CAMINHOS = Var::lista({"completar"_t, "juiz"_t, "conversa"_t, "fuga"_t});
	PROVAS = Var::lista({"navio"_t, "batismo"_t, "anuncio"_t});
	PEDE_A_MAIS = 1.5;
	PARADOS = 0.7;
	PETICAO = 15;
	DIAS_DO_JUIZ = 3;
	DIAS_DA_ACAO = 4;
	DIAS_ENTRE_PEDIDOS = 5;
	PRIMEIRO_CASTIGO = 4;
	DIAS_ENTRE_CASTIGOS = 3;
	BASTA = 3;
	SUSPENSO = 10;
	SUSPEITA_DA_FUGA = 12;
	ABOLICAO = -31327;
	GREVE = -32480;
	PRAIA = Var::lista({"vicente"_t, "gregorio"_t, "germana"_t});
	PAGA = Var::dicio({
		{"completar", Var::dicio({{"honra", 8}, {"fama", 3}})},
		{"juiz", Var::dicio({{"honra", 8}, {"fama", 4}})},
		{"conversa", Var::dicio({{"honra", 6}, {"fama", 4}})},
		{"fuga", Var::dicio({{"honra", 10}, {"fama", 0}})},
		{"acao", Var::dicio({{"honra", 12}, {"fama", 6}})}
	});
	LEMBRANCAS = Var::dicio({
		{"sabinada", Var::lista({"sab_forte"_t, "sab_decreto"_t, "sab_fogo"_t})},
		{"quebra_quilos", Var::lista({"qq_feira"_t, "qq_livro"_t})}
	});
}

Var Cativeiro::novo_() {
	Fixo gente = Var::dicio({});
	for (Tex id : cada(GENTE)) {
		gente[id] = Var::dicio({{"situacao", "cativo"_t}, {"como", ""_t}, {"peculio", Int(GENTE.at(id).get("peculio"_t, 0))}, {"ferido", false}, {"conhece", false}});
	}
	return Var::dicio({{"gente", gente}, {"processos", Var::dicio({})}, {"precos", Var::dicio({})}, {"pediu", Var::dicio({})}, {"provas", Var::lista({})}, {"castigo", Var::dicio({})}, {"ultimo", 0}, {"impedidos", 0}, {"queixa", false}, {"suspenso_ate", 0}, {"parou", false}, {"praia", Var::lista({})}});
}

// --- Quem é quem -------------------------------------------------------------
Bol Cativeiro::cativo(Var p, Tex id) {
	return p.at("cativeiro").at("gente").at(id).at("situacao") == "cativo"_t;
}

// De quem é a conta: a de Evaristo está com Filomena.
Tex Cativeiro::conta_de(Tex id) {
	return GENTE.at(id).get("conta_de"_t, id);
}

Var Cativeiro::junto_de(Tex id) {
	Var lista = Var::lista({id});
	if (GENTE.at(id).has("com"_t)) {
		lista.append(GENTE.at(id).at("com"));
	}
	return lista;
}

Bol Cativeiro::aceita(Tex id, Tex caminho) {
	return GENTE.at(conta_de(id)).at("aceita").contem(caminho);
}

// --- O preço -----------------------------------------------------------------
Int Cativeiro::peculio(Var p, Tex id) {
	return Int(p.at("cativeiro").at("gente").at(conta_de(id)).at("peculio"));
}

// O que o senhor pede. Se o juiz já disse o preço, é o do juiz, e o senhor não pode recusar.
Int Cativeiro::preco(Var p, Tex id) {
	Fixo qual = conta_de(id);
	if (p.at("cativeiro").at("precos").has(qual)) {
		return Int(p.at("cativeiro").at("precos").at(qual));
	}
	return ceili_(GENTE.at(qual).at("valor") * PEDE_A_MAIS * (p.at("cativeiro").at("parou") ? Var(PARADOS) : Var(1.0)));
}

Int Cativeiro::falta(Var p, Tex id) {
	return maxi_(0, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, preco(p, id), peculio(p, id)}.valor());
}

// Três avaliadores. O do senhor exagera para cima, o de quem quer ser livre, para baixo, e o do cartório fica perto.
Var Cativeiro::laudos(Int valor, Flu sorte) {
	return Var::lista({ceili_(valor * PEDE_A_MAIS), roundi_(valor * lerpf_(0.9, 1.1, sorte)), roundi_(valor * 0.7)});
}

// O do meio. Quem exagera não muda a conta: só troca de lugar na fila.
Int Cativeiro::mediana(Var numeros) {
	Fixo em_ordem = numeros.duplicate();
	em_ordem.sort();
	return em_ordem.at(em_ordem.size() / 2);
}

// --- Os caminhos -------------------------------------------------------------
Bol Cativeiro::pode_completar(Var p, Tex id) {
	return cativo(p, id) && aceita(id, "completar"_t) && EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, p.at("dinheiro"), falta(p, id)}.valor();
}

Bol Cativeiro::completar(Var p, Tex id) {
	if (!pode_completar(p, id)) {
		return false;
	}
	p["dinheiro"] -= falta(p, id);
	libertar(p, id, (p.at("cativeiro").at("precos").has(conta_de(id)) ? Var("juiz"_t) : Var("completar"_t)));
	return true;
}

Int Cativeiro::dias_do_papel(Var p, Tex id) {
	Var papel = p.at("cativeiro").at("processos").get(conta_de(id), Var::dicio({}));
	return (papel ? Var(maxi_(1, Int(papel.at("dia")) - p.at("dia"))) : Var(0));
}

Bol Cativeiro::pode_ir_ao_juiz(Var p, Tex id) {
	Fixo qual = conta_de(id);
	return cativo(p, id) && aceita(id, "juiz"_t) && p.at("dinheiro") >= PETICAO && !p.at("cativeiro").at("processos").has(qual) && !p.at("cativeiro").at("precos").has(qual);
}

Bol Cativeiro::ir_ao_juiz(Var p, Tex id) {
	if (!pode_ir_ao_juiz(p, id)) {
		return false;
	}
	p["dinheiro"] -= PETICAO;
	p.at("cativeiro").at("processos")[conta_de(id)] = Var::dicio({{"tipo", "preco"_t}, {"dia", p.at("dia") + DIAS_DO_JUIZ}});
	return true;
}

// Pedir de graça o que o outro cobra é difícil: metade da chance de uma conversa comum.
// O Coronel Florêncio fala tanto de liberdade em público que fica com menos onde se esconder.
Int Cativeiro::chance_da_conversa(Var p, Tex id) {
	Tex senhor = GENTE.at(id).at("senhor");
	return clampi_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, p.chama("chance_do_jeito", {"convencer"_t, senhor}) / 2 + (senhor == "Florencio"_t ? Var(15) : Var(0)), (p.at("cativeiro").at("parou") ? Var(10) : Var(0))}.valor(), 5, 75);
}

Int Cativeiro::dias_para_pedir(Var p, Tex id) {
	return maxi_(0, Int(p.at("cativeiro").at("pediu").get(conta_de(id), -DIAS_ENTRE_PEDIDOS)) + DIAS_ENTRE_PEDIDOS - p.at("dia"));
}

Bol Cativeiro::conversar(Var p, Tex id) {
	if (!cativo(p, id) || !aceita(id, "conversa"_t) || dias_para_pedir(p, id) > 0) {
		return false;
	}
	Fixo chance = chance_da_conversa(p, id);  // antes de a prática mudar o nível
	p.at("cativeiro").at("pediu")[conta_de(id)] = p.at("dia");
	p.chama("praticar", {"oratoria"_t, p.at("PONTOS_POR_USO")});
	if ((p.at("dado").chama("randf", {}) * 100) >= chance) {
		return false;
	}
	libertar(p, id, "conversa"_t);
	return true;
}

Bol Cativeiro::pode_fugir(Var p, Tex id) {
	return cativo(p, id) && aceita(id, "fuga"_t) && !junto_de(id).any(funcao([=](Tex outro) -> Var { return p.at("cativeiro").at("gente").at(outro).at("ferido"); }));
}

void Cativeiro::fugir(Var p, Tex id) {
	libertar(p, id, "fuga"_t);
	p.chama("levantar_suspeita", {SUSPEITA_DA_FUGA});
}

// Malaquias: 25 sem prova nenhuma, e mais 20 por prova.
Int Cativeiro::chance_da_acao(Int provas) {
	return 25 + 20 * provas;
}

// A lei de 1871 manda o próprio juiz recorrer quando a sentença é contra a liberdade. São duas chances,
// e só se perde perdendo as duas: 1 - (1 - p) x (1 - p).
Int Cativeiro::chance_com_recurso(Int provas) {
	Fixo perde = 1.0 - chance_da_acao(provas) / 100.0;
	return roundi_(Var(1.0 - perde * perde) * 100);
}

Bol Cativeiro::pode_abrir_acao(Var p) {
	return cativo(p, "malaquias"_t) && p.at("dinheiro") >= PETICAO && !p.at("cativeiro").at("processos").has("malaquias"_t);
}

Bol Cativeiro::abrir_acao(Var p) {
	if (!pode_abrir_acao(p)) {
		return false;
	}
	p["dinheiro"] -= PETICAO;
	p.at("cativeiro").at("processos")["malaquias"] = Var::dicio({{"tipo", "acao"_t}, {"dia", p.at("dia") + DIAS_DA_ACAO}, {"recurso", false}});
	return true;
}

Bol Cativeiro::falta_prova(Var p, Tex qual) {
	return cativo(p, "malaquias"_t) && !p.at("cativeiro").at("processos").has("malaquias"_t) && !p.at("cativeiro").at("provas").contem(qual);
}

void Cativeiro::provar(Var p, Tex qual) {
	if (!p.at("cativeiro").at("provas").contem(qual)) {
		p.at("cativeiro").at("provas").append(qual);
	}
}

// "como" diz por onde. "propria" é quem se libertou sem o doutor, e "lei", quem a lei de 1884 alcançou.
void Cativeiro::libertar(Var p, Tex id, Tex como) {
	for (Tex quem : cada(junto_de(id))) {
		Var dela = p.at("cativeiro").at("gente").at(quem);
		dela["situacao"] = (como == "fuga"_t ? Var("fugiu"_t) : Var("livre"_t));
		dela["como"] = como;
		dela["ferido"] = false;
		if (p.at("cativeiro").at("castigo").get("quem"_t, ""_t) == quem) {
			p.at("cativeiro")["castigo"] = Var::dicio({});
		}
	}
	p.at("cativeiro").at("processos").erase(conta_de(id));
	if (PAGA.has(como)) {
		p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", PAGA.at(como).at("honra")}, {"fama", PAGA.at(como).at("fama")}})});
		p.at("marcas").append("livre_"_t + conta_de(id));
	}
}

// --- O castigo ---------------------------------------------------------------
Bol Cativeiro::pode_ser_castigado(Var p, Tex id) {
	return cativo(p, id) && GENTE.at(id).at("cidade") < p.at("cidades_abertas") && !p.at("cativeiro").at("gente").at(id).at("ferido") && !p.at("cativeiro").at("processos").has(conta_de(id));
}

// A mesma partida, no mesmo dia, marca sempre a mesma pessoa: carregar o jogo não troca o sorteio.
void Cativeiro::marcar_castigo(Var p) {
	Var c = p.at("cativeiro");
	if (c.at("parou") || p.at("dia") < PRIMEIRO_CASTIGO || p.at("dia") < Int(c.at("suspenso_ate")) || (p.at("dia") - Int(c.at("ultimo"))) < DIAS_ENTRE_CASTIGOS) {
		return;
	}
	Fixo sorte = absi_(hash_(Var::lista({p.at("semente"), "feitor"_t, p.at("dia")})));
	if (Var(sorte % 100) >= 50) {
		return;
	}
	Var quem = GENTE.keys().filter(funcao([=](Tex id) -> Var { return pode_ser_castigado(p, id); }));
	if (quem.is_empty()) {
		return;
	}
	c["castigo"] = Var::dicio({{"quem", quem.at(sorte / 100 % quem.size())}, {"dia", p.at("dia")}});
	c["ultimo"] = p.at("dia");
}

Int Cativeiro::chance_do_povo(Var p) {
	return clampi_(roundi_(p.at("fama") / 2.0) + 10 * Int(p.at("cativeiro").at("impedidos")) + 10 * revoltas(p), 10, 90);
}

Int Cativeiro::chance_de_tomar(Var p) {
	return clampi_(25 + 12 * p.chama("nivel", {"vigor"_t}), 10, 90);
}

Int Cativeiro::chance_de_impedir(Var p, Tex jeito) {
	if (const Var caso_ = jeito; true) {
		if (caso_ == "medico"_t) {
			return p.chama("chance_na_cena", {"medicina"_t});
		} else if (caso_ == "povo"_t) {
			return chance_do_povo(p);
		} else if (caso_ == "medo"_t) {
			return p.chama("chance_de_intimidar", {});
		} else if (caso_ == "tomar"_t) {
			return chance_de_tomar(p);
		}
	}
	return 100;  // o corpo na frente sempre para
}

// Devolve se parou. Ficar na frente nunca falha, mas custa: o empurrão é certo.
Bol Cativeiro::impedir(Var p, Tex jeito) {
	Bol deu = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, p.at("dado").chama("randf", {}) * 100, chance_de_impedir(p, jeito)}.valor();
	if (const Var caso_ = jeito; true) {
		if (caso_ == "medico"_t) {
			p.chama("praticar", {"medicina"_t, p.at("PONTOS_POR_USO")});
		} else if (caso_ == "povo"_t) {
			p.chama("praticar", {"oratoria"_t, p.at("PONTOS_POR_USO")});
		} else if (caso_ == "medo"_t) {
			p.chama("praticar", {"intimidacao"_t, p.at("PONTOS_POR_USO")});
		} else if (caso_ == "tomar"_t) {
			p.chama("praticar", {"vigor"_t, p.at("PONTOS_POR_USO")});
		}
	}
	if (jeito == "frente"_t || (jeito == "tomar"_t && !deu)) {
		p["vida"] = maxi_(10, p.at("vida") - 15);
	}
	if (!deu) {
		return false;
	}
	p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 5}, {"fama", (jeito == "povo"_t ? Var(4) : Var(2))}})});
	p.chama("levantar_suspeita", {Var::dicio({{"frente", 3}, {"medo", 5}, {"tomar", 8}}).get(jeito, 0)});
	p.at("cativeiro")["castigo"] = Var::dicio({});
	p.at("cativeiro")["impedidos"] += 1;
	if (p.at("cativeiro").at("impedidos") >= BASTA) {
		parar(p);
	}
	return true;
}

// Quem trabalha para de trabalhar, todos no mesmo dia. O doutor não manda nisso: ele só deu tempo.
void Cativeiro::parar(Var p) {
	p.at("cativeiro")["parou"] = true;
	p.at("cativeiro")["castigo"] = Var::dicio({});
	p.at("marcas").append("enxada_parada"_t);
}

// Ninguém se meteu, ou o doutor virou as costas.
void Cativeiro::aconteceu(Var p, Bol virou) {
	Tex quem = p.at("cativeiro").at("castigo").get("quem"_t, ""_t);
	if (quem == ""_t) {
		return;
	}
	p.at("cativeiro")["castigo"] = Var::dicio({});
	p.at("cativeiro").at("gente").at(quem)["ferido"] = true;
	if (virou) {
		p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", -6}, {"fama", -2}})});
	}
}

void Cativeiro::tratar(Var p, Tex id) {
	p.at("cativeiro").at("gente").at(id)["ferido"] = false;
	p.at("cativeiro")["queixa"] = !p.at("cativeiro").at("parou");
	p.chama("praticar", {"medicina"_t, p.at("PONTOS_POR_USO")});
	p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 3}, {"fama", 1}})});
}

void Cativeiro::queixar(Var p) {
	p.at("cativeiro")["queixa"] = false;
	p.at("cativeiro")["suspenso_ate"] = p.at("dia") + SUSPENSO;
	p.at("cativeiro")["castigo"] = Var::dicio({});
	p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 3}, {"fama", 2}})});
}

// --- As revoltas -------------------------------------------------------------
Int Cativeiro::vividas(Var p, Tex qual) {
	return LEMBRANCAS.at(qual).filter(funcao([=](Tex cena) -> Var { return p.at("marcas").contem("cena_"_t + cena); })).size();
}

Tex Cativeiro::proxima_lembranca(Var p, Tex qual) {
	Fixo quantas = vividas(p, qual);
	return (quantas < LEMBRANCAS.at(qual).size() ? Var(LEMBRANCAS.at(qual).at(quantas)) : Var(""_t));
}

// Quantas revoltas o doutor conhece por dentro, de 0 a 3.
Int Cativeiro::revoltas(Var p) {
	return LEMBRANCAS.keys().filter(funcao([=](Tex qual) -> Var { return proxima_lembranca(p, qual) == ""_t; })).size() + Int(p.at("marcas").contem("cena_greve"_t));
}

// A greve é entre a eleição de 1880 e a cena de 1885, que já encontra o Ceará sem cativos.
Bol Cativeiro::tempo_da_greve(Var p) {
	return p.at("marcas").contem("cena_eleicao"_t) && !p.at("marcas").contem("cena_capela"_t) && !p.at("marcas").contem("cena_greve"_t);
}

Bol Cativeiro::praia_pronta(Var p) {
	return PRAIA.all(funcao([=](Tex quem) -> Var { return p.at("cativeiro").at("praia").contem(quem); }));
}

// --- A noite -----------------------------------------------------------------
void Cativeiro::amanhecer(Var p) {
	aconteceu_ontem(p);
	if (p.at("data") >= ABOLICAO) {
		chegar_a_lei(p);
		return;
	}
	julgar(p);
	for (Tex id : cada(GENTE)) {
		if (GENTE.at(id).get("noite"_t, 0) == 0 || !cativo(p, id)) {
			continue;
		}
		p.at("cativeiro").at("gente").at(id)["peculio"] += GENTE.at(id).at("noite");
		if (falta(p, id) == 0 && aceita(id, "completar"_t)) {
			libertar(p, id, "propria"_t);
			p.at("avisos").append("cativeiro_propria:"_t + id);
		}
	}
	marcar_castigo(p);
	if (p.at("cativeiro").at("castigo")) {
		p.at("avisos").append("cativeiro_castigo:"_t + p.at("cativeiro").at("castigo").at("quem"));
	}
}

void Cativeiro::aconteceu_ontem(Var p) {
	Tex quem = p.at("cativeiro").at("castigo").get("quem"_t, ""_t);
	if (quem) {
		aconteceu(p);
		p.at("avisos").append("cativeiro_aconteceu:"_t + quem);
	}
}

void Cativeiro::julgar(Var p) {
	for (Tex id : cada(p.at("cativeiro").at("processos").keys())) {
		Var papel = p.at("cativeiro").at("processos").at(id);
		if (p.at("dia") < Int(papel.at("dia"))) {
			continue;
		}
		if (papel.at("tipo") == "preco"_t) {
			Fixo tres = EmOrdem{[&](const Var& o1, const Var& o2) { return laudos(o1, o2); }, GENTE.at(id).at("valor"), p.at("dado").chama("randf", {})}.valor();
			p.at("cativeiro").at("precos")[id] = mediana(tres);
			p.at("cativeiro").at("processos").erase(id);
			p.at("avisos").append("cativeiro_avaliou:%s:%d:%d:%d"_t % Var::lista({id, tres.at(0), tres.at(1), tres.at(2)}));
		} else if (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, p.at("dado").chama("randf", {}) * 100, chance_da_acao(p.at("cativeiro").at("provas").size())}.valor()) {
			libertar(p, id, "acao"_t);
			p.at("avisos").append("cativeiro_venceu"_t);
		} else if (!papel.at("recurso")) {
			papel["recurso"] = true;
			papel["dia"] = p.at("dia") + DIAS_DA_ACAO;
			p.at("avisos").append("cativeiro_apelou"_t);
		} else {
			p.at("cativeiro").at("processos").erase(id);
			p.at("avisos").append("cativeiro_perdeu"_t);
		}
	}
}

void Cativeiro::chegar_a_lei(Var p) {
	p.at("cativeiro")["castigo"] = Var::dicio({});
	p.at("cativeiro")["queixa"] = false;
	p.at("cativeiro").at("processos").clear();
	if (p.at("marcas").contem("cativeiro_lei"_t)) {
		return;
	}
	p.at("marcas").append("cativeiro_lei"_t);
	p.at("avisos").append("cativeiro_lei"_t);
	for (Tex id : cada(GENTE)) {
		Var dela = p.at("cativeiro").at("gente").at(id);
		if (dela.at("situacao") == "cativo"_t) {
			dela["como"] = "lei"_t;
		}
		dela["situacao"] = "livre"_t;  // quem fugiu também pode voltar para a rua
		dela["ferido"] = false;
	}
}

static const Classe::Registro registro_Cativeiro("cativeiro", {
	{"novo", [](const Args& a) -> Var { return Var(Cativeiro::novo_()); }},
	{"cativo", [](const Args& a) -> Var { return Var(Cativeiro::cativo(a[0], a[1])); }},
	{"conta_de", [](const Args& a) -> Var { return Var(Cativeiro::conta_de(a[0])); }},
	{"junto_de", [](const Args& a) -> Var { return Var(Cativeiro::junto_de(a[0])); }},
	{"aceita", [](const Args& a) -> Var { return Var(Cativeiro::aceita(a[0], a[1])); }},
	{"peculio", [](const Args& a) -> Var { return Var(Cativeiro::peculio(a[0], a[1])); }},
	{"preco", [](const Args& a) -> Var { return Var(Cativeiro::preco(a[0], a[1])); }},
	{"falta", [](const Args& a) -> Var { return Var(Cativeiro::falta(a[0], a[1])); }},
	{"laudos", [](const Args& a) -> Var { return Var(Cativeiro::laudos(a[0], a[1])); }},
	{"mediana", [](const Args& a) -> Var { return Var(Cativeiro::mediana(a[0])); }},
	{"pode_completar", [](const Args& a) -> Var { return Var(Cativeiro::pode_completar(a[0], a[1])); }},
	{"completar", [](const Args& a) -> Var { return Var(Cativeiro::completar(a[0], a[1])); }},
	{"dias_do_papel", [](const Args& a) -> Var { return Var(Cativeiro::dias_do_papel(a[0], a[1])); }},
	{"pode_ir_ao_juiz", [](const Args& a) -> Var { return Var(Cativeiro::pode_ir_ao_juiz(a[0], a[1])); }},
	{"ir_ao_juiz", [](const Args& a) -> Var { return Var(Cativeiro::ir_ao_juiz(a[0], a[1])); }},
	{"chance_da_conversa", [](const Args& a) -> Var { return Var(Cativeiro::chance_da_conversa(a[0], a[1])); }},
	{"dias_para_pedir", [](const Args& a) -> Var { return Var(Cativeiro::dias_para_pedir(a[0], a[1])); }},
	{"conversar", [](const Args& a) -> Var { return Var(Cativeiro::conversar(a[0], a[1])); }},
	{"pode_fugir", [](const Args& a) -> Var { return Var(Cativeiro::pode_fugir(a[0], a[1])); }},
	{"fugir", [](const Args& a) -> Var { return (Cativeiro::fugir(a[0], a[1]), Var()); }},
	{"chance_da_acao", [](const Args& a) -> Var { return Var(Cativeiro::chance_da_acao(a[0])); }},
	{"chance_com_recurso", [](const Args& a) -> Var { return Var(Cativeiro::chance_com_recurso(a[0])); }},
	{"pode_abrir_acao", [](const Args& a) -> Var { return Var(Cativeiro::pode_abrir_acao(a[0])); }},
	{"abrir_acao", [](const Args& a) -> Var { return Var(Cativeiro::abrir_acao(a[0])); }},
	{"falta_prova", [](const Args& a) -> Var { return Var(Cativeiro::falta_prova(a[0], a[1])); }},
	{"provar", [](const Args& a) -> Var { return (Cativeiro::provar(a[0], a[1]), Var()); }},
	{"libertar", [](const Args& a) -> Var { return (Cativeiro::libertar(a[0], a[1], a[2]), Var()); }},
	{"pode_ser_castigado", [](const Args& a) -> Var { return Var(Cativeiro::pode_ser_castigado(a[0], a[1])); }},
	{"marcar_castigo", [](const Args& a) -> Var { return (Cativeiro::marcar_castigo(a[0]), Var()); }},
	{"chance_do_povo", [](const Args& a) -> Var { return Var(Cativeiro::chance_do_povo(a[0])); }},
	{"chance_de_tomar", [](const Args& a) -> Var { return Var(Cativeiro::chance_de_tomar(a[0])); }},
	{"chance_de_impedir", [](const Args& a) -> Var { return Var(Cativeiro::chance_de_impedir(a[0], a[1])); }},
	{"impedir", [](const Args& a) -> Var { return Var(Cativeiro::impedir(a[0], a[1])); }},
	{"parar", [](const Args& a) -> Var { return (Cativeiro::parar(a[0]), Var()); }},
	{"aconteceu", [](const Args& a) -> Var { return a.size() <= 1 ? (Cativeiro::aconteceu(a[0]), Var()) : (Cativeiro::aconteceu(a[0], a[1]), Var()); }},
	{"tratar", [](const Args& a) -> Var { return (Cativeiro::tratar(a[0], a[1]), Var()); }},
	{"queixar", [](const Args& a) -> Var { return (Cativeiro::queixar(a[0]), Var()); }},
	{"vividas", [](const Args& a) -> Var { return Var(Cativeiro::vividas(a[0], a[1])); }},
	{"proxima_lembranca", [](const Args& a) -> Var { return Var(Cativeiro::proxima_lembranca(a[0], a[1])); }},
	{"revoltas", [](const Args& a) -> Var { return Var(Cativeiro::revoltas(a[0])); }},
	{"tempo_da_greve", [](const Args& a) -> Var { return Var(Cativeiro::tempo_da_greve(a[0])); }},
	{"praia_pronta", [](const Args& a) -> Var { return Var(Cativeiro::praia_pronta(a[0])); }},
	{"amanhecer", [](const Args& a) -> Var { return (Cativeiro::amanhecer(a[0]), Var()); }},
	{"aconteceu_ontem", [](const Args& a) -> Var { return (Cativeiro::aconteceu_ontem(a[0]), Var()); }},
	{"julgar", [](const Args& a) -> Var { return (Cativeiro::julgar(a[0]), Var()); }},
	{"chegar_a_lei", [](const Args& a) -> Var { return (Cativeiro::chegar_a_lei(a[0]), Var()); }},
}, &Cativeiro::preparar);

}  // namespace doutor
