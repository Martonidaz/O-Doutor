// Escrito por ferramentas/gd_para_cpp.py a partir de aldeia/aldeia.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Aldeia.h"

#include "Jogo/Bichos.h"
#include "Jogo/Boneco.h"
#include "Jogo/Casos.h"
#include "Jogo/Cidades.h"
#include "Jogo/Convivio.h"
#include "Jogo/Doencas.h"
#include "Jogo/Quadro.h"
#include "Jogo/Tempo.h"

namespace doutor {

// A vila sem o desenho: o que há perto do doutor, o que a tecla E faz ali e o que se lê na tela.
// É a parte de vila/vila.gd que não depende do motor. O Unreal só mostra o que está aqui dentro.
// As funções da lista abaixo são copiadas do jogo por ferramentas/gd_para_cpp.py. As outras são desta versão.
// recorta vila/vila.gd: ficha_de contar faixa tem_conversa conversar chamado propor argumento aceitar dizer
// recorta vila/vila.gd: abrir_bancada abrir_venenos explicar_milagre hora_de_agora despedir_falando festejar quadro_da_vez quadro_na_rua

Var Aldeia::ALCANCE;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Aldeia::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ALCANCE = 2.6;
}

// metros: a que distância dá para conversar
// --- O que o motor lê a cada quadro
// é a hora de mostrar a tela da consulta
// a noite passou: o motor arruma a rua de novo
// virou a tarde ou a noite: uns entraram em casa e outros saíram
// com um painel aberto, o doutor não anda
// o texto no alto da tela
// a fala de quem está na rua
// a parte do dia para a qual a rua foi arrumada
// de que o sol está para nascer
// [lugar, giro]: o motor põe o doutor ali e esvazia a lista
// com quem o doutor está falando
// o nome de cada doente e o que a doença faz com ele: regras/quadro.gd
// --- O que o motor conta
// onde fica cada coisa, de Dados/mundo.json
// onde ele está agora
// os bichos e quem passa
// o que se lê quando um bicho aceita ou recusa: textos/animais.json
// O que ainda não veio para esta versão responde "nada" a tudo.
void Aldeia::comecar(Var onde, Var tela) {
	lugares = onde;
	painel = tela;
	textos = ler("vila"_t);
	textos_da_consulta = ler("consulta"_t);
	textos_dos_casos = ler("atendimentos"_t);
	conversas = ler("conversas"_t);
	perigos = ler("perigo"_t);
	donos = ler("animais"_t);
	rua.chama("comecar", {lugares});
	sentimentos["textos"] = ler("sentimentos"_t);
	asseio["textos"] = ler("asseio"_t);
	noticias.chama("set_meta", {"texto"_t, ""_t});
	legenda.chama("set_meta", {"texto"_t, ""_t});
	falta.chama("comecar", {eu()});
	Fixo moradores = novo<No>();
	moradores["name"] = "Moradores"_t;
	chama("add_child", {moradores});
	for (Tex nome : cada(textos.at("moradores"))) {
		Fixo novo_ = novo<Boneco>();
		novo_["name"] = nome;
		moradores.chama("add_child", {novo_});
	}
	prosa.chama("comecar", {eu()});
	caderno.chama("comecar", {eu()});
	joao.chama("comecar", {eu()});
	vida.chama("comecar", {eu()});
	amanhecer();
}

Var Aldeia::ler(Tex nome) {
	return JSON::parse_string(FileAccess::get_file_as_string("res://textos/%s.json"_t % nome));
}

// O que muda de um dia para o outro.
void Aldeia::amanhecer() {
	moradas.chama("comecar", {eu()});
	visitas = Var::lista({});
	for (Var caso : cada(do_jogo("Partida").at("noticias"))) {
		visitas.append(Var::dicio({{"caso", caso}, {"ficha", ficha_de(caso.at("paciente"))}}));
	}
	avisar("\n"_t.join(do_jogo("Partida").at("noticias").map(funcao([this](Var a0) -> Var { return contar(a0); }))));
	ver_os_doentes();
	dizer_o_objetivo();
	leva_para = Var::lista({ponto(lugares.at("doutor")), 0.0});
	if (do_jogo("Partida").at("acordar_em") != Vector3::INF_) {  // não dormiu: o dia nasceu com ele onde estava
		leva_para = Var::lista({do_jogo("Partida").at("acordar_em"), 0.0});
		do_jogo("Partida")["acordar_em"] = Vector3::INF_;
	}
	periodo = moradas.chama("quando", {});
	avisou = hora_de_agora() >= Tempo::TARDE_DEMAIS;
	amanheceu.emit({});
}

// --- O relógio ---------------------------------------------------------------
// Como em vila/relogio.gd, sem a tela que pisca: um minuto de verdade é uma hora na vila. Numa conversa, a hora espera.
void Aldeia::passar(Flu segundos) {
	rua.chama("passar", {segundos, doutor, hora_de_agora()});  // a vida da rua não espera a conversa acabar
	if (conversando || !do_jogo("Partida").at("relogio_ligado")) {
		return;
	}
	do_jogo("Partida")["relogio"] = minf_(hora_de_agora() + segundos * Tempo::HORAS_POR_SEGUNDO, Tempo::AMANHECE);
	if (do_jogo("Partida").at("relogio") >= Tempo::AMANHECE) {
		virar_a_noite();
	} else if (do_jogo("Partida").chama("tem_paciente", {}) && do_jogo("Partida").at("relogio") >= Tempo::ANOITECE) {
		anoitecer();
	} else if (moradas.chama("quando", {}) != periodo) {
		arrumar_a_rua();
	} else if (!avisou && do_jogo("Partida").at("relogio") >= Tempo::TARDE_DEMAIS) {
		avisou = true;
		avisar(textos.at("relogio").at("tarde_demais"));
	}
	comentar(segundos);
}

void Aldeia::arrumar_a_rua() {
	periodo = moradas.chama("quando", {});
	mudou_a_rua.emit({});
}

// Quem esperava no alpendre vai para casa e volta amanhã.
void Aldeia::anoitecer() {
	Tex quem = textos_da_consulta.at("pacientes").at(do_jogo("Partida").at("fila").at(0)).at("nome");
	Int foram = do_jogo("Partida").chama("fechar_o_consultorio", {});
	ver_os_doentes();
	arrumar_a_rua();
	dizer_o_objetivo();
	avisar((foram == 1 ? Var(textos.at("relogio").at("foi_embora")) : Var(textos.at("relogio").at("foram_embora"))).format(Var::dicio({{"nome", quem}, {"quantos", foram}})));
}

// O sol nasceu com o doutor acordado. Em casa, o dia começa como sempre.
void Aldeia::virar_a_noite() {
	do_jogo("Partida").chama("virar_a_noite", {});
	if (doutor.at("x") < 60) {
		do_jogo("Partida")["acordar_em"] = doutor;
	}
	do_jogo("Partida").chama("guardar", {});
	amanhecer();
}

void Aldeia::dizer_o_objetivo() {
	if (!do_jogo("Partida").chama("tem_paciente", {})) {
		objetivo = textos.at("depois");
		return;
	}
	Var ficha = textos_da_consulta.at("pacientes").at(do_jogo("Partida").at("fila").at(0));
	objetivo = textos.at("objetivo").format(Var::dicio({{"nome", ficha.at("nome")}, {"cidade", Cidades::LISTA.at(do_jogo("Partida").at("cidade")).at("nome")}}));
	Var vez = do_jogo("Partida").chama("atendimento", {});
	Tex qual = (vez.at("volta") ? Var("volta"_t) : Var(vez.at("tipo")));
	if (textos_dos_casos.at("objetivo").has(qual)) {
		objetivo = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, Cidades::LISTA.at(do_jogo("Partida").at("cidade")).at("nome") + ". "_t, textos_dos_casos.at("objetivo").at(qual).format(Var::dicio({{"nome", ficha.at("nome")}, {"bicho", textos_dos_casos.at("bichos").get(vez.get("bicho"_t, ""_t), ""_t)}, {"ferida", (vez.at("tipo") == "ferida"_t ? Var(Casos::nome_de(vez.at("doenca"))) : Var(""_t))}}))}.valor();
	}
}

// Um lugar do arquivo são 12 números. Os três últimos dizem onde, em metros.
Var Aldeia::ponto(Var medidas) {
	return Var::vector3(medidas.at(9), medidas.at(10), medidas.at(11));
}

void Aldeia::avisar(Tex texto) {
	noticias.chama("set_meta", {"texto"_t, texto});
}

void Aldeia::legendar(Var _pessoa, Tex quem, Tex texto) {
	legenda.chama("set_meta", {"texto"_t, texto});
	legenda.chama("set_meta", {"segundos"_t, EmOrdem{[&](const Var& o1, const Var& o2) { return maxf_(o1, o2); }, do_jogo("Som").chama("falar", {quem, texto}), 1.5 + texto.length() / 16.0}.valor()});
}

// --- O que a tecla E faz --------------------------------------------------------
Var Aldeia::alvos() {
	Var lista = Var::lista({});
	if (moradas.at("dentro") != ""_t) {
		return lista;  // a visita inteira acontece no painel
	}
	if (do_jogo("Partida").chama("tem_paciente", {})) {
		Var ficha = textos_da_consulta.at("pacientes").at(do_jogo("Partida").at("fila").at(0));
		lista.append(Var::dicio({{"onde", ponto(lugares.at("doente"))}, {"dica", textos.at("falar").format(ficha)}, {"acao", funcao([this]() { abrir_consulta(); })}}));
	}
	for (Tex quem : cada(lugares.at("moradores"))) {
		if (do_jogo("Partida").chama("vivo", {quem}) && textos.at("nomes").has(quem) && !moradas.chama("em_casa", {quem})) {
			lista.append(alvo_do_morador(quem, ponto(lugares.at("moradores").at(quem))));
		}
	}
	for (Tex id : cada(moradas.at("portas"))) {
		Int casa = moradas.at("portas").at(id);
		lista.append(Var::dicio({{"onde", ponto(lugares.at("casas").at(casa))}, {"dica", moradas.at("fichas").at(id).at("dica")}, {"acao", funcao([this](Var a0) { bater(a0); }).bind(id)}, {"alcance", 1.2}, {"cede", 1.0}}));
	}
	for (Int i : cada(lugares.at("ervas").size())) {
		if (!do_jogo("Partida").at("feito_hoje").contem("Erva%d"_t % (i + 1))) {
			lista.append(Var::dicio({{"onde", ponto(lugares.at("ervas").at(i))}, {"dica", textos.at("colher")}, {"acao", funcao([this](Var a0) { colher(a0); }).bind("Erva%d"_t % (i + 1))}}));
		}
	}
	for (Var bicho : cada(rua.chama("mais_perto", {doutor}))) {
		if (Bichos::manso(bicho.at("tipo")) && textos.at("afagar").has(bicho.at("tipo"))) {
			lista.append(Var::dicio({{"onde", bicho.at("onde")}, {"dica", textos.at("afagar").at(bicho.at("tipo"))}, {"acao", funcao([this](Var a0) { afagar(a0); }).bind(bicho)}, {"cede", 1.2}}));
		}
	}
	lista.append(Var::dicio({{"onde", ponto(lugares.at("porta_do_bento"))}, {"dica", textos.at("entrar")}, {"acao", funcao([this]() { entrar(); })}}));
	lista.append(Var::dicio({{"onde", ponto(lugares.at("saida"))}, {"dica", textos.at("sair")}, {"acao", funcao([this]() { sair(); })}}));
	lista.append(Var::dicio({{"onde", ponto(lugares.at("bancada"))}, {"dica", textos.at("bancada")}, {"acao", funcao([this]() { abrir_bancada(); })}}));
	lista.append(Var::dicio({{"onde", ponto(lugares.at("cama"))}, {"dica", textos.at("deitar")}, {"acao", funcao([this]() { dormir(); })}}));
	return lista;
}

Var Aldeia::alvo_do_morador(Tex quem, Var onde) {
	if (quem == "Nicolau"_t) {
		return Var::dicio({{"onde", onde}, {"dica", textos.at("comprar")}, {"acao", funcao([this]() { abrir_loja(); })}});
	}
	if (textos.at("tratos").has(quem) && do_jogo("Partida").at("promessa") == ""_t && do_jogo("Partida").chama("tem_paciente", {})) {
		return Var::dicio({{"onde", onde}, {"dica", textos.at("conversar").format(Var::dicio({{"nome", textos.at("nomes").at(quem)}}))}, {"acao", funcao([this](Var a0) { propor(a0); }).bind(quem)}});
	}
	if (tem_conversa(quem)) {
		return Var::dicio({{"onde", onde}, {"dica", textos.at("conversar").format(Var::dicio({{"nome", textos.at("nomes").at(quem)}}))}, {"acao", Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 1 ? (conversar(a[0]), Var()) : (conversar(a[0], a[1]), Var()); }).bind(quem)}});
	}
	return Var::dicio({{"onde", onde}, {"dica", textos.at("falar").format(Var::dicio({{"nome", textos.at("nomes").at(quem)}}))}, {"acao", funcao([this](Var a0) { prosear_solto(a0); }).bind(quem)}});
}

// O assunto de hoje acabou, mas ninguém fica mudo.
void Aldeia::prosear_solto(Tex quem) {
	Var frases = (quem == "Joao"_t ? Var(joao.chama("frases", {})) : Var(textos.at("prosa").at(quem)));
	Tex frase = EmOrdem{[&](const Var& o1, const Var& o2) { return Tempo::saudar(o1, o2); }, frases.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, do_jogo("Partida").at("dado").chama("randi", {}), frases.size()}.valor()), hora_de_agora()}.valor();
	if (prosa.chama("tem_caminho", {quem})) {
		prosa.chama("solta", {quem, frase});
	} else {
		legendar(Var(), textos.at("nomes").at(quem), textos.at("disse").format(Var::dicio({{"nome", textos.at("nomes").at(quem)}, {"frase", frase}})));
	}
}

// O alvo mais próximo dentro do alcance, ou um dicionário vazio. Mede só no chão.
Var Aldeia::alvo_perto() {
	Fixo melhor = Var::dicio({});
	Fixo menor = INF_;
	if (conversando) {
		return melhor;
	}
	for (Var alvo : cada(alvos())) {
		Fixo metros = Var::vector2(alvo.at("onde").at("x") - doutor.at("x"), alvo.at("onde").at("z") - doutor.at("z")).length();
		if (metros > alvo.get("alcance"_t, ALCANCE)) {
			continue;
		}
		metros += alvo.get("cede"_t, 0.0);
		if (metros < menor) {
			menor = metros;
			melhor = alvo;
		}
	}
	return melhor;
}

void Aldeia::agir() {
	Fixo alvo = alvo_perto();
	if (alvo) {
		alvo.at("acao").call();
	}
}

// --- A consulta ------------------------------------------------------------------
void Aldeia::abrir_consulta() {
	abrir_painel();
	abriu_consulta.emit({});
}

void Aldeia::acabou_a_consulta() {
	fechar_painel();
	ver_os_doentes();
	dizer_o_objetivo();
}

// Quem espera mostra a doença que o doutor vai encontrar na consulta. Quem já foi tratado melhora, ou piora, à vista de todos.
void Aldeia::ver_os_doentes() {
	quadros = Var::dicio({});
	for (Tex id : cada(do_jogo("Partida").at("prontuario"))) {
		EmOrdem{[&](const Var& o1, const Var& o2) { return anotar(o1, o2); }, ficha_de(id).get("nome"_t, id), quadro_na_rua(id)}.valor();
	}
	if (do_jogo("Partida").chama("tem_paciente", {})) {
		Var ficha = textos_da_consulta.at("pacientes").at(do_jogo("Partida").at("fila").at(0));
		EmOrdem{[&](const Var& o1, const Var& o2) { return anotar(o1, o2); }, ficha.at("nome"), EmOrdem{[&](const Var& o1, const Var& o2) { return quadro_da_vez(o1, o2); }, do_jogo("Partida").chama("atendimento", {}), ficha.at("id")}.valor()}.valor();
	}
}

void Aldeia::anotar(Tex nome, Var quadro) {
	quadros.erase(nome);
	if (!quadro.is_empty()) {
		quadros[nome] = quadro;
	}
}

// O remédio foi dado: a tela da consulta conta o que o doutor fez, e quem foi tratado muda na hora.
void Aldeia::encenar(Tex acao, Var quem) {
	if (acao != "admitir"_t && quadros.has(quem.at("nome"))) {
		quadros[quem.at("nome")] = Quadro::aliviado(quadros.at(quem.at("nome")), acao);
		mudou_a_rua.emit({});
	}
}

// --- A rua -----------------------------------------------------------------------
void Aldeia::abrir_painel() {
	legenda.chama("set_meta", {"texto"_t, ""_t});
	conversando = true;
}

void Aldeia::fechar_painel(Bol cala) {
	painel.chama("hide", {});
	if (cala) {
		do_jogo("Som").chama("calar", {});
	}
	interlocutor = Var();
	conversando = false;
	moradas.chama("voltar_a_sala", {});
}

void Aldeia::bater(Tex id) {
	do_jogo("Som").chama("tocar", {"madeira"_t});
	for (Var visita : cada(visitas)) {
		if (visita.at("ficha").at("id") == id && !visita.at("caso").at("visitado")) {
			visitar(visita);
			return;
		}
	}
	moradas.chama("chamar", {id});
}

void Aldeia::visitar(Var visita) {
	do_jogo("Partida").chama("visitar", {visita.at("caso")});
	avisar((do_jogo("Partida").chama("vivo", {visita.at("ficha").at("id")}) ? Var(textos.at("visita").format(visita.at("ficha"))) : Var(textos_dos_casos.at("luto").at("visita").format(visita.at("ficha")))));
	if (visita.at("caso").at("desfecho") == "milagre"_t) {
		explicar_milagre(visita.at("ficha"));
	}
}

// Como em vila/montarias.gd. A mordida vem com a etapa das lutas: por enquanto, quem não quer carinho só se afasta.
void Aldeia::afagar(Var bicho) {
	if (Bichos::fazer_carinho(do_jogo("Partida"), bicho.at("nome"), bicho.at("tipo")) == "aceitou"_t) {
		bicho.chama("receber_carinho", {});
		avisar(textos.at("afagou").at(bicho.at("tipo")));
		return;
	}
	do_jogo("Partida").at("feito_hoje").append("recusou:"_t + bicho.at("nome"));
	bicho.chama("fugir", {1.5, doutor - bicho.at("onde"), 5.0});
	avisar(donos.at("bicho").at("recusou").at(bicho.at("tipo")));
}

// Quem passa comenta a fama do doutor, o tempo ou a roupa dele, como em vila/gente.gd.
void Aldeia::comentar(Flu segundos) {
	if (legenda.chama("get_meta", {"texto"_t}) != ""_t) {
		return;
	}
	Fixo alguem = rua.chama("quem_comenta", {segundos, doutor, hora_de_agora()});
	if (alguem == Var()) {
		return;
	}
	Tex assunto = do_jogo("Partida").at("Estado").chama("comentario", {do_jogo("Partida").chama("estados", {})});
	Var frases = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, textos.at("passantes").at(faixa(do_jogo("Partida").at("fama"), 40, 60)), textos.at("passantes").get(Tempo::tempo_do_dia(do_jogo("Partida").at("dia"), do_jogo("Partida").at("ano")), Var::lista({}))}.valor();
	if (assunto != ""_t) {
		frases = textos.at("passantes").at(assunto);
	}
	Tex frase = EmOrdem{[&](const Var& o1, const Var& o2) { return Tempo::saudar(o1, o2); }, frases.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, rua.at("dado").chama("randi", {}), frases.size()}.valor()), hora_de_agora()}.valor();
	legendar(Var(), alguem.at("voz"), frase);
	legenda.chama("set_meta", {"texto"_t, "\"%s\""_t % frase});
}

void Aldeia::colher(Tex erva) {
	do_jogo("Partida").chama("colher", {erva});
	avisar(textos.at("colheu"));
}

void Aldeia::entrar() {
	do_jogo("Som").chama("tocar", {"porta_abre"_t});
	leva_para = Var::lista({ponto(lugares.at("entrada")), 0.0});
}

void Aldeia::sair() {
	do_jogo("Som").chama("tocar", {"porta_abre"_t});
	leva_para = Var::lista({ponto(lugares.at("na_rua")), PI_ / 2});
}

void Aldeia::preparar(Tex receita) {
	do_jogo("Partida").chama("preparar", {receita});
	do_jogo("Som").chama("tocar", {"liquido"_t});
	abrir_bancada();
}

// Como em vila/vila.gd, sem as armas escondidas: elas vêm com a etapa das lutas.
void Aldeia::abrir_loja() {
	abrir_painel();
	Var frases = textos.at("painel_loja");
	Var opcoes = Var::lista({});
	for (Tex item : cada(do_jogo("Partida").at("LOJA"))) {
		if (!folclore.chama("a_venda", {item})) {
			continue;
		}
		Fixo preco = "%d moedas"_t % do_jogo("Partida").at("LOJA").at(item);
		if (do_jogo("Partida").at("itens").contem(item)) {
			preco = frases.at("comprado");
		} else if (do_jogo("Partida").at("feito_hoje").contem(item)) {
			preco = frases.at("hoje");
		}
		opcoes.append(Var::dicio({{"texto", "%s     (%s)"_t % Var::lista({frases.at(item), preco})}, {"ativa", do_jogo("Partida").chama("pode_comprar", {item})}, {"acao", funcao([this](Var a0) { comprar(a0); }).bind(item)}}));
	}
	if (tem_conversa("Nicolau"_t)) {
		opcoes.append(Var::dicio({{"texto", moradas.at("textos").at("opcoes").at("assunto")}, {"acao", Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 1 ? (conversar(a[0]), Var()) : (conversar(a[0], a[1]), Var()); }).bind("Nicolau"_t)}}));
	} else if (prosa.chama("tem_caminho", {"Nicolau"_t})) {
		opcoes.append(Var::dicio({{"texto", prosa.at("textos").at("conversar").format(Var::dicio({{"nome", "Nicolau"_t}}))}, {"acao", prosa.at("solta").bind("Nicolau"_t, moradas.at("fichas").at("Nicolau").at("cafe").at(0))}}));
	}
	opcoes.append(Var::dicio({{"texto", frases.at("fechar")}, {"acao", Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 0 ? (fechar_painel(), Var()) : (fechar_painel(a[0]), Var()); })}, {"sai", true}}));
	painel.chama("mostrar", {frases.at("titulo"), frases.at("texto").format(Var::dicio({{"dinheiro", do_jogo("Partida").at("dinheiro")}})), opcoes});
}

void Aldeia::comprar(Tex item) {
	do_jogo("Partida").chama("comprar", {item});
	do_jogo("Som").chama("tocar", {"moeda"_t});
	abrir_loja();
}

void Aldeia::misturar_na_mesa(Bol _com_erva) {
	do_jogo("Som").chama("tocar", {"liquido"_t});
}

void Aldeia::arrumar_prateleira() {
}

Var Aldeia::corpo_de(Var alguem) {
	return alguem;
}

void Aldeia::dormir() {
	if (do_jogo("Partida").chama("tem_paciente", {})) {
		avisar(textos.at("ainda_nao"));
		return;
	}
	do_jogo("Partida").chama("dormir", {});
	do_jogo("Partida").chama("guardar", {});
	amanhecer();
}

Var Aldeia::ficha_de(Tex id) {
	for (Var candidato : cada(textos_da_consulta.at("pacientes"))) {
		if (candidato.at("id") == id) {
			return candidato;
		}
	}
	return Var::dicio({});
}

// Transforma um caso guardado pela Partida na frase que a vila conta.
Tex Aldeia::contar(Var caso) {
	Fixo quem = ficha_de(caso.at("paciente"));
	Var frases = textos_da_consulta.at("noticias");
	Tex chave = (caso.at("desfecho") == "milagre"_t ? Var("milagre"_t) : Var(caso.at("acao") + "_"_t + caso.at("desfecho")));
	Tex bicho = textos_dos_casos.at("bichos").get(caso.get("bicho"_t, ""_t), ""_t).get_slice(" "_t, 1).capitalize();
	Tex modelo = textos_dos_casos.at("noticias").get(caso.get("tipo"_t, ""_t), Var::dicio({})).get(chave, frases.at(chave));
	modelo = textos_dos_casos.at("noticias_da_doenca").get(caso.at("doenca"), Var::dicio({})).get(chave, modelo);
	Tex frase = modelo.format(quem).format(Var::dicio({{"doenca", Casos::nome_de(caso.at("doenca"))}, {"Bicho", bicho}}));
	for (Tex a_mais : cada(Var::lista({textos_dos_casos.at("evoluiu").get(caso.get("evoluiu"_t, ""_t), ""_t), textos_dos_casos.at("crueis").get(caso.get("remedio"_t, ""_t), ""_t)}))) {
		if (a_mais != ""_t) {
			frase += " "_t + a_mais.format(quem);
		}
	}
	if (caso.at("descoberto")) {
		Tex garrafa = caso.get("receita"_t, ""_t);
		frase += " "_t + (garrafa ? Var(frases.at("descoberto_receita").replace("{receita}"_t, garrafa)) : Var(frases.at("descoberto")));
	}
	if (caso.get("reacao"_t, ""_t) != ""_t) {
		frase += " "_t + textos.at("reacoes").at(caso.at("reacao")).format(quem);
	}
	return frase;
}

// Troca um número por uma de três faixas, que é o que as pessoas percebem.
Tex Aldeia::faixa(Int valor, Int limite_baixo, Int limite_alto) {
	if (valor <= limite_baixo) {
		return "baixa"_t;
	}
	return (valor >= limite_alto ? Var("alta"_t) : Var("media"_t));
}

Bol Aldeia::tem_conversa(Tex quem) {
	return conversas.has(quem) && !do_jogo("Partida").chama("proxima_conversa", {quem, conversas.at(quem)}).is_empty();
}

// "quem" é o nome em conversas.json. Os moradores a vila acha sozinha; quem passa ou trabalha na rua vem em "alguem".
void Aldeia::conversar(Tex quem, Var alguem) {
	prosa.chama("assunto", {quem, alguem});
}

// Quem passa na rua não diz o nome.
Tex Aldeia::chamado(Tex quem) {
	if (quem.begins_with("passante"_t)) {
		return (quem.contem("mulher"_t) ? Var(textos.at("painel_conversa").at("mulher")) : Var(textos.at("painel_conversa").at("homem")));
	}
	Tex nome = textos.at("nomes").get(quem, quem);
	return nome.left(1).to_upper() + nome.substr(1);
}

// Celeste pede um dia de verdade. Salustiano pede um dia de vendas.
// O argumento de cada um depende do que você fez ontem.
void Aldeia::propor(Tex quem) {
	abrir_painel();
	interlocutor = chama("get_node", {"Moradores"_t}).chama("get_node", {quem});
	interlocutor["atento"] = true;
	gestos.chama("aproximar", {interlocutor});
	gestos.chama("falar", {interlocutor});
	Var trato = textos.at("tratos").at(quem);
	Tex fala = argumento(quem);
	Var opcoes = Var::lista({Var::dicio({{"texto", trato.at("aceitar")}, {"acao", funcao([this](Var a0) { aceitar(a0); }).bind(quem)}}), Var::dicio({{"texto", prosa.at("textos").at("outra_coisa")}, {"acao", prosa.at("solta").bind(quem, textos.at("prosa").at(quem).at(0))}}), Var::dicio({{"texto", trato.at("recusar")}, {"acao", Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 0 ? (fechar_painel(), Var()) : (fechar_painel(a[0]), Var()); })}, {"sai", true}})});
	for (Var a_mais : cada(perigo.at("rixa").chama("opcao", {interlocutor}))) {
		opcoes.insert(opcoes.size() - 1, a_mais);
	}
	painel.chama("mostrar", {textos.at("nomes").at(quem), fala + "\n\n"_t + trato.at("pedido"), opcoes});
	dizer(quem, fala);
}

Tex Aldeia::argumento(Tex quem) {
	Var falas = textos.at("tratos").at(quem).at("falas");
	if (do_jogo("Partida").at("atendidos_ontem") == 0) {
		return falas.at("primeiro");
	}
	Fixo vendeu = do_jogo("Partida").at("vendas_ontem") > 0;
	return (vendeu ? Var(falas.at("vendeu")) : Var(falas.at("nao_vendeu")));
}

void Aldeia::aceitar(Tex quem) {
	do_jogo("Partida")["promessa"] = textos.at("tratos").at(quem).at("promessa");
	despedir_falando(interlocutor, textos.at("nomes").at(quem), textos.at("tratos").at(quem).at("selado"));
}

void Aldeia::dizer(Tex quem, Tex texto) {
	do_jogo("Som").chama("falar", {textos.at("nomes").get(quem, quem), texto});
}

void Aldeia::abrir_bancada() {
	abrir_painel();
	Var frases = textos.at("painel_bancada");
	Var opcoes = Var::lista({});
	for (Tex receita : cada(do_jogo("Partida").at("RECEITAS"))) {
		if (receita != "veneno"_t) {
			opcoes.append(Var::dicio({{"texto", frases.at(receita)}, {"ativa", do_jogo("Partida").chama("pode_preparar", {receita})}, {"acao", funcao([this](Var a0) { preparar(a0); }).bind(receita)}}));
		}
	}
	Fixo sabe = do_jogo("Partida").chama("sabe_preparar", {"veneno"_t});
	opcoes.append(Var::dicio({{"texto", (sabe ? Var(frases.at("venenos")) : Var(frases.at("falta_saber")))}, {"ativa", sabe}, {"acao", funcao([this]() { abrir_venenos(); })}}));
	opcoes.append_array(caderno.chama("opcoes_da_bancada", {}));
	opcoes.append_array(propriedade.chama("opcoes_da_bancada", {}));
	if (do_jogo("Partida").at("doente") != ""_t) {
		opcoes.append(Var::dicio({{"texto", (Doencas::e_grave(do_jogo("Partida").at("doente")) ? Var(frases.at("tratar_de_si")) : Var(frases.at("so_repouso")))}, {"ativa", do_jogo("Partida").chama("pode_se_tratar", {})}, {"acao", funcao([=, this]() {
			do_jogo("Partida").chama("tratar_de_si", {});
			do_jogo("Som").chama("tocar", {"liquido"_t});
			abrir_bancada();
		})}}));
	}
	opcoes.append(Var::dicio({{"texto", frases.at("fechar")}, {"acao", Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 0 ? (fechar_painel(), Var()) : (fechar_painel(a[0]), Var()); })}, {"sai", true}}));
	Tex texto = frases.at("texto").format(do_jogo("Partida").at("mala")).format(Var::dicio({{"dinheiro", do_jogo("Partida").at("dinheiro")}, {"rende", do_jogo("Partida").chama("rendimento", {})}}));
	painel.chama("mostrar", {frases.at("titulo"), texto, opcoes});
}

// Numa tela à parte: com ele, a bancada não caberia no celular.
void Aldeia::abrir_venenos() {
	Var frases = textos.at("painel_bancada");
	EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return painel.chama("mostrar", {o1, o2, o3}); }, frases.at("titulo_veneno"), frases.at("texto_veneno").format(do_jogo("Partida").at("mala")).format(Var::dicio({{"dinheiro", do_jogo("Partida").at("dinheiro")}, {"rende", do_jogo("Partida").chama("rendimento", {})}})), Var::lista({Var::dicio({{"texto", frases.at("veneno")}, {"ativa", do_jogo("Partida").chama("pode_preparar", {"veneno"_t})}, {"acao", funcao([this](Var a0) { preparar(a0); }).bind("veneno"_t)}}), Var::dicio({{"texto", frases.at("vender_veneno").format(Var::dicio({{"preco", do_jogo("Partida").at("VENENO_DE_RATO")}}))}, {"ativa", do_jogo("Partida").chama("com_maleta", {}) && do_jogo("Partida").at("mala").at("venenos") > 0}, {"acao", funcao([=, this]() {
		do_jogo("Partida").chama("vender_veneno", {});
		do_jogo("Som").chama("tocar", {"moeda"_t});
		abrir_venenos();
	})}}), Var::dicio({{"texto", frases.at("voltar")}, {"acao", funcao([this]() { abrir_bancada(); })}})})}.valor();
}

// A família quer saber quem agradecer. A resposta certa é "não sei", e é a que ninguém quer.
void Aldeia::explicar_milagre(Var quem) {
	abrir_painel();
	Var frases = textos.at("milagre");
	Var opcoes = Var::lista({});
	for (Var resposta : cada(frases.at("respostas"))) {
		opcoes.append(Var::dicio({{"texto", resposta.at("texto")}, {"acao", funcao([=, this]() {
			do_jogo("Partida").chama("aplicar", {Var::dicio({{"dinheiro", Int(resposta.at("dinheiro"))}, {"honra", Int(resposta.at("honra"))}, {"fama", Int(resposta.at("fama"))}})});
			Var fim = Var::lista({Var::dicio({{"texto", textos.at("painel_conversa").at("fechar")}, {"acao", Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 0 ? (fechar_painel(), Var()) : (fechar_painel(a[0]), Var()); })}})});
			painel.chama("mostrar", {frases.at("titulo"), resposta.at("fim"), fim});
		})}}));
	}
	painel.chama("mostrar", {frases.at("titulo"), frases.at("texto").format(quem), opcoes});
}

// O relógio anda sozinho (vila/relogio.gd). Um doente atendido ou uma casa visitada o adianta, e nunca o atrasa.
Flu Aldeia::hora_de_agora() {
	if (do_jogo("Partida").chama("tem_paciente", {})) {
		return maxf_(do_jogo("Partida").at("relogio"), Tempo::hora_do_dia(do_jogo("Partida").at("atendidos_hoje"), do_jogo("Partida").at("vagas")));
	}
	return maxf_(do_jogo("Partida").at("relogio"), Convivio::hora_do_serao(do_jogo("Partida").at("feito_hoje").count("serao"_t)));
}

// A conversa acabou e você já pode andar. A última frase vem atrás, com voz e legenda.
void Aldeia::despedir_falando(Var pessoa, Tex quem, Tex texto) {
	painel.chama("hide", {});  // a barra da paciência para aqui
	fechar_painel(false);
	legendar(pessoa, quem, texto);
}

// Dançar só rende honra e fama uma vez por noite. Depois é só pela dança.
void Aldeia::festejar() {
	if (!do_jogo("Partida").at("feito_hoje").contem("danca"_t)) {
		do_jogo("Partida").at("feito_hoje").append("danca"_t);
		do_jogo("Partida").chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 1}, {"fama", 1}})});
		do_jogo("Partida").chama("praticar", {"carisma"_t, 2});
	}
}

// O corpo adoece antes de a consulta começar: a doença é sorteada aqui, e a tela da consulta usa a mesma.
Var Aldeia::quadro_da_vez(Var vez, Tex id) {
	if (Var::lista({"bicho"_t, "pedido"_t}).contem(vez.at("tipo"))) {
		return Var::dicio({});
	}
	Var tabela = Casos::TIPOS.at(vez.at("tipo"));
	if (!vez.has("sorteado"_t)) {
		Fixo dado = novo<Dado>();
		dado["seed"] = hash_(Var::lista({do_jogo("Partida").at("semente"), do_jogo("Partida").at("dia"), do_jogo("Partida").at("atendidos_hoje"), id, "doença"_t}));
		vez["sorteado"] = (vez.at("doenca") != ""_t ? Var(Var::dicio({{"doenca", vez.at("doenca")}, {"sinais", Doencas::sinais_de(vez.at("doenca"), dado, tabela.at("sinais"))}})) : Var(Doencas::sortear(dado, do_jogo("Partida").chama("chove", {}), tabela.at("doencas"), tabela.at("sinais"))));
	}
	return Quadro::de(vez.at("sorteado").at("doenca"), vez.at("sorteado").at("sinais"), vez.at("fase"), id);
}

Var Aldeia::quadro_na_rua(Tex id) {
	Fixo pendente = Var::dicio({});
	for (Var caso : cada(do_jogo("Partida").at("pendentes"))) {
		if (caso.at("paciente") == id) {
			pendente = caso;
		}
	}
	Fixo retorno = Var::dicio({});
	for (Var volta : cada(do_jogo("Partida").at("retornos"))) {
		if (volta.at("paciente") == id) {
			retorno = volta;
		}
	}
	return Quadro::na_vila(do_jogo("Partida").at("prontuario").get(id, Var::dicio({})).get("casos"_t, Var::lista({})), pendente, retorno, do_jogo("Partida").at("dia"), id);
}

static const Classe::Registro registro_Aldeia("aldeia", {
	{"faixa", [](const Args& a) -> Var { return Var(Aldeia::faixa(a[0], a[1], a[2])); }},
	{"new", [](const Args&) -> Var { return novo<Aldeia>(); }},
}, &Aldeia::preparar);

Aldeia::Aldeia() {
	preparar();
}

static const Campos<Aldeia>& campos_Aldeia() {
	static const Campos<Aldeia> tabela = {
		{"conversando", campo<&Aldeia::conversando>()},
		{"noticias", campo<&Aldeia::noticias>()},
		{"legenda", campo<&Aldeia::legenda>()},
		{"objetivo", campo<&Aldeia::objetivo>()},
		{"periodo", campo<&Aldeia::periodo>()},
		{"avisou", campo<&Aldeia::avisou>()},
		{"leva_para", campo<&Aldeia::leva_para>()},
		{"interlocutor", campo<&Aldeia::interlocutor>()},
		{"quadros", campo<&Aldeia::quadros>()},
		{"lugares", campo<&Aldeia::lugares>()},
		{"painel", campo<&Aldeia::painel>()},
		{"doutor", campo<&Aldeia::doutor>()},
		{"textos", campo<&Aldeia::textos>()},
		{"textos_da_consulta", campo<&Aldeia::textos_da_consulta>()},
		{"textos_dos_casos", campo<&Aldeia::textos_dos_casos>()},
		{"conversas", campo<&Aldeia::conversas>()},
		{"perigos", campo<&Aldeia::perigos>()},
		{"visitas", campo<&Aldeia::visitas>()},
		{"moradas", campo<&Aldeia::moradas>()},
		{"prosa", campo<&Aldeia::prosa>()},
		{"caderno", campo<&Aldeia::caderno>()},
		{"joao", campo<&Aldeia::joao>()},
		{"rua", campo<&Aldeia::rua>()},
		{"donos", campo<&Aldeia::donos>()},
		{"vida", campo<&Aldeia::vida>()},
		{"sentimentos", campo<&Aldeia::sentimentos>()},
		{"asseio", campo<&Aldeia::asseio>()},
		{"falta", campo<&Aldeia::falta>()},
		{"gestos", campo<&Aldeia::gestos>()},
		{"perigo", campo<&Aldeia::perigo>()},
		{"folclore", campo<&Aldeia::folclore>()},
		{"propriedade", campo<&Aldeia::propriedade>()},
		{"politica", campo<&Aldeia::politica>()},
		{"caminhos", campo<&Aldeia::caminhos>()},
		{"borboleta", campo<&Aldeia::borboleta>()},
		{"abriu_consulta", {[](const Aldeia& e) -> Var { return const_cast<Aldeia&>(e).abriu_consulta.valor(); }, nullptr}},
		{"amanheceu", {[](const Aldeia& e) -> Var { return const_cast<Aldeia&>(e).amanheceu.valor(); }, nullptr}},
		{"mudou_a_rua", {[](const Aldeia& e) -> Var { return const_cast<Aldeia&>(e).mudou_a_rua.valor(); }, nullptr}},
		{"ALCANCE", {[](const Aldeia&) -> Var { return Aldeia::ALCANCE; }, nullptr}},
		{"Casos", {[](const Aldeia&) -> Var { return Classe::de("casos"); }, nullptr}},
		{"Cidades", {[](const Aldeia&) -> Var { return Classe::de("cidades"); }, nullptr}},
		{"Convivio", {[](const Aldeia&) -> Var { return Classe::de("convivio"); }, nullptr}},
		{"Doencas", {[](const Aldeia&) -> Var { return Classe::de("doencas"); }, nullptr}},
		{"Quadro", {[](const Aldeia&) -> Var { return Classe::de("quadro"); }, nullptr}},
		{"Tempo", {[](const Aldeia&) -> Var { return Classe::de("tempo"); }, nullptr}},
		{"Calado", {[](const Aldeia&) -> Var { return Classe::de("calado"); }, nullptr}},
		{"Boneco", {[](const Aldeia&) -> Var { return Classe::de("boneco"); }, nullptr}},
		{"Portas", {[](const Aldeia&) -> Var { return Classe::de("portas"); }, nullptr}},
		{"Joao", {[](const Aldeia&) -> Var { return Classe::de("joao"); }, nullptr}},
		{"Rua", {[](const Aldeia&) -> Var { return Classe::de("rua"); }, nullptr}},
		{"Bichos", {[](const Aldeia&) -> Var { return Classe::de("bichos"); }, nullptr}},
		{"Lida", {[](const Aldeia&) -> Var { return Classe::de("lida"); }, nullptr}},
		{"Prosa", {[](const Aldeia&) -> Var { return Classe::de("conversa"); }, nullptr}},
		{"Caderno", {[](const Aldeia&) -> Var { return Classe::de("caderno"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Aldeia>& metodos_Aldeia() {
	static const Metodos<Aldeia> tabela = {
		{"comecar", [](Aldeia& e, const Args& a) -> Var { return (e.comecar(a[0], a[1]), Var()); }},
		{"ler", [](Aldeia& e, const Args& a) -> Var { return Var(e.ler(a[0])); }},
		{"amanhecer", [](Aldeia& e, const Args& a) -> Var { return (e.amanhecer(), Var()); }},
		{"passar", [](Aldeia& e, const Args& a) -> Var { return (e.passar(a[0]), Var()); }},
		{"arrumar_a_rua", [](Aldeia& e, const Args& a) -> Var { return (e.arrumar_a_rua(), Var()); }},
		{"anoitecer", [](Aldeia& e, const Args& a) -> Var { return (e.anoitecer(), Var()); }},
		{"virar_a_noite", [](Aldeia& e, const Args& a) -> Var { return (e.virar_a_noite(), Var()); }},
		{"dizer_o_objetivo", [](Aldeia& e, const Args& a) -> Var { return (e.dizer_o_objetivo(), Var()); }},
		{"ponto", [](Aldeia& e, const Args& a) -> Var { return Var(e.ponto(a[0])); }},
		{"avisar", [](Aldeia& e, const Args& a) -> Var { return (e.avisar(a[0]), Var()); }},
		{"legendar", [](Aldeia& e, const Args& a) -> Var { return (e.legendar(a[0], a[1], a[2]), Var()); }},
		{"alvos", [](Aldeia& e, const Args& a) -> Var { return Var(e.alvos()); }},
		{"alvo_do_morador", [](Aldeia& e, const Args& a) -> Var { return Var(e.alvo_do_morador(a[0], a[1])); }},
		{"prosear_solto", [](Aldeia& e, const Args& a) -> Var { return (e.prosear_solto(a[0]), Var()); }},
		{"alvo_perto", [](Aldeia& e, const Args& a) -> Var { return Var(e.alvo_perto()); }},
		{"agir", [](Aldeia& e, const Args& a) -> Var { return (e.agir(), Var()); }},
		{"abrir_consulta", [](Aldeia& e, const Args& a) -> Var { return (e.abrir_consulta(), Var()); }},
		{"acabou_a_consulta", [](Aldeia& e, const Args& a) -> Var { return (e.acabou_a_consulta(), Var()); }},
		{"ver_os_doentes", [](Aldeia& e, const Args& a) -> Var { return (e.ver_os_doentes(), Var()); }},
		{"anotar", [](Aldeia& e, const Args& a) -> Var { return (e.anotar(a[0], a[1]), Var()); }},
		{"encenar", [](Aldeia& e, const Args& a) -> Var { return (e.encenar(a[0], a[1]), Var()); }},
		{"abrir_painel", [](Aldeia& e, const Args& a) -> Var { return (e.abrir_painel(), Var()); }},
		{"fechar_painel", [](Aldeia& e, const Args& a) -> Var { return a.size() <= 0 ? (e.fechar_painel(), Var()) : (e.fechar_painel(a[0]), Var()); }},
		{"bater", [](Aldeia& e, const Args& a) -> Var { return (e.bater(a[0]), Var()); }},
		{"visitar", [](Aldeia& e, const Args& a) -> Var { return (e.visitar(a[0]), Var()); }},
		{"afagar", [](Aldeia& e, const Args& a) -> Var { return (e.afagar(a[0]), Var()); }},
		{"comentar", [](Aldeia& e, const Args& a) -> Var { return (e.comentar(a[0]), Var()); }},
		{"colher", [](Aldeia& e, const Args& a) -> Var { return (e.colher(a[0]), Var()); }},
		{"entrar", [](Aldeia& e, const Args& a) -> Var { return (e.entrar(), Var()); }},
		{"sair", [](Aldeia& e, const Args& a) -> Var { return (e.sair(), Var()); }},
		{"preparar", [](Aldeia& e, const Args& a) -> Var { return (e.preparar(a[0]), Var()); }},
		{"abrir_loja", [](Aldeia& e, const Args& a) -> Var { return (e.abrir_loja(), Var()); }},
		{"comprar", [](Aldeia& e, const Args& a) -> Var { return (e.comprar(a[0]), Var()); }},
		{"misturar_na_mesa", [](Aldeia& e, const Args& a) -> Var { return (e.misturar_na_mesa(a[0]), Var()); }},
		{"arrumar_prateleira", [](Aldeia& e, const Args& a) -> Var { return (e.arrumar_prateleira(), Var()); }},
		{"corpo_de", [](Aldeia& e, const Args& a) -> Var { return Var(e.corpo_de(a[0])); }},
		{"dormir", [](Aldeia& e, const Args& a) -> Var { return (e.dormir(), Var()); }},
		{"ficha_de", [](Aldeia& e, const Args& a) -> Var { return Var(e.ficha_de(a[0])); }},
		{"contar", [](Aldeia& e, const Args& a) -> Var { return Var(e.contar(a[0])); }},
		{"faixa", [](Aldeia& e, const Args& a) -> Var { return Var(e.faixa(a[0], a[1], a[2])); }},
		{"tem_conversa", [](Aldeia& e, const Args& a) -> Var { return Var(e.tem_conversa(a[0])); }},
		{"conversar", [](Aldeia& e, const Args& a) -> Var { return a.size() <= 1 ? (e.conversar(a[0]), Var()) : (e.conversar(a[0], a[1]), Var()); }},
		{"chamado", [](Aldeia& e, const Args& a) -> Var { return Var(e.chamado(a[0])); }},
		{"propor", [](Aldeia& e, const Args& a) -> Var { return (e.propor(a[0]), Var()); }},
		{"argumento", [](Aldeia& e, const Args& a) -> Var { return Var(e.argumento(a[0])); }},
		{"aceitar", [](Aldeia& e, const Args& a) -> Var { return (e.aceitar(a[0]), Var()); }},
		{"dizer", [](Aldeia& e, const Args& a) -> Var { return (e.dizer(a[0], a[1]), Var()); }},
		{"abrir_bancada", [](Aldeia& e, const Args& a) -> Var { return (e.abrir_bancada(), Var()); }},
		{"abrir_venenos", [](Aldeia& e, const Args& a) -> Var { return (e.abrir_venenos(), Var()); }},
		{"explicar_milagre", [](Aldeia& e, const Args& a) -> Var { return (e.explicar_milagre(a[0]), Var()); }},
		{"hora_de_agora", [](Aldeia& e, const Args& a) -> Var { return Var(e.hora_de_agora()); }},
		{"despedir_falando", [](Aldeia& e, const Args& a) -> Var { return (e.despedir_falando(a[0], a[1], a[2]), Var()); }},
		{"festejar", [](Aldeia& e, const Args& a) -> Var { return (e.festejar(), Var()); }},
		{"quadro_da_vez", [](Aldeia& e, const Args& a) -> Var { return Var(e.quadro_da_vez(a[0], a[1])); }},
		{"quadro_na_rua", [](Aldeia& e, const Args& a) -> Var { return Var(e.quadro_na_rua(a[0])); }},
	};
	return tabela;
}

Var Aldeia::le(const Var& nome) const { if (!campos_Aldeia().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Aldeia(), *this, nome); }
void Aldeia::por(const Var& nome, const Var& valor) { if (!campos_Aldeia().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Aldeia(), *this, nome, valor); }
Var Aldeia::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Aldeia(), *this, nome, a); }
bool Aldeia::tem(const std::string& nome) const { return campos_Aldeia().count(nome) > 0 || No::tem(nome); }
bool Aldeia::tem_metodo(const std::string& nome) const { return metodos_Aldeia().count(nome) > 0; }

}  // namespace doutor
