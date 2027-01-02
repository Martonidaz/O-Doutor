// Escrito por ferramentas/gd_para_cpp.py a partir de telas/consulta.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Consulta.h"

#include "Jogo/Casos.h"
#include "Jogo/Diario.h"
#include "Jogo/Doencas.h"
#include "Jogo/Habilidades.h"
#include "Jogo/Reputacao.h"
#include "Jogo/Vida.h"

namespace doutor {

// A tela: mostra os textos, espera a escolha e chama as regras e o diário.

Var Consulta::ARQUIVO_DE_TEXTOS;
Var Consulta::ARQUIVO_DOS_CASOS;
// A cena de cada tipo de atendimento, quando não é a do remédio na mão.
Var Consulta::CENAS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Consulta::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ARQUIVO_DE_TEXTOS = "res://textos/consulta.json"_t;
	ARQUIVO_DOS_CASOS = "res://textos/atendimentos.json"_t;
	CENAS = Var::dicio({{"ferida", "operar"_t}, {"nervos", "ouvir"_t}, {"bicho", "bicho"_t}});
}

// Avisa quem abriu a tela que a consulta acabou.
// A vila liga isto antes de abrir a tela, que então ocupa só o lado direito.
// A vila entrega aqui a função que mostra a cena da escolha. Sem ela, vai direto ao texto.
// a mão do doutor durante um exame ou um curativo, ao lado da tela
// os textos dos outros tipos de atendimento
// o que Partida.atendimento() sorteou para esta pessoa
// a lembrança que a pessoa tem do doutor
// o que já foi feito na ferida
// o preço combinado, se houve pechincha
// quem é o paciente: nome, parente e chegada
// a doença e os sinais sorteados
// os sinais que o jogador já descobriu
// como o remédio vai ser receitado
void Consulta::_ready() {
	titulo = chama("get_node", {"Titulo"_t});
	lugar = chama("get_node", {"Lugar"_t});
	historia = chama("get_node", {"Historia"_t});
	caderno = chama("get_node", {"Caderno"_t});
	perguntas = chama("get_node", {"Perguntas"_t});
	opcoes = chama("get_node", {"Opcoes"_t});
	remedios = chama("get_node", {"Remedios"_t});
	resultado = chama("get_node", {"Resultado"_t});
	aviso = chama("get_node", {"Aviso"_t});
	recomecar = chama("get_node", {"Recomecar"_t});
	textos = JSON::parse_string(FileAccess::get_file_as_string(ARQUIVO_DE_TEXTOS));
	casos = JSON::parse_string(FileAccess::get_file_as_string(ARQUIVO_DOS_CASOS));
	textos.at("sinais").merge(casos.at("sinais"));
	textos.at("remedios").merge(casos.at("remedios"));
	titulo["text"] = textos.at("titulo");
	chama("get_node", {"Tratar"_t})["text"] = textos.at("opcoes").at("tratar");
	chama("get_node", {"Tratar"_t}).at("pressed").chama("connect", {funcao([=, this]() {
		if (tipo == "ferida"_t) {
			fechar_ferida();
		} else {
			mostrar_remedios();
		}
	})});
	chama("get_node", {"Admitir"_t}).at("pressed").chama("connect", {Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 1 ? (escolher(a[0]), Var()) : a.size() <= 2 ? (escolher(a[0], a[1]), Var()) : (escolher(a[0], a[1], a[2]), Var()); }).bind("admitir"_t)});
	chama("get_node", {"Tonico"_t}).at("pressed").chama("connect", {funcao([this]() { vender(); })});
	if (na_vila) {
		por("anchor_left", 0.42);
		chama("get_node", {"Margem"_t}).chama("add_theme_constant_override", {"margin_left"_t, 32});
		chama("get_node", {"Margem"_t}).chama("add_theme_constant_override", {"margin_right"_t, 32});
		recomecar["text"] = textos.at("voltar");
		recomecar.at("pressed").chama("connect", {terminou.valor().at("emit"), 4});
	} else {
		recomecar.at("pressed").chama("connect", {funcao([this]() { comecar(); })});
	}
	comecar();
}

void Consulta::comecar() {
	ficha = textos.at("pacientes").at(do_jogo("Partida").at("fila").at(0));
	vez = do_jogo("Partida").chama("atendimento", {});
	tipo = vez.at("tipo");
	lembra = do_jogo("Partida").chama("lembranca_de", {ficha.at("id")});
	ficha["bicho"] = casos.at("bichos").get(vez.get("bicho"_t, ""_t), ""_t);
	lugar["text"] = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, textos.at("lugar").format(Var::dicio({{"dia", do_jogo("Partida").at("dia")}})), texto_do_prontuario()}.valor();
	Var tabela = Casos::TIPOS.at(tipo);
	// A chave não pode se chamar "paciente": quem volta já traz nela o próprio nome.
	if (vez.has("sorteado"_t)) {
		paciente = vez.at("sorteado");  // o doutor só foi buscar a maleta: a doença é a mesma
	} else if (tipo == "pedido"_t) {
		paciente = Var::dicio({{"doenca", ""_t}, {"sinais", Var::dicio({})}});
	} else if (vez.at("doenca") != ""_t) {
		paciente = Var::dicio({{"doenca", vez.at("doenca")}, {"sinais", Doencas::sinais_de(vez.at("doenca"), dado, tabela.at("sinais"))}});
	} else {
		paciente = Doencas::sortear(dado, do_jogo("Partida").chama("chove", {}), tabela.at("doencas"), tabela.at("sinais"));
	}
	respostas = Var::dicio({});
	perguntas_feitas = 0;
	examinou = false;
	jeito = "simples"_t;
	passos = Var::lista({});
	trato = Var::dicio({});
	narrar_chegada();
	chama("get_node", {"Admitir"_t})["text"] = (tipo == "ferida"_t ? Var(casos.at("ferida").at("cidade").format(Var::dicio({{"chance", Casos::chance_da_estrada(vez.at("fase"))}}))) : Var(textos.at("opcoes").at("admitir")));
	chama("get_node", {"Admitir"_t})["visible"] = tipo != "pedido"_t;
	chama("get_node", {"Tratar"_t})["visible"] = tipo != "pedido"_t;
	chama("get_node", {"Tonico"_t})["visible"] = !Var::lista({"pedido"_t, "bicho"_t, "ferida"_t}).contem(tipo);
	chama("get_node", {"Tratar"_t})["text"] = textos.at("opcoes").at("tratar");
	ver_de_longe();
	chama("get_node", {"Tonico"_t})["text"] = (do_jogo("Partida").chama("tem_tonico", {}) ? Var(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, textos.at("opcoes").at("tonico"), do_jogo("Partida").chama("preco_do_tonico", {})}.valor()) : Var(textos.at("opcoes").at("sem_tonico")));
	chama("get_node", {"Tonico"_t})["disabled"] = !do_jogo("Partida").chama("tem_tonico", {});
	if (receitas()) {
		chama("get_node", {"Tonico"_t})["text"] = textos.at("opcoes").at("tonico_qual");
		chama("get_node", {"Tonico"_t})["disabled"] = false;
	}
	if (!do_jogo("Partida").chama("com_maleta", {})) {
		chama("get_node", {"Tonico"_t})["text"] = maleta.at("tonico");
	}
	resultado.chama("hide", {});
	aviso.chama("hide", {});
	recomecar.chama("hide", {});
	mostrar_opcoes();
}

// O que se lê e o que se ouve quando a pessoa entra. O doente de todo dia tem a chegada dele, já gravada inteira.
void Consulta::narrar_chegada() {
	Var frases = Var::lista({});
	if (lembra != ""_t && !vez.at("volta")) {
		frases.append(casos.at("lembra").at(lembra));
	}
	Var ouvir = Var::lista({});
	for (Var frase : cada(frases)) {
		ouvir.append_array(do_jogo("Som").chama("pedacos", {frase, ficha.at("nome")}));
	}
	if (tipo == "pedido"_t) {
		frases.append(pedido().at("fala"));
	} else if (tipo == "ferida"_t && !vez.at("volta")) {
		frases.append(casos.at("chegada_ferida").at(paciente.at("doenca")));
	} else if (vez.at("volta") || tipo != "doente"_t) {
		Var modelos = casos.at("chegada").at((vez.at("volta") ? Var((tipo == "ferida"_t ? Var("volta_ferida"_t) : Var("volta"_t))) : Var(tipo)));
		frases.append(modelos.at(do_jogo("Partida").at("dia") % modelos.size()));
	} else {
		Tex abre = Vida::chegada(do_jogo("Partida"), ficha) + "\n\n"_t + textos.at("pergunta").format(ficha);
		frases.append(abre);
		ouvir.append(abre);
	}
	if (ouvir.is_empty() || ouvir.at(-1) != frases.at(-1)) {
		ouvir.append_array(do_jogo("Som").chama("pedacos", {frases.at(-1), ficha.at("nome")}));
	}
	if (!do_jogo("Partida").chama("com_maleta", {})) {
		frases.append(maleta.at("consulta"));
		ouvir.append(maleta.at("consulta"));
	}
	historia["text"] = "\n\n"_t.join(frases.map(funcao([=, this](Tex frase) -> Var { return frase.format(ficha); })));
	do_jogo("Som").chama("falar_em_fila", {"Narrador"_t, ouvir});
}

// O que o caderno guarda desta pessoa: quantas vezes veio e como acabou a última.
Tex Consulta::texto_do_prontuario() {
	Var antes = do_jogo("Partida").at("prontuario").get(ficha.at("id"), Var::dicio({})).get("casos"_t, Var::lista({}));
	if (antes.is_empty()) {
		return ""_t;
	}
	Var t = casos.at("prontuario");
	Tex texto = "\n"_t + t.at("titulo").format(Var::dicio({{"quantas", (antes.size() > 1 ? Var("%d %s"_t % Var::lista({antes.size(), t.at("vez").at(1)})) : Var(t.at("vez").at(0)))}}));
	Fixo ultimo = do_jogo("Partida").chama("ultimo_caso", {ficha.at("id")});
	if (ultimo) {
		Tex fim = (ultimo.at("acao") == "tonico"_t && ultimo.at("desfecho") == "doente"_t ? Var("tonico_doente"_t) : Var(ultimo.at("desfecho")));
		texto += t.at("linha").format(Var::dicio({{"dia", ultimo.at("dia")}, {"doenca", Casos::nome_de(ultimo.at("doenca"))}, {"fim", t.at("fins").at(fim)}}));
	}
	return texto;
}

// --- Sem a maleta ------------------------------------------------------------
// As garrafas do caderno do jogador também viajam na maleta.
Var Consulta::receitas() {
	return (do_jogo("Partida").chama("com_maleta", {}) ? Var(do_jogo("Partida").chama("receitas_prontas", {})) : Var(Var::lista({})));
}

// O que precisa da maleta continua à vista, apagado, para o jogador saber o que está perdendo.
void Consulta::prender(Var novo_, Bol precisa) {
	if (precisa && !do_jogo("Partida").chama("com_maleta", {})) {
		novo_["text"] = maleta.at("ficou").format(Var::dicio({{"texto", novo_.at("text")}}));
		novo_["disabled"] = true;
	}
}

// Antes da primeira pergunta ainda dá tempo de ir buscar. Depois, a família não espera.
void Consulta::botao_de_buscar(Var onde) {
	if (na_vila && !do_jogo("Partida").chama("com_maleta", {}) && perguntas_feitas == 0 && !examinou && passos.is_empty()) {
		botao(onde, maleta.at("buscar"), funcao([=, this]() {
			vez["sorteado"] = paciente;
			terminou.emit({});
		}));
	}
}

void Consulta::mostrar_opcoes() {
	if (tipo == "pedido"_t) {
		mostrar_pedido();
		return;
	}
	if (tipo == "ferida"_t) {
		mostrar_ferida();
		return;
	}
	caderno["text"] = texto_do_caderno();
	remedios.chama("hide", {});
	historia.chama("show", {});
	lugar.chama("show", {});
	perguntas.chama("show", {});
	opcoes.chama("show", {});
	esvaziar(perguntas);
	Fixo restam = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, do_jogo("Partida").chama("perguntas_para", {tipo}), perguntas_feitas}.valor();
	if (restam > 0) {
		for (Tex sinal : cada(Casos::TIPOS.at(tipo).at("perguntas"))) {
			if (!respostas.has(sinal)) {
				botao(perguntas, textos.at("sinais").at(sinal).at("pergunta"), funcao([this](Var a0) { descobrir(a0); }).bind(sinal));
			}
		}
	}
	for (Var exame : cada(do_jogo("Partida").chama("exames_para", {tipo}))) {
		if (!respostas.has(exame)) {
			EmOrdem{[&](const Var& o1, const Var& o2) { return prender(o1, o2); }, botao(perguntas, textos.at("sinais").at(exame).at("pergunta"), funcao([this](Var a0) { descobrir(a0); }).bind(exame)), Casos::EXAMES_DA_MALETA.contem(exame)}.valor();
		}
	}
	botao_de_buscar(perguntas);
	chama("get_node", {"Tratar"_t}).chama("grab_focus", {});
}

// O olho treinado: sinais que o corpo mostra antes de qualquer pergunta. Não gastam pergunta.
void Consulta::ver_de_longe() {
	Fixo faltam = Habilidades::sinais_de_vista(do_jogo("Partida").chama("nivel", {"medicina"_t}));
	for (Tex sinal : cada(Casos::TIPOS.at(tipo).at("perguntas"))) {
		if (faltam > 0 && paciente.at("sinais").at(sinal)) {
			faltam -= 1;
			respostas[sinal] = true;
			historia["text"] += "\n\n"_t + textos.at("a_olho").get(sinal, textos.at("sinais").at(sinal).at("sim"));
		}
	}
}

// Uma pergunta ou um exame: a resposta entra na conversa e na conta do caderno.
void Consulta::descobrir(Tex sinal) {
	if (Casos::TIPOS.at(tipo).at("perguntas").contem(sinal)) {
		perguntas_feitas += 1;
	} else {
		examinou = true;
	}
	respostas[sinal] = paciente.at("sinais").at(sinal);
	if (gesto.is_valid() && !textos.at("sinais").at(sinal).at("pergunta").begins_with("Perguntar"_t)) {
		gesto.call("examinar"_t);
	}
	Tex resposta = textos.at("sinais").at(sinal).at((respostas.at(sinal) ? Var("sim"_t) : Var("nao"_t)));
	historia["text"] += "\n\n"_t + resposta;
	// Entre aspas, o paciente responde. Sem aspas, o narrador conta o que o exame mostra.
	do_jogo("Som").chama("falar", {(resposta.begins_with("\""_t) ? Var(ficha.at("nome")) : Var("Narrador"_t)), resposta});
	mostrar_opcoes();
}

void Consulta::mostrar_remedios() {
	perguntas.chama("hide", {});
	opcoes.chama("hide", {});
	esvaziar(remedios);
	for (Tex remedio : cada(Casos::TIPOS.at(tipo).at("remedios"))) {
		Int custo = do_jogo("Partida").chama("custo_do_remedio", {remedio});
		Fixo preco = "sem custo"_t;
		if (custo > 0) {
			preco = (custo == 1 ? Var("1 moeda"_t) : Var("%d moedas"_t % custo));
		}
		if (custo > 0 && do_jogo("Partida").chama("doses_a_mao", {}) > 0) {
			preco = "usa uma dose caseira"_t;
		}
		Fixo novo_ = botao(remedios, "%s     (%s)"_t % Var::lista({textos.at("remedios").at(remedio).at("nome"), preco}), Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 1 ? (escolher(a[0]), Var()) : a.size() <= 2 ? (escolher(a[0], a[1]), Var()) : (escolher(a[0], a[1], a[2]), Var()); }).bind("tratar"_t, remedio));
		novo_["disabled"] = !do_jogo("Partida").chama("pode_usar", {remedio});
		if (Casos::REMEDIOS_DA_MALETA.contem(remedio) && !do_jogo("Partida").chama("com_maleta", {})) {
			novo_["text"] = textos.at("remedios").at(remedio).at("nome");
			prender(novo_, true);
		}
	}
	if (receitas() && tipo != "bicho"_t) {
		botao(remedios, textos.at("opcoes").at("receitas"), funcao([this](Var a0) { mostrar_receitas(a0); }).bind("tratar"_t));
	}
	botao_do_jeito();
	abrir_remedios();
}

// Sem receita própria com garrafa cheia, vende o tônico de sempre. Com ela, pergunta qual.
void Consulta::vender() {
	if (receitas()) {
		mostrar_receitas("tonico"_t);
	} else {
		escolher("tonico"_t);
	}
}

// A mesma garrafa serve às duas coisas: ser dada como remédio ou vendida como milagre.
void Consulta::mostrar_receitas(Tex acao) {
	perguntas.chama("hide", {});
	opcoes.chama("hide", {});
	esvaziar(remedios);
	if (acao == "tonico"_t && do_jogo("Partida").chama("tem_tonico", {})) {
		EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return botao(o1, o2, o3); }, remedios, textos.at("opcoes").at("tonico_de_sempre").format(Var::dicio({{"preco", do_jogo("Partida").chama("preco_do_tonico", {})}})), Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 1 ? (escolher(a[0]), Var()) : a.size() <= 2 ? (escolher(a[0], a[1]), Var()) : (escolher(a[0], a[1], a[2]), Var()); }).bind("tonico"_t)}.valor();
	}
	Tex frase = (acao == "tratar"_t ? Var(textos.at("opcoes").at("dar_receita")) : Var(textos.at("opcoes").at("vender_receita")));
	for (Var receita : cada(receitas())) {
		EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return botao(o1, o2, o3); }, remedios, frase.format(Var::dicio({{"garrafas", receita.at("garrafas")}, {"preco", do_jogo("Partida").chama("preco_da_receita", {receita})}})).replace("{nome}"_t, receita.at("nome")), Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 1 ? (escolher(a[0]), Var()) : a.size() <= 2 ? (escolher(a[0], a[1]), Var()) : (escolher(a[0], a[1], a[2]), Var()); }).bind(acao, ""_t, receita)}.valor();
	}
	if (acao == "tratar"_t) {
		botao_do_jeito();
	}
	abrir_remedios();
}

// Cada toque passa para o próximo jeito que o nível de prescrever já abriu.
void Consulta::botao_do_jeito() {
	Fixo abertos = Habilidades::jeitos_para(do_jogo("Partida").chama("nivel", {"prescrever"_t}));
	Fixo novo_ = botao(remedios, textos.at("jeitos").at(jeito), funcao([=, this]() { jeito = abertos.at((abertos.find(jeito) + 1) % abertos.size()); }));
	novo_.at("pressed").chama("connect", {funcao([=, this]() { novo_["text"] = textos.at("jeitos").at(jeito); })});
}

// A história sai de cena para a lista inteira caber na tela. O caderno fica, que é ele que ajuda a escolher.
void Consulta::abrir_remedios() {
	historia.chama("hide", {});
	lugar.chama("hide", {});
	botao(remedios, textos.at("opcoes").at("pensar"), funcao([this]() { mostrar_opcoes(); }));
	remedios.chama("show", {});
	// Repouso e "pensar mais" não custam nada: sempre há um botão ligado.
	for (Var opcao : cada(remedios.chama("get_children", {}))) {
		if (!opcao.at("disabled")) {
			opcao.chama("grab_focus", {});
			break;
		}
	}
}

// --- Feridas, pedidos e pechincha ---------------------------------------------
void Consulta::mostrar_ferida() {
	Var t = casos.at("ferida");
	Fixo chance = do_jogo("Partida").chama("chance_da_ferida", {paciente.at("doenca"), passos, vez.at("fase")});
	Fixo faltam = Casos::PASSOS_POSSIVEIS - passos.size();
	Var linhas = Var::lista({t.at("caderno").format(Var::dicio({{"faltam", faltam}, {"chance", chance}}))});
	if (passos) {
		linhas.append(t.at("feitos").format(Var::dicio({{"passos", ", "_t.join(passos.map(funcao([=, this](Tex passo) -> Var { return t.at("passos").at(passo).at("nome").get_slice(","_t, 0).to_lower(); })))}})));
	}
	if (passos.contem("costurar"_t) && !passos.slice(0, passos.find("costurar"_t)).contem("limpar"_t)) {
		linhas.append(t.at("suja"));
	}
	linhas.append(t.at("treino"));
	caderno["text"] = "\n"_t.join(linhas);
	remedios.chama("hide", {});
	historia.chama("show", {});
	lugar.chama("show", {});
	perguntas.chama("show", {});
	opcoes.chama("show", {});
	esvaziar(perguntas);
	if (faltam > 0) {
		for (Tex passo : cada(Casos::ficha_da(paciente.at("doenca")).at("passos"))) {
			if (!passos.contem(passo)) {
				Fixo novo_ = botao(perguntas, t.at("passos").at(passo).at("nome"), funcao([this](Var a0) { cuidar(a0); }).bind(passo));
				novo_["disabled"] = passo == "gole"_t && !do_jogo("Partida").chama("tem_tonico", {});
				prender(novo_, Casos::PASSOS_DA_MALETA.contem(passo));
			}
		}
	}
	botao_de_buscar(perguntas);
	chama("get_node", {"Tratar"_t})["text"] = t.at("terminar").format(Var::dicio({{"chance", chance}}));
	chama("get_node", {"Tratar"_t}).chama("grab_focus", {});
}

void Consulta::cuidar(Tex passo) {
	passos.append(passo);
	if (passo == "gole"_t) {
		do_jogo("Partida").chama("vender_tonico", {});  // a garrafa se gasta, e ninguém paga por ela
	}
	if (gesto.is_valid()) {
		gesto.call("cuidar"_t);
	}
	Tex frase = casos.at("ferida").at("passos").at(passo).at("feito");
	historia["text"] += "\n\n"_t + frase;
	do_jogo("Som").chama("falar", {"Narrador"_t, frase});
	mostrar_opcoes();
}

// A sorte só é jogada depois do preço: quem volta para pensar não ganha outra chance.
void Consulta::fechar_ferida() {
	if (regatear(funcao([this]() { fechar_ferida(); }))) {
		return;
	}
	examinou = true;
	escolher("tratar"_t, do_jogo("Partida").chama("operar", {paciente.at("doenca"), passos, vez.at("fase")}));
}

// Um pedido que a vila ainda não fez. Depois de todos, começam a se repetir.
Var Consulta::pedido() {
	Var novos = casos.at("pedidos").filter(funcao([=](Var um) -> Var { return !do_jogo("Partida").at("pedidos_feitos").contem(um.at("id")); }));
	if (novos.is_empty()) {
		novos = casos.at("pedidos");
	}
	return novos.at(Int(vez.at("pedido")) % novos.size());
}

void Consulta::mostrar_pedido() {
	caderno["text"] = ""_t;
	perguntas.chama("hide", {});
	opcoes.chama("hide", {});
	esvaziar(remedios);
	Fixo este = pedido();
	for (Var resposta : cada(este.at("respostas"))) {
		Tex texto = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, resposta.at("texto"), (resposta.has("falha"_t) ? Var(do_jogo("Partida").chama("chance_escrita", {resposta})) : Var(""_t))}.valor();
		Fixo novo_ = botao(remedios, texto, funcao([this](Var a0, Var a1) { responder(a0, a1); }).bind(este.at("id"), resposta));
		novo_["disabled"] = !pode(resposta);
		prender(novo_, resposta.has("veneno"_t) || resposta.has("dose"_t) || Int(resposta.get("garrafas"_t, 0)) < 0);
	}
	botao_de_buscar(remedios);
	remedios.chama("show", {});
	for (Var opcao : cada(remedios.chama("get_children", {}))) {
		if (!opcao.at("disabled")) {
			opcao.chama("grab_focus", {});
			break;
		}
	}
}

Bol Consulta::pode(Var resposta) {
	return do_jogo("Partida").chama("pode_viver", {resposta}) && (!resposta.has("veneno"_t) || do_jogo("Partida").at("mala").at("venenos") > 0) && (!resposta.has("dose"_t) || do_jogo("Partida").chama("doses_a_mao", {}) > 0);
}

void Consulta::responder(Tex qual, Var resposta) {
	Fixo fez = resposta;
	if (resposta.has("falha"_t) && !do_jogo("Partida").chama("convencer", {ficha.at("id")})) {
		fez = resposta.at("falha");
	}
	Var efeito = do_jogo("Partida").chama("atender_pedido", {ficha.at("id"), qual, fez});
	historia["text"] = fez.at("fim");
	do_jogo("Som").chama("falar", {"Narrador"_t, fez.at("fim")});
	concluir(efeito);
	registrar("pedido"_t, efeito, ""_t, "%s:%s"_t % Var::lista({qual, fez.at("id")}));
	recomecar.chama("grab_focus", {});
}

// Se a família quer pagar menos, abre a conversa do preço e devolve verdadeiro. "depois" é o que fazer com o trato feito.
Bol Consulta::regatear(Var depois) {
	if (trato || jeito == "graca"_t || !do_jogo("Partida").chama("vai_pechinchar", {ficha.at("id")})) {
		return false;
	}
	Var t = casos.at("pechincha");
	perguntas.chama("hide", {});
	opcoes.chama("hide", {});
	esvaziar(remedios);
	historia["text"] = t.at("texto").format(ficha);
	for (Tex como : cada(t.at("opcoes"))) {
		EmOrdem{[&](const Var& o1, const Var& o2) { return botao(o1, o2, funcao([=, this]() {
			trato = do_jogo("Partida").chama("pechinchar", {ficha.at("id"), como});
			depois.call();
		})); }, remedios, t.at("opcoes").at(como).format(Var::dicio({{"chance", do_jogo("Partida").chama("chance_de_convencer", {ficha.at("id")})}}))}.valor();
	}
	historia.chama("show", {});
	remedios.chama("show", {});
	remedios.chama("get_child", {0}).chama("grab_focus", {});
	return true;
}

// --- A escolha -----------------------------------------------------------------
Var Consulta::botao(Var onde, Tex texto, Var acao) {
	Var novo_ = chama("get_node", {"Admitir"_t}).duplicate(0);  // 0: copia a aparência, sem as ligações
	novo_["text"] = texto;
	novo_.chama("show", {});  // o modelo some nos pedidos
	if (onde == perguntas) {
	}
	// duas colunas iguais: a frase comprida quebra, e não empurra a tela
	novo_.at("pressed").chama("connect", {acao});
	onde.chama("add_child", {novo_});
	return novo_;
}

void Consulta::esvaziar(Var onde) {
	for (Var filho : cada(onde.chama("get_children", {}))) {
		onde.chama("remove_child", {filho});
		filho.chama("queue_free", {});
	}
}

void Consulta::escolher(Tex acao, Tex remedio, Var receita) {
	if (acao == "tratar"_t && regatear(Var::de_funcao([this](const Args& a) -> Var { return a.size() <= 1 ? (escolher(a[0]), Var()) : a.size() <= 2 ? (escolher(a[0], a[1]), Var()) : (escolher(a[0], a[1], a[2]), Var()); }).bind(acao, remedio, receita))) {
		return;
	}
	Tex doenca = paciente.at("doenca");
	if (acao == "tratar"_t) {
		ficha["fala"] = (receita ? Var(textos.at("fala_da_receita").replace("{receita}"_t, receita.at("nome"))) : Var(textos.at("remedios").at(remedio).at("fala")));
	}
	Var efeito = EmOrdem{[&](const Var& o1, const Var& o5, const Var& o7, const Var& o8, const Var& o9) { return do_jogo("Partida").chama("atender", {o1, acao, doenca, remedio, o5, receita, o7, o8, o9}); }, ficha.at("id"), examinou, jeito, minutos(), extra()}.valor();
	historia["text"] = (trato ? Var(casos.at("pechincha").at("fins").at(trato.at("fim")) + "\n\n"_t) : Var(""_t)) + casos.at("agora").get(acao, Var::dicio({})).get(tipo, textos.at("agora").at(acao)).format(ficha);
	concluir(efeito);
	// Grava antes da cena: fechar o jogo no meio dela não perde a decisão.
	registrar(acao, efeito, doenca, (receita ? Var("receita"_t) : Var(remedio)));
	if (encenar.is_valid()) {
		chama("hide", {});
		encenar.call((acao == "tratar"_t ? Var(CENAS.get(tipo, acao)) : Var(acao)), ficha);
		chama("show", {});
	}
	recomecar.chama("grab_focus", {});
}

// O que a Partida guarda com o caso, além da doença e do remédio.
Var Consulta::extra() {
	Fixo tudo = Var::dicio({{"tipo", tipo}, {"fase", vez.at("fase")}, {"riscadas", vez.at("riscadas")}, {"paga", Casos::paga(lembra) * trato.get("paga"_t, 1.0)}});
	if (vez.has("bicho"_t)) {
		tudo["bicho"] = vez.at("bicho");
	}
	if (passos) {
		tudo["passos"] = passos;
	}
	return tudo;
}

void Consulta::concluir(Var efeito) {
	caderno["visible"] = tipo != "pedido"_t;
	historia.chama("show", {});
	lugar.chama("show", {});
	// Só o dinheiro aparece: é o que Bento tem na mão. O resto a vila conta depois.
	// %+d escreve o número sempre com sinal: +12 ou -4.
	resultado["text"] = "%+d moedas"_t % efeito.at("agora");
	resultado["visible"] = efeito.at("agora") != 0;
	perguntas.chama("hide", {});
	opcoes.chama("hide", {});
	remedios.chama("hide", {});
	recomecar.chama("show", {});
}

void Consulta::registrar(Tex acao, Var efeito, Tex doenca, Tex remedio) {
	Fixo erro = 7;
	if (caminho_do_diario != ""_t) {
		erro = Diario::gravar(Diario::criar_evento(do_jogo("Partida").at("dia"), ficha.at("id"), acao, efeito, doenca, remedio), caminho_do_diario);
	}
	if (erro != 0) {
		aviso["text"] = "Esta decisão não foi gravada em consultas.jsonl (%s)."_t % error_string_(erro);
		aviso.chama("show", {});
	}
}

Int Consulta::minutos() {
	Fixo exames = respostas.keys().filter(funcao([=, this](Tex sinal) -> Var { return !Casos::TIPOS.at(tipo).at("perguntas").contem(sinal); })).size();
	return Reputacao::minutos(perguntas_feitas + passos.size(), exames);
}

// As doenças em ordem de chance, com o que já se descobriu.
Tex Consulta::texto_do_caderno() {
	Var tabela = Casos::TIPOS.at(tipo);
	Var chances = Doencas::chances(respostas, do_jogo("Partida").chama("chove", {}), tabela.at("doencas"), tabela.at("sinais"), vez.at("riscadas"));
	Fixo ordem = chances.keys();
	// Bêbado, ele não lê os próprios números, e a ordem também não ajuda.
	Fixo zonzo = do_jogo("Partida").chama("estados", {}).contem("bebado"_t);
	if (zonzo) {
		ordem.sort();
	} else {
		ordem.sort_custom(funcao([=](Tex a, Tex b) -> Var { return chances.at(a) > chances.at(b); }));
	}
	Var linhas = Var::lista({});
	for (Tex doenca : cada(ordem)) {
		if (vez.at("riscadas").contem(doenca)) {
			linhas.append(casos.at("prontuario").at("riscadas").format(Var::dicio({{"doencas", Casos::nome_de(doenca).trim_prefix("um "_t)}})));
			continue;
		}
		Tex nome = Casos::nome_de(doenca).trim_prefix("um "_t);
		linhas.append((zonzo ? Var("??%%  %s"_t % nome) : Var("%d%%  %s"_t % Var::lista({roundi_(chances.at(doenca) * 100), nome}))));
	}
	Fixo restam = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, do_jogo("Partida").chama("perguntas_para", {tipo}), perguntas_feitas}.valor();
	if (vez.at("fase") > 1) {
		linhas.append(casos.at("prontuario").at("fase").format(Var::dicio({{"fase", vez.at("fase")}, {"chance", EmOrdem{[&](const Var& o1, const Var& o2) { return Casos::chance_de_salvar(o1, o2); }, vez.at("fase"), do_jogo("Partida").chama("nivel", {"prescrever"_t})}.valor()}})));
	}
	if (do_jogo("Partida").chama("chove", {}) && tipo == "doente"_t) {
		linhas.append("Chuva junta água parada, e com ela vem a maleita."_t);
	}
	linhas.append(textos.at("ritmos").at(Reputacao::ritmo(minutos())).format(Var::dicio({{"minutos", minutos()}})));
	for (Var estado : cada(do_jogo("Partida").chama("estados", {}))) {
		if (asseio.at("na_consulta").has(estado)) {
			linhas.append(asseio.at("na_consulta").at(estado));
		}
	}
	return "Seu caderno     (perguntas que faltam: %d)\n%s"_t % Var::lista({restam, "\n"_t.join(linhas)});
}

static const Classe::Registro registro_Consulta("consulta", {
	{"new", [](const Args&) -> Var { return novo<Consulta>(); }},
}, &Consulta::preparar);

Consulta::Consulta() {
	preparar();
}

static const Campos<Consulta>& campos_Consulta() {
	static const Campos<Consulta> tabela = {
		{"na_vila", campo<&Consulta::na_vila>()},
		{"encenar", campo<&Consulta::encenar>()},
		{"gesto", campo<&Consulta::gesto>()},
		{"caminho_do_diario", campo<&Consulta::caminho_do_diario>()},
		{"dado", campo<&Consulta::dado>()},
		{"textos", campo<&Consulta::textos>()},
		{"asseio", campo<&Consulta::asseio>()},
		{"maleta", campo<&Consulta::maleta>()},
		{"casos", campo<&Consulta::casos>()},
		{"vez", campo<&Consulta::vez>()},
		{"tipo", campo<&Consulta::tipo>()},
		{"lembra", campo<&Consulta::lembra>()},
		{"passos", campo<&Consulta::passos>()},
		{"trato", campo<&Consulta::trato>()},
		{"ficha", campo<&Consulta::ficha>()},
		{"paciente", campo<&Consulta::paciente>()},
		{"respostas", campo<&Consulta::respostas>()},
		{"perguntas_feitas", campo<&Consulta::perguntas_feitas>()},
		{"examinou", campo<&Consulta::examinou>()},
		{"jeito", campo<&Consulta::jeito>()},
		{"titulo", campo<&Consulta::titulo>()},
		{"lugar", campo<&Consulta::lugar>()},
		{"historia", campo<&Consulta::historia>()},
		{"caderno", campo<&Consulta::caderno>()},
		{"perguntas", campo<&Consulta::perguntas>()},
		{"opcoes", campo<&Consulta::opcoes>()},
		{"remedios", campo<&Consulta::remedios>()},
		{"resultado", campo<&Consulta::resultado>()},
		{"aviso", campo<&Consulta::aviso>()},
		{"recomecar", campo<&Consulta::recomecar>()},
		{"terminou", {[](const Consulta& e) -> Var { return const_cast<Consulta&>(e).terminou.valor(); }, nullptr}},
		{"ARQUIVO_DE_TEXTOS", {[](const Consulta&) -> Var { return Consulta::ARQUIVO_DE_TEXTOS; }, nullptr}},
		{"ARQUIVO_DOS_CASOS", {[](const Consulta&) -> Var { return Consulta::ARQUIVO_DOS_CASOS; }, nullptr}},
		{"CENAS", {[](const Consulta&) -> Var { return Consulta::CENAS; }, nullptr}},
		{"Doencas", {[](const Consulta&) -> Var { return Classe::de("doencas"); }, nullptr}},
		{"Casos", {[](const Consulta&) -> Var { return Classe::de("casos"); }, nullptr}},
		{"Habilidades", {[](const Consulta&) -> Var { return Classe::de("habilidades"); }, nullptr}},
		{"Vida", {[](const Consulta&) -> Var { return Classe::de("vida"); }, nullptr}},
		{"Reputacao", {[](const Consulta&) -> Var { return Classe::de("reputacao"); }, nullptr}},
		{"Diario", {[](const Consulta&) -> Var { return Classe::de("diario"); }, nullptr}},
	};
	return tabela;
}

static const Metodos<Consulta>& metodos_Consulta() {
	static const Metodos<Consulta> tabela = {
		{"_ready", [](Consulta& e, const Args& a) -> Var { return (e._ready(), Var()); }},
		{"comecar", [](Consulta& e, const Args& a) -> Var { return (e.comecar(), Var()); }},
		{"narrar_chegada", [](Consulta& e, const Args& a) -> Var { return (e.narrar_chegada(), Var()); }},
		{"texto_do_prontuario", [](Consulta& e, const Args& a) -> Var { return Var(e.texto_do_prontuario()); }},
		{"receitas", [](Consulta& e, const Args& a) -> Var { return Var(e.receitas()); }},
		{"prender", [](Consulta& e, const Args& a) -> Var { return (e.prender(a[0], a[1]), Var()); }},
		{"botao_de_buscar", [](Consulta& e, const Args& a) -> Var { return (e.botao_de_buscar(a[0]), Var()); }},
		{"mostrar_opcoes", [](Consulta& e, const Args& a) -> Var { return (e.mostrar_opcoes(), Var()); }},
		{"ver_de_longe", [](Consulta& e, const Args& a) -> Var { return (e.ver_de_longe(), Var()); }},
		{"descobrir", [](Consulta& e, const Args& a) -> Var { return (e.descobrir(a[0]), Var()); }},
		{"mostrar_remedios", [](Consulta& e, const Args& a) -> Var { return (e.mostrar_remedios(), Var()); }},
		{"vender", [](Consulta& e, const Args& a) -> Var { return (e.vender(), Var()); }},
		{"mostrar_receitas", [](Consulta& e, const Args& a) -> Var { return (e.mostrar_receitas(a[0]), Var()); }},
		{"botao_do_jeito", [](Consulta& e, const Args& a) -> Var { return (e.botao_do_jeito(), Var()); }},
		{"abrir_remedios", [](Consulta& e, const Args& a) -> Var { return (e.abrir_remedios(), Var()); }},
		{"mostrar_ferida", [](Consulta& e, const Args& a) -> Var { return (e.mostrar_ferida(), Var()); }},
		{"cuidar", [](Consulta& e, const Args& a) -> Var { return (e.cuidar(a[0]), Var()); }},
		{"fechar_ferida", [](Consulta& e, const Args& a) -> Var { return (e.fechar_ferida(), Var()); }},
		{"pedido", [](Consulta& e, const Args& a) -> Var { return Var(e.pedido()); }},
		{"mostrar_pedido", [](Consulta& e, const Args& a) -> Var { return (e.mostrar_pedido(), Var()); }},
		{"pode", [](Consulta& e, const Args& a) -> Var { return Var(e.pode(a[0])); }},
		{"responder", [](Consulta& e, const Args& a) -> Var { return (e.responder(a[0], a[1]), Var()); }},
		{"regatear", [](Consulta& e, const Args& a) -> Var { return Var(e.regatear(a[0])); }},
		{"botao", [](Consulta& e, const Args& a) -> Var { return Var(e.botao(a[0], a[1], a[2])); }},
		{"esvaziar", [](Consulta& e, const Args& a) -> Var { return (e.esvaziar(a[0]), Var()); }},
		{"escolher", [](Consulta& e, const Args& a) -> Var { return a.size() <= 1 ? (e.escolher(a[0]), Var()) : a.size() <= 2 ? (e.escolher(a[0], a[1]), Var()) : (e.escolher(a[0], a[1], a[2]), Var()); }},
		{"extra", [](Consulta& e, const Args& a) -> Var { return Var(e.extra()); }},
		{"concluir", [](Consulta& e, const Args& a) -> Var { return (e.concluir(a[0]), Var()); }},
		{"registrar", [](Consulta& e, const Args& a) -> Var { return (e.registrar(a[0], a[1], a[2], a[3]), Var()); }},
		{"minutos", [](Consulta& e, const Args& a) -> Var { return Var(e.minutos()); }},
		{"texto_do_caderno", [](Consulta& e, const Args& a) -> Var { return Var(e.texto_do_caderno()); }},
	};
	return tabela;
}

Var Consulta::le(const Var& nome) const { if (!campos_Consulta().count(nome.s())) { if (!tem_metodo(nome.s())) { return No::le(nome); } } return ler_campo(campos_Consulta(), *this, nome); }
void Consulta::por(const Var& nome, const Var& valor) { if (!campos_Consulta().count(nome.s())) { return No::por(nome, valor); } por_campo(campos_Consulta(), *this, nome, valor); }
Var Consulta::chama(const std::string& nome, const Args& a) { if (!tem_metodo(nome)) { return No::chama(nome, a); } return chamar_metodo(metodos_Consulta(), *this, nome, a); }
bool Consulta::tem(const std::string& nome) const { return campos_Consulta().count(nome) > 0 || No::tem(nome); }
bool Consulta::tem_metodo(const std::string& nome) const { return metodos_Consulta().count(nome) > 0; }

}  // namespace doutor
