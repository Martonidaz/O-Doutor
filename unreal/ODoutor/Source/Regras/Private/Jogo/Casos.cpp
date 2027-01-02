// Escrito por ferramentas/gd_para_cpp.py a partir de regras/casos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Casos.h"

#include "Jogo/Doencas.h"

namespace doutor {

// Os tipos de atendimento: além do doente de todo dia, males demorados, feridas, nervos, bebedeira, bichos e pedidos.
// Aqui só há tabelas e contas. Quem guarda o que aconteceu é a Partida, e os textos estão em textos/atendimentos.json.
// Os números são inventados para o jogo, e os tratamentos também: nada aqui serve como informação médica.

// "peso": a frequência do tipo entre quem chega. "dia": a partir de quando aparece.
// "conta" é a habilidade que dá perguntas, e "pratica", a que o atendimento também ensina.
// Em "exames", cada um pede um nível de examinar ou um item comprado.
Var Casos::TIPOS;
// A queixa é uma só, a perna que dói, e a pista é onde: no dedão, na batata da perna ou pulando de junta em junta.
// "Enchente" é a leptospirose, que só foi descrita em 1886. Em 1878 ela não tinha este nome, nem remédio.
// Na ferida não há o que adivinhar: ela está à vista. O que decide é o que se faz, e em que ordem.
// Em moedas. Os cinco remédios do começo têm o preço em regras/partida.gd.
Var Casos::CUSTOS;
// O que só se faz com a maleta: os vidros, o metal e a linha. O resto sai das mãos, da cozinha ou da conversa.
Var Casos::REMEDIOS_DA_MALETA;
Var Casos::EXAMES_DA_MALETA;
Var Casos::PASSOS_DA_MALETA;
// Remédios que nunca servem, e o que fazem à honra na hora.
Var Casos::CRUEIS;
Var Casos::PASSOS_POSSIVEIS;
// o que dá tempo de fazer antes que o sangue decida sozinho
Var Casos::COSTURA_SUJA;
// fechar a ferida antes de limpar
Var Casos::FASE_FINAL;
Var Casos::BICHOS;
// Quem tem papel na história ou na feira não morre: é levado para a capital, e volta outro dia.
Var Casos::NAO_MORREM;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Casos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	Doencas::preparar();
	TIPOS = Var::dicio({
		{"doente", Var::dicio({
			{"peso", 48},
			{"dia", 1},
			{"doencas", Doencas::DOENCAS},
			{"sinais", Doencas::SINAIS},
			{"perguntas", Doencas::PERGUNTAS},
			{"remedios", Var::lista({"quinino"_t, "soro"_t, "xarope"_t, "limao"_t, "repouso"_t})}
		})},
		{"demorado", Var::dicio({
			{"peso", 13},
			{"dia", 3},
			{"doencas", Var::dicio({
				{"amarelao", Var::dicio({{"nome", "amarelão"_t}, {"chance", 0.38}, {"remedio", "ferro"_t}})},
				{"barriga_dagua", Var::dicio({{"nome", "barriga-d'água"_t}, {"chance", 0.24}, {"remedio", "vermifugo"_t}})},
				{"beriberi", Var::dicio({{"nome", "beribéri"_t}, {"chance", 0.20}, {"remedio", "feijao"_t}})},
				{"lazaro", Var::dicio({{"nome", "mal de Lázaro"_t}, {"chance", 0.10}, {"remedio", "cuidado"_t}})},
				{"engasgo", Var::dicio({{"nome", "mal de engasgo"_t}, {"chance", 0.08}, {"remedio", "caldo"_t}})}
			})},
			{"sinais", Var::dicio({
				{"palidez", Var::dicio({
					{"amarelao", 0.92},
					{"barriga_dagua", 0.45},
					{"beriberi", 0.30},
					{"lazaro", 0.10},
					{"engasgo", 0.35}
				})},
				{"barriga_alta", Var::dicio({
					{"amarelao", 0.25},
					{"barriga_dagua", 0.90},
					{"beriberi", 0.15},
					{"lazaro", 0.03},
					{"engasgo", 0.10}
				})},
				{"dormencia", Var::dicio({
					{"amarelao", 0.05},
					{"barriga_dagua", 0.05},
					{"beriberi", 0.88},
					{"lazaro", 0.70},
					{"engasgo", 0.05}
				})},
				{"engolir", Var::dicio({
					{"amarelao", 0.03},
					{"barriga_dagua", 0.05},
					{"beriberi", 0.05},
					{"lazaro", 0.03},
					{"engasgo", 0.95}
				})},
				{"mancha", Var::dicio({
					{"amarelao", 0.05},
					{"barriga_dagua", 0.05},
					{"beriberi", 0.05},
					{"lazaro", 0.92},
					{"engasgo", 0.03}
				})},
				{"reflexo", Var::dicio({
					{"amarelao", 0.05},
					{"barriga_dagua", 0.05},
					{"beriberi", 0.90},
					{"lazaro", 0.30},
					{"engasgo", 0.05}
				})},
				{"ovos", Var::dicio({
					{"amarelao", 0.85},
					{"barriga_dagua", 0.80},
					{"beriberi", 0.15},
					{"lazaro", 0.15},
					{"engasgo", 0.15}
				})}
			})},
			{"perguntas", Var::lista({"palidez"_t, "barriga_alta"_t, "dormencia"_t, "engolir"_t})},
			{"exames", Var::dicio({
				{"mancha", Var::dicio({{"nivel", 2}, {"item", "lupa"_t}})},
				{"reflexo", Var::dicio({{"item", "martelo_de_reflexo"_t}})},
				{"ovos", Var::dicio({{"item", "microscopio"_t}})}
			})},
			{"remedios", Var::lista({"ferro"_t, "vermifugo"_t, "feijao"_t, "cuidado"_t, "caldo"_t, "repouso"_t})}
		})},
		{"pernas", Var::dicio({
			{"peso", 9},
			{"dia", 2},
			{"doencas", Var::dicio({
				{"gota", Var::dicio({{"nome", "gota"_t}, {"chance", 0.38}, {"remedio", "colchico"_t}, {"grave", false}})},
				{"enchente", Var::dicio({{"nome", "febre da enchente"_t}, {"chance", 0.27}, {"remedio", "agua_e_vigia"_t}})},
				{"reumatismo", Var::dicio({{"nome", "reumatismo"_t}, {"chance", 0.35}, {"remedio", "salgueiro"_t}, {"grave", false}})}
			})},
			{"sinais", Var::dicio({
				{"dedao", Var::dicio({{"gota", 0.90}, {"enchente", 0.04}, {"reumatismo", 0.12}})},
				{"batata_da_perna", Var::dicio({{"gota", 0.08}, {"enchente", 0.90}, {"reumatismo", 0.20}})},
				{"agua_suja", Var::dicio({{"gota", 0.12}, {"enchente", 0.88}, {"reumatismo", 0.15}})},
				{"pula_de_junta", Var::dicio({{"gota", 0.10}, {"enchente", 0.10}, {"reumatismo", 0.88}})},
				{"olho_de_gema", Var::dicio({{"gota", 0.03}, {"enchente", 0.75}, {"reumatismo", 0.04}})},
				{"sopro", Var::dicio({{"gota", 0.05}, {"enchente", 0.06}, {"reumatismo", 0.55}})}
			})},
			{"perguntas", Var::lista({"dedao"_t, "batata_da_perna"_t, "agua_suja"_t, "pula_de_junta"_t})},
			{"exames", Var::dicio({{"olho_de_gema", Var::dicio({{"nivel", 1}})}, {"sopro", Var::dicio({{"nivel", 2}})}})},
			{"remedios", Var::lista({"colchico"_t, "agua_e_vigia"_t, "salgueiro"_t, "sangria"_t, "repouso"_t})}
		})},
		{"nervos", Var::dicio({
			{"peso", 11},
			{"dia", 2},
			{"pratica", "carisma"_t},
			{"leves", true},
			{"doencas", Var::dicio({
				{"luto", Var::dicio({{"nome", "tristeza de luto"_t}, {"chance", 0.32}, {"remedio", "conversa"_t}})},
				{"susto", Var::dicio({{"nome", "nervoso de susto"_t}, {"chance", 0.28}, {"remedio", "respirar"_t}})},
				{"sem_sono", Var::dicio({{"nome", "falta de sono"_t}, {"chance", 0.18}, {"remedio", "sono"_t}})},
				{"vozes", Var::dicio({{"nome", "o mal de ouvir vozes"_t}, {"chance", 0.12}, {"remedio", "companhia"_t}})},
				{"delirio", Var::dicio({{"nome", "delírio de maleita"_t}, {"chance", 0.10}, {"remedio", "quinino"_t}, {"grave", true}})}
			})},
			{"sinais", Var::dicio({
				{"perda", Var::dicio({{"luto", 0.95}, {"susto", 0.20}, {"sem_sono", 0.15}, {"vozes", 0.25}, {"delirio", 0.10}})},
				{"aperto", Var::dicio({{"luto", 0.35}, {"susto", 0.90}, {"sem_sono", 0.25}, {"vozes", 0.30}, {"delirio", 0.30}})},
				{"noites", Var::dicio({{"luto", 0.60}, {"susto", 0.55}, {"sem_sono", 0.97}, {"vozes", 0.60}, {"delirio", 0.70}})},
				{"escuta", Var::dicio({{"luto", 0.10}, {"susto", 0.05}, {"sem_sono", 0.08}, {"vozes", 0.95}, {"delirio", 0.75}})},
				{"testa", Var::dicio({{"luto", 0.03}, {"susto", 0.08}, {"sem_sono", 0.05}, {"vozes", 0.05}, {"delirio", 0.95}})}
			})},
			{"perguntas", Var::lista({"perda"_t, "aperto"_t, "noites"_t, "escuta"_t})},
			{"exames", Var::dicio({{"testa", Var::dicio({{"nivel", 1}})}})},
			{"remedios", Var::lista({"conversa"_t, "respirar"_t, "sono"_t, "companhia"_t, "quinino"_t, "asilo"_t})}
		})},
		{"bebado", Var::dicio({
			{"peso", 7},
			{"dia", 2},
			{"doencas", Var::dicio({
				{"bebedeira", Var::dicio({{"nome", "bebedeira, e só"_t}, {"chance", 0.52}, {"remedio", "repouso"_t}, {"grave", false}})},
				{"sol", Var::dicio({{"nome", "fome e sol na cabeça"_t}, {"chance", 0.20}, {"remedio", "soro"_t}})},
				{"pancada", Var::dicio({{"nome", "pancada na cabeça"_t}, {"chance", 0.16}, {"remedio", "vigia"_t}})},
				{"falta", Var::dicio({{"nome", "tremor de quem parou de beber"_t}, {"chance", 0.12}, {"remedio", "caldo"_t}})}
			})},
			{"sinais", Var::dicio({
				{"bafo", Var::dicio({{"bebedeira", 0.97}, {"sol", 0.30}, {"pancada", 0.55}, {"falta", 0.08}})},
				{"galo", Var::dicio({{"bebedeira", 0.12}, {"sol", 0.10}, {"pancada", 0.88}, {"falta", 0.10}})},
				{"prato", Var::dicio({{"bebedeira", 0.35}, {"sol", 0.92}, {"pancada", 0.25}, {"falta", 0.50}})},
				{"mao_treme", Var::dicio({{"bebedeira", 0.20}, {"sol", 0.25}, {"pancada", 0.15}, {"falta", 0.95}})},
				{"pupila", Var::dicio({{"bebedeira", 0.04}, {"sol", 0.04}, {"pancada", 0.85}, {"falta", 0.05}})}
			})},
			{"perguntas", Var::lista({"bafo"_t, "galo"_t, "prato"_t, "mao_treme"_t})},
			{"exames", Var::dicio({{"pupila", Var::dicio({{"nivel", 3}, {"item", "lampiao_de_exame"_t}})}})},
			{"remedios", Var::lista({"repouso"_t, "soro"_t, "vigia"_t, "caldo"_t, "sangria"_t})}
		})},
		{"bicho", Var::dicio({
			{"peso", 11},
			{"dia", 2},
			{"conta", "animais"_t},
			{"pratica", "animais"_t},
			{"doencas", Var::dicio({
				{"colica", Var::dicio({{"nome", "cólica"_t}, {"chance", 0.32}, {"remedio", "andar"_t}})},
				{"bicheira", Var::dicio({{"nome", "bicheira"_t}, {"chance", 0.28}, {"remedio", "limpar_ferida"_t}})},
				{"espinho", Var::dicio({{"nome", "espinho no pé"_t}, {"chance", 0.20}, {"remedio", "tirar_espinho"_t}, {"grave", false}})},
				{"verme", Var::dicio({{"nome", "verme"_t}, {"chance", 0.14}, {"remedio", "vermifugo"_t}})},
				{"raiva", Var::dicio({{"nome", "raiva"_t}, {"chance", 0.06}, {"remedio", "isolar"_t}})}
			})},
			{"sinais", Var::dicio({
				{"olha_a_barriga", Var::dicio({{"colica", 0.93}, {"bicheira", 0.10}, {"espinho", 0.08}, {"verme", 0.40}, {"raiva", 0.10}})},
				{"mosca", Var::dicio({{"colica", 0.10}, {"bicheira", 0.95}, {"espinho", 0.20}, {"verme", 0.10}, {"raiva", 0.15}})},
				{"manca", Var::dicio({{"colica", 0.10}, {"bicheira", 0.30}, {"espinho", 0.95}, {"verme", 0.10}, {"raiva", 0.40}})},
				{"magro", Var::dicio({{"colica", 0.15}, {"bicheira", 0.25}, {"espinho", 0.10}, {"verme", 0.92}, {"raiva", 0.35}})},
				{"baba", Var::dicio({{"colica", 0.08}, {"bicheira", 0.03}, {"espinho", 0.02}, {"verme", 0.05}, {"raiva", 0.97}})}
			})},
			{"perguntas", Var::lista({"olha_a_barriga"_t, "mosca"_t, "manca"_t, "magro"_t})},
			{"exames", Var::dicio({{"baba", Var::dicio({{"nivel", 1}})}})},
			{"remedios", Var::lista({"andar"_t, "limpar_ferida"_t, "tirar_espinho"_t, "vermifugo"_t, "isolar"_t})}
		})},
		{"ferida", Var::dicio({
			{"peso", 12},
			{"dia", 2},
			{"doencas", Var::dicio({
				{"corte", Var::dicio({
					{"nome", "um corte de facão"_t},
					{"remedio", "curativo"_t},
					{"base", 30},
					{"passos", Var::dicio({{"apertar", 15}, {"limpar", 20}, {"costurar", 15}, {"gole", 5}, {"tala", -5}, {"garrote", -10}})}
				})},
				{"queimadura", Var::dicio({
					{"nome", "uma queimadura"_t},
					{"remedio", "curativo"_t},
					{"base", 35},
					{"passos", Var::dicio({{"refrescar", 25}, {"limpar", 10}, {"quieto", 10}, {"gole", 5}, {"apertar", -15}, {"banha", -20}})}
				})},
				{"osso", Var::dicio({
					{"nome", "um braço quebrado"_t},
					{"remedio", "curativo"_t},
					{"base", 30},
					{"passos", Var::dicio({{"tala", 30}, {"quieto", 10}, {"gole", 10}, {"limpar", 0}, {"apertar", -10}, {"puxao", -20}})}
				})},
				{"cobra", Var::dicio({
					{"nome", "uma picada de cobra"_t},
					{"remedio", "curativo"_t},
					{"base", 10},
					{"fase", 2},
					{"passos", Var::dicio({
						{"quieto", 25},
						{"limpar", 10},
						{"refrescar", 0},
						{"gole", -15},
						{"garrote", -25},
						{"chupar", -20}
					})}
				})},
				{"bala", Var::dicio({
					{"nome", "um tiro"_t},
					{"remedio", "curativo"_t},
					{"base", -20},
					{"fase", 2},
					{"passos", Var::dicio({{"apertar", 15}, {"pinca", 25}, {"limpar", 15}, {"costurar", 5}, {"gole", 5}, {"garrote", -10}})}
				})}
			})},
			{"sinais", Var::dicio({})},
			{"perguntas", Var::lista({})},
			{"remedios", Var::lista({"curativo"_t, "malfeito"_t})}
		})},
		{"pedido", Var::dicio({
			{"peso", 10},
			{"dia", 3},
			{"doencas", Var::dicio({})},
			{"sinais", Var::dicio({})},
			{"perguntas", Var::lista({})},
			{"remedios", Var::lista({})}
		})}
	});
	CUSTOS = Var::dicio({
		{"ferro", 2},
		{"vermifugo", 2},
		{"feijao", 1},
		{"cuidado", 1},
		{"caldo", 1},
		{"limpar_ferida", 1},
		{"colchico", 2},
		{"salgueiro", 2},
		{"agua_e_vigia", 1}
	});
	REMEDIOS_DA_MALETA = Var::lista({
		"quinino"_t,
		"xarope"_t,
		"ferro"_t,
		"vermifugo"_t,
		"cuidado"_t,
		"limpar_ferida"_t,
		"tirar_espinho"_t,
		"sangria"_t,
		"colchico"_t,
		"salgueiro"_t
	});
	EXAMES_DA_MALETA = Var::lista({"pulmao"_t, "sopro"_t, "mancha"_t, "reflexo"_t, "ovos"_t, "pupila"_t});
	PASSOS_DA_MALETA = Var::lista({"costurar"_t, "pinca"_t, "gole"_t});
	CRUEIS = Var::dicio({{"asilo", -8}, {"sangria", -3}});
	PASSOS_POSSIVEIS = 4;
	COSTURA_SUJA = -15;
	FASE_FINAL = 3;
	BICHOS = Var::lista({"cabra"_t, "jumento"_t, "cachorro"_t});
	NAO_MORREM = Var::lista({"Tonho"_t, "Luzia"_t, "Januario"_t, "Tiao"_t, "Filo"_t, "Iria"_t, "Venancio"_t, "Belmira"_t, "Osorio"_t});
}

// --- Procurar nas tabelas ----------------------------------------------------
Var Casos::ficha_da(Tex doenca) {
	for (Tex tipo : cada(TIPOS)) {
		if (TIPOS.at(tipo).at("doencas").has(doenca)) {
			return TIPOS.at(tipo).at("doencas").at(doenca);
		}
	}
	return Var::dicio({});
}

Tex Casos::remedio_de(Tex doenca) {
	return ficha_da(doenca).at("remedio");
}

Tex Casos::nome_de(Tex doenca) {
	return ficha_da(doenca).at("nome");
}

// Grave é o que piora sem o remédio certo. Nos nervos, quase nada mata; no resto, quase tudo.
Bol Casos::grave(Tex doenca) {
	if (Doencas::DOENCAS.has(doenca)) {
		return Doencas::e_grave(doenca);
	}
	return ficha_da(doenca).get("grave"_t, !TIPOS.at("nervos").at("doencas").has(doenca));
}

// --- Quem chega --------------------------------------------------------------
// Sorteia uma chave de {"nome": peso}, com um número de 0 a 1.
Tex Casos::sortear_por_peso(Var pesos, Flu sorte) {
	Fixo total = 0.0;
	for (Tex nome : cada(pesos)) {
		total += pesos.at(nome);
	}
	Fixo resto = sorte * total;
	for (Tex nome : cada(pesos)) {
		resto -= pesos.at(nome);
		if (resto < 0) {
			return nome;
		}
	}
	return pesos.keys().at(-1);
}

// O mesmo tipo especial não vem duas vezes seguidas.
Var Casos::pesos_dos_tipos(Int dia, Tex anterior) {
	Fixo pesos = Var::dicio({});
	for (Tex tipo : cada(TIPOS)) {
		if (dia >= TIPOS.at(tipo).at("dia") && (tipo == "doente"_t || tipo != anterior)) {
			pesos[tipo] = TIPOS.at(tipo).at("peso");
		}
	}
	return pesos;
}

// O tiro quase não chega a quem mal sabe examinar: a família leva para longe. A fama de mão boa é que traz.
Var Casos::pesos_das_feridas(Int medicina) {
	return Var::dicio({{"corte", 36}, {"queimadura", 22}, {"osso", 22}, {"cobra", 12}, {"bala", 4 * medicina}});
}

// --- Feridas -----------------------------------------------------------------
// De 5 a 95. Cada passo certo soma, cada passo errado tira, e a mão treinada vale 10 pontos por nível.
Int Casos::chance_da_ferida(Tex ferida, Var passos, Int medicina, Var itens, Bol maca, Int fase) {
	Fixo ficha = ficha_da(ferida);
	Int soma = ficha.at("base") + 10 * (medicina - 1);
	for (Tex passo : cada(passos)) {
		soma += ficha.at("passos").at(passo);
	}
	if (passos.contem("costurar"_t) && !passos.slice(0, passos.find("costurar"_t)).contem("limpar"_t)) {
		soma += COSTURA_SUJA;
	}
	if (passos.contem("pinca"_t) && itens.contem("pincas"_t)) {
		soma += 10;
	}
	if (maca) {
		soma += 5;
	}
	soma -= 10 * maxi_(0, fase - Int(ficha.get("fase"_t, 1)));
	return clampi_(soma, 5, 95);
}

// --- A doença anda -----------------------------------------------------------
// Na primeira fase, o remédio certo sempre cura. Depois, cada fase perdida custa caro.
Int Casos::chance_de_salvar(Int fase, Int prescrever) {
	return (fase <= 1 ? Var(100) : Var(mini_((fase == 2 ? Var(80) : Var(50)) + 5 * (prescrever - 1), 95)));
}

// Quem viaja com ferida feia nem sempre chega.
Int Casos::chance_da_estrada(Int fase) {
	return (fase <= 1 ? Var(100) : Var((fase == 2 ? Var(65) : Var(40))));
}

// O que acontece com o doente depois do desfecho: "" (acabou ali), "piora" ou "morre". "sorte" vai de 0 a 1.
Tex Casos::depois(Var caso, Flu sorte) {
	Int fase = caso.get("fase"_t, 1);
	if (caso.at("acao") == "admitir"_t) {
		return (caso.get("tipo"_t, ""_t) == "ferida"_t && (sorte * 100) >= chance_da_estrada(fase) ? Var("morre"_t) : Var(""_t));
	}
	if (const Var caso_ = caso.at("desfecho"); true) {
		if (caso_ == "certo"_t || caso_ == "serviu"_t) {
			// Na ferida a sorte já foi jogada, com a chance que estava na tela.
			Fixo cura = (caso.get("tipo"_t, ""_t) == "ferida"_t ? Var(100) : Var(chance_de_salvar(fase, caso.get("prescrever"_t, 1))));
			return ((sorte * 100) >= cura ? Var("morre"_t) : Var(""_t));
		} else if (caso_ == "errado"_t || caso_ == "doente"_t) {
			if (!grave(caso.at("doenca"))) {
				return ""_t;
			}
			return (fase >= FASE_FINAL ? Var("morre"_t) : Var("piora"_t));
		} else if (caso_ == "veneno"_t) {
			return (fase >= 2 ? Var("morre"_t) : Var("piora"_t));
		}
	}
	return ""_t;
}

// --- O doente lembra ---------------------------------------------------------
// Que lembrança ficou da última vez: "boa", "ma", "franca", "enganado" ou "" para quem ainda não sabe.
Tex Casos::lembranca(Var ultimo) {
	if (ultimo.is_empty() || ultimo.at("desfecho") == ""_t) {
		return ""_t;
	}
	if (ultimo.get("descoberto"_t, false) || ultimo.at("desfecho") == "veneno"_t) {
		return "enganado"_t;
	}
	if (ultimo.at("acao") == "admitir"_t) {
		return "franca"_t;
	}
	return (Var::lista({"errado"_t, "doente"_t, "morreu"_t}).contem(ultimo.at("desfecho")) ? Var("ma"_t) : Var("boa"_t));
}

// Quem saiu bom paga um quinto a mais. Quem saiu mal desconfia do preço.
Flu Casos::paga(Tex lembra) {
	return Var::dicio({{"boa", 1.2}, {"ma", 0.8}, {"enganado", 0.6}}).get(lembra, 1.0);
}

// De 0 a 1. A amizade, de -100 a 100, tira ou põe até 10 pontos.
Flu Casos::chance_de_pechincha(Tex lembra, Int amizade) {
	return clampf_(0.15 + Var::dicio({{"boa", -0.10}, {"ma", 0.35}, {"enganado", 0.55}}).get(lembra, 0.0) - amizade / 1000.0, 0.02, 0.9);
}

static const Classe::Registro registro_Casos("casos", {
	{"ficha_da", [](const Args& a) -> Var { return Var(Casos::ficha_da(a[0])); }},
	{"remedio_de", [](const Args& a) -> Var { return Var(Casos::remedio_de(a[0])); }},
	{"nome_de", [](const Args& a) -> Var { return Var(Casos::nome_de(a[0])); }},
	{"grave", [](const Args& a) -> Var { return Var(Casos::grave(a[0])); }},
	{"sortear_por_peso", [](const Args& a) -> Var { return Var(Casos::sortear_por_peso(a[0], a[1])); }},
	{"pesos_dos_tipos", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Casos::pesos_dos_tipos(a[0])) : Var(Casos::pesos_dos_tipos(a[0], a[1])); }},
	{"pesos_das_feridas", [](const Args& a) -> Var { return Var(Casos::pesos_das_feridas(a[0])); }},
	{"chance_da_ferida", [](const Args& a) -> Var { return a.size() <= 5 ? Var(Casos::chance_da_ferida(a[0], a[1], a[2], a[3], a[4])) : Var(Casos::chance_da_ferida(a[0], a[1], a[2], a[3], a[4], a[5])); }},
	{"chance_de_salvar", [](const Args& a) -> Var { return Var(Casos::chance_de_salvar(a[0], a[1])); }},
	{"chance_da_estrada", [](const Args& a) -> Var { return Var(Casos::chance_da_estrada(a[0])); }},
	{"depois", [](const Args& a) -> Var { return Var(Casos::depois(a[0], a[1])); }},
	{"lembranca", [](const Args& a) -> Var { return Var(Casos::lembranca(a[0])); }},
	{"paga", [](const Args& a) -> Var { return Var(Casos::paga(a[0])); }},
	{"chance_de_pechincha", [](const Args& a) -> Var { return Var(Casos::chance_de_pechincha(a[0], a[1])); }},
}, &Casos::preparar);

}  // namespace doutor
