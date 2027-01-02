// Escrito por ferramentas/gd_para_cpp.py a partir de regras/politica.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Politica.h"

#include "Jogo/Caminhos.h"

namespace doutor {

// Eleições da Câmara, o que cada governo muda e o complô dos coronéis.
// Só contas, para dar para testar sem abrir o jogo. Tudo o que muda mora em Partida.politica,
// e o que se lê está em textos/politica.json.

Var Politica::CORONEIS;
Var Politica::BODE;
Var Politica::BENTO;
// o próprio doutor, quando o caminho dele é o de coronel: regras/caminhos.gd
// As turmas de votantes. A chave é o dono da turma, e "mortos" são os nomes que estão também no cemitério.
// Em janeiro de 1881 a Lei Saraiva exigiu ler e provar a renda, e quase ninguém pôde mais votar: é a coluna "depois".
Var Politica::BLOCOS;
Var Politica::ANO_DA_LEI;
// Com quantos pontos cada um começa em cada turma. Quem não está na lista começa com zero.
Var Politica::COMECO;
Var Politica::DE_QUEM_GOVERNA;
// quem está na cadeira começa na frente em toda turma
Var Politica::PRIMEIRA;
// o dia da primeira eleição
Var Politica::CAMPANHA;
// dias de campanha
Var Politica::PERIODO;
// dias entre uma eleição e outra
// A "temperatura" da conta dos votos: 10 pontos a mais valem 2,7 vezes a chance.
Var Politica::TEMPERATURA;
Var Politica::PRECO_DO_VOTO;
// moedas
Var Politica::PESQUISA;
Var Politica::REGISTRO;
// para o bode entrar na lista
Var Politica::REGISTRO_DO_DOUTOR;
Var Politica::DEGRAU_DO_CANDIDATO;
// do caminho de coronel
Var Politica::FEITOS_DA_VITORIA;
// ganhar a Câmara vale por oito dias de mando
Var Politica::NA_PESQUISA;
// pessoas ouvidas
Var Politica::NA_URNA;
// papéis que entram juntos
Var Politica::RISCO_DA_URNA;
// em cem
Var Politica::RISCO_DA_COMPRA;
// O discurso: quantos pontos cada tema dá em cada turma, para uma palavra de peso 10.
Var Politica::TEMAS;
// não pede voto para ninguém: solta os que estão presos
// O que cada governo muda. Quem não tem a chave não muda nada.
// "preco" e "imposto" multiplicam. "doentes" e "esquece" somam, por noite. "ladrao" e "assalto" multiplicam a chance da rua.
Var Politica::GOVERNOS;
// O presente de quem ganhou com a sua ajuda.
Var Politica::PRESENTES;
// --- O complô ---
Var Politica::ODEIA;
// daqui para cima, o coronel entra no complô
Var Politica::SUSSURRO;
Var Politica::BOICOTE;
Var Politica::DENUNCIA;
Var Politica::JURI;
Var Politica::POR_NOITE;
// o complô não cresce mais do que isto
Var Politica::ESFRIA;
// por noite, quando sobra menos de dois
Var Politica::PROVAS;
Var Politica::PRESENTE;
// moedas
Var Politica::JURADOS;
Var Politica::PRESSAO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Politica::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	CORONEIS = Var::lista({"Honorio"_t, "Teodorico"_t, "Hermengarda"_t, "Florencio"_t});
	BODE = "Barao"_t;
	BENTO = "Bento"_t;
	BLOCOS = Var::dicio({
		{"Juca", Var::dicio({{"votos", 9}, {"depois", 0}})},
		{"Zefa", Var::dicio({{"votos", 8}, {"depois", 0}})},
		{"Elias", Var::dicio({{"votos", 8}, {"depois", 1}})},
		{"Nicolau", Var::dicio({{"votos", 5}, {"depois", 2}})},
		{"Salustiano", Var::dicio({{"votos", 5}, {"depois", 1}})},
		{"mortos", Var::dicio({{"votos", 6}, {"depois", 3}})}
	});
	ANO_DA_LEI = 1881;
	COMECO = Var::dicio({
		{"Juca", Var::dicio({{"Honorio", 14}, {"Barao", 4}})},
		{"Zefa", Var::dicio({{"Teodorico", 8}})},
		{"Elias", Var::dicio({{"Hermengarda", 10}})},
		{"Nicolau", Var::dicio({{"Florencio", 10}})},
		{"Salustiano", Var::dicio({{"Florencio", 4}, {"Teodorico", 2}, {"Barao", 6}})},
		{"mortos", Var::dicio({{"Honorio", 16}})}
	});
	DE_QUEM_GOVERNA = 6;
	PRIMEIRA = 10;
	CAMPANHA = 5;
	PERIODO = 14;
	TEMPERATURA = 10.0;
	PRECO_DO_VOTO = 2;
	PESQUISA = 3;
	REGISTRO = 6;
	REGISTRO_DO_DOUTOR = 30;
	DEGRAU_DO_CANDIDATO = 2;
	FEITOS_DA_VITORIA = 8;
	NA_PESQUISA = 10;
	NA_URNA = 5;
	RISCO_DA_URNA = 35;
	RISCO_DA_COMPRA = 20;
	TEMAS = Var::dicio({
		{"agua", Var::dicio({{"Zefa", 8}, {"Juca", 5}, {"Nicolau", -3}})},
		{"ordem", Var::dicio({{"Nicolau", 7}, {"Elias", 4}, {"Juca", -4}})},
		{"progresso", Var::dicio({{"Salustiano", 8}, {"Nicolau", 4}, {"Elias", -5}})},
		{"cabresto", Var::dicio({})}
	});
	GOVERNOS = Var::dicio({
		{"Bento", Var::dicio({{"doentes", 1}, {"imposto", 0.5}, {"esquece", 5}})},
		{"Honorio", Var::dicio({{"preco", 1.1}, {"esquece", -4}, {"ladrao", 0}})},
		{"Teodorico", Var::dicio({{"doentes", 1}, {"esquece", 5}, {"assalto", 2}})},
		{"Hermengarda", Var::dicio({{"doentes", 1}, {"povo", 0.6}})},
		{"Florencio", Var::dicio({{"preco", 1.15}, {"imposto", 1.5}, {"jornal", true}})},
		{"Barao", Var::dicio({{"preco", 0.9}, {"imposto", 0.0}})}
	});
	PRESENTES = Var::dicio({
		{"Honorio", "patente"_t},
		{"Teodorico", "berrante"_t},
		{"Hermengarda", "bengala_do_finado"_t},
		{"Florencio", "jornal_emoldurado"_t},
		{"Barao", "sineta"_t}
	});
	ODEIA = 25;
	SUSSURRO = 25;
	BOICOTE = 50;
	DENUNCIA = 75;
	JURI = 100;
	POR_NOITE = 15.0;
	ESFRIA = 12;
	PROVAS = 2;
	PRESENTE = 25;
	JURADOS = Var::lista({"Juca"_t, "Zefa"_t, "Elias"_t, "Nicolau"_t, "Salustiano"_t});
	PRESSAO = 20.0;
}

// o que os coronéis já disseram no ouvido de cada jurado
Var Politica::nova() {
	return Var::dicio({{"governo", ""_t}, {"desde", 0}, {"proxima", PRIMEIRA}, {"pontos", Var::dicio({})}, {"apoio", ""_t}, {"bode", false}, {"mortos", ""_t}, {"livres", Var::lista({})}, {"ultima", Var::dicio({})}, {"recados", Var::lista({})}, {"historia", Var::lista({})}, {"complo", Var::dicio({{"forca", 0.0}, {"provas", 0}, {"discordia", 0}, {"fase", 0}, {"juri", 0}})}});
}

// a campanha de agora
// --- O calendário ------------------------------------------------------------
// Do fim de 1878 ao epílogo a história anda aos saltos de anos. Enquanto isso a Câmara fica quieta.
Bol Politica::calada(Var partida) {
	return partida.at("marcas").contem("cena_lembranca"_t) && !partida.at("marcas").contem("cena_epilogo"_t);
}

Int Politica::dias_ate(Var partida) {
	return Int(partida.at("politica").at("proxima")) - partida.at("dia");
}

// "juri", "calada", "votacao", "campanha", "governa" ou "fechada", nesta ordem de importância.
Tex Politica::fase(Var partida) {
	Var politica = partida.at("politica");
	if (politica.at("complo").at("juri") == partida.at("dia")) {
		return "juri"_t;
	}
	if (calada(partida)) {
		return "calada"_t;
	}
	if (!politica.at("pontos").is_empty()) {
		return (dias_ate(partida) <= 0 ? Var("votacao"_t) : Var("campanha"_t));
	}
	return (politica.at("governo") ? Var("governa"_t) : Var("fechada"_t));
}

Bol Politica::em_campanha(Var partida) {
	return !calada(partida) && !partida.at("politica").at("pontos").is_empty();
}

Int Politica::votos_de(Tex bloco, Var partida) {
	if (bloco == "mortos"_t && partida.at("politica").at("mortos") == "riscados"_t) {
		return 0;
	}
	return (partida.at("ano") >= ANO_DA_LEI ? Var(BLOCOS.at(bloco).at("depois")) : Var(BLOCOS.at(bloco).at("votos")));
}

Int Politica::total_de_votos(Var partida) {
	Fixo soma = 0;
	for (Tex bloco : cada(BLOCOS)) {
		soma += votos_de(bloco, partida);
	}
	return soma;
}

Var Politica::candidatos(Var partida) {
	Var lista = CORONEIS.duplicate();
	if (partida.at("politica").at("bode")) {
		lista.append(BODE);
	}
	if (partida.at("politica").get("bento"_t, false)) {
		lista.append(BENTO);
	}
	return lista;
}

void Politica::abrir_campanha(Var partida) {
	Var politica = partida.at("politica");
	politica["pontos"] = Var::dicio({});
	politica["apoio"] = ""_t;
	politica["bode"] = politica.at("governo") == BODE;  // quem governa não precisa se registrar outra vez
	politica["mortos"] = ""_t;
	politica["livres"] = Var::lista({});
	politica["bento"] = politica.at("governo") == BENTO && partida.at("caminho").at("qual") == "coronel"_t;
	if (politica.at("bento")) {
		politica["apoio"] = BENTO;  // quem está na cadeira pede voto para si
	}
	for (Tex bloco : cada(BLOCOS)) {
		politica.at("pontos")[bloco] = Var::dicio({});
		for (Tex quem : cada(CORONEIS + Var::lista({BODE, BENTO}))) {
			politica.at("pontos").at(bloco)[quem] = Flu(COMECO.at(bloco).get(quem, 0) + (quem == politica.at("governo") ? Var(DE_QUEM_GOVERNA) : Var(0)));
		}
	}
}

// --- De pontos a votos -------------------------------------------------------
// A parte de cada candidato numa turma, de 0 a 1. A soma dá sempre 1.
// Cada um vale e^(pontos / 10), e a sua parte é esse valor dividido pela soma de todos.
Var Politica::partes(Tex bloco, Var partida) {
	Fixo pesos = Var::dicio({});
	Fixo soma = 0.0;
	for (Var quem : cada(candidatos(partida))) {
		pesos[quem] = exp_(partida.at("politica").at("pontos").at(bloco).at(quem) / TEMPERATURA);
		soma += pesos.at(quem);
	}
	for (Tex quem : cada(pesos)) {
		pesos[quem] /= soma;
	}
	return pesos;
}

Tex Politica::quem_lidera(Tex bloco, Var partida) {
	Fixo melhor = ""_t;
	Var pontos = partida.at("politica").at("pontos").at(bloco);
	for (Var quem : cada(candidatos(partida))) {
		if (melhor == ""_t || pontos.at(quem) > pontos.at(melhor)) {
			melhor = quem;
		}
	}
	return melhor;
}

// Para escrever no painel: "firme" (mais de 60%), "pende" (mais de 35%) ou "dividido".
Tex Politica::como_esta(Tex bloco, Var partida) {
	Flu parte = partes(bloco, partida).at(quem_lidera(bloco, partida));
	return (parte > 0.6 ? Var("firme"_t) : Var((parte > 0.35 ? Var("pende"_t) : Var("dividido"_t))));
}

void Politica::mudar(Tex bloco, Tex quem, Flu quanto, Var partida) {
	partida.at("politica").at("pontos").at(bloco)[quem] += quanto;
}

// Uma roleta: anda pelas fatias até a sorte acabar.
Tex Politica::sortear(Var fatias, Flu sorte) {
	Fixo ultimo = ""_t;
	for (Tex quem : cada(fatias)) {
		ultimo = quem;
		sorte -= fatias.at(quem);
		if (sorte < 0) {
			break;
		}
	}
	return ultimo;
}

// --- O que o doutor faz ------------------------------------------------------
// Quanto a palavra dele pesa. No começo do jogo dá uns 10.
Flu Politica::palavra(Var partida) {
	return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, 5.0 + partida.at("fama") / 20.0, 2.0 * partida.chama("nivel", {"oratoria"_t})}.valor();
}

Bol Politica::apoiar(Tex quem, Var partida) {
	Var politica = partida.at("politica");
	if (!em_campanha(partida) || politica.at("apoio") != ""_t || !candidatos(partida).contem(quem)) {
		return false;
	}
	politica["apoio"] = quem;
	for (Var bloco : cada(JURADOS)) {
		// Quem gosta de você ouve mais. Quem não gosta quase não ouve.
		mudar(bloco, quem, Var(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, 0.6 * palavra(partida), 100 + partida.chama("afinidade", {bloco})}.valor()) / 100.0, partida);
	}
	for (Var outro : cada(CORONEIS)) {
		partida.chama("aproximar", {outro, (outro == quem ? Var(10) : Var(-6))});
	}
	return true;
}

Bol Politica::registrar_bode(Var partida) {
	if (!em_campanha(partida) || partida.at("politica").at("bode") || partida.at("dinheiro") < REGISTRO) {
		return false;
	}
	partida["dinheiro"] -= REGISTRO;
	partida.at("politica")["bode"] = true;
	partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", 2}})});
	return true;
}

// O doutor em pessoa. Precisa mandar em alguma coisa antes, e não pode ter dado a palavra a outro.
Bol Politica::pode_se_candidatar(Var partida) {
	return em_campanha(partida) && partida.at("politica").at("apoio") == ""_t && partida.at("dinheiro") >= REGISTRO_DO_DOUTOR && partida.at("caminho").at("qual") == "coronel"_t && Caminhos::degrau(partida) >= DEGRAU_DO_CANDIDATO;
}

Bol Politica::candidatar(Var partida) {
	if (!pode_se_candidatar(partida)) {
		return false;
	}
	partida["dinheiro"] -= REGISTRO_DO_DOUTOR;
	partida.at("politica")["bento"] = true;
	partida.at("politica")["apoio"] = BENTO;
	for (Tex bloco : cada(BLOCOS)) {  // uma campanha começada antes desta versão não tinha o nome dele
		partida.at("politica").at("pontos").at(bloco).get_or_add(BENTO, 0.0);
	}
	for (Var bloco : cada(JURADOS)) {
		mudar(bloco, BENTO, Var(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, 0.4 * palavra(partida), 100 + partida.chama("afinidade", {bloco})}.valor()) / 100.0, partida);
	}
	for (Var outro : cada(CORONEIS)) {
		partida.chama("aproximar", {outro, -8});  // agora é concorrência
	}
	return true;
}

Int Politica::preco_da_turma(Tex bloco, Var partida) {
	return votos_de(bloco, partida) * PRECO_DO_VOTO;
}

// Uma vez por dia com cada turma.
Bol Politica::pode_pedir(Tex bloco, Var partida) {
	return em_campanha(partida) && votos_de(bloco, partida) > 0 && !partida.at("feito_hoje").contem("voto:"_t + bloco);
}

// "como" é "convencer", "comprar", "medo" ou "livrar". Devolve se deu certo.
Bol Politica::pedir(Tex bloco, Tex como, Var partida) {
	Var politica = partida.at("politica");
	if (!pode_pedir(bloco, partida) || (politica.at("apoio") == ""_t && como != "livrar"_t)) {
		return false;
	}
	if (como == "comprar"_t && partida.at("dinheiro") < preco_da_turma(bloco, partida)) {
		return false;
	}
	partida.at("feito_hoje").append("voto:"_t + bloco);
	if (const Var caso_ = como; true) {
		if (caso_ == "convencer"_t) {
			if (!partida.chama("convencer", {bloco})) {
				return false;
			}
			EmOrdem{[&](const Var& o2, const Var& o3) { return mudar(bloco, o2, o3, partida); }, politica.at("apoio"), 0.7 * palavra(partida)}.valor();
			partida.chama("aproximar", {bloco, 2});
		} else if (caso_ == "comprar"_t) {
			partida["dinheiro"] -= preco_da_turma(bloco, partida);
			mudar(bloco, politica.at("apoio"), 15, partida);
			partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", -6}, {"fama", 0}})});
			partida.chama("levantar_suspeita", {8, "suborno"_t});
			if ((partida.at("urna").chama("randf", {}) * 100) < RISCO_DA_COMPRA) {
				partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", -5}})});
			}
		} else if (caso_ == "medo"_t) {
			partida.chama("aproximar", {bloco, -8});
			if (!partida.chama("intimidar", {bloco})) {
				return false;
			}
			mudar(bloco, politica.at("apoio"), 13, partida);
		} else if (caso_ == "livrar"_t) {
			Fixo dono = quem_lidera(bloco, partida);
			for (Tex quem : cada(politica.at("pontos").at(bloco))) {
				politica.at("pontos").at(bloco)[quem] *= 0.4;  // todos mais perto de zero é todos mais perto do empate
			}
			partida.chama("aproximar", {dono, -6});
			if (!politica.at("livres").contem(bloco)) {  // soltar duas vezes a mesma turma não é honra em dobro
				politica.at("livres").append(bloco);
				partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 3}, {"fama", 0}})});
				partida.chama("aproximar", {bloco, 5});
			}
		}
	}
	return true;
}

// Devolve se o povo gostou. Quem fala mal só colhe a parte ruim do tema.
Bol Politica::discursar(Tex tema, Var partida) {
	Var politica = partida.at("politica");
	partida.at("feito_hoje").append("discurso"_t);
	Bol gostou = partida.chama("convencer", {});
	if (tema == "cabresto"_t) {
		for (Var quem : cada(CORONEIS)) {
			partida.chama("aproximar", {quem, -4});
			if (gostou) {
				politica.at("pontos").at("Juca")[quem] *= 0.5;
				politica.at("pontos").at("mortos")[quem] *= 0.5;
			}
		}
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", (gostou ? Var(3) : Var(1))}, {"fama", (gostou ? Var(2) : Var(0))}})});
		return gostou;
	}
	for (Tex bloco : cada(TEMAS.at(tema))) {
		Flu quanto = Var(TEMAS.at(tema).at(bloco) * palavra(partida)) / 10.0;
		if (gostou || quanto < 0) {
			mudar(bloco, politica.at("apoio"), quanto, partida);
		}
	}
	partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", (gostou ? Var(2) : Var(-1))}})});
	return gostou;
}

void Politica::riscar_mortos(Var partida) {
	Fixo dono = quem_lidera("mortos"_t, partida);
	partida.at("politica")["mortos"] = "riscados"_t;
	partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 6}, {"fama", 0}})});
	partida.chama("aproximar", {dono, -15});
}

void Politica::falar_pelos_mortos(Var partida) {
	partida.at("politica")["mortos"] = "alistados"_t;
	mudar("mortos"_t, partida.at("politica").at("apoio"), 30, partida);
	partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", -8}, {"fama", 0}})});
	partida.chama("levantar_suspeita", {10});
}

// Pergunta a dez vivos, um de cada vez. É uma amostra: erra por sorte,
// e erra também por costume, porque os mortos votam e não respondem.
Var Politica::pesquisar(Var partida) {
	partida["dinheiro"] -= PESQUISA;
	partida.at("feito_hoje").append("pesquisa"_t);
	Fixo turmas = Var::dicio({});
	Fixo vivos = 0.0;
	for (Var bloco : cada(JURADOS)) {
		vivos += votos_de(bloco, partida);
	}
	for (Var bloco : cada(JURADOS)) {
		turmas[bloco] = votos_de(bloco, partida) / vivos;
	}
	Fixo respostas = Var::dicio({});
	for (Var quem : cada(candidatos(partida))) {
		respostas[quem] = 0;
	}
	for (Var i : cada(NA_PESQUISA)) {
		respostas[EmOrdem{[&](const Var& o1, const Var& o2) { return sortear(o1, o2); }, partes(sortear(turmas, partida.at("urna").chama("randf", {})), partida), partida.at("urna").chama("randf", {})}.valor()] += 1;
	}
	return respostas;
}

// --- A votação ---------------------------------------------------------------
// "voto" é o candidato do doutor, ou "" para quem não votou. Muda o governo e devolve o que a apuração vai mostrar:
// votos por candidato, os papéis na ordem em que saem da caixa, total, vencedor, empate e anulada.
Var Politica::apurar(Var partida, Tex voto, Bol gravida, Bol presente) {
	Var politica = partida.at("politica");
	Var papeis = Var::lista({});
	for (Tex bloco : cada(BLOCOS)) {
		Fixo fatias = partes(bloco, partida);
		for (Var i : cada(votos_de(bloco, partida))) {
			papeis.append(sortear(fatias, partida.at("urna").chama("randf", {})));
		}
	}
	if (voto) {
		papeis.append(voto);
		if (!partida.at("marcas").contem("cena_epilogo"_t)) {
			partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", -1}, {"fama", 0}})});  // votou com o nome de um morto
		}
	}
	Fixo anulada = false;
	if (gravida) {
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", -12}, {"fama", 0}})});
		anulada = (partida.at("urna").chama("randf", {}) * 100) < RISCO_DA_URNA;
		if (anulada) {
			partida.chama("levantar_suspeita", {35});
			partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", -6}})});
		} else {
			for (Var i : cada(NA_URNA)) {
				papeis.append(politica.at("apoio"));
			}
		}
	}
	Fixo votos = Var::dicio({});
	for (Var quem : cada(candidatos(partida))) {
		votos[quem] = papeis.count(quem);
	}
	Int maior = votos.values().max();
	Var na_frente = votos.keys().filter(funcao([=](Tex quem) -> Var { return votos.at(quem) == maior; }));
	Tex vencedor = na_frente.at(0);
	if (na_frente.contem(politica.at("governo"))) {
		vencedor = politica.at("governo");  // quem preside a mesa desempata
	}
	for (Var i : cada(range_(papeis.size() - 1, 0, -1))) {  // embaralha: a caixa não guarda ordem
		Int j = partida.at("urna").chama("randi_range", {0, i});
		Fixo troca = papeis.at(i);
		papeis[i] = papeis.at(j);
		papeis[j] = troca;
	}
	Fixo conta = Var::dicio({{"votos", votos}, {"papeis", papeis}, {"total", papeis.size()}, {"vencedor", vencedor}, {"empate", na_frente.size() > 1}, {"anulada", anulada}, {"apoio", politica.at("apoio")}, {"presente", presente}, {"dia", partida.at("dia")}});
	politica["ultima"] = conta;
	if (vencedor == BENTO) {
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", 10}})});
		partida.at("caminho").at("feitos")["coronel"] = Caminhos::feitos(partida, "coronel"_t) + FEITOS_DA_VITORIA;
		conta["subiu"] = Caminhos::subir(partida);
	} else if (politica.at("apoio") == BENTO) {
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", -4}})});
	} else if (politica.at("apoio") == vencedor) {
		partida.chama("aproximar", {vencedor, 20});
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", 5}})});
		if (!partida.at("itens").contem(PRESENTES.at(vencedor))) {
			partida.at("itens").append(PRESENTES.at(vencedor));
		}
	} else if (politica.at("apoio")) {
		partida.chama("aproximar", {vencedor, -10});
		partida.chama("aproximar", {politica.at("apoio"), 10});  // perder junto também aproxima
	}
	empossar(vencedor, partida);
	politica["pontos"] = Var::dicio({});
	politica["bento"] = false;
	politica["proxima"] = partida.at("dia") + PERIODO;
	return conta;
}

void Politica::empossar(Tex quem, Var partida) {
	partida["marcas"] = partida.at("marcas").filter(funcao([=](Tex marca) -> Var { return !marca.begins_with("governo_"_t); }));
	partida.at("marcas").append("governo_"_t + quem);
	if (partida.at("politica").at("governo") != quem) {
		partida.at("politica")["desde"] = partida.at("dia");
	}
	partida.at("politica")["governo"] = quem;
	partida.chama("anotar", {"governo_"_t + quem});
}

// --- O que o governo muda ----------------------------------------------------
Var Politica::muda(Tex chave, Var senao, Var partida) {
	return GOVERNOS.get(partida.at("politica").at("governo"), Var::dicio({})).get(chave, senao);
}

Int Politica::preco(Int moedas, Var partida) {
	Flu vezes = muda("preco"_t, 1.0, partida) - (partida.at("itens").contem("sineta"_t) ? Var(0.05) : Var(0.0));
	return maxi_(mini_(moedas, 1), roundi_(moedas * vezes));
}

Int Politica::doentes(Var partida) {
	return muda("doentes"_t, 0, partida) - (partida.at("politica").at("complo").at("fase") >= BOICOTE ? Var(1) : Var(0));
}

Int Politica::imposto(Int valor, Var partida) {
	return ceili_(valor * muda("imposto"_t, 1.0, partida));
}

// --- O complô ----------------------------------------------------------------
// De 0 a 100. É a afinidade ao contrário, mais o que o doutor fez contra o bolso de cada um.
Int Politica::odio(Tex quem, Var partida) {
	Int quanto = -partida.chama("afinidade", {quem});
	if (quem == "Honorio"_t) {
		quanto += (partida.at("marcas").contem("politica_denunciou"_t) ? Var(20) : Var(0));
		quanto += (partida.at("marcas").contem("mapa_publico"_t) ? Var(10) : Var(0));
	}
	if (partida.at("fama") >= 70 && partida.chama("afinidade", {quem}) < 15) {
		quanto += 10;  // quem não é amigo se incomoda com quem é querido
	}
	return clampi_(quanto, 0, 100);
}

Var Politica::membros(Var partida) {
	return CORONEIS.filter(funcao([=](Tex quem) -> Var { return odio(quem, partida) >= ODEIA; }));
}

// Quanto o complô anda nesta noite: a soma dos ódios dividida por 8, e pela briga entre eles.
Flu Politica::passo(Var partida) {
	Fixo lista = membros(partida);
	if (lista.size() < 2) {  // um homem sozinho com raiva é só um homem com raiva
		return -ESFRIA;
	}
	Fixo soma = 0;
	for (Var quem : cada(lista)) {
		soma += odio(quem, partida);
	}
	return minf_(soma / 8.0 / (1 + partida.at("politica").at("complo").at("discordia")), POR_NOITE);
}

Bol Politica::reunidos(Var partida) {
	return partida.at("politica").at("complo").at("forca") >= SUSSURRO && membros(partida).size() >= 2;
}

Int Politica::chance_de_escutar(Var partida) {
	return mini_(40 + 10 * partida.chama("nivel", {"animais"_t}), 95);
}

Bol Politica::escutar(Var partida) {
	Fixo chance = chance_de_escutar(partida);
	partida.at("feito_hoje").append("janela"_t);
	partida.chama("praticar", {"animais"_t, partida.at("PONTOS_POR_USO")});
	if ((partida.at("urna").chama("randf", {}) * 100) < chance) {
		partida.at("politica").at("complo")["provas"] = mini_(partida.at("politica").at("complo").at("provas") + 1, PROVAS);
		return true;
	}
	partida.chama("levantar_suspeita", {10});
	partida.at("politica").at("complo")["forca"] += 5;
	return false;
}

void Politica::denunciar(Var partida) {
	Fixo inimigos = membros(partida);
	partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 6}, {"fama", 8}})});
	for (Var quem : cada(inimigos)) {
		partida.chama("aproximar", {quem, -10});
	}
	partida.chama("levantar_suspeita", {-20});
	acabar(partida, "complo_desfeito"_t);
	partida.at("politica").at("complo")["discordia"] = 3;  // quem ouviu o que o outro dizia não janta com ele tão cedo
}

void Politica::acabar(Var partida, Tex marca) {
	for (Tex outra : cada(Var::lista({"complo_desfeito"_t, "complo_venceu"_t}))) {
		partida.at("marcas").erase(outra);
	}
	partida.at("marcas").append(marca);
	partida.at("politica").at("complo")["forca"] = (marca == "complo_desfeito"_t ? Var(0.0) : Var(40.0));
	partida.at("politica").at("complo")["fase"] = (marca == "complo_desfeito"_t ? Var(0) : Var(SUSSURRO));
	partida.at("politica").at("complo")["provas"] = 0;
	partida.at("politica").at("complo")["juri"] = 0;
}

// Uma tentativa de paz por dia com cada um.
Bol Politica::pedir_paz(Tex quem, Var partida) {
	partida.at("feito_hoje").append("paz:"_t + quem);
	if (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, partida.at("urna").chama("randf", {}) * 100, partida.chama("chance_do_jeito", {"convencer"_t, quem})}.valor()) {
		partida.chama("praticar", {"oratoria"_t, partida.at("PONTOS_POR_USO")});
		return false;
	}
	partida.chama("praticar", {"oratoria"_t, partida.at("PONTOS_POR_USO")});
	partida.chama("aproximar", {quem, 20});
	return true;
}

Bol Politica::dar_presente(Tex quem, Var partida) {
	if (partida.at("dinheiro") < PRESENTE || partida.at("feito_hoje").contem("presente:"_t + quem)) {
		return false;
	}
	partida["dinheiro"] -= PRESENTE;
	partida.at("feito_hoje").append("presente:"_t + quem);
	partida.chama("aproximar", {quem, 25});
	return true;
}

Bol Politica::intrigar(Tex quem, Var partida) {
	partida.at("feito_hoje").append("intriga"_t);
	if (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, partida.at("urna").chama("randf", {}) * 100, partida.chama("chance_do_jeito", {"mentir"_t, quem})}.valor()) {
		partida.at("politica").at("complo")["discordia"] += 1;
		partida.chama("praticar", {"oratoria"_t, partida.at("PONTOS_POR_USO")});
		return true;
	}
	partida.chama("aproximar", {quem, -10});
	partida.at("politica").at("complo")["forca"] += 8;
	return false;
}

// --- O júri ------------------------------------------------------------------
// O que cada argumento soma na cabeça de cada jurado. "deu" só importa para o riso e o medo.
Int Politica::argumento(Tex qual, Bol deu, Var partida) {
	if (const Var caso_ = qual; true) {
		if (caso_ == "caderno"_t) {
			return (partida.at("tratados") >= 5 ? Var(roundi_(Var(40.0 * partida.at("acertos") / partida.at("tratados")) - 10)) : Var(0));
		} else if (caso_ == "cartas"_t) {
			return 18 * partida.at("politica").at("complo").at("provas");
		} else if (caso_ == "povo"_t) {
			return mini_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, partida.at("fieis").size() * 6, partida.chama("aliados", {}).size() * 4}.valor(), 30);
		} else if (caso_ == "riso"_t) {
			return (deu ? Var(25) : Var(-15));
		}
	}
	return (deu ? Var(25) : Var(-20));
}

// Tenta o argumento e devolve os pontos dele.
Int Politica::argumentar(Tex qual, Var partida) {
	Fixo deu = true;
	if (qual == "riso"_t) {
		deu = partida.chama("convencer", {});
	} else if (qual == "medo"_t) {
		deu = partida.chama("intimidar", {});  // custa honra mesmo quando funciona
	}
	return argumento(qual, deu, partida);
}

// A chance, de 0 a 1, de este jurado dizer "inocente": a curva em S, 1 / (1 + e^(-x / 25)).
Flu Politica::chance_do_jurado(Tex quem, Int argumentos, Var partida) {
	Flu x = partida.chama("afinidade", {quem}) + partida.at("honra") / 3.0 + argumentos - PRESSAO;
	return 1.0 / (1.0 + exp_(Var(-x) / 25.0));
}

// Devolve o voto de cada um: {"Juca": true, ...}. São precisos três.
Var Politica::julgar(Int argumentos, Var partida) {
	Fixo votos = Var::dicio({});
	for (Var quem : cada(JURADOS)) {
		votos[quem] = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, partida.at("urna").chama("randf", {}), chance_do_jurado(quem, argumentos, partida)}.valor();
	}
	if (votos.values().count(true) >= 3) {
		Fixo inimigos = membros(partida);
		acabar(partida, "complo_desfeito"_t);
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 5}, {"fama", 10}})});
		for (Var quem : cada(inimigos)) {
			if (partida.chama("afinidade", {quem}) < -20) {
				partida.chama("aproximar", {quem, -20 - partida.chama("afinidade", {quem})});  // perderam, e fingem que esqueceram
			}
		}
	} else {
		perder(partida);
	}
	return votos;
}

void Politica::perder(Var partida) {
	acabar(partida, "complo_venceu"_t);
	partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", -15}})});
}

// --- A noite -----------------------------------------------------------------
void Politica::amanhecer(Var partida) {
	Var politica = partida.at("politica");
	politica["recados"] = Var::lista({});
	seguir_a_historia(partida);
	if (politica.at("governo")) {
		viver_o_governo(partida);
	}
	if (calada(partida)) {
		politica["pontos"] = Var::dicio({});
		politica.at("complo")["juri"] = 0;
		return;
	}
	andar_a_eleicao(partida);
	andar_o_complo(partida);
}

// A história conta duas trocas de governo: 1880, em que Honório volta, e 1885, em que ele perde por três votos.
void Politica::seguir_a_historia(Var partida) {
	Var politica = partida.at("politica");
	if (partida.at("marcas").contem("cena_eleicao"_t) && !politica.at("historia").contem("1880"_t)) {
		politica.at("historia").append("1880"_t);
		if (!partida.at("marcas").contem("cena_capela"_t) && politica.at("governo") != "Honorio"_t) {
			empossar("Honorio"_t, partida);
			recado("honorio_80"_t, Var::dicio({}), partida);
		}
	}
	if (partida.at("marcas").contem("cena_capela"_t) && !politica.at("historia").contem("1885"_t)) {
		politica.at("historia").append("1885"_t);
		if (partida.at("marcas").contem("politica_denunciou"_t)) {
			Fixo melhor = "Teodorico"_t;
			for (Tex quem : cada(Var::lista({"Hermengarda"_t, "Florencio"_t}))) {
				if (partida.chama("afinidade", {quem}) > partida.chama("afinidade", {melhor})) {
					melhor = quem;
				}
			}
			empossar(melhor, partida);
			recado("mudou"_t, Var::dicio({{"quem", melhor}}), partida);
		}
	}
}

void Politica::viver_o_governo(Var partida) {
	if (muda("jornal"_t, false, partida)) {
		Bol bem = partida.chama("afinidade", {"Florencio"_t}) >= 0;
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", (bem ? Var(1) : Var(-2))}})});
		if (Var(Var(partida.at("dia") - Int(partida.at("politica").at("desde"))) % 4) == 1) {  // a notícia não se repete todo dia
			recado((bem ? Var("jornal_bem"_t) : Var("jornal_mal"_t)), Var::dicio({}), partida);
		}
	}
}

void Politica::andar_a_eleicao(Var partida) {
	Var politica = partida.at("politica");
	if (politica.at("pontos").is_empty()) {
		if (dias_ate(partida) < 0) {  // uma partida antiga, ou a volta depois da história
			politica["proxima"] = partida.at("dia") + CAMPANHA;
		}
		if (dias_ate(partida) <= CAMPANHA) {
			abrir_campanha(partida);
			recado("abriu"_t, Var::dicio({{"dias", dias_ate(partida)}}), partida);
		}
		return;
	}
	if (dias_ate(partida) < 0) {  // passou o dia e o doutor não foi
		Fixo conta = apurar(partida, ""_t, false, false);
		recado("sem_voce"_t, Var::dicio({{"quem", conta.at("vencedor")}, {"votos", conta.at("votos").at(conta.at("vencedor"))}, {"total", conta.at("total")}}), partida);
		return;
	}
	pedir_dos_outros(partida);
	if (dias_ate(partida) <= 1) {
		recado((dias_ate(partida) == 0 ? Var("hoje"_t) : Var("amanha"_t)), Var::dicio({}), partida);
	}
}

// De noite, um dos outros candidatos também trabalha. Se o seu está na frente em alguma turma, é lá que ele bate.
void Politica::pedir_dos_outros(Var partida) {
	Tex apoio = partida.at("politica").at("apoio");
	Fixo outros = CORONEIS.filter(funcao([=](Tex quem) -> Var { return quem != apoio; }));
	Tex quem = outros.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, partida.at("urna").chama("randi", {}), outros.size()}.valor());
	Fixo turmas = BLOCOS.keys().filter(funcao([=](Tex bloco) -> Var { return votos_de(bloco, partida) > 0; }));
	Fixo suas = turmas.filter(funcao([=](Tex bloco) -> Var { return apoio != ""_t && quem_lidera(bloco, partida) == apoio; }));
	if (!suas.is_empty()) {
		turmas = suas;
	}
	Tex bloco = turmas.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, partida.at("urna").chama("randi", {}), turmas.size()}.valor());
	mudar(bloco, quem, (apoio ? Var(partida.at("urna").chama("randi_range", {6, 14})) : Var(partida.at("urna").chama("randi_range", {3, 8}))), partida);
	recado((bloco == "mortos"_t ? Var("campanha_mortos"_t) : Var("campanha"_t)), Var::dicio({{"quem", quem}, {"bloco", bloco}}), partida);
}

void Politica::andar_o_complo(Var partida) {
	Var complo = partida.at("politica").at("complo");
	if (complo.at("juri") > 0 && complo.at("juri") < partida.at("dia")) {  // foi chamado e não apareceu
		perder(partida);
		partida.chama("levantar_suspeita", {100});
		recado("revelia"_t, Var::dicio({}), partida);
		return;
	}
	if (complo.at("discordia") > 0 && Var(partida.at("dia") % 4) == 0) {
		complo["discordia"] -= 1;
	}
	Int antes = complo.at("fase");
	complo["forca"] = clampf_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, complo.at("forca"), passo(partida)}.valor(), 0.0, 100.0);
	complo["fase"] = 0;
	for (Int degrau : cada(Var::lista({SUSSURRO, BOICOTE, DENUNCIA, JURI}))) {
		if (complo.at("forca") >= degrau) {
			complo["fase"] = degrau;
		}
	}
	if (complo.at("fase") >= BOICOTE) {
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", -1}})});
	}
	if (complo.at("fase") > antes) {
		if (const Var caso_ = Int(complo.at("fase")); true) {
			if (caso_ == SUSSURRO) {
				recado("sussurro"_t, Var::dicio({}), partida);
			} else if (caso_ == BOICOTE) {
				recado("boicote"_t, Var::dicio({}), partida);
			} else if (caso_ == DENUNCIA) {
				partida.chama("levantar_suspeita", {30});
				recado("denuncia"_t, Var::dicio({}), partida);
			} else if (caso_ == JURI) {
				complo["juri"] = partida.at("dia");
				recado("juri"_t, Var::dicio({}), partida);
			}
		}
	} else if (complo.at("fase") == 0 && antes > 0) {
		recado((complo.at("discordia") > 0 ? Var("desfez"_t) : Var("esfriou"_t)), Var::dicio({}), partida);
	}
}

void Politica::recado(Tex chave, Var dados, Var partida) {
	partida.at("politica").at("recados").append(Var::dicio({{"chave", chave}, {"dados", dados}}));
}

static const Classe::Registro registro_Politica("politica", {
	{"nova", [](const Args& a) -> Var { return Var(Politica::nova()); }},
	{"calada", [](const Args& a) -> Var { return Var(Politica::calada(a[0])); }},
	{"dias_ate", [](const Args& a) -> Var { return Var(Politica::dias_ate(a[0])); }},
	{"fase", [](const Args& a) -> Var { return Var(Politica::fase(a[0])); }},
	{"em_campanha", [](const Args& a) -> Var { return Var(Politica::em_campanha(a[0])); }},
	{"votos_de", [](const Args& a) -> Var { return Var(Politica::votos_de(a[0], a[1])); }},
	{"total_de_votos", [](const Args& a) -> Var { return Var(Politica::total_de_votos(a[0])); }},
	{"candidatos", [](const Args& a) -> Var { return Var(Politica::candidatos(a[0])); }},
	{"abrir_campanha", [](const Args& a) -> Var { return (Politica::abrir_campanha(a[0]), Var()); }},
	{"partes", [](const Args& a) -> Var { return Var(Politica::partes(a[0], a[1])); }},
	{"quem_lidera", [](const Args& a) -> Var { return Var(Politica::quem_lidera(a[0], a[1])); }},
	{"como_esta", [](const Args& a) -> Var { return Var(Politica::como_esta(a[0], a[1])); }},
	{"mudar", [](const Args& a) -> Var { return (Politica::mudar(a[0], a[1], a[2], a[3]), Var()); }},
	{"sortear", [](const Args& a) -> Var { return Var(Politica::sortear(a[0], a[1])); }},
	{"palavra", [](const Args& a) -> Var { return Var(Politica::palavra(a[0])); }},
	{"apoiar", [](const Args& a) -> Var { return Var(Politica::apoiar(a[0], a[1])); }},
	{"registrar_bode", [](const Args& a) -> Var { return Var(Politica::registrar_bode(a[0])); }},
	{"pode_se_candidatar", [](const Args& a) -> Var { return Var(Politica::pode_se_candidatar(a[0])); }},
	{"candidatar", [](const Args& a) -> Var { return Var(Politica::candidatar(a[0])); }},
	{"preco_da_turma", [](const Args& a) -> Var { return Var(Politica::preco_da_turma(a[0], a[1])); }},
	{"pode_pedir", [](const Args& a) -> Var { return Var(Politica::pode_pedir(a[0], a[1])); }},
	{"pedir", [](const Args& a) -> Var { return Var(Politica::pedir(a[0], a[1], a[2])); }},
	{"discursar", [](const Args& a) -> Var { return Var(Politica::discursar(a[0], a[1])); }},
	{"riscar_mortos", [](const Args& a) -> Var { return (Politica::riscar_mortos(a[0]), Var()); }},
	{"falar_pelos_mortos", [](const Args& a) -> Var { return (Politica::falar_pelos_mortos(a[0]), Var()); }},
	{"pesquisar", [](const Args& a) -> Var { return Var(Politica::pesquisar(a[0])); }},
	{"apurar", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Politica::apurar(a[0])) : a.size() <= 2 ? Var(Politica::apurar(a[0], a[1])) : a.size() <= 3 ? Var(Politica::apurar(a[0], a[1], a[2])) : Var(Politica::apurar(a[0], a[1], a[2], a[3])); }},
	{"empossar", [](const Args& a) -> Var { return (Politica::empossar(a[0], a[1]), Var()); }},
	{"muda", [](const Args& a) -> Var { return Var(Politica::muda(a[0], a[1], a[2])); }},
	{"preco", [](const Args& a) -> Var { return Var(Politica::preco(a[0], a[1])); }},
	{"doentes", [](const Args& a) -> Var { return Var(Politica::doentes(a[0])); }},
	{"imposto", [](const Args& a) -> Var { return Var(Politica::imposto(a[0], a[1])); }},
	{"odio", [](const Args& a) -> Var { return Var(Politica::odio(a[0], a[1])); }},
	{"membros", [](const Args& a) -> Var { return Var(Politica::membros(a[0])); }},
	{"passo", [](const Args& a) -> Var { return Var(Politica::passo(a[0])); }},
	{"reunidos", [](const Args& a) -> Var { return Var(Politica::reunidos(a[0])); }},
	{"chance_de_escutar", [](const Args& a) -> Var { return Var(Politica::chance_de_escutar(a[0])); }},
	{"escutar", [](const Args& a) -> Var { return Var(Politica::escutar(a[0])); }},
	{"denunciar", [](const Args& a) -> Var { return (Politica::denunciar(a[0]), Var()); }},
	{"acabar", [](const Args& a) -> Var { return (Politica::acabar(a[0], a[1]), Var()); }},
	{"pedir_paz", [](const Args& a) -> Var { return Var(Politica::pedir_paz(a[0], a[1])); }},
	{"dar_presente", [](const Args& a) -> Var { return Var(Politica::dar_presente(a[0], a[1])); }},
	{"intrigar", [](const Args& a) -> Var { return Var(Politica::intrigar(a[0], a[1])); }},
	{"argumento", [](const Args& a) -> Var { return Var(Politica::argumento(a[0], a[1], a[2])); }},
	{"argumentar", [](const Args& a) -> Var { return Var(Politica::argumentar(a[0], a[1])); }},
	{"chance_do_jurado", [](const Args& a) -> Var { return Var(Politica::chance_do_jurado(a[0], a[1], a[2])); }},
	{"julgar", [](const Args& a) -> Var { return Var(Politica::julgar(a[0], a[1])); }},
	{"perder", [](const Args& a) -> Var { return (Politica::perder(a[0]), Var()); }},
	{"amanhecer", [](const Args& a) -> Var { return (Politica::amanhecer(a[0]), Var()); }},
	{"seguir_a_historia", [](const Args& a) -> Var { return (Politica::seguir_a_historia(a[0]), Var()); }},
	{"viver_o_governo", [](const Args& a) -> Var { return (Politica::viver_o_governo(a[0]), Var()); }},
	{"andar_a_eleicao", [](const Args& a) -> Var { return (Politica::andar_a_eleicao(a[0]), Var()); }},
	{"pedir_dos_outros", [](const Args& a) -> Var { return (Politica::pedir_dos_outros(a[0]), Var()); }},
	{"andar_o_complo", [](const Args& a) -> Var { return (Politica::andar_o_complo(a[0]), Var()); }},
	{"recado", [](const Args& a) -> Var { return (Politica::recado(a[0], a[1], a[2]), Var()); }},
}, &Politica::preparar);

}  // namespace doutor
