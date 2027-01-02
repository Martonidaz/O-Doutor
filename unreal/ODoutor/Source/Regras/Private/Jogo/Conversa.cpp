// Escrito por ferramentas/gd_para_cpp.py a partir de vila/prosa.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Conversa.h"

#include "Jogo/Historia.h"
#include "Jogo/Prosa.h"

namespace doutor {

// Uma conversa que não para o jogo: a pessoa fala, você responde na hora que quiser, ou não responde.
// Quem espera demais se cansa. Dá para encerrar no meio, e a última frase vem atrás de você pela rua.
// As contas estão em regras/prosa.gd e regras/partida.gd. As frases, em textos/prosas.json.

Var Conversa::CABEM;
// opções: com mais que isto o painel do celular fica apertado
Var Conversa::NA_LISTA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Conversa::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	CABEM = 9;
	NA_LISTA = 6;
}

// nomes por linha no menu
// o que cada um diz a cada jeito. Quem não tem frases suas usa as de "qualquer"
// o id de quem está na conversa
// quem passa ou trabalha na rua, sem casa nem ficha. Com os moradores, é null
void Conversa::comecar(Var dona) {
	vila = dona;
	Var tudo = JSON::parse_string(FileAccess::get_file_as_string("res://textos/prosas.json"_t));
	textos = tudo.at("textos");
	gente = tudo.at("gente");
}

Var Conversa::frases(Tex id) {
	return gente.get(id, gente.at("qualquer"));
}

// O nome no alto do painel. A voz é a mesma da ficha de quem abre a porta.
Tex Conversa::nome(Tex id) {
	return (vila.at("moradas").at("fichas").has(id) ? Var(vila.at("moradas").at("fichas").at(id).at("nome")) : Var(vila.chama("chamado", {id})));
}

Tex Conversa::apelido(Tex id) {
	return nome(id).split(","_t).at(0);
}

Tex Conversa::voz(Tex id) {
	return (vila.at("moradas").at("fichas").has(id) ? Var(vila.at("moradas").at("fichas").at(id).at("voz")) : Var(vila.at("textos").at("nomes").get(id, id)));
}

// Os moradores guardam o que sentem por você. De quem só passa, o jogo não promete isso.
Bol Conversa::e_morador(Tex id) {
	return vila.at("moradas").at("fichas").has(id) || vila.at("textos").at("nomes").has(id);
}

// Uma linha para saber em que pé está a amizade e o que a pessoa sente.
Tex Conversa::como_vai(Tex id) {
	return "(%s %s%s.)"_t % Var::lista({apelido(id), vila.at("moradas").at("textos").at("intimidade").at(do_jogo("Partida").chama("nivel_de_afinidade", {id})), vila.at("sentimentos").at("textos").at("como").get(do_jogo("Partida").chama("sentimento", {id}), ""_t)});
}

// Para o menu: quem gosta de você e quem não quer ver você, do mais próximo ao mais distante.
Tex Conversa::quem_gosta() {
	Var linhas = Var::lista({});
	Var todos = do_jogo("Partida").chama("gente_com", {"inimigo"_t});
	for (Tex degrau : cada(textos.at("lista"))) {
		Fixo nomes = todos.filter(funcao([=, this](Tex id) -> Var { return do_jogo("Partida").chama("nivel_de_afinidade", {id}) == degrau && (vila.at("moradas").at("fichas").has(id) || vila.at("textos").at("nomes").has(id)); })).map(funcao([this](Var a0) -> Var { return apelido(a0); }));
		if (!nomes.is_empty()) {
			Tex resto = (nomes.size() <= NA_LISTA ? Var(""_t) : Var(textos.at("e_mais").format(Var::dicio({{"n", nomes.size() - NA_LISTA}}))));
			linhas.append(textos.at("lista").at(degrau) + ", "_t.join(nomes.slice(0, NA_LISTA)) + resto);
		}
	}
	return "\n"_t.join(linhas);
}

Var Conversa::boneco(Tex id) {
	if (id == com && is_instance_valid_(figurante)) {
		return vila.chama("corpo_de", {figurante});
	}
	if (vila.at("moradas").at("id_do_companheiro") == id) {
		return vila.at("moradas").at("companheiro");
	}
	return (vila.at("moradas").at("dentro") == id && vila.at("moradas").at("dono") ? Var(vila.at("moradas").at("dono")) : Var(vila.at("moradas").chama("na_rua", {id})));
}

// --- Abrir a conversa --------------------------------------------------------
// O painel abre já. O médico chega mais perto e a câmera anda enquanto a pessoa fala.
void Conversa::chegar(Tex id, Var alguem) {
	com = id;
	figurante = alguem;
	vila.chama("abrir_painel", {});
	if (alguem.e_do_tipo("CharacterBody3D")) {
		alguem["estado"] = "conversa"_t;
		alguem["calado"] = 20.0;
		alguem["falta"] = maxf_(alguem.at("falta"), 5.0);  // depois da conversa, não sai correndo
		alguem.at("fala").chama("hide", {});
		vila["interlocutor"] = alguem;
		vila.at("gestos").chama("aproximar", {alguem.at("boneco")});
		return;
	}
	Fixo pessoa = boneco(id);
	if (pessoa && vila.at("interlocutor") != pessoa) {
		if (pessoa.contem("atento"_t)) {
			vila["interlocutor"] = pessoa;
			pessoa["atento"] = true;
		}
		vila.at("gestos").chama("aproximar", {pessoa});
	}
}

// O assunto de hoje, de textos/conversas.json. Com quem não quer ver você, primeiro vem a desculpa.
void Conversa::assunto(Tex id, Var alguem) {
	chegar(id, alguem);
	if (e_morador(id) && do_jogo("Partida").chama("nivel_de_afinidade", {id}) == "inimigo"_t) {
		de_mal(id);
		return;
	}
	Var conversa = do_jogo("Partida").chama("proxima_conversa", {id, vila.at("conversas").at(id)});
	// Quem lembra do que você fez começa a mesma conversa de outro jeito.
	Tex fala = (Historia::filtrar(conversa.get("lembra"_t, Var::lista({})), do_jogo("Partida").at("marcas")) + Var::lista({conversa})).at(0).at("fala");
	rodada(id, fala, conversa.at("respostas"), true);
}

// Uma rodada: a pessoa fala e você escolhe. Só na primeira o silêncio pesa: depois, você já respondeu.
void Conversa::rodada(Tex id, Tex fala, Var respostas, Bol primeira) {
	Var opcoes = Var::lista({});
	for (Var resposta : cada(Historia::filtrar(respostas, do_jogo("Partida").at("marcas")))) {
		// Só dá para dar as moedas que se tem, mesmo se a conversa der errado.
		Int gasto = mini_(Int(resposta.get("dinheiro"_t, 0)), Int(resposta.get("falha"_t, Var::dicio({})).get("dinheiro"_t, 0)));
		opcoes.append(Var::dicio({{"texto", com_a_chance(id, resposta)}, {"acao", funcao([this](Var a0, Var a1) { responder(a0, a1); }).bind(id, resposta)}, {"ativa", Var(do_jogo("Partida").at("dinheiro") + gasto) >= 0}}));
	}
	if (primeira) {
		opcoes.append(Var::dicio({{"texto", textos.at("ignorar")}, {"acao", funcao([this](Var a0) { ignorar(a0); }).bind(id)}}));
	}
	opcoes.append(Var::dicio({{"texto", (primeira ? Var(textos.at("embora")) : Var(textos.at("encerrar")))}, {"acao", funcao([this](Var a0) { deixar(a0); }).bind(id)}, {"sai", true}}));
	mostrar(id, fala, opcoes, (primeira ? Var(funcao([this](Var a0) { ignorar(a0); })) : Var(funcao([this](Var a0) { deixar(a0); }))).bind(id));
}

Tex Conversa::com_a_chance(Tex id, Var resposta) {
	if (resposta.has("jeito"_t)) {
		return escrever_chance(id, resposta.at("texto"), resposta.at("jeito"));
	}
	return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, resposta.at("texto"), (resposta.has("falha"_t) ? Var(do_jogo("Partida").chama("chance_escrita", {resposta})) : Var(""_t))}.valor();
}

Tex Conversa::escrever_chance(Tex id, Tex texto, Tex jeito) {
	return "%s     (%s)"_t % Var::lista({texto, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, textos.at("chances").at(jeito), do_jogo("Partida").chama("chance_do_jeito", {jeito, id})}.valor()});
}

// "calou" é o que acontece se o tempo acabar sem resposta.
void Conversa::mostrar(Tex id, Tex fala, Var opcoes, Var calou) {
	Flu segundos = do_jogo("Som").chama("falar", {voz(id), fala});
	if (boneco(id)) {
		vila.at("gestos").chama("falar", {boneco(id)});
	}
	if (opcoes.size() < CABEM) {  // a de ir embora continua sendo a última
		for (Var a_mais : cada(vila.at("perigo").at("rixa").chama("opcao", {(is_instance_valid_(figurante) ? Var(figurante) : Var(boneco(id)))}))) {
			opcoes.insert(opcoes.size() - 1, a_mais);
		}
	}
	EmOrdem{[&](const Var& o1, const Var& o2) { return vila.at("painel").chama("mostrar", {o1, o2, opcoes}); }, nome(id), fala + (e_morador(id) ? Var("\n\n"_t + como_vai(id)) : Var(""_t))}.valor();
	vila.at("painel").chama("ajudar", {textos.at("ajuda").format(Var::dicio({{"n", opcoes.size()}}))});
	vila.at("painel").chama("esperar", {segundos + Prosa::paciencia(fala, do_jogo("Partida").chama("afinidade", {id})), calou});
}

// --- Responder ---------------------------------------------------------------
void Conversa::responder(Tex id, Var resposta) {
	Int antes = do_jogo("Partida").at("dinheiro");
	Var efeito = do_jogo("Partida").chama("responder", {id, resposta});
	tinir(antes);
	// O que a pessoa responde pode trazer outra rodada: a lista "respostas" dentro da resposta.
	if (efeito.has("respostas"_t)) {
		rodada(id, efeito.at("fim"), efeito.at("respostas"), false);
	} else {
		seguir(id, efeito.at("fim"));
	}
}

// O silêncio também é resposta: o assunto passa, e a pessoa repara.
void Conversa::ignorar(Tex id) {
	do_jogo("Partida").chama("ignorar", {id});
	EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return vila.chama("despedir_falando", {o1, o2, o3}); }, boneco(id), voz(id), frases(id).at("ignorar")}.valor();
}

// Encerrar no meio não gasta o assunto: ele espera por você.
void Conversa::deixar(Tex id) {
	EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return vila.chama("despedir_falando", {o1, o2, o3}); }, boneco(id), voz(id), frases(id).at("deixado")}.valor();
}

// A pessoa disse o que tinha a dizer. Se ainda há o que fazer com ela, a conversa continua. Senão, acaba sozinha.
void Conversa::seguir(Tex id, Tex fala) {
	Var opcoes = Var::lista({});
	if (e_morador(id)) {
		opcoes = caminhos(id);
	}
	if (opcoes.is_empty()) {
		EmOrdem{[&](const Var& o1, const Var& o2) { return vila.chama("despedir_falando", {o1, o2, fala}); }, boneco(id), voz(id)}.valor();
		return;
	}
	opcoes.append(Var::dicio({{"texto", textos.at("embora")}, {"acao", vila.at("fechar_painel")}, {"sai", true}}));
	mostrar(id, fala, opcoes, vila.at("fechar_painel"));
}

void Conversa::tinir(Int antes) {
	if (do_jogo("Partida").at("dinheiro") != antes) {
		do_jogo("Som").chama("tocar", {"moeda"_t});
	}
	vila.at("perigo").chama("policiar", {});
}

// --- Conversa solta ----------------------------------------------------------
// Sem assunto marcado: o que dá para pedir, tentar ou oferecer.
void Conversa::solta(Tex id, Tex fala, Var alguem) {
	chegar(id, alguem);
	if (do_jogo("Partida").chama("nivel_de_afinidade", {id}) == "inimigo"_t) {
		de_mal(id);
	} else {
		seguir(id, fala);
	}
}

Bol Conversa::tem_caminho(Tex id) {
	return (do_jogo("Partida").chama("nivel_de_afinidade", {id}) == "inimigo"_t && !do_jogo("Partida").at("feito_hoje").contem("perdao:"_t + id)) || caminhos(id).any(funcao([=](Var opcao) -> Var { return opcao.get("ativa"_t, true); }));
}

Var Conversa::caminhos(Tex id) {
	Var opcoes = Var::lista({});
	if (id == "Joao"_t && vila.at("joao").chama("espera_pergunta", {})) {
		opcoes.append(Var::dicio({{"texto", vila.at("joao").at("textos").at("depois")}, {"acao", funcao([this]() { perguntar_o_resto(); })}}));
	}
	Var favor = vila.at("moradas").chama("favor_daqui", {id});
	if (favor && favor.has("intimidade"_t) && do_jogo("Partida").at("favor") == ""_t) {
		opcoes.append(Var::dicio({{"texto", textos.at("favor").format(Var::dicio({{"nome", apelido(id)}}))}, {"acao", vila.at("moradas").at("pedir").bind(favor)}}));
	}
	for (Tex degrau : cada(Var::lista({"amigo"_t, "compadre"_t}))) {
		Var pedido = frases(id).at("pedidos").at(degrau);
		Int dias = do_jogo("Partida").chama("dias_para_pedir", {id, degrau});
		if (!do_jogo("Partida").chama("tem_afinidade", {id, degrau})) {
			// Mostra só o próximo degrau, para dar vontade de chegar lá.
			opcoes.append(Var::dicio({{"texto", "%s     (%s)"_t % Var::lista({pedido.at("texto"), textos.at("so_para").at(degrau)})}, {"ativa", false}, {"acao", vila.at("fechar_painel")}}));
			break;
		}
		Tex quando = (dias == 0 ? Var(""_t) : Var("     (%s)"_t % (dias == 1 ? Var(textos.at("amanha")) : Var(textos.at("daqui_a").format(Var::dicio({{"dias", dias}}))))));
		opcoes.append(Var::dicio({{"texto", pedido.at("texto") + quando}, {"ativa", dias == 0}, {"acao", funcao([this](Var a0, Var a1, Var a2) { pedir(a0, a1, a2); }).bind(id, degrau, pedido)}}));
	}
	opcoes.append_array(vila.at("vida").chama("opcoes_da_prosa", {id}));
	opcoes.append_array(vila.at("caminhos").chama("opcoes_da_prosa", {id}));
	opcoes.append_array(vila.at("borboleta").at("socorro").chama("caminhos", {id}));
	if (!do_jogo("Partida").at("feito_hoje").contem("jeito:"_t + id)) {
		for (Tex jeito : cada(textos.at("jeitos"))) {
			opcoes.append(Var::dicio({{"texto", escrever_chance(id, textos.at("jeitos").at(jeito), jeito)}, {"acao", funcao([this](Var a0, Var a1) { tentar(a0, a1); }).bind(id, jeito)}}));
		}
	}
	opcoes.append_array(vila.at("politica").chama("caminhos", {id}));
	if (!opcoes.any(funcao([=](Var opcao) -> Var {
		// Se nada disso serve agora, não há o que escolher.
		return opcao.get("ativa"_t, true);
	}))) {
		opcoes.clear();
	}
	return opcoes;
}

// Quem desmascarou Seu João conserta com a pergunta que ele mais gosta de ouvir.
void Conversa::perguntar_o_resto() {
	do_jogo("Partida").chama("ouvir_conto", {"perguntou"_t});
	seguir("Joao"_t, vila.at("joao").at("textos").at("curou"));
}

void Conversa::pedir(Tex id, Tex degrau, Var pedido) {
	Int antes = do_jogo("Partida").at("dinheiro");
	do_jogo("Partida").chama("pedir_a", {id, degrau, pedido});
	tinir(antes);
	seguir(id, pedido.at("fim"));
}

void Conversa::tentar(Tex id, Tex jeito) {
	Int antes = do_jogo("Partida").at("dinheiro");
	Bol deu = do_jogo("Partida").chama("falar_solto", {jeito, id});
	tinir(antes);
	Tex fala = frases(id).at(jeito).at((deu ? Var("sim"_t) : Var("nao"_t)));
	if (do_jogo("Partida").chama("nivel_de_afinidade", {id}) == "inimigo"_t) {
		EmOrdem{[&](const Var& o1, const Var& o2) { return vila.chama("despedir_falando", {o1, o2, fala}); }, boneco(id), voz(id)}.valor();  // acabou a conversa, e não foi você quem acabou
	} else {
		seguir(id, fala);
	}
}

// --- Quem não quer ver você --------------------------------------------------
void Conversa::de_mal(Tex id) {
	Tex fala = (vila.at("moradas").at("fichas").has(id) ? Var(vila.at("moradas").at("fichas").at(id).at("falas").at("frio")) : Var(frases(id).at("ignorar")));
	Var opcoes = Var::lista({});
	if (!do_jogo("Partida").at("feito_hoje").contem("perdao:"_t + id)) {
		opcoes.append(Var::dicio({{"texto", escrever_chance(id, textos.at("desculpa"), "convencer"_t)}, {"acao", funcao([this](Var a0) { desculpar(a0); }).bind(id)}}));
	}
	if (!do_jogo("Partida").at("feito_hoje").contem("jeito:"_t + id)) {
		opcoes.append(Var::dicio({{"texto", escrever_chance(id, textos.at("jeitos").at("intimidar"), "intimidar"_t)}, {"acao", funcao([this](Var a0, Var a1) { tentar(a0, a1); }).bind(id, "intimidar"_t)}}));
	}
	opcoes.append_array(vila.at("borboleta").at("socorro").chama("caminhos", {id}));
	opcoes.append_array(vila.at("politica").chama("caminhos", {id}));  // com um inimigo também se negocia
	if (opcoes.is_empty()) {
		EmOrdem{[&](const Var& o1, const Var& o2) { return vila.chama("despedir_falando", {o1, o2, fala}); }, boneco(id), voz(id)}.valor();
		return;
	}
	opcoes.append(Var::dicio({{"texto", textos.at("embora")}, {"acao", vila.at("fechar_painel")}, {"sai", true}}));
	mostrar(id, fala, opcoes, vila.at("fechar_painel"));
}

void Conversa::desculpar(Tex id) {
	EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return vila.chama("despedir_falando", {o1, o2, o3}); }, boneco(id), voz(id), textos.at("perdao").at((do_jogo("Partida").chama("pedir_perdao", {id}) ? Var("sim"_t) : Var("nao"_t)))}.valor();
}

static const Classe::Registro registro_Conversa("conversa", {
	{"new", [](const Args&) -> Var { return novo<Conversa>(); }},
}, &Conversa::preparar);

Conversa::Conversa() {
	preparar();
}

static const Campos<Conversa>& campos_Conversa() {
	static const Campos<Conversa> tabela = {
		{"vila", campo<&Conversa::vila>()},
		{"textos", campo<&Conversa::textos>()},
		{"gente", campo<&Conversa::gente>()},
		{"com", campo<&Conversa::com>()},
		{"figurante", campo<&Conversa::figurante>()},
		{"CABEM", {[](const Conversa&) -> Var { return Conversa::CABEM; }, nullptr}},
		{"NA_LISTA", {[](const Conversa&) -> Var { return Conversa::NA_LISTA; }, nullptr}},
		{"Prosa", {[](const Conversa&) -> Var { return Classe::de("prosa"); }, nullptr}},
		{"Historia", {[](const Conversa&) -> Var { return Classe::de("historia"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Conversa>& metodos_Conversa() {
	static const Metodos<Conversa> tabela = {
		{"comecar", [](Conversa& e, const Args& a) -> Var { return (e.comecar(a[0]), Var()); }},
		{"frases", [](Conversa& e, const Args& a) -> Var { return Var(e.frases(a[0])); }},
		{"nome", [](Conversa& e, const Args& a) -> Var { return Var(e.nome(a[0])); }},
		{"apelido", [](Conversa& e, const Args& a) -> Var { return Var(e.apelido(a[0])); }},
		{"voz", [](Conversa& e, const Args& a) -> Var { return Var(e.voz(a[0])); }},
		{"e_morador", [](Conversa& e, const Args& a) -> Var { return Var(e.e_morador(a[0])); }},
		{"como_vai", [](Conversa& e, const Args& a) -> Var { return Var(e.como_vai(a[0])); }},
		{"quem_gosta", [](Conversa& e, const Args& a) -> Var { return Var(e.quem_gosta()); }},
		{"boneco", [](Conversa& e, const Args& a) -> Var { return Var(e.boneco(a[0])); }},
		{"chegar", [](Conversa& e, const Args& a) -> Var { return a.size() <= 1 ? (e.chegar(a[0]), Var()) : (e.chegar(a[0], a[1]), Var()); }},
		{"assunto", [](Conversa& e, const Args& a) -> Var { return a.size() <= 1 ? (e.assunto(a[0]), Var()) : (e.assunto(a[0], a[1]), Var()); }},
		{"rodada", [](Conversa& e, const Args& a) -> Var { return (e.rodada(a[0], a[1], a[2], a[3]), Var()); }},
		{"com_a_chance", [](Conversa& e, const Args& a) -> Var { return Var(e.com_a_chance(a[0], a[1])); }},
		{"escrever_chance", [](Conversa& e, const Args& a) -> Var { return Var(e.escrever_chance(a[0], a[1], a[2])); }},
		{"mostrar", [](Conversa& e, const Args& a) -> Var { return (e.mostrar(a[0], a[1], a[2], a[3]), Var()); }},
		{"responder", [](Conversa& e, const Args& a) -> Var { return (e.responder(a[0], a[1]), Var()); }},
		{"ignorar", [](Conversa& e, const Args& a) -> Var { return (e.ignorar(a[0]), Var()); }},
		{"deixar", [](Conversa& e, const Args& a) -> Var { return (e.deixar(a[0]), Var()); }},
		{"seguir", [](Conversa& e, const Args& a) -> Var { return (e.seguir(a[0], a[1]), Var()); }},
		{"tinir", [](Conversa& e, const Args& a) -> Var { return (e.tinir(a[0]), Var()); }},
		{"solta", [](Conversa& e, const Args& a) -> Var { return a.size() <= 2 ? (e.solta(a[0], a[1]), Var()) : (e.solta(a[0], a[1], a[2]), Var()); }},
		{"tem_caminho", [](Conversa& e, const Args& a) -> Var { return Var(e.tem_caminho(a[0])); }},
		{"caminhos", [](Conversa& e, const Args& a) -> Var { return Var(e.caminhos(a[0])); }},
		{"perguntar_o_resto", [](Conversa& e, const Args& a) -> Var { return (e.perguntar_o_resto(), Var()); }},
		{"pedir", [](Conversa& e, const Args& a) -> Var { return (e.pedir(a[0], a[1], a[2]), Var()); }},
		{"tentar", [](Conversa& e, const Args& a) -> Var { return (e.tentar(a[0], a[1]), Var()); }},
		{"de_mal", [](Conversa& e, const Args& a) -> Var { return (e.de_mal(a[0]), Var()); }},
		{"desculpar", [](Conversa& e, const Args& a) -> Var { return (e.desculpar(a[0]), Var()); }},
	};
	return tabela;
}

Var Conversa::le(const Var& nome) const { if (!campos_Conversa().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Conversa(), *this, nome); }
void Conversa::por(const Var& nome, const Var& valor) { if (!campos_Conversa().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Conversa(), *this, nome, valor); }
Var Conversa::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Conversa(), *this, nome, a); }
bool Conversa::tem(const std::string& nome) const { return campos_Conversa().count(nome) > 0 || No::tem(nome); }
bool Conversa::tem_metodo(const std::string& nome) const { return metodos_Conversa().count(nome) > 0; }

}  // namespace doutor
