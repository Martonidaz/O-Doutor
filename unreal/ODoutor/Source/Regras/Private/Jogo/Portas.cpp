// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/portas.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Portas.h"

#include "Jogo/Convivio.h"
#include "Jogo/Crimes.h"
#include "Jogo/Vida.h"

namespace doutor {

// As 66 casas: quem mora em cada uma, quem atende à porta e o que acontece lá dentro.
// A visita inteira corre no painel. A sala em 3D vem numa etapa seguinte.
// recorta vila/moradas.gd: instalar quem_mora_junto quem_atende quando opcao escrever contar perguntar resolver mudar uma_vez_por_dia
// recorta vila/moradas.gd: acolhida receber como_vai dizer_na_porta pedir_para_entrar engrossar errar_de_casa falar responder mostrar
// recorta vila/moradas.gd: favor_na_mao favor_daqui oferecer_ajuda pedir para_quem_recebe posicao_na_fila

Var Portas::FLAGRANTE;
// a chance de o dono voltar enquanto o médico mexe no que não é seu
Var Portas::CASA_DO_BENTO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Portas::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	FLAGRANTE = 0.45;
	CASA_DO_BENTO = 6;
}

// o número da casa de cada um
void Portas::comecar(Var dona) {
	vila = dona;
	tudo = JSON::parse_string(FileAccess::get_file_as_string("res://textos/moradas.json"_t));
	textos = tudo.at("textos");
	fichas = Var::dicio({});
	portas = Var::dicio({});
	dentro = ""_t;
	if (do_jogo("Partida").at("favor") != ""_t && !Vida::favor_vale(do_jogo("Partida"), favor_na_mao())) {
		do_jogo("Partida")["favor"] = ""_t;
	}
	for (Tex id : cada(tudo.at("moradores"))) {
		Var ficha = tudo.at("moradores").at(id);
		ficha["nome"] = ficha.get("nome"_t, vila.at("textos").at("nomes").get(id, vila.chama("ficha_de", {id}).get("nome"_t, id)));
		ficha["apelido"] = ficha.at("nome").split(","_t).at(0);
		ficha["voz"] = ficha.at("nome");
		morar(id, ficha);
	}
	for (Tex id : cada(Vida::ler().at("vindos"))) {
		if (Vida::mora(do_jogo("Partida"), id)) {
			Var ficha = Vida::ler().at("vindos").at(id).duplicate();
			ficha["apelido"] = ficha.at("nome");
			ficha["voz"] = ficha.at("nome");
			morar(id, ficha);
		}
	}
	Fixo n = 0;
	Var com_nome = Vida::casas_do_comeco().values();
	for (Int i : cada(vila.at("lugares").at("casas").size())) {
		if (i == CASA_DO_BENTO || com_nome.contem(i)) {
			continue;
		}
		if (portas.values().contem(i) || !Vida::mora(do_jogo("Partida"), "vizinho_%d"_t % i)) {
			n += 1;
			continue;
		}
		Var modelo = tudo.at("vizinhos").at(n % tudo.at("vizinhos").size());
		Fixo ficha = modelo.duplicate();
		ficha["nome"] = modelo.at("nomes").at(n / tudo.at("vizinhos").size() % modelo.at("nomes").size());
		ficha["apelido"] = ficha.at("nome");
		por_na_casa("vizinho_%d"_t % i, ficha, i);
		n += 1;
	}
}

void Portas::morar(Tex id, Var ficha) {
	if (ficha.get("vida"_t, Var::dicio({})).has("trabalho"_t)) {
		ficha["sai"] = ficha.at("vida").at("trabalho").at("quando");
	}
	Int casa = Vida::casa_de(do_jogo("Partida"), id);
	if (casa >= 0 && Vida::mora(do_jogo("Partida"), id)) {
		por_na_casa(id, ficha, casa);
	} else {
		ficha["dica"] = ""_t;
		fichas[id] = ficha;
	}
}

void Portas::por_na_casa(Tex id, Var ficha, Int casa) {
	ficha["dica"] = textos.at("chamar").format(Var::dicio({{"nome", ficha.at("apelido")}}));
	fichas[id] = ficha;
	portas[id] = casa;
}

// Como em vila/moradas.gd, sem o que ainda não existe aqui: obras, cenas, forró e gente no trabalho.
Bol Portas::em_casa(Tex id) {
	if (!fichas.has(id)) {  // Inácia, que segue a rotina do pai. No primeiro dia ela está com ele no consultório
		return do_jogo("Partida").at("dia") == 1 || Var::lista({"noite"_t, "madrugada"_t}).contem(quando());
	}
	Var ficha = fichas.at(id);
	if (!do_jogo("Partida").chama("vivo", {id})) {
		return false;
	}
	if (do_jogo("Partida").chama("tem_paciente", {}) && EmOrdem{[&](const Var& o1, const Var& o2) { return o1 == o2; }, do_jogo("Partida").at("fila").at(0), posicao_na_fila(id)}.valor()) {
		return false;
	}
	if (ficha.has("em_casa"_t)) {
		return ficha.at("em_casa").contem(quando());
	}
	return !ficha.get("sai"_t, Var::lista({})).contem(quando());
}

Var Portas::na_rua(Tex id) {
	return vila.chama("get_node", {"Moradores"_t}).chama("get_node_or_null", {id});
}

void Portas::chegar_perto(Var _pessoa) {
}

// --- Na porta ------------------------------------------------------------------
void Portas::chamar(Tex id) {
	id = quem_atende(id);
	vila.chama("abrir_painel", {});
	if (entregar_aqui(id)) {
		return;
	}
	if (!em_casa(id)) {
		ninguem_responde(id, "vazia"_t);
	} else if (Convivio::ocupado(id, do_jogo("Partida").at("dia"), quando())) {
		ninguem_responde(id, "invadiu"_t);
	} else {
		receber(id);
	}
}

void Portas::ninguem_responde(Tex id, Tex como) {
	Var opcoes = Var::lista({opcao(textos.at("opcoes").at("sem_licenca"), funcao([this](Var a0, Var a1) { entrar(a0, a1); }).bind(id, como)), opcao(textos.at("opcoes").at("recado"), funcao([=, this]() {
		uma_vez_por_dia("recado:"_t, id, Var::dicio({{"intimidade", 3}}));
		dizer_na_porta(id, textos.at("recado"), "Narrador"_t);
	})), opcao(textos.at("opcoes").at("embora"), funcao([this](Var a0) { despedir(a0); }).bind(id)).merged(Var::dicio({{"sai", true}}))});
	vila.at("painel").chama("mostrar", {fichas.at(id).at("nome"), (como == "vazia"_t ? Var(textos.at("vazia")) : Var(textos.at("ocupado"))), opcoes});
}

void Portas::despedir(Tex _id) {
	vila.chama("fechar_painel", {});
}

void Portas::forcar(Tex id) {
	mudar(id, Var::dicio({{"honra", -6}, {"fama", -2}, {"suspeita", 20}, {"crime", "invasao"_t}, {"intimidade", -20}}));
	vila.chama("avisar", {textos.at("forcou")});
	dentro = id;
	expulsar();
}

// --- Lá dentro -----------------------------------------------------------------
void Portas::entrar(Tex id, Tex como) {
	dentro = ""_t;
	vila.chama("fechar_painel", {});
	dentro = id;
	bem_vindo = como == "convidado"_t;
	objeto = (como == "vazia"_t ? Var(tudo.at("objetos").at(absi_(id.hash()) % tudo.at("objetos").size())) : Var(Var::dicio({})));
	if (!do_jogo("Partida").chama("tem_paciente", {})) {
		do_jogo("Partida")["relogio"] += Convivio::HORA_POR_VISITA;
		do_jogo("Partida").at("feito_hoje").append("serao"_t);
	}
	vila.chama("avisar", {textos.at("entrou").at(como)});
	Fixo cenas = Convivio::cenas_para(tudo.at("cenas"), dentro, como, quando(), do_jogo("Partida").at("marcas"), do_jogo("Partida").at("vividas"));
	Flu chance = Var::dicio({{"convidado", 0.3}, {"vazia", 0.5}, {"invadiu", 1.0}}).at(como);
	if (!cenas.is_empty() && (cenas.at(0).has("quem"_t) || do_jogo("Partida").at("dado").chama("randf", {}) < chance)) {
		viver(cenas.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, do_jogo("Partida").at("dado").chama("randi", {}), cenas.size()}.valor()));
	} else {
		voltar_a_sala();
	}
}

// O que dá para fazer na sala. Vem de novo sempre que um painel se fecha, até o doutor sair.
void Portas::voltar_a_sala() {
	if (dentro == ""_t) {
		return;
	}
	Var opcoes = Var::lista({});
	Var aqui = fichas.at(dentro);
	if (objeto) {
		if (!do_jogo("Partida").at("feito_hoje").contem("objeto:"_t + dentro)) {
			opcoes.append(opcao(sem_tecla(objeto.at("dica")), funcao([this]() { mexer(); })));
		}
		if (do_jogo("Partida").chama("aconteceu", {"cometeu_roubo"_t, dentro, Crimes::DIAS_ENTRE_ROUBOS}) == 0) {
			opcoes.append(opcao(sem_tecla(vila.at("perigos").at("crimes").at("gaveta")), funcao([this]() { roubar_gaveta(); })));
		}
	} else {
		opcoes.append(opcao(sem_tecla(textos.at("falar").format(Var::dicio({{"nome", aqui.at("apelido")}}))), funcao([this]() { falar(); })));
		if (bem_vindo && !do_jogo("Partida").at("feito_hoje").contem("cafe:"_t + dentro)) {
			opcoes.append(opcao(sem_tecla((aqui.get("cachaca"_t, false) ? Var(textos.at("cachaca")) : Var(textos.at("cafe")))), funcao([this]() { tomar_cafe(); })));
		}
	}
	opcoes.append(opcao(sem_tecla(textos.at("sair")), funcao([this]() { sair(); })).merged(Var::dicio({{"sai", true}})));
	vila.chama("abrir_painel", {});
	vila.at("painel").chama("mostrar", {aqui.at("nome"), ""_t, opcoes});
}

// As dicas começam com a tecla: "E   Falar com Zefa". Num botão ela não faz sentido.
Tex Portas::sem_tecla(Tex texto) {
	return texto.trim_prefix("E"_t).strip_edges();
}

void Portas::viver(Var cena) {
	do_jogo("Partida").at("vividas").append(cena.at("id"));
	vila.chama("abrir_painel", {});
	contar(cena.at("fala"), dentro);
	perguntar(dentro, cena.at("fala"), cena.at("respostas"), funcao([this](Var a0) { depois_da_escolha(a0); }), !cena.has("quem"_t));
}

void Portas::depois_da_escolha(Var resultado) {
	if (const Var caso_ = resultado.get("depois"_t, ""_t); true) {
		if (caso_ == "sai"_t) {
			sair();
		} else if (caso_ == "briga"_t) {
			expulsar();
		} else {
			bem_vindo = do_jogo("Partida").at("intimidade").get(dentro, 0) > -15;
			vila.chama("fechar_painel", {});
		}
	}
}

void Portas::mexer() {
	do_jogo("Partida").at("feito_hoje").append("objeto:"_t + dentro);
	contar(objeto.at("fala"), dentro);
	perguntar(dentro, objeto.at("fala"), objeto.at("respostas"), funcao([=, this](Var _resultado) {
		if (do_jogo("Partida").at("dado").chama("randf", {}) < FLAGRANTE) {
			flagrar();
		} else {
			vila.chama("fechar_painel", {});
		}
	}), true);
}

// Ninguém em casa, e a gaveta não tem chave. Se o dono chega no meio, ele vê.
void Portas::roubar_gaveta() {
	Fixo quanto = do_jogo("Partida").at("dado").chama("randi_range", {Crimes::RENDE_DA_CASA.at("x"), Crimes::RENDE_DA_CASA.at("y")});
	Bol visto = do_jogo("Partida").at("dado").chama("randf", {}) < FLAGRANTE;
	do_jogo("Partida")["dinheiro"] += quanto;
	do_jogo("Som").chama("tocar", {"moeda"_t});
	do_jogo("Partida").chama("cometer", {"roubo"_t, dentro, visto});
	do_jogo("Partida").chama("aproximar", {dentro, (visto ? Var(-25) : Var(-8))});
	vila.chama("avisar", {vila.at("perigos").at("crimes").at("gavetou").format(Var::dicio({{"n", (quanto == 1 ? Var("1 moeda"_t) : Var("%d moedas"_t % quanto))}}))});
	if (visto) {
		flagrar();
	} else {
		voltar_a_sala();
	}
}

void Portas::flagrar() {
	objeto = Var::dicio({});
	do_jogo("Som").chama("tocar", {"porta_abre"_t});
	if (do_jogo("Partida").at("intimidade").get(dentro, 0) >= 45) {
		mudar(dentro, Var::dicio({{"intimidade", 4}}));
		bem_vindo = true;
		contar(textos.at("flagra").at("amigo"), dentro);
		mostrar(escrever(textos.at("flagra").at("amigo"), dentro));
	} else {
		contar(textos.at("flagra").at("outro"), dentro);
		perguntar(dentro, textos.at("flagra").at("outro"), textos.at("flagra").at("respostas"), funcao([this](Var a0) { depois_da_escolha(a0); }), true);
	}
}

// Por enquanto todo mundo usa a vassoura. A briga com as mãos vem com a etapa das lutas.
void Portas::expulsar() {
	vila.chama("abrir_painel", {});
	do_jogo("Partida").chama("conviver", {dentro, Var::dicio({{"vida", -8}})});
	do_jogo("Som").chama("tocar", {"golpe"_t});
	contar(textos.at("vassoura"), dentro);
	Var opcoes = Var::lista({opcao(textos.at("opcoes").at("seguir"), funcao([this]() { sair(); }))});
	EmOrdem{[&](const Var& o1, const Var& o2) { return vila.at("painel").chama("mostrar", {o1, o2, opcoes}); }, fichas.at(dentro).at("nome"), escrever(textos.at("vassoura"), dentro)}.valor();
}

void Portas::tomar_cafe() {
	Fixo id = dentro;
	Bol tem_cachaca = fichas.at(id).get("cachaca"_t, false);
	uma_vez_por_dia("cafe:"_t, id, Var::dicio({{"intimidade", 9}, {"vida", (tem_cachaca ? Var(0) : Var(10))}, {"fome", 15}, {"sede", (tem_cachaca ? Var(-5) : Var(20))}}));
	if (tem_cachaca) {
		do_jogo("Partida")["embriaguez"] = minf_(do_jogo("Partida").at("embriaguez") + 0.3, 0.95);
	}
	Tex fala = fichas.at(id).at("cafe").at(do_jogo("Partida").at("dia") % 2);
	do_jogo("Som").chama("falar", {fichas.at(id).at("voz"), fala});
	Var opcoes = Var::lista({opcao(textos.at("opcoes").at("seguir"), funcao([=, this]() {
		Fixo favor = favor_daqui();
		if (favor && do_jogo("Partida").at("favor") == ""_t) {
			pedir(favor);
		} else {
			vila.chama("fechar_painel", {});
		}
	}))});
	vila.at("painel").chama("mostrar", {fichas.at(id).at("nome"), fala, opcoes});
}

void Portas::sair() {
	dentro = ""_t;
	objeto = Var::dicio({});
	vila.chama("fechar_painel", {});
}

// --- Favores -------------------------------------------------------------------
// Quem espera a encomenda recebe na porta de casa.
Bol Portas::entregar_aqui(Tex id) {
	Fixo favor = favor_na_mao();
	if (favor.is_empty() || favor.at("leva_a") != id) {
		return false;
	}
	if (!em_casa(id)) {
		return false;
	}
	do_jogo("Som").chama("falar", {fichas.at(id).at("voz"), favor.at("chega")});
	perguntar(id, favor.at("chega"), favor.at("respostas").map(funcao([this](Var a0) -> Var { return para_quem_recebe(a0); })), funcao([=, this](Var resultado) {
		if (!resultado.is_empty()) {
			mudar(favor.at("quem"), Var::dicio({{"intimidade", resultado.at("de_quem_pediu")}}));
			do_jogo("Partida").at("favores").append(favor.at("id"));
			do_jogo("Partida")["favor"] = ""_t;
		}
		vila.chama("fechar_painel", {});
	}));
	return true;
}

void Portas::instalar(Tex id, Var ficha, Var casa) {
	ficha["dica"] = textos.at("chamar").format(Var::dicio({{"nome", ficha.at("apelido")}}));
	fichas[id] = ficha;
	portas[id] = casa;
}

// Quem casou e veio morar na casa desta pessoa, ou "".
Tex Portas::quem_mora_junto(Tex id) {
	for (Tex outro : cada(do_jogo("Partida").at("povo").at("gente"))) {
		if (do_jogo("Partida").at("povo").at("gente").at(outro).at("mora") == id && Vida::mora(do_jogo("Partida"), outro)) {
			return outro;
		}
	}
	return ""_t;
}

// Bateu na porta: atende o dono ou, se ele saiu, quem mora com ele.
Tex Portas::quem_atende(Tex id) {
	Fixo junto = quem_mora_junto(id);
	return (junto != ""_t && !em_casa(id) && em_casa(junto) ? Var(junto) : Var(id));
}

Tex Portas::quando() {
	return Convivio::periodo(vila.chama("hora_de_agora", {}));
}

Var Portas::opcao(Tex texto, Var acao, Bol ativa) {
	return Var::dicio({{"texto", texto}, {"acao", acao}, {"ativa", ativa}});
}

Tex Portas::escrever(Tex texto, Tex id) {
	return texto.format(Var::dicio({{"nome", fichas.at(id).at("apelido")}}));
}

// O narrador conta. O nome de quem mora na casa entra no lugar de {nome}.
void Portas::contar(Tex texto, Tex id) {
	do_jogo("Som").chama("falar_em_fila", {"Narrador"_t, do_jogo("Som").chama("pedacos", {texto, fichas.at(id).at("apelido")})});
}

// Mostra um texto e as respostas dele. "depois" recebe a resposta que valeu: a escolhida ou a falha dela.
// "de_todos" marca o que pode acontecer em qualquer casa: aí quem conta o fim é o narrador.
void Portas::perguntar(Tex id, Tex fala, Var respostas, Var depois, Bol de_todos) {
	Var opcoes = Var::lista({});
	for (Var resposta : cada(respostas)) {
		Tex texto = resposta.at("texto");
		if (resposta.has("jeito"_t)) {
			texto = vila.at("prosa").chama("escrever_chance", {id, texto, resposta.at("jeito")});
		} else if (resposta.get("convencer"_t, false)) {
			texto += "     (convencer: %d%%)"_t % do_jogo("Partida").chama("chance_de_convencer", {id});
		}
		opcoes.append(opcao(texto, Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 3 ? (resolver(a[0], a[1], a[2]), Var()) : (resolver(a[0], a[1], a[2], a[3]), Var()); }).bind(id, resposta, depois, de_todos), do_jogo("Partida").chama("pode_viver", {resposta})));
	}
	if (opcoes.all(funcao([=](Var item) -> Var { return !item.at("ativa"); }))) {
		opcoes.append(opcao(textos.at("opcoes").at("embora"), depois.bind(Var::dicio({}))));
	}
	EmOrdem{[&](const Var& o1, const Var& o2) { return vila.at("painel").chama("mostrar", {o1, o2, opcoes}); }, fichas.at(id).at("nome"), escrever(fala, id)}.valor();
}

void Portas::resolver(Tex id, Var resposta, Var depois, Bol de_todos) {
	Fixo valeu = resposta;
	if (resposta.has("jeito"_t)) {
		if (!do_jogo("Partida").chama("tentar_jeito", {resposta.at("jeito"), id})) {
			valeu = resposta.at("falha");
		}
	} else if (resposta.get("convencer"_t, false) && !do_jogo("Partida").chama("convencer", {id})) {
		valeu = resposta.at("falha");
	}
	mudar(id, valeu);
	if (Int(valeu.get("dinheiro"_t, 0)) != 0) {
		do_jogo("Som").chama("tocar", {"moeda"_t});
	}
	Fixo fim = escrever(valeu.at("fim"), id);
	if (de_todos) {
		contar(valeu.at("fim"), id);
	} else {
		do_jogo("Som").chama("falar", {fichas.at(id).at("voz"), fim});
	}
	Var opcoes = Var::lista({opcao(textos.at("opcoes").at("seguir"), depois.bind(valeu))});
	vila.at("painel").chama("mostrar", {fichas.at(id).at("nome"), fim, opcoes});
}

// Quando a pessoa passa a ver o médico de outro jeito, quem avisa é vila.avisar_afinidade.
void Portas::mudar(Tex id, Var efeito) {
	do_jogo("Partida").chama("conviver", {id, efeito});
	vila.at("perigo").chama("policiar", {});
}

void Portas::uma_vez_por_dia(Tex chave, Tex id, Var efeito) {
	if (!do_jogo("Partida").at("feito_hoje").contem(chave + id)) {
		do_jogo("Partida").at("feito_hoje").append(chave + id);
		mudar(id, efeito);
	}
}

Int Portas::acolhida(Tex id) {
	return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, Convivio::acolhida(do_jogo("Partida").at("intimidade").get(id, 0), Int(fichas.at(id).at("jeito")), do_jogo("Partida").at("fama"), do_jogo("Partida").at("honra"), quando()), do_jogo("Partida").at("Estado").chama("soma", {do_jogo("Partida").chama("estados", {}), "porta"_t})}.valor();
}

void Portas::receber(Tex id) {
	Fixo jeito = Convivio::reacao(acolhida(id));
	Fixo de_madrugada = quando() == "madrugada"_t;
	Tex fala = fichas.at(id).at("falas").at((de_madrugada ? Var("sono"_t) : Var(jeito)));
	if (do_jogo("Partida").at("embriaguez") > 0.5 && jeito != "convida"_t) {
		fala = textos.at("bebado");
	}
	do_jogo("Som").chama("falar", {fichas.at(id).at("voz"), fala});
	Var opcoes = Var::lista({});
	if (de_madrugada && jeito != "convida"_t) {
		uma_vez_por_dia("acordou:"_t, id, Var::dicio({{"fama", -1}, {"intimidade", -4}}));
	}
	if (const Var caso_ = jeito; true) {
		if (caso_ == "convida"_t) {
			opcoes.append(opcao(textos.at("opcoes").at("entrar"), funcao([this](Var a0, Var a1) { entrar(a0, a1); }).bind(id, "convidado"_t)));
		} else if (caso_ == "porta"_t) {
			opcoes.append(EmOrdem{[&](const Var& o1, const Var& o2) { return opcao(o1, o2); }, "%s     (convencer: %d%%)"_t % Var::lista({textos.at("opcoes").at("pedir"), do_jogo("Partida").chama("chance_de_convencer", {id})}), funcao([this](Var a0) { pedir_para_entrar(a0); }).bind(id)}.valor());
			opcoes.append(engrossar(id));
		} else if (caso_ == "frio"_t) {
			opcoes.append(engrossar(id));
			if (de_madrugada) {
				opcoes.append(EmOrdem{[&](const Var& o1, const Var& o2) { return opcao(o1, o2); }, "%s     (convencer: %d%%)"_t % Var::lista({textos.at("opcoes").at("errou"), do_jogo("Partida").chama("chance_de_convencer", {id})}), funcao([this](Var a0) { errar_de_casa(a0); }).bind(id)}.valor());
			} else {
				opcoes.append(opcao(textos.at("opcoes").at("desculpa"), funcao([=, this]() {
					uma_vez_por_dia("saude:"_t, id, Var::dicio({{"intimidade", 3}}));
					dizer_na_porta(id, textos.at("desculpou"));
				})));
			}
			opcoes.append(opcao(textos.at("opcoes").at("forcar"), funcao([this](Var a0) { forcar(a0); }).bind(id)));
		}
	}
	if (jeito != "frio"_t) {
		opcoes.append(opcao(textos.at("opcoes").at("saude"), funcao([=, this]() {
			uma_vez_por_dia("saude:"_t, id, Var::dicio({{"intimidade", 5}}));
			dizer_na_porta(id, "\"%s\""_t % textos.at("saude").pick_random());
		})));
	}
	opcoes.append(opcao(textos.at("opcoes").at("embora"), funcao([this](Var a0) { despedir(a0); }).bind(id)).merged(Var::dicio({{"sai", true}})));
	EmOrdem{[&](const Var& o1, const Var& o2) { return vila.at("painel").chama("mostrar", {o1, o2, opcoes}); }, fichas.at(id).at("nome"), fala + "\n\n"_t + como_vai(id)}.valor();
}

// Uma linha para o jogador saber em que pé está a amizade.
Tex Portas::como_vai(Tex id) {
	Fixo reparou = do_jogo("Partida").chama("estados", {}).filter(funcao([=, this](Tex estado) -> Var { return vila.at("asseio").at("textos").at("na_porta").contem(estado); }));
	Tex antes = (reparou ? Var(vila.at("asseio").at("textos").at("na_porta").at(reparou.at(0)) + "\n\n"_t) : Var(""_t));
	return antes + vila.at("prosa").chama("como_vai", {id});
}

void Portas::dizer_na_porta(Tex id, Tex texto, Var quem) {
	if (quem.nulo()) {
		quem = fichas.at(id).at("voz");
	}
	do_jogo("Som").chama("falar", {quem, texto});
	Var opcoes = Var::lista({opcao(textos.at("opcoes").at("embora"), funcao([this](Var a0) { despedir(a0); }).bind(id))});
	EmOrdem{[&](const Var& o1, const Var& o2) { return vila.at("painel").chama("mostrar", {o1, o2, opcoes}); }, fichas.at(id).at("nome"), escrever(texto, id)}.valor();
}

void Portas::pedir_para_entrar(Tex id) {
	// Uma tentativa por dia: insistir até dar certo não é conversa, é sorteio.
	if (do_jogo("Partida").at("feito_hoje").contem("pediu:"_t + id) || !do_jogo("Partida").chama("convencer", {id})) {
		if (!do_jogo("Partida").at("feito_hoje").contem("pediu:"_t + id)) {
			do_jogo("Partida").at("feito_hoje").append("pediu:"_t + id);
		}
		dizer_na_porta(id, textos.at("pediu").at("nao"));
		return;
	}
	do_jogo("Som").chama("falar", {fichas.at(id).at("voz"), textos.at("pediu").at("sim")});
	Var opcoes = Var::lista({opcao(textos.at("opcoes").at("entrar"), funcao([this](Var a0, Var a1) { entrar(a0, a1); }).bind(id, "convidado"_t))});
	vila.at("painel").chama("mostrar", {fichas.at(id).at("nome"), textos.at("pediu").at("sim"), opcoes});
}

// Entrar pelo medo. Dá certo ou não, a pessoa não esquece. Também é uma tentativa por dia.
Var Portas::engrossar(Tex id) {
	return EmOrdem{[&](const Var& o1, const Var& o3) { return opcao(o1, funcao([=, this]() {
		do_jogo("Partida").at("feito_hoje").append("pediu:"_t + id);
		Bol recuou = do_jogo("Partida").chama("intimidar", {id});
		mudar(id, Var::dicio({{"intimidade", -12}}));
		if (!recuou) {
			dizer_na_porta(id, textos.at("engrossou").at("nao"));
			return;
		}
		do_jogo("Som").chama("falar", {"Narrador"_t, textos.at("engrossou").at("sim")});
		Var opcoes = Var::lista({opcao(textos.at("opcoes").at("entrar"), funcao([this](Var a0, Var a1) { entrar(a0, a1); }).bind(id, "convidado"_t))});
		vila.at("painel").chama("mostrar", {fichas.at(id).at("nome"), textos.at("engrossou").at("sim"), opcoes});
	}), o3); }, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, textos.at("opcoes").at("engrossar"), do_jogo("Partida").chama("chance_escrita", {Var::dicio({{"intimidar", true}}), id})}.valor(), !do_jogo("Partida").at("feito_hoje").contem("pediu:"_t + id)}.valor();
}

void Portas::errar_de_casa(Tex id) {
	Bol colou = do_jogo("Partida").chama("convencer", {id});
	uma_vez_por_dia("errou:"_t, id, Var::dicio({{"intimidade", (colou ? Var(4) : Var(-4))}}));
	dizer_na_porta(id, (colou ? Var(textos.at("errou").at("sim")) : Var(textos.at("errou").at("nao"))));
}

void Portas::falar() {
	vila.chama("abrir_painel", {});
	chegar_perto(dono);
	vila.at("gestos").chama("falar", {dono});
	Fixo id = dentro;
	Tex fala = fichas.at(id).at("falas").at(Convivio::reacao(acolhida(id)));
	Var opcoes = Var::lista({});
	if (vila.chama("tem_conversa", {id})) {
		opcoes.append(opcao(textos.at("opcoes").at("assunto"), funcao([=, this]() {
			vila.chama("fechar_painel", {});
			vila.chama("conversar", {id});
		})));
	}
	if (id == "Nicolau"_t) {
		opcoes.append(opcao(textos.at("opcoes").at("loja"), vila.at("abrir_loja")));
	}
	opcoes.append(opcao(textos.at("opcoes").at("prosa"), funcao([=, this]() {
		uma_vez_por_dia("prosa:"_t, id, Var::dicio({{"intimidade", 3}}));
		vila.at("prosa").chama("solta", {id, fichas.at(id).at("cafe").pick_random()});
	})));
	opcoes.append(opcao(textos.at("opcoes").at("favor"), funcao([this]() { oferecer_ajuda(); })));
	opcoes.append_array(vila.at("perigo").at("rixa").chama("opcao", {dono}));
	opcoes.append(opcao(textos.at("opcoes").at("voltar"), vila.at("fechar_painel")).merged(Var::dicio({{"sai", true}})));
	do_jogo("Som").chama("falar", {fichas.at(id).at("voz"), fala});
	EmOrdem{[&](const Var& o1, const Var& o2) { return vila.at("painel").chama("mostrar", {o1, o2, opcoes}); }, fichas.at(id).at("nome"), fala + "\n\n"_t + como_vai(id)}.valor();
}

void Portas::responder(Tex texto, Var id) {
	if (id.nulo()) {
		id = dentro;
	}
	do_jogo("Som").chama("falar", {fichas.at(id).at("voz"), texto});
	mostrar(texto, id);
}

void Portas::mostrar(Tex texto, Var id) {
	if (id.nulo()) {
		id = dentro;
	}
	Var opcoes = Var::lista({opcao(textos.at("opcoes").at("voltar"), vila.at("fechar_painel"))});
	vila.at("painel").chama("mostrar", {fichas.at(id).at("nome"), texto, opcoes});
}

Var Portas::favor_na_mao() {
	if (do_jogo("Partida").at("favor") == ""_t) {
		return Var::dicio({});
	}
	return tudo.at("favores").filter(funcao([=](Var favor) -> Var { return favor.at("id") == do_jogo("Partida").at("favor"); })).at(0);
}

Var Portas::favor_daqui(Var id) {
	if (id.nulo()) {
		id = dentro;
	}
	if (do_jogo("Partida").at("feito_hoje").contem("favor:"_t + id)) {
		return Var::dicio({});
	}
	return Convivio::favor_de(tudo.at("favores").filter(funcao([=](Var favor) -> Var { return Vida::favor_vale(do_jogo("Partida"), favor); })), id, do_jogo("Partida").chama("afinidade", {id}), do_jogo("Partida").at("marcas"), do_jogo("Partida").at("favores"));
}

void Portas::oferecer_ajuda() {
	Fixo favor = favor_daqui();
	if (favor.is_empty()) {
		responder(textos.at("favor").at("nada").pick_random());
	} else if (do_jogo("Partida").at("favor") != ""_t) {
		// A voz diz a primeira frase. De quem é o favor, o texto conta.
		do_jogo("Som").chama("falar", {fichas.at(dentro).at("voz"), textos.at("favor").at("ocupado").get_slice("."_t, 0) + "."_t});
		mostrar(textos.at("favor").at("ocupado").format(Var::dicio({{"nome", fichas.at(favor_na_mao().at("quem")).at("apelido")}})));
	} else {
		pedir(favor);
	}
}

void Portas::pedir(Var favor) {
	Tex id = favor.at("quem");
	do_jogo("Som").chama("falar", {fichas.at(id).at("voz"), favor.at("pede")});
	Fixo recusar = funcao([=, this]() {
		do_jogo("Partida").at("feito_hoje").append("favor:"_t + id);
		mudar(id, favor.at("recusar"));
		responder(favor.at("recusar").at("fim"), id);
	});
	if (favor.at("leva_a") == Var()) {
		// Resolve ali mesmo: as respostas do favor e, no fim, a recusa.
		Var respostas = favor.at("respostas") + Var::lista({favor.at("recusar").merged(Var::dicio({{"recusa", true}}))});
		perguntar(id, favor.at("pede"), respostas, funcao([=, this](Var resultado) {
			if (resultado.is_empty() || resultado.get("recusa"_t, false)) {
				do_jogo("Partida").at("feito_hoje").append("favor:"_t + id);
			} else {
				do_jogo("Partida").at("favores").append(favor.at("id"));
			}
			vila.chama("fechar_painel", {});
		}));
		return;
	}
	Var opcoes = Var::lista({opcao(favor.at("aceitar").at("texto"), funcao([=, this]() {
		do_jogo("Partida")["favor"] = favor.at("id");
		responder(favor.at("aceitar").at("fim") + "\n\n"_t + textos.at("favor").at("leva").format(Var::dicio({{"nome", fichas.at(favor.at("leva_a")).at("apelido")}})), id);
	})), opcao(favor.at("recusar").at("texto"), recusar)});
	vila.at("painel").chama("mostrar", {fichas.at(id).at("nome"), favor.at("pede"), opcoes});
}

// Num favor há duas pessoas: "intimidade" é a de quem pediu, e "intimidade_la" é a de quem recebe.
Var Portas::para_quem_recebe(Var resposta) {
	Fixo nova = resposta.duplicate();
	nova["de_quem_pediu"] = Int(resposta.get("intimidade"_t, 0));
	nova["intimidade"] = Int(resposta.get("intimidade_la"_t, 0));
	if (resposta.has("falha"_t)) {
		nova["falha"] = para_quem_recebe(resposta.at("falha"));
	}
	return nova;
}

Int Portas::posicao_na_fila(Tex id) {
	return vila.at("textos_da_consulta").at("pacientes").find_custom(funcao([=](Var p) -> Var { return p.at("id") == id; }));
}

static const Classe::Registro registro_Portas("portas", {
	{"new", [](const Args&) -> Var { return novo<Portas>(); }},
}, &Portas::preparar);

Portas::Portas() {
	preparar();
}

static const Campos<Portas>& campos_Portas() {
	static const Campos<Portas> tabela = {
		{"vila", campo<&Portas::vila>()},
		{"textos", campo<&Portas::textos>()},
		{"tudo", campo<&Portas::tudo>()},
		{"fichas", campo<&Portas::fichas>()},
		{"portas", campo<&Portas::portas>()},
		{"dentro", campo<&Portas::dentro>()},
		{"dono", campo<&Portas::dono>()},
		{"companheiro", campo<&Portas::companheiro>()},
		{"id_do_companheiro", campo<&Portas::id_do_companheiro>()},
		{"bem_vindo", campo<&Portas::bem_vindo>()},
		{"objeto", campo<&Portas::objeto>()},
		{"FLAGRANTE", {[](const Portas&) -> Var { return Portas::FLAGRANTE; }, nullptr}},
		{"CASA_DO_BENTO", {[](const Portas&) -> Var { return Portas::CASA_DO_BENTO; }, nullptr}},
		{"Convivio", {[](const Portas&) -> Var { return Classe::de("convivio"); }, nullptr}},
		{"Vida", {[](const Portas&) -> Var { return Classe::de("vida"); }, nullptr}},
		{"Crimes", {[](const Portas&) -> Var { return Classe::de("crimes"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Portas>& metodos_Portas() {
	static const Metodos<Portas> tabela = {
		{"comecar", [](Portas& e, const Args& a) -> Var { return (e.comecar(a[0]), Var()); }},
		{"morar", [](Portas& e, const Args& a) -> Var { return (e.morar(a[0], a[1]), Var()); }},
		{"por_na_casa", [](Portas& e, const Args& a) -> Var { return (e.por_na_casa(a[0], a[1], a[2]), Var()); }},
		{"em_casa", [](Portas& e, const Args& a) -> Var { return Var(e.em_casa(a[0])); }},
		{"na_rua", [](Portas& e, const Args& a) -> Var { return Var(e.na_rua(a[0])); }},
		{"chegar_perto", [](Portas& e, const Args& a) -> Var { return (e.chegar_perto(a[0]), Var()); }},
		{"chamar", [](Portas& e, const Args& a) -> Var { return (e.chamar(a[0]), Var()); }},
		{"ninguem_responde", [](Portas& e, const Args& a) -> Var { return (e.ninguem_responde(a[0], a[1]), Var()); }},
		{"despedir", [](Portas& e, const Args& a) -> Var { return (e.despedir(a[0]), Var()); }},
		{"forcar", [](Portas& e, const Args& a) -> Var { return (e.forcar(a[0]), Var()); }},
		{"entrar", [](Portas& e, const Args& a) -> Var { return (e.entrar(a[0], a[1]), Var()); }},
		{"voltar_a_sala", [](Portas& e, const Args& a) -> Var { return (e.voltar_a_sala(), Var()); }},
		{"sem_tecla", [](Portas& e, const Args& a) -> Var { return Var(e.sem_tecla(a[0])); }},
		{"viver", [](Portas& e, const Args& a) -> Var { return (e.viver(a[0]), Var()); }},
		{"depois_da_escolha", [](Portas& e, const Args& a) -> Var { return (e.depois_da_escolha(a[0]), Var()); }},
		{"mexer", [](Portas& e, const Args& a) -> Var { return (e.mexer(), Var()); }},
		{"roubar_gaveta", [](Portas& e, const Args& a) -> Var { return (e.roubar_gaveta(), Var()); }},
		{"flagrar", [](Portas& e, const Args& a) -> Var { return (e.flagrar(), Var()); }},
		{"expulsar", [](Portas& e, const Args& a) -> Var { return (e.expulsar(), Var()); }},
		{"tomar_cafe", [](Portas& e, const Args& a) -> Var { return (e.tomar_cafe(), Var()); }},
		{"sair", [](Portas& e, const Args& a) -> Var { return (e.sair(), Var()); }},
		{"entregar_aqui", [](Portas& e, const Args& a) -> Var { return Var(e.entregar_aqui(a[0])); }},
		{"instalar", [](Portas& e, const Args& a) -> Var { return (e.instalar(a[0], a[1], a[2]), Var()); }},
		{"quem_mora_junto", [](Portas& e, const Args& a) -> Var { return Var(e.quem_mora_junto(a[0])); }},
		{"quem_atende", [](Portas& e, const Args& a) -> Var { return Var(e.quem_atende(a[0])); }},
		{"quando", [](Portas& e, const Args& a) -> Var { return Var(e.quando()); }},
		{"opcao", [](Portas& e, const Args& a) -> Var { return a.size() <= 2 ? Var(e.opcao(a[0], a[1])) : Var(e.opcao(a[0], a[1], a[2])); }},
		{"escrever", [](Portas& e, const Args& a) -> Var { return Var(e.escrever(a[0], a[1])); }},
		{"contar", [](Portas& e, const Args& a) -> Var { return (e.contar(a[0], a[1]), Var()); }},
		{"perguntar", [](Portas& e, const Args& a) -> Var { return a.size() <= 4 ? (e.perguntar(a[0], a[1], a[2], a[3]), Var()) : (e.perguntar(a[0], a[1], a[2], a[3], a[4]), Var()); }},
		{"resolver", [](Portas& e, const Args& a) -> Var { return a.size() <= 3 ? (e.resolver(a[0], a[1], a[2]), Var()) : (e.resolver(a[0], a[1], a[2], a[3]), Var()); }},
		{"mudar", [](Portas& e, const Args& a) -> Var { return (e.mudar(a[0], a[1]), Var()); }},
		{"uma_vez_por_dia", [](Portas& e, const Args& a) -> Var { return (e.uma_vez_por_dia(a[0], a[1], a[2]), Var()); }},
		{"acolhida", [](Portas& e, const Args& a) -> Var { return Var(e.acolhida(a[0])); }},
		{"receber", [](Portas& e, const Args& a) -> Var { return (e.receber(a[0]), Var()); }},
		{"como_vai", [](Portas& e, const Args& a) -> Var { return Var(e.como_vai(a[0])); }},
		{"dizer_na_porta", [](Portas& e, const Args& a) -> Var { return a.size() <= 2 ? (e.dizer_na_porta(a[0], a[1]), Var()) : (e.dizer_na_porta(a[0], a[1], a[2]), Var()); }},
		{"pedir_para_entrar", [](Portas& e, const Args& a) -> Var { return (e.pedir_para_entrar(a[0]), Var()); }},
		{"engrossar", [](Portas& e, const Args& a) -> Var { return Var(e.engrossar(a[0])); }},
		{"errar_de_casa", [](Portas& e, const Args& a) -> Var { return (e.errar_de_casa(a[0]), Var()); }},
		{"falar", [](Portas& e, const Args& a) -> Var { return (e.falar(), Var()); }},
		{"responder", [](Portas& e, const Args& a) -> Var { return a.size() <= 1 ? (e.responder(a[0]), Var()) : (e.responder(a[0], a[1]), Var()); }},
		{"mostrar", [](Portas& e, const Args& a) -> Var { return a.size() <= 1 ? (e.mostrar(a[0]), Var()) : (e.mostrar(a[0], a[1]), Var()); }},
		{"favor_na_mao", [](Portas& e, const Args& a) -> Var { return Var(e.favor_na_mao()); }},
		{"favor_daqui", [](Portas& e, const Args& a) -> Var { return a.size() <= 0 ? Var(e.favor_daqui()) : Var(e.favor_daqui(a[0])); }},
		{"oferecer_ajuda", [](Portas& e, const Args& a) -> Var { return (e.oferecer_ajuda(), Var()); }},
		{"pedir", [](Portas& e, const Args& a) -> Var { return (e.pedir(a[0]), Var()); }},
		{"para_quem_recebe", [](Portas& e, const Args& a) -> Var { return Var(e.para_quem_recebe(a[0])); }},
		{"posicao_na_fila", [](Portas& e, const Args& a) -> Var { return Var(e.posicao_na_fila(a[0])); }},
	};
	return tabela;
}

Var Portas::le(const Var& nome) const { if (!campos_Portas().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Portas(), *this, nome); }
void Portas::por(const Var& nome, const Var& valor) { if (!campos_Portas().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Portas(), *this, nome, valor); }
Var Portas::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Portas(), *this, nome, a); }
bool Portas::tem(const std::string& nome) const { return campos_Portas().count(nome) > 0 || No::tem(nome); }
bool Portas::tem_metodo(const std::string& nome) const { return metodos_Portas().count(nome) > 0; }

}  // namespace doutor
