// Escrito por ferramentas/gd_para_cpp.py a partir de regras/mercado.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Mercado.h"

#include "Jogo/Calendario.h"

namespace doutor {

// O preço das coisas no mercado, dia por dia. Aqui só há contas: o que o jogador tem está em regras/bolsa.gd,
// e as notícias e os nomes, em textos/mercado.json. A explicação linha a linha é docs/passo-31-banco-bolsa-e-mercado.md.
// 
// Nada disto é guardado na partida. O preço sai da semente, do dia e da data, e por isso o mesmo dia dá sempre o
// mesmo preço: fechar e abrir o jogo não muda a sorte, e quem joga na mesma vila vê o mesmo mercado.
// 
// preço = base x tendência dos anos x (1 + oscilação + notícia)

// "base" é o preço de um lote em 1878, em mil-réis. São números do jogo, e não cotações de época.
// "mexe" é o maior empurrão de um dia só. "juro" é o que um título paga por semestre (no jogo, 7 noites),
// e "segue" diz de que gênero ele depende: a estrada de ferro vive do açúcar que carrega.
// Os que não têm base não se negociam na praça: só mudam o preço das lojas.
Var Mercado::LISTA;
// A cada manhã, o que sobrou do empurrão de ontem é 92% dele. Depois de 40 dias sobram menos de 4%, e a conta para ali.
Var Mercado::MEMORIA;
Var Mercado::JANELA;
Var Mercado::PISO;
Var Mercado::TETO;
// Para onde cada preço foi ao longo dos anos: [ano, quantas vezes o de 1878]. Entre dois anos, o valor é uma linha reta.
// A direção é a da história: o café caiu em 1880, o açúcar em 1881 e o algodão em 1882, a borracha subiu, e a comida
// barateou com o fim da Grande Seca. O tamanho de cada mudança é escolha do jogo.
Var Mercado::ANOS;
// As notícias que mexem no mercado, e quanto cada uma empurra no dia mais forte. Os textos estão em textos/mercado.json.
// "ate" é o último ano em que ela pode sair.
Var Mercado::NOTICIAS;
Var Mercado::BLOCO;
// dias: em cada bloco sai uma notícia, ou nenhuma
Var Mercado::ATRASO;
// ela sai num dos seis primeiros dias do bloco
Var Mercado::CHANCE;
Var Mercado::SOBE_EM;
// dias até a notícia pesar inteira
Var Mercado::ACABA_EM;
// e dias até ninguém mais falar dela
// O que cada mercadoria de loja ou de despensa tem de cada gênero, e que parte do preço dela isso é.
// O que não está aqui tem preço fixo, como sempre teve.
Var Mercado::PESA;
Var Mercado::CARO;
// daqui para cima a loja comenta, e de 0,9 para baixo também
Var Mercado::BARATO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Mercado::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	LISTA = Var::dicio({
		{"cafe", Var::dicio({{"tipo", "genero"_t}, {"base", 60}, {"mexe", 0.06}})},
		{"acucar", Var::dicio({{"tipo", "genero"_t}, {"base", 40}, {"mexe", 0.07}})},
		{"algodao", Var::dicio({{"tipo", "genero"_t}, {"base", 50}, {"mexe", 0.08}})},
		{"borracha", Var::dicio({{"tipo", "genero"_t}, {"base", 70}, {"mexe", 0.1}})},
		{"fumo", Var::dicio({{"tipo", "genero"_t}, {"base", 30}, {"mexe", 0.05}})},
		{"couro", Var::dicio({{"tipo", "genero"_t}, {"base", 40}, {"mexe", 0.05}})},
		{"apolice", Var::dicio({{"tipo", "titulo"_t}, {"base", 100}, {"mexe", 0.008}, {"juro", 3.0}})},
		{"ferrovia", Var::dicio({
			{"tipo", "titulo"_t},
			{"base", 70},
			{"mexe", 0.02},
			{"juro", 2.45},
			{"segue", Var::lista({"acucar"_t, 0.3})}
		})},
		{"banco", Var::dicio({{"tipo", "titulo"_t}, {"base", 80}, {"mexe", 0.035}, {"juro", 3.2}})},
		{"navegacao", Var::dicio({
			{"tipo", "titulo"_t},
			{"base", 50},
			{"mexe", 0.06},
			{"juro", 2.5},
			{"segue", Var::lista({"algodao"_t, 0.3})}
		})},
		{"mantimentos", Var::dicio({{"tipo", "loja"_t}, {"mexe", 0.06}})},
		{"importados", Var::dicio({{"tipo", "loja"_t}, {"mexe", 0.04}})}
	});
	MEMORIA = 0.92;
	JANELA = 40;
	PISO = 0.4;
	TETO = 2.2;
	ANOS = Var::dicio({
		{"cafe", Var::lista({
			Var::lista({1878.0, 1.0}),
			Var::lista({1880.0, 1.05}),
			Var::lista({1882.0, 0.75}),
			Var::lista({1885.0, 0.8}),
			Var::lista({1887.0, 1.2}),
			Var::lista({1890.0, 1.25})
		})},
		{"acucar", Var::lista({Var::lista({1878.0, 1.0}), Var::lista({1881.0, 1.0}), Var::lista({1884.0, 0.75}), Var::lista({1890.0, 0.65})})},
		{"algodao", Var::lista({Var::lista({1878.0, 1.0}), Var::lista({1882.0, 1.0}), Var::lista({1885.0, 0.8}), Var::lista({1890.0, 0.75})})},
		{"borracha", Var::lista({Var::lista({1878.0, 1.0}), Var::lista({1884.0, 1.3}), Var::lista({1890.0, 1.5})})},
		{"mantimentos", Var::lista({Var::lista({1878.0, 1.0}), Var::lista({1879.5, 1.1}), Var::lista({1880.5, 0.8})})}
	});
	NOTICIAS = Var::dicio({
		{"ferrugem_na_asia", Var::dicio({{"cafe", 0.25}})},
		{"safra_de_cafe", Var::dicio({{"cafe", -0.2}})},
		{"beterraba", Var::dicio({{"acucar", -0.22}, {"ferrovia", -0.05}})},
		{"pedido_de_acucar", Var::dicio({{"acucar", 0.22}})},
		{"algodao_americano", Var::dicio({{"algodao", -0.22}})},
		{"fabricas_inglesas", Var::dicio({{"algodao", 0.22}})},
		{"borracha_procurada", Var::dicio({{"borracha", 0.28}})},
		{"fumo_molhado", Var::dicio({{"fumo", 0.2}})},
		{"gado_morrendo", Var::dicio({{"couro", -0.2}, {"mantimentos", 0.15}, {"ate", 1879}})},
		{"navio_de_farinha", Var::dicio({{"mantimentos", -0.2}})},
		{"atravessadores", Var::dicio({{"mantimentos", 0.25}})},
		{"cambio_caiu", Var::dicio({
			{"cafe", 0.1},
			{"acucar", 0.1},
			{"algodao", 0.1},
			{"borracha", 0.1},
			{"fumo", 0.1},
			{"couro", 0.1},
			{"importados", 0.22}
		})},
		{"cambio_subiu", Var::dicio({
			{"cafe", -0.08},
			{"acucar", -0.08},
			{"algodao", -0.08},
			{"borracha", -0.08},
			{"fumo", -0.08},
			{"couro", -0.08},
			{"importados", -0.18}
		})},
		{"crise_na_praca", Var::dicio({{"banco", -0.3}, {"navegacao", -0.2}, {"ferrovia", -0.1}, {"apolice", -0.03}})}
	});
	BLOCO = 12;
	ATRASO = 6;
	CHANCE = 0.75;
	SOBE_EM = 3;
	ACABA_EM = 13;
	PESA = Var::dicio({
		{"cafe", Var::lista({"cafe"_t, 1.0})},
		{"rapadura", Var::lista({"acucar"_t, 1.0})},
		{"acucar", Var::lista({"acucar"_t, 1.0})},
		{"aguardente", Var::lista({"acucar"_t, 0.8})},
		{"licor", Var::lista({"acucar"_t, 0.5})},
		{"alua", Var::lista({"acucar"_t, 0.5})},
		{"rede", Var::lista({"algodao"_t, 0.6})},
		{"camisa_xadrez", Var::lista({"algodao"_t, 0.6})},
		{"lenco_de_chita", Var::lista({"algodao"_t, 0.6})},
		{"agasalhos", Var::lista({"algodao"_t, 0.6})},
		{"algodao", Var::lista({"algodao"_t, 1.0})},
		{"botas", Var::lista({"couro"_t, 0.6})},
		{"sela", Var::lista({"couro"_t, 0.6})},
		{"alforje", Var::lista({"couro"_t, 0.6})},
		{"gibao_de_veado", Var::lista({"couro"_t, 0.6})},
		{"chapeu_de_couro", Var::lista({"couro"_t, 0.6})},
		{"couro_de_caititu", Var::lista({"couro"_t, 1.0})},
		{"couro_de_veado", Var::lista({"couro"_t, 1.0})},
		{"couro_de_jacare", Var::lista({"couro"_t, 1.0})},
		{"couro_de_cobra", Var::lista({"couro"_t, 1.0})},
		{"cuscuz", Var::lista({"mantimentos"_t, 1.0})},
		{"carne_de_sol", Var::lista({"mantimentos"_t, 1.0})},
		{"queijo", Var::lista({"mantimentos"_t, 1.0})},
		{"peixe", Var::lista({"mantimentos"_t, 1.0})},
		{"feijao", Var::lista({"mantimentos"_t, 1.0})},
		{"milho", Var::lista({"mantimentos"_t, 1.0})},
		{"mandioca", Var::lista({"mantimentos"_t, 1.0})},
		{"jerimum", Var::lista({"mantimentos"_t, 1.0})},
		{"gergelim", Var::lista({"mantimentos"_t, 1.0})},
		{"caca", Var::lista({"mantimentos"_t, 1.0})},
		{"leite", Var::lista({"mantimentos"_t, 1.0})},
		{"termometro", Var::lista({"importados"_t, 1.0})},
		{"microscopio", Var::lista({"importados"_t, 1.0})},
		{"lampiao_de_exame", Var::lista({"importados"_t, 1.0})},
		{"lupa", Var::lista({"importados"_t, 1.0})},
		{"relogio", Var::lista({"importados"_t, 1.0})},
		{"monoculo", Var::lista({"importados"_t, 1.0})},
		{"fraque", Var::lista({"importados"_t, 0.6})},
		{"cartola", Var::lista({"importados"_t, 0.6})},
		{"gravata", Var::lista({"importados"_t, 0.6})}
	});
	CARO = 1.1;
	BARATO = 0.9;
}

// --- A conta do preço --------------------------------------------------------
// Um número de -1 a 1 que depende só da semente da partida, do dia e do "sal", que separa um sorteio do outro.
Flu Mercado::sorte(Var partida, Int dia, Int sal) {
	Fixo dado = novo<Dado>();
	dado["seed"] = hash_(Var::lista({partida.at("semente"), dia, sal}));
	return Var(dado.chama("randf", {}) * 2.0) - 1.0;
}

// A soma dos empurrões dos últimos dias, cada um mais fraco quanto mais velho.
Flu Mercado::oscilacao(Tex qual, Var partida, Int dia) {
	Fixo sal = 100 + LISTA.keys().find(qual);
	Fixo soma = 0.0;
	Fixo peso = 1.0;
	for (Var ha : cada(JANELA)) {
		soma += peso * sorte(partida, dia - ha, sal);
		peso *= MEMORIA;
	}
	return soma * LISTA.at(qual).at("mexe");
}

// O ano com vírgula: 1878,5 é o meio de 1878. Sem data na partida, vale 1878.
Flu Mercado::ano_de(Int data) {
	return (data == Calendario::SEM_DATA ? Var(1878.0) : Var(1970.0 + data / 365.25));
}

Flu Mercado::tendencia(Tex qual, Flu ano) {
	if (!ANOS.has(qual)) {
		return 1.0;
	}
	Var pontos = ANOS.at(qual);
	if (ano <= pontos.at(0).at(0)) {
		return pontos.at(0).at(1);
	}
	for (Var i : cada(range_(1, pontos.size()))) {
		if (ano <= pontos.at(i).at(0)) {
			Flu parte = (ano - pontos.at(i - 1).at(0)) / (pontos.at(i).at(0) - pontos.at(i - 1).at(0));
			return lerpf_(pontos.at(i - 1).at(1), pontos.at(i).at(1), parte);
		}
	}
	return pontos.at(pontos.size() - 1).at(1);
}

// Quantas vezes o preço de 1878 a coisa vale neste dia.
Flu Mercado::fator(Tex qual, Var partida, Int dia) {
	Int data = partida.at("data");
	if (data != Calendario::SEM_DATA) {
		data += dia - Int(partida.at("dia"));
	}
	Fixo mudou = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, oscilacao(qual, partida, dia), abalo(qual, partida, dia)}.valor();
	if (LISTA.at(qual).has("segue"_t)) {
		Tex outro = LISTA.at(qual).at("segue").at(0);
		mudou += EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, LISTA.at(qual).at("segue").at(1), EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, oscilacao(outro, partida, dia), abalo(outro, partida, dia)}.valor()}.valor();
	}
	return clampf_(tendencia(qual, ano_de(data)) * (1.0 + mudou), PISO, TETO);
}

Int Mercado::preco(Tex qual, Var partida, Int dia) {
	return roundi_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, LISTA.at(qual).at("base"), fator(qual, partida, dia)}.valor());
}

// A média dos últimos trinta dias: serve para saber se hoje está caro ou barato.
Int Mercado::media(Tex qual, Var partida) {
	Fixo soma = 0;
	for (Var ha : cada(30)) {
		soma += preco(qual, partida, partida.at("dia") - ha);
	}
	return roundi_(soma / 30.0);
}

// --- As notícias -------------------------------------------------------------
// A notícia de um bloco de dias: {"id", "dia"}, ou vazio se nada aconteceu.
Var Mercado::noticia_do_bloco(Int bloco, Var partida) {
	if ((Var(sorte(partida, bloco, 1) + 1.0) / 2.0) >= CHANCE) {
		return Var::dicio({});
	}
	Var ids = NOTICIAS.keys();
	Tex id = ids.at(EmOrdem{[&](const Var& o1, const Var& o2) { return mini_(o1, o2); }, floori_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 * o2; }, Var(sorte(partida, bloco, 2) + 1.0) / 2.0, ids.size()}.valor()), ids.size() - 1}.valor());
	if (NOTICIAS.at(id).has("ate"_t) && partida.at("ano") > NOTICIAS.at(id).at("ate")) {
		return Var::dicio({});
	}
	return Var::dicio({{"id", id}, {"dia", bloco * BLOCO + floori_(Var(sorte(partida, bloco, 3) + 1.0) / 2.0 * ATRASO)}});
}

// Uma notícia sai num bloco e ainda pesa no seguinte: por isso se olham dois. A mais nova vem primeiro.
Var Mercado::noticias(Var partida, Int dia) {
	Var lista = Var::lista({});
	Fixo bloco = floori_(dia / Flu(BLOCO));
	for (Int qual : cada(Var::lista({bloco, bloco - 1}))) {
		Fixo uma = noticia_do_bloco(qual, partida);
		if (!uma.is_empty() && forca(dia - Int(uma.at("dia"))) > 0.0) {
			lista.append(uma);
		}
	}
	return lista;
}

// De 0 a 1. Sobe em três dias e desce em dez: quem lê a notícia no primeiro dia ainda compra antes dos outros.
Flu Mercado::forca(Int ha) {
	if (ha < 0 || ha >= ACABA_EM) {
		return 0.0;
	}
	if (ha < SOBE_EM) {
		return (ha + 1.0) / SOBE_EM;
	}
	return 1.0 - (Var(ha - SOBE_EM) + 1.0) / (Var(ACABA_EM - SOBE_EM) + 1.0);
}

Flu Mercado::abalo(Tex qual, Var partida, Int dia) {
	Fixo soma = 0.0;
	for (Var uma : cada(noticias(partida, dia))) {
		if (NOTICIAS.at(uma.at("id")).has(qual)) {
			soma += NOTICIAS.at(uma.at("id")).at(qual) * forca(dia - Int(uma.at("dia")));
		}
	}
	return soma;
}

// A notícia que sai hoje, ou "". Serve para a manhã, para o jornal e para o telégrafo.
Tex Mercado::noticia(Var partida) {
	for (Var uma : cada(noticias(partida, partida.at("dia")))) {
		if (uma.at("dia") == partida.at("dia")) {
			return uma.at("id");
		}
	}
	return ""_t;
}

// --- As lojas ----------------------------------------------------------------
// O preço de uma mercadoria com o mercado de hoje. Se só 60% dela é algodão, só 60% da alta do algodão aparece.
Flu Mercado::na_loja(Tex coisa, Flu moedas, Var partida) {
	if (!PESA.has(coisa)) {
		return moedas;
	}
	return moedas * (1.0 + PESA.at(coisa).at(1) * (fator(PESA.at(coisa).at(0), partida, partida.at("dia")) - 1.0));
}

// Os gêneros destas mercadorias que hoje estão longe do preço de costume: {"acucar": "caro"}.
Var Mercado::comentario(Var coisas, Var partida) {
	Fixo falados = Var::dicio({});
	for (Tex coisa : cada(coisas)) {
		if (!PESA.has(coisa) || falados.has(PESA.at(coisa).at(0))) {
			continue;
		}
		Fixo hoje = fator(PESA.at(coisa).at(0), partida, partida.at("dia"));
		if (hoje >= CARO) {
			falados[PESA.at(coisa).at(0)] = "caro"_t;
		} else if (hoje <= BARATO) {
			falados[PESA.at(coisa).at(0)] = "barato"_t;
		}
	}
	return falados;
}

static const Classe::Registro registro_Mercado("mercado", {
	{"sorte", [](const Args& a) -> Var { return Var(Mercado::sorte(a[0], a[1], a[2])); }},
	{"oscilacao", [](const Args& a) -> Var { return Var(Mercado::oscilacao(a[0], a[1], a[2])); }},
	{"ano_de", [](const Args& a) -> Var { return Var(Mercado::ano_de(a[0])); }},
	{"tendencia", [](const Args& a) -> Var { return Var(Mercado::tendencia(a[0], a[1])); }},
	{"fator", [](const Args& a) -> Var { return Var(Mercado::fator(a[0], a[1], a[2])); }},
	{"preco", [](const Args& a) -> Var { return Var(Mercado::preco(a[0], a[1], a[2])); }},
	{"media", [](const Args& a) -> Var { return Var(Mercado::media(a[0], a[1])); }},
	{"noticia_do_bloco", [](const Args& a) -> Var { return Var(Mercado::noticia_do_bloco(a[0], a[1])); }},
	{"noticias", [](const Args& a) -> Var { return Var(Mercado::noticias(a[0], a[1])); }},
	{"forca", [](const Args& a) -> Var { return Var(Mercado::forca(a[0])); }},
	{"abalo", [](const Args& a) -> Var { return Var(Mercado::abalo(a[0], a[1], a[2])); }},
	{"noticia", [](const Args& a) -> Var { return Var(Mercado::noticia(a[0])); }},
	{"na_loja", [](const Args& a) -> Var { return Var(Mercado::na_loja(a[0], a[1], a[2])); }},
	{"comentario", [](const Args& a) -> Var { return Var(Mercado::comentario(a[0], a[1])); }},
}, &Mercado::preparar);

}  // namespace doutor
