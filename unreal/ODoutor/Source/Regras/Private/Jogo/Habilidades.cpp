// Escrito por ferramentas/gd_para_cpp.py a partir de regras/habilidades.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Habilidades.h"


namespace doutor {

// A árvore das habilidades: três troncos, os ramos de cada um, e quanto cada nível muda no jogo.
// Aqui só há contas. Quem guarda os pontos é a Partida, e os textos estão em textos/habilidades.json.
// No nível 1 nenhuma conta muda nada: todo mundo começa no jogo de sempre.

Var Habilidades::ARVORE;
// Nomes que também valem em Partida.nivel() e Partida.praticar(). A persuasão se chama "oratoria"
// desde o passo 3, e é assim que está nas partidas guardadas.
Var Habilidades::TAMBEM;
// Os jeitos de receitar. "vezes" multiplica o pagamento de quem sarou; "nivel" é o de prescrever que abre o jeito.
Var Habilidades::JEITOS;
// A chance de pegar a doença de quem você atendeu. Maleita e escorbuto não passam de pessoa para pessoa.
Var Habilidades::CONTAGIO;
Var Habilidades::MALEITA_NA_CHUVA;
// por noite: quem passa é o mosquito
Var Habilidades::AGUA_DO_ACUDE;
Var Habilidades::APERTA;
// daqui para cima, a fome e a sede atrapalham
Var Habilidades::ENFRAQUECE;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Habilidades::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ARVORE = Var::dicio({
		{"comunicacao", Var::lista({"oratoria"_t, "intimidacao"_t, "carisma"_t})},
		{"medicina", Var::lista({"medicina"_t, "prescrever"_t, "plantas"_t, "alquimia"_t})},
		{"corpo", Var::lista({"saude"_t, "vigor"_t, "montaria"_t, "animais"_t})}
	});
	TAMBEM = Var::dicio({
		{"persuasao", "oratoria"_t},
		{"examinar", "medicina"_t},
		{"ervas", "plantas"_t},
		{"farmacia", "alquimia"_t}
	});
	JEITOS = Var::dicio({
		{"simples", Var::dicio({{"nivel", 1}, {"vezes", 1.0}, {"honra", 0}, {"fama", 0}})},
		{"graca", Var::dicio({{"nivel", 1}, {"vezes", 0.0}, {"honra", 4}, {"fama", 2}, {"pratica", "carisma"_t}})},
		{"explicar", Var::dicio({{"nivel", 2}, {"vezes", 1.0}, {"honra", 2}, {"fama", 1}, {"pratica", "oratoria"_t}})},
		{"caro", Var::dicio({{"nivel", 3}, {"vezes", 2.0}, {"honra", -4}, {"fama", -2}, {"pratica", "intimidacao"_t}})}
	});
	CONTAGIO = Var::dicio({{"resfriado", 0.12}, {"disenteria", 0.08}, {"pneumonia", 0.08}});
	MALEITA_NA_CHUVA = 0.06;
	AGUA_DO_ACUDE = 0.15;
	APERTA = 70;
	ENFRAQUECE = 0.6;
}

// o que sobra do fôlego com fome, com sede ou doente
Var Habilidades::todas() {
	Var lista = Var::lista({});
	for (Tex tronco : cada(ARVORE)) {
		lista.append_array(ARVORE.at(tronco));
	}
	return lista;
}

Tex Habilidades::chave(Tex nome) {
	return TAMBEM.get(nome, nome);
}

// --- Comunicação -------------------------------------------------------------
// Quem já tem fama de mau assusta mais: cada 10 pontos de honra negativa valem 1.
Int Habilidades::chance_de_intimidar(Int intimidacao, Int vigor, Int honra) {
	return mini_(25 + 12 * (intimidacao - 1) + 4 * (vigor - 1) + roundi_(maxi_(0, -honra) / 10.0), 95);
}

// Quem é querido compra mais barato: 3% a menos por nível, e nunca de graça.
Int Habilidades::preco_para(Int moedas, Int carisma) {
	return maxi_(mini_(moedas, 1), roundi_(moedas * (1.0 - 0.03 * (carisma - 1))));
}

// Só aumenta o que é bom. A antipatia continua inteira.
Int Habilidades::simpatia(Int quanto, Int carisma) {
	return (quanto > 0 ? Var(roundi_(quanto * (1.0 + 0.1 * (carisma - 1)))) : Var(quanto));
}

// --- Medicina ----------------------------------------------------------------
// O olho treinado vê um sinal antes de perguntar no nível 4, e dois no nível 5.
Int Habilidades::sinais_de_vista(Int medicina) {
	return maxi_(0, medicina - 3);
}

Var Habilidades::jeitos_para(Int prescrever) {
	Var lista = Var::lista({});
	for (Tex jeito : cada(JEITOS)) {
		if (prescrever >= JEITOS.at(jeito).at("nivel")) {
			lista.append(jeito);
		}
	}
	return lista;
}

// O que chega dias depois de um tratamento, conforme o jeito de receitar e o nível de quem receitou.
Var Habilidades::efeito_da_receita(Var efeito, Tex desfecho, Tex jeito, Int prescrever) {
	Fixo novo_ = efeito.duplicate();
	if (desfecho == "certo"_t) {
		novo_["dinheiro"] = roundi_((Var(novo_.at("dinheiro") + prescrever) - 1) * JEITOS.at(jeito).at("vezes"));
	} else if (desfecho == "errado"_t) {
		// Quem foi avisado do risco cobra menos. Quem pagou caro cobra o dobro.
		Fixo peso = (jeito == "caro"_t ? Var(2.0) : Var((jeito == "explicar"_t || prescrever >= 4 ? Var(0.5) : Var(1.0))));
		novo_["honra"] = roundi_(novo_.at("honra") * peso);
		novo_["fama"] = roundi_(novo_.at("fama") * peso);
	}
	return novo_;
}

// --- Corpo -------------------------------------------------------------------
// Cada nível de saúde tira 15% do risco. Quem está fraco adoece uma vez e meia mais.
Flu Habilidades::chance_de_adoecer(Flu base, Int saude, Bol fraco) {
	return base * (1.0 - 0.15 * (saude - 1)) * (fraco ? Var(1.5) : Var(1.0));
}

Int Habilidades::dias_de_cama(Int saude) {
	return (saude < 3 ? Var(4) : Var((saude < 5 ? Var(3) : Var(2))));
}

// Quantos segundos dá para correr sem parar.
Flu Habilidades::folego_total(Int vigor, Bol fraco) {
	return (14.0 + 4.0 * (vigor - 1)) * (fraco ? Var(ENFRAQUECE) : Var(1.0));
}

Int Habilidades::dano_sofrido(Int dano, Int vigor) {
	return roundi_(dano * (1.0 - 0.06 * (vigor - 1)));
}

Flu Habilidades::pressa(Int vigor) {
	return 1.0 + 0.03 * (vigor - 1);
}

// --- Bichos ------------------------------------------------------------------
// "amizade" vai de 0 a 100 e é daquele bicho. "arisco" e "bravo" também vão de 0 a 100 e são do jeito dele.
// Um bicho manso (arisco 0) aceita sempre. Cada nível soma 15 pontos, e a amizade vale a metade.
Int Habilidades::chance_de_carinho(Int animais, Int amizade, Int arisco) {
	return clampi_(100 - arisco + 15 * (animais - 1) + roundi_(amizade / 2.0), 0, 100);
}

// A chance de um bicho bravo avançar em quem chega perto demais. Bicho manso (bravo 0) nunca avança.
Int Habilidades::chance_de_ataque(Int animais, Int amizade, Int bravo) {
	return clampi_(bravo - 10 * (animais - 1) - roundi_(amizade / 2.0), 0, 100);
}

// "exige" é o nível de montaria que o animal pede. Quem entende de bicho (nível 3) monta um degrau acima.
Bol Habilidades::aceita_sela(Int montaria, Int animais, Int exige) {
	return (montaria + (animais >= 3 ? Var(1) : Var(0))) >= exige;
}

// Quem sabe chegar assusta menos: o bicho foge de uma distância 15% menor por nível.
Flu Habilidades::distancia_do_medo(Flu metros, Int animais) {
	return metros * (1.0 - 0.15 * (animais - 1));
}

static const Classe::Registro registro_Habilidades("habilidades", {
	{"todas", [](const Args& a) -> Var { return Var(Habilidades::todas()); }},
	{"chave", [](const Args& a) -> Var { return Var(Habilidades::chave(a[0])); }},
	{"chance_de_intimidar", [](const Args& a) -> Var { return Var(Habilidades::chance_de_intimidar(a[0], a[1], a[2])); }},
	{"preco_para", [](const Args& a) -> Var { return Var(Habilidades::preco_para(a[0], a[1])); }},
	{"simpatia", [](const Args& a) -> Var { return Var(Habilidades::simpatia(a[0], a[1])); }},
	{"sinais_de_vista", [](const Args& a) -> Var { return Var(Habilidades::sinais_de_vista(a[0])); }},
	{"jeitos_para", [](const Args& a) -> Var { return Var(Habilidades::jeitos_para(a[0])); }},
	{"efeito_da_receita", [](const Args& a) -> Var { return Var(Habilidades::efeito_da_receita(a[0], a[1], a[2], a[3])); }},
	{"chance_de_adoecer", [](const Args& a) -> Var { return Var(Habilidades::chance_de_adoecer(a[0], a[1], a[2])); }},
	{"dias_de_cama", [](const Args& a) -> Var { return Var(Habilidades::dias_de_cama(a[0])); }},
	{"folego_total", [](const Args& a) -> Var { return Var(Habilidades::folego_total(a[0], a[1])); }},
	{"dano_sofrido", [](const Args& a) -> Var { return Var(Habilidades::dano_sofrido(a[0], a[1])); }},
	{"pressa", [](const Args& a) -> Var { return Var(Habilidades::pressa(a[0])); }},
	{"chance_de_carinho", [](const Args& a) -> Var { return Var(Habilidades::chance_de_carinho(a[0], a[1], a[2])); }},
	{"chance_de_ataque", [](const Args& a) -> Var { return Var(Habilidades::chance_de_ataque(a[0], a[1], a[2])); }},
	{"aceita_sela", [](const Args& a) -> Var { return Var(Habilidades::aceita_sela(a[0], a[1], a[2])); }},
	{"distancia_do_medo", [](const Args& a) -> Var { return Var(Habilidades::distancia_do_medo(a[0], a[1])); }},
}, &Habilidades::preparar);

}  // namespace doutor
