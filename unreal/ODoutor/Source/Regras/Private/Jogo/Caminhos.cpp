// Escrito por ferramentas/gd_para_cpp.py a partir de regras/caminhos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Caminhos.h"

#include "Jogo/Tempo.h"

namespace doutor {

// Os caminhos de vida: doutor, comerciante, coronel, santo, cangaceiro, bandido e vendedor de veneno.
// Só contas, para dar para testar sem abrir o jogo. O que muda mora em Partida.caminho, e os textos, em textos/caminhos.json.
// 
// Quem escolhe um caminho troca parte dos doentes do dia por trabalho: cada trabalho gasta a vez de um doente.
// Cada trabalho que dá certo é um "feito", e os feitos fazem subir de degrau.

Var Caminhos::DOUTOR;
Var Caminhos::DEGRAUS;
// quantos feitos pede cada degrau
Var Caminhos::POR_NIVEL;
// o que cada nível da habilidade soma à chance
Var Caminhos::POR_DEGRAU;
// e cada degrau do caminho
Var Caminhos::SAIR_CUSTA;
// de fama: a vila repara em quem muda de vida
// "opina" é a mesma flecha dos moradores em textos/vida.json: igreja, coronel e ciência. Serve para o namoro.
// "exige" é o que se pede de quem quer entrar. "noite" é o que cada degrau rende ou custa ao dormir.
// Em "trabalhos", "chance" é de 0 a 100 antes da habilidade ("usa"), "custo" são moedas pagas antes de saber
// se deu certo, e "sim" e "nao" são o que acontece. "degrau" é a partir de quando o trabalho aparece.
Var Caminhos::LISTA;
Var Caminhos::HONRA_DO_SANTO;
// abaixo disto, o povo apaga a vela
Var Caminhos::FAMA_DO_CORONEL;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Caminhos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	DOUTOR = "doutor"_t;
	DEGRAUS = Var::lista({3, 8, 16});
	POR_NIVEL = 7;
	POR_DEGRAU = 4;
	SAIR_CUSTA = 3;
	LISTA = Var::dicio({
		{"doutor", Var::dicio({
			{"opina", Var::lista({0, 0, 1})},
			{"exige", Var::dicio({})},
			{"noite", Var::dicio({})},
			{"trabalhos", Var::dicio({})}
		})},
		{"comerciante", Var::dicio({
			{"opina", Var::lista({0, 0.5, 0.5})},
			{"exige", Var::dicio({{"dinheiro", 20}})},
			{"noite", Var::dicio({{"dinheiro", 3}})},
			{"trabalhos", Var::dicio({
				{"sal", Var::dicio({
					{"chance", 75},
					{"usa", "carisma"_t},
					{"custo", 10},
					{"sim", Var::dicio({{"dinheiro", 16}})},
					{"nao", Var::dicio({{"dinheiro", 4}})}
				})},
				{"couro", Var::dicio({
					{"degrau", 1},
					{"chance", 60},
					{"usa", "carisma"_t},
					{"custo", 25},
					{"sim", Var::dicio({{"dinheiro", 48}, {"fama", 1}})},
					{"nao", Var::dicio({{"dinheiro", 8}})}
				})},
				{"algodao", Var::dicio({
					{"degrau", 2},
					{"chance", 55},
					{"usa", "oratoria"_t},
					{"custo", 60},
					{"sim", Var::dicio({{"dinheiro", 100}, {"fama", 2}})},
					{"nao", Var::dicio({{"dinheiro", 20}})}
				})}
			})}
		})},
		{"coronel", Var::dicio({
			{"opina", Var::lista({0, 1, 0})},
			{"exige", Var::dicio({{"fama", 60}, {"dinheiro", 40}})},
			{"noite", Var::dicio({{"dinheiro", 5}, {"honra", -1}, {"suspeita", -4}})},
			{"trabalhos", Var::dicio({
				{"foro", Var::dicio({
					{"chance", 60},
					{"usa", "intimidacao"_t},
					{"sim", Var::dicio({{"dinheiro", 12}, {"honra", -4}})},
					{"nao", Var::dicio({{"dinheiro", 3}, {"fama", -3}})}
				})},
				{"obra", Var::dicio({
					{"chance", 70},
					{"usa", "oratoria"_t},
					{"custo", 20},
					{"sim", Var::dicio({{"honra", 3}, {"fama", 5}})},
					{"nao", Var::dicio({{"fama", -2}})}
				})},
				{"cerca", Var::dicio({
					{"degrau", 1},
					{"chance", 55},
					{"usa", "intimidacao"_t},
					{"custo", 15},
					{"sim", Var::dicio({{"dinheiro", 40}, {"honra", -7}, {"suspeita", 5}})},
					{"nao", Var::dicio({{"honra", -4}, {"suspeita", 15}})}
				})}
			})}
		})},
		{"santo", Var::dicio({
			{"opina", Var::lista({1, 0, 0})},
			{"exige", Var::dicio({{"honra", 15}})},
			{"noite", Var::dicio({{"honra", 1}, {"fama", 1}})},
			{"trabalhos", Var::dicio({
				{"rezar", Var::dicio({
					{"chance", 70},
					{"usa", "carisma"_t},
					{"sim", Var::dicio({{"honra", 3}, {"fama", 2}})},
					{"nao", Var::dicio({{"honra", 1}})}
				})},
				{"repartir", Var::dicio({
					{"chance", 90},
					{"usa", "oratoria"_t},
					{"custo", 8},
					{"sim", Var::dicio({{"honra", 6}, {"fama", 3}})},
					{"nao", Var::dicio({{"honra", 3}})}
				})},
				{"milagre", Var::dicio({
					{"degrau", 1},
					{"chance", 35},
					{"usa", "carisma"_t},
					{"sim", Var::dicio({{"honra", 2}, {"fama", 12}})},
					{"nao", Var::dicio({{"fama", -6}})}
				})}
			})}
		})},
		{"cangaceiro", Var::dicio({
			{"crime", "roubo"_t},
			{"opina", Var::lista({0, -1, 0})},
			{"exige", Var::dicio({{"vitorias", 1}})},
			{"noite", Var::dicio({{"dinheiro", 3}, {"suspeita", 4}})},
			{"trabalhos", Var::dicio({
				{"tropa", Var::dicio({
					{"chance", 55},
					{"usa", "intimidacao"_t},
					{"sim", Var::dicio({{"dinheiro", 22}, {"honra", -4}, {"suspeita", 15}})},
					{"nao", Var::dicio({{"vida", -20}, {"suspeita", 20}})}
				})},
				{"farinha", Var::dicio({
					{"chance", 85},
					{"usa", "carisma"_t},
					{"custo", 12},
					{"sim", Var::dicio({{"honra", 7}, {"fama", 5}})},
					{"nao", Var::dicio({{"honra", 2}})}
				})},
				{"volante", Var::dicio({
					{"degrau", 1},
					{"luta", "frio"_t},
					{"crime", "briga"_t},
					{"sim", Var::dicio({{"dinheiro", 25}, {"fama", 6}, {"suspeita", 10}})},
					{"nao", Var::dicio({{"fama", -3}})}
				})}
			})}
		})},
		{"bandido", Var::dicio({
			{"crime", "roubo"_t},
			{"opina", Var::lista({-0.5, -0.5, 0})},
			{"exige", Var::dicio({{"honra_ate", 0}})},
			{"noite", Var::dicio({{"dinheiro", 2}, {"suspeita", 3}})},
			{"trabalhos", Var::dicio({
				{"bolso", Var::dicio({
					{"chance", 55},
					{"usa", "oratoria"_t},
					{"sim", Var::dicio({{"dinheiro", 9}, {"honra", -3}, {"suspeita", 6}})},
					{"nao", Var::dicio({{"honra", -3}, {"suspeita", 18}})}
				})},
				{"arrombar", Var::dicio({
					{"degrau", 1},
					{"chance", 45},
					{"usa", "vigor"_t},
					{"sim", Var::dicio({{"dinheiro", 38}, {"honra", -7}, {"suspeita", 18}})},
					{"nao", Var::dicio({{"honra", -5}, {"vida", -10}, {"suspeita", 30}})}
				})},
				{"cobrador", Var::dicio({
					{"degrau", 1},
					{"luta", "bravo"_t},
					{"crime", "briga"_t},
					{"sim", Var::dicio({{"dinheiro", 20}, {"honra", -3}, {"suspeita", 5}})},
					{"nao", Var::dicio({{"dinheiro", -5}})}
				})}
			})}
		})},
		{"veneneiro", Var::dicio({
			{"crime", "charlatanismo"_t},
			{"opina", Var::lista({-1, 0, -0.5})},
			{"exige", Var::dicio({{"alquimia", 2}})},
			{"noite", Var::dicio({{"venenos", 1}, {"suspeita", 2}})},
			{"trabalhos", Var::dicio({
				{"agua", Var::dicio({
					{"chance", 60},
					{"usa", "oratoria"_t},
					{"sim", Var::dicio({{"dinheiro", 14}, {"honra", 2}})},
					{"nao", Var::dicio({{"fama", -4}, {"vida", -15}})}
				})},
				{"ratos", Var::dicio({
					{"venenos", 1},
					{"chance", 85},
					{"usa", "alquimia"_t},
					{"sim", Var::dicio({{"dinheiro", 11}, {"suspeita", 2}})},
					{"nao", Var::dicio({{"dinheiro", 11}, {"honra", -4}, {"suspeita", 12}})}
				})},
				{"fregues", Var::dicio({
					{"degrau", 1},
					{"venenos", 1},
					{"chance", 65},
					{"usa", "oratoria"_t},
					{"sim", Var::dicio({{"dinheiro", 26}, {"honra", -7}, {"suspeita", 8}})},
					{"nao", Var::dicio({{"dinheiro", 26}, {"honra", -14}, {"suspeita", 35}})}
				})}
			})}
		})}
	});
	HONRA_DO_SANTO = 0;
	FAMA_DO_CORONEL = 30;
}

// abaixo disto, ninguém obedece
Var Caminhos::novo_() {
	return Var::dicio({{"qual", DOUTOR}, {"desde", 1}, {"feitos", Var::dicio({})}, {"tinha", 0}});
}

// --- Em que pé está ----------------------------------------------------------
// Do doutor quem conta é a medicina: cada cura é um feito, desde o primeiro dia do jogo.
Int Caminhos::feitos(Var p, Tex qual) {
	return (qual == DOUTOR ? Var(p.at("acertos")) : Var(Int(p.at("caminho").at("feitos").get(qual, 0))));
}

// De 0 a 3. O caminho largado guarda os feitos: quem volta não recomeça do zero.
Int Caminhos::degrau(Var p, Tex qual) {
	Fixo tem = feitos(p, (qual ? Var(qual) : Var(p.at("caminho").at("qual"))));
	return DEGRAUS.filter(funcao([=](Int pede) -> Var { return tem >= pede; })).size();
}

// Quantos feitos faltam para o próximo, ou 0 para quem já chegou ao fim.
Int Caminhos::falta(Var p, Tex qual) {
	Fixo onde = degrau(p, qual);
	return (onde == DEGRAUS.size() ? Var(0) : Var(DEGRAUS.at(onde) - feitos(p, (qual ? Var(qual) : Var(p.at("caminho").at("qual"))))));
}

// --- Escolher ----------------------------------------------------------------
// O que ainda falta a quem quer entrar: a chave e o número pedido. Vazio é "pode vir".
Var Caminhos::o_que_falta(Var p, Tex qual) {
	Fixo falta_ = Var::dicio({});
	Var exige = LISTA.at(qual).at("exige");
	for (Tex chave : cada(exige)) {
		Int pede = exige.at(chave);
		Fixo serve = false;
		if (const Var caso_ = chave; true) {
			if (caso_ == "dinheiro"_t || caso_ == "fama"_t || caso_ == "honra"_t) {
				serve = p.get(chave) >= pede;
			} else if (caso_ == "honra_ate"_t) {
				serve = p.at("honra") <= pede;
			} else if (caso_ == "vitorias"_t) {
				serve = p.at("brigas").get("venceu"_t, 0) >= pede;
			} else {
				serve = p.chama("nivel", {chave}) >= pede;
			}
		}
		if (!serve) {
			falta_[chave] = pede;
		}
	}
	return falta_;
}

Bol Caminhos::ja_mudou_hoje(Var p) {
	return p.at("feito_hoje").contem("caminho:mudou"_t);
}

// Uma mudança de vida por dia. Voltar à medicina nunca pede nada.
Bol Caminhos::pode_escolher(Var p, Tex qual) {
	return qual != p.at("caminho").at("qual") && !ja_mudou_hoje(p) && o_que_falta(p, qual).is_empty();
}

Bol Caminhos::escolher(Var p, Tex qual) {
	if (!pode_escolher(p, qual)) {
		return false;
	}
	if (p.at("caminho").at("qual") != DOUTOR) {
		p.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 0}, {"fama", -SAIR_CUSTA}})});
	}
	p.at("feito_hoje").append("caminho:mudou"_t);
	comecar_em(p, qual);
	return true;
}

void Caminhos::comecar_em(Var p, Tex qual) {
	p.at("caminho")["qual"] = qual;
	p.at("caminho")["desde"] = p.at("dia");
	p.at("caminho")["tinha"] = degrau(p, qual);
	p.chama("anotar", {"caminho_"_t + qual});
}

// --- Trabalhar ---------------------------------------------------------------
Var Caminhos::trabalho(Var p, Tex id) {
	return LISTA.at(p.at("caminho").at("qual")).at("trabalhos").at(id);
}

// A conta que vai escrita no botão, de 5 a 95.
Int Caminhos::chance(Var p, Tex id) {
	Fixo qual = trabalho(p, id);
	return clampi_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, Int(qual.at("chance")), POR_NIVEL * (p.chama("nivel", {qual.at("usa")}) - 1)}.valor(), POR_DEGRAU * degrau(p)}.valor(), 5, 95);
}

// Quanto o trabalho rende em média, em moedas, se for repetido muitas vezes: é o valor esperado.
// Cada resultado pesa o tamanho da sua chance, e o custo sai sempre.
Flu Caminhos::media(Var p, Tex id) {
	Fixo qual = trabalho(p, id);
	Fixo parte = chance(p, id) / 100.0;
	return parte * qual.at("sim").get("dinheiro"_t, 0) + (1.0 - parte) * qual.at("nao").get("dinheiro"_t, 0) - qual.get("custo"_t, 0);
}

// Um trabalho gasta a vez de um doente. Depois do último ainda cabe um, no serão.
Bol Caminhos::tem_tempo(Var p) {
	return p.chama("tem_paciente", {}) || !p.at("feito_hoje").contem("caminho:serao"_t);
}

Bol Caminhos::pode_trabalhar(Var p, Tex id) {
	Fixo qual = trabalho(p, id);
	return tem_tempo(p) && degrau(p) >= qual.get("degrau"_t, 0) && p.at("dinheiro") >= qual.get("custo"_t, 0) && p.at("mala").at("venenos") >= qual.get("venenos"_t, 0);
}

// O que se gasta antes de saber o fim: a hora, as moedas e o vidro.
void Caminhos::pagar(Var p, Tex id) {
	Fixo qual = trabalho(p, id);
	gastar_a_vez(p);
	p["dinheiro"] -= qual.get("custo"_t, 0);
	p.at("mala")["venenos"] -= qual.get("venenos"_t, 0);
}

void Caminhos::gastar_a_vez(Var p) {
	if (p.chama("tem_paciente", {})) {
		p["atendidos_hoje"] += 1;  // o doente continua o primeiro da fila, para a próxima vez
	} else {
		p.at("feito_hoje").append("caminho:serao"_t);
	}
	p["relogio"] += Tempo::CONSULTA;
	p.chama("gastar_corpo", {p.at("POR_DOENTE")});
}

// Fecha o consultório por hoje: quem mudou de vida não é obrigado a atender para poder dormir.
void Caminhos::fechar_o_consultorio(Var p) {
	p["vagas"] = p.at("atendidos_hoje");
}

// Sorteia, paga e conta o feito. Devolve "deu", "efeito" e "subiu" (o degrau novo, ou 0).
Var Caminhos::trabalhar(Var p, Tex id) {
	if (!pode_trabalhar(p, id)) {
		return Var::dicio({});
	}
	Bol deu = EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, p.at("rumo").chama("randf", {}) * 100, chance(p, id)}.valor();  // antes de a prática mudar o nível
	pagar(p, id);
	p.chama("praticar", {trabalho(p, id).at("usa"), p.at("PONTOS_POR_USO")});
	return acabar(p, id, deu);
}

// De que o soldado acusa: o crime do trabalho ou, sem ele, o do caminho. São os de regras/crimes.gd.
Tex Caminhos::crime(Var p, Tex id) {
	return trabalho(p, id).get("crime"_t, LISTA.at(p.at("caminho").at("qual")).get("crime"_t, "queixa"_t));
}

// As lutas passam direto por aqui: quem decide é a briga, e não o dado.
Var Caminhos::acabar(Var p, Tex id, Bol deu) {
	Var efeito = trabalho(p, id).at((deu ? Var("sim"_t) : Var("nao"_t)));
	sofrer(p, efeito, 1, crime(p, id));
	Fixo subiu = 0;
	if (deu) {
		p.at("caminho").at("feitos")[p.at("caminho").at("qual")] = feitos(p, p.at("caminho").at("qual")) + 1;
		subiu = subir(p);
	}
	return Var::dicio({{"deu", deu}, {"efeito", efeito}, {"subiu", subiu}});
}

void Caminhos::sofrer(Var p, Var efeito, Int vezes, Tex de_que) {
	Int moedas = maxi_(efeito.get("dinheiro"_t, 0) * vezes, -p.at("dinheiro"));
	p.chama("aplicar", {Var::dicio({{"dinheiro", moedas}, {"honra", efeito.get("honra"_t, 0) * vezes}, {"fama", efeito.get("fama"_t, 0) * vezes}})});
	p.chama("levantar_suspeita", {efeito.get("suspeita"_t, 0) * vezes, de_que});
	p.at("mala")["venenos"] += efeito.get("venenos"_t, 0);  // uma leva por noite, seja qual for o degrau
	if (efeito.has("vida"_t)) {
		p["vida"] = clampi_(p.at("vida") + efeito.at("vida"), mini_(p.at("vida"), 10), 100);  // um trabalho machuca, mas não derruba
	}
}

// Devolve o degrau novo, se houver um que ainda não foi festejado. No último, a história guarda a marca.
Int Caminhos::subir(Var p) {
	Fixo agora = degrau(p);
	if (agora <= Int(p.at("caminho").at("tinha"))) {
		return 0;
	}
	p.at("caminho")["tinha"] = agora;
	Tex marca = "caminho_"_t + p.at("caminho").at("qual");
	if (agora == DEGRAUS.size() && !p.at("marcas").contem(marca)) {
		p.at("marcas").append(marca);
	}
	return agora;
}

// --- A noite -----------------------------------------------------------------
void Caminhos::amanhecer(Var p) {
	Tex qual = p.at("caminho").at("qual");
	Fixo onde = degrau(p);
	if (onde > 0) {
		sofrer(p, LISTA.at(qual).at("noite"), onde, LISTA.at(qual).get("crime"_t, "queixa"_t));
	}
	if ((qual == "santo"_t && p.at("honra") < HONRA_DO_SANTO) || (qual == "coronel"_t && p.at("fama") < FAMA_DO_CORONEL)) {
		comecar_em(p, DOUTOR);
		p.at("avisos").append("caiu_"_t + qual);
	} else if (qual == DOUTOR && subir(p) > 0) {
		p.at("avisos").append("doutor_subiu_%d"_t % degrau(p));
	}
}

static const Classe::Registro registro_Caminhos("caminhos", {
	{"novo", [](const Args& a) -> Var { return Var(Caminhos::novo_()); }},
	{"feitos", [](const Args& a) -> Var { return Var(Caminhos::feitos(a[0], a[1])); }},
	{"degrau", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Caminhos::degrau(a[0])) : Var(Caminhos::degrau(a[0], a[1])); }},
	{"falta", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Caminhos::falta(a[0])) : Var(Caminhos::falta(a[0], a[1])); }},
	{"o_que_falta", [](const Args& a) -> Var { return Var(Caminhos::o_que_falta(a[0], a[1])); }},
	{"ja_mudou_hoje", [](const Args& a) -> Var { return Var(Caminhos::ja_mudou_hoje(a[0])); }},
	{"pode_escolher", [](const Args& a) -> Var { return Var(Caminhos::pode_escolher(a[0], a[1])); }},
	{"escolher", [](const Args& a) -> Var { return Var(Caminhos::escolher(a[0], a[1])); }},
	{"comecar_em", [](const Args& a) -> Var { return (Caminhos::comecar_em(a[0], a[1]), Var()); }},
	{"trabalho", [](const Args& a) -> Var { return Var(Caminhos::trabalho(a[0], a[1])); }},
	{"chance", [](const Args& a) -> Var { return Var(Caminhos::chance(a[0], a[1])); }},
	{"media", [](const Args& a) -> Var { return Var(Caminhos::media(a[0], a[1])); }},
	{"tem_tempo", [](const Args& a) -> Var { return Var(Caminhos::tem_tempo(a[0])); }},
	{"pode_trabalhar", [](const Args& a) -> Var { return Var(Caminhos::pode_trabalhar(a[0], a[1])); }},
	{"pagar", [](const Args& a) -> Var { return (Caminhos::pagar(a[0], a[1]), Var()); }},
	{"gastar_a_vez", [](const Args& a) -> Var { return (Caminhos::gastar_a_vez(a[0]), Var()); }},
	{"fechar_o_consultorio", [](const Args& a) -> Var { return (Caminhos::fechar_o_consultorio(a[0]), Var()); }},
	{"trabalhar", [](const Args& a) -> Var { return Var(Caminhos::trabalhar(a[0], a[1])); }},
	{"crime", [](const Args& a) -> Var { return Var(Caminhos::crime(a[0], a[1])); }},
	{"acabar", [](const Args& a) -> Var { return Var(Caminhos::acabar(a[0], a[1], a[2])); }},
	{"sofrer", [](const Args& a) -> Var { return a.size() <= 2 ? (Caminhos::sofrer(a[0], a[1]), Var()) : a.size() <= 3 ? (Caminhos::sofrer(a[0], a[1], a[2]), Var()) : (Caminhos::sofrer(a[0], a[1], a[2], a[3]), Var()); }},
	{"subir", [](const Args& a) -> Var { return Var(Caminhos::subir(a[0])); }},
	{"amanhecer", [](const Args& a) -> Var { return (Caminhos::amanhecer(a[0]), Var()); }},
}, &Caminhos::preparar);

}  // namespace doutor
