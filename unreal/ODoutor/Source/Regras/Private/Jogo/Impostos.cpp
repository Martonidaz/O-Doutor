// Escrito por ferramentas/gd_para_cpp.py a partir de regras/impostos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Impostos.h"

#include "Jogo/Casa.h"
#include "Jogo/Escambo.h"
#include "Jogo/Politica.h"

namespace doutor {

// Os impostos do doutor. De sete em sete dias chega uma conta, e ela tem dia certo para ser paga.
// Atrasou, cresce. Cresceu demais, o fiscal vem buscar. Os textos estão em textos/impostos.json.

Var Impostos::PERIODO;
// dias entre uma conta e outra
Var Impostos::PRAZO;
// dias para pagar sem multa
Var Impostos::ALIQUOTA;
// a parte do que você ganhou na semana
Var Impostos::MINIMO;
// quem não ganhou nada paga isto
Var Impostos::DECIMA;
// o que o dono de uma casa paga a mais
Var Impostos::MULTA;
// uma vez só, no primeiro dia de atraso
Var Impostos::JUROS;
// a cada dia de atraso, sobre o que já se deve
Var Impostos::NA_PORTA;
// com tantos dias de atraso, o nome vai para a porta da coletoria
Var Impostos::PENHORA;
// e com tantos, o fiscal leva o que achar
Var Impostos::CHANCE_DA_MALHA;
// em cem, a chance de descobrirem quem declarou a metade
Var Impostos::CASTIGO;
// quem é pego paga três vezes o que escondeu
Var Impostos::MAIS_PRAZO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Impostos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	PERIODO = 7;
	PRAZO = 4;
	ALIQUOTA = 0.1;
	MINIMO = 2;
	DECIMA = 3;
	MULTA = 0.1;
	JUROS = 0.05;
	NA_PORTA = 5;
	PENHORA = 10;
	CHANCE_DA_MALHA = 30;
	CASTIGO = 3;
	MAIS_PRAZO = 3;
}

// dias que o coletor dá a quem o convence
Var Impostos::nova() {
	return Var::dicio({{"renda", 0}, {"contas", Var::lista({})}, {"malha", 0}, {"recados", Var::lista({})}});
}

Int Impostos::valor_da_conta(Int renda, Bol tem_casa) {
	return maxi_(MINIMO, ceili_(renda * ALIQUOTA)) + (tem_casa ? Var(DECIMA) : Var(0));
}

Int Impostos::atraso(Var conta, Int dia) {
	return maxi_(0, dia - Int(conta.at("vence")));
}

// No prazo é o valor da conta. Depois entra a multa, e os juros de cada dia caem sobre o total do dia anterior.
Int Impostos::hoje(Var conta, Int dia) {
	Fixo dias = atraso(conta, dia);
	if (dias == 0) {
		return conta.at("valor");
	}
	return ceili_(Var(conta.at("valor") * (1.0 + MULTA) * pow_(1.0 + JUROS, dias)) - 0.0001);  // sem isto, 11,0000001 viraria 12
}

Bol Impostos::pagar(Int qual, Var partida) {
	Var conta = partida.at("fisco").at("contas").at(qual);
	Fixo custo = hoje(conta, partida.at("dia"));
	if (partida.at("dinheiro") < custo) {
		return false;
	}
	partida["dinheiro"] -= custo;
	partida.at("fisco").at("contas").remove_at(qual);
	if (atraso(conta, partida.at("dia")) == 0) {
		partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", 2}, {"fama", 1}})});
		partida.chama("levantar_suspeita", {-5});
	}
	return true;
}

// Declarar a metade: paga menos agora, e à noite alguém confere os livros.
Int Impostos::metade(Var conta) {
	return ceili_(conta.at("valor") / 2.0);
}

Bol Impostos::pode_esconder(Int qual, Var partida) {
	Var conta = partida.at("fisco").at("contas").at(qual);
	return atraso(conta, partida.at("dia")) == 0 && partida.at("fisco").at("malha") == 0 && partida.at("dinheiro") >= metade(conta);
}

Bol Impostos::esconder(Int qual, Var partida) {
	if (!pode_esconder(qual, partida)) {
		return false;
	}
	Var conta = partida.at("fisco").at("contas").at(qual);
	partida["dinheiro"] -= metade(conta);
	partida.at("fisco")["malha"] = conta.at("valor") - metade(conta);
	partida.at("fisco").at("contas").remove_at(qual);
	return true;
}

// Uma tentativa por conta. Só adianta antes de o nome ir para a porta.
Bol Impostos::pode_pedir(Var conta) {
	return !conta.at("pediu") && !conta.at("na_porta");
}

Bol Impostos::pedir_prazo(Int qual, Var partida) {
	Var conta = partida.at("fisco").at("contas").at(qual);
	conta["pediu"] = true;
	if (!partida.chama("convencer", {"coletoria"_t})) {
		return false;
	}
	conta["vence"] = maxi_(conta.at("vence"), partida.at("dia")) + MAIS_PRAZO;
	return true;
}

// Roda quando o dia vira: quem declarou a metade é conferido, as contas atrasadas pesam, e a nova chega.
void Impostos::amanhecer(Var partida) {
	Var fisco = partida.at("fisco");
	fisco["recados"] = Var::lista({});
	conferir_livros(partida);
	for (Var conta : cada(fisco.at("contas").duplicate())) {
		Fixo dias = atraso(conta, partida.at("dia"));
		if (dias >= PENHORA) {
			penhorar(conta, partida);
		} else if (dias >= NA_PORTA && !conta.at("na_porta")) {
			conta["na_porta"] = true;
			partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", -4}, {"fama", -4}})});
			partida.chama("levantar_suspeita", {15, "imposto"_t});
			recado("na_porta"_t, Var::dicio({{"valor", hoje(conta, partida.at("dia"))}, {"dias", PENHORA - dias}}), partida);
		} else if (dias > 0) {
			recado("atrasada"_t, Var::dicio({{"valor", hoje(conta, partida.at("dia"))}, {"dias", dias}}), partida);
		} else if (conta.at("vence") == partida.at("dia")) {
			recado("vence_hoje"_t, Var::dicio({{"valor", conta.at("valor")}}), partida);
		}
	}
	if (Var(partida.at("dia") % PERIODO) == 1) {
		Fixo valor = Politica::imposto(valor_da_conta(fisco.at("renda"), Casa::e_dono(partida)), partida);
		if (valor == 0) {  // o bode comeu o livro
			fisco["renda"] = 0;
			return;
		}
		fisco.at("contas").append(Var::dicio({{"valor", valor}, {"renda", fisco.at("renda")}, {"dono", Casa::e_dono(partida)}, {"chegou", partida.at("dia")}, {"vence", partida.at("dia") + PRAZO}, {"na_porta", false}, {"pediu", false}}));
		fisco["renda"] = 0;
		recado("chegou"_t, Var::dicio({{"valor", valor}, {"dias", PRAZO}}), partida);
	}
}

void Impostos::recado(Tex chave, Var dados, Var partida) {
	partida.at("fisco").at("recados").append(Var::dicio({{"chave", chave}, {"dados", dados}}));
}

void Impostos::conferir_livros(Var partida) {
	Int escondido = partida.at("fisco").at("malha");
	if (escondido == 0) {
		return;
	}
	partida.at("fisco")["malha"] = 0;
	if ((partida.at("dado").chama("randf", {}) * 100) >= CHANCE_DA_MALHA) {
		return;
	}
	Fixo castigo = escondido * CASTIGO;
	// Vira uma conta nova, para pagar em dois dias: ninguém fica com dinheiro negativo.
	partida.at("fisco").at("contas").append(Var::dicio({{"valor", castigo}, {"renda", 0}, {"dono", false}, {"chegou", partida.at("dia")}, {"vence", partida.at("dia") + 2}, {"na_porta", false}, {"pediu", true}}));
	partida.chama("levantar_suspeita", {20, "imposto"_t});
	partida.chama("aplicar", {Var::dicio({{"dinheiro", 0}, {"honra", -3}, {"fama", -2}})});
	recado("malha"_t, Var::dicio({{"valor", castigo}}), partida);
}

// Primeiro o dinheiro, depois os bens, do mais caro para o mais barato. O que ainda faltar vira caso de polícia.
void Impostos::penhorar(Var conta, Var partida) {
	Fixo falta = hoje(conta, partida.at("dia"));
	Fixo moedas = mini_(partida.at("dinheiro"), falta);
	partida["dinheiro"] -= moedas;
	falta -= moedas;
	Fixo levados = Var::lista({});
	Fixo bens = Escambo::bens(partida);
	bens.sort_custom(funcao([=](Var a, Var b) -> Var { return a.at("preco") > b.at("preco"); }));
	for (Var bem : cada(bens)) {
		if (falta <= 0) {
			break;
		}
		Escambo::tirar(bem, partida);
		falta -= Escambo::na_venda(bem);
		levados.append(bem.at("id"));
	}
	partida.at("fisco").at("contas").erase(conta);
	if (falta > 0) {
		partida.chama("levantar_suspeita", {40, "imposto"_t});
	}
	recado((falta > 0 ? Var("penhora_e_policia"_t) : Var("penhora"_t)), Var::dicio({{"valor", moedas}, {"levados", levados}}), partida);
}

Int Impostos::dias_ate_a_conta(Int dia) {
	return PERIODO - (dia - 1) % PERIODO;
}

static const Classe::Registro registro_Impostos("impostos", {
	{"nova", [](const Args& a) -> Var { return Var(Impostos::nova()); }},
	{"valor_da_conta", [](const Args& a) -> Var { return Var(Impostos::valor_da_conta(a[0], a[1])); }},
	{"atraso", [](const Args& a) -> Var { return Var(Impostos::atraso(a[0], a[1])); }},
	{"hoje", [](const Args& a) -> Var { return Var(Impostos::hoje(a[0], a[1])); }},
	{"pagar", [](const Args& a) -> Var { return Var(Impostos::pagar(a[0], a[1])); }},
	{"metade", [](const Args& a) -> Var { return Var(Impostos::metade(a[0])); }},
	{"pode_esconder", [](const Args& a) -> Var { return Var(Impostos::pode_esconder(a[0], a[1])); }},
	{"esconder", [](const Args& a) -> Var { return Var(Impostos::esconder(a[0], a[1])); }},
	{"pode_pedir", [](const Args& a) -> Var { return Var(Impostos::pode_pedir(a[0])); }},
	{"pedir_prazo", [](const Args& a) -> Var { return Var(Impostos::pedir_prazo(a[0], a[1])); }},
	{"amanhecer", [](const Args& a) -> Var { return (Impostos::amanhecer(a[0]), Var()); }},
	{"recado", [](const Args& a) -> Var { return (Impostos::recado(a[0], a[1], a[2]), Var()); }},
	{"conferir_livros", [](const Args& a) -> Var { return (Impostos::conferir_livros(a[0]), Var()); }},
	{"penhorar", [](const Args& a) -> Var { return (Impostos::penhorar(a[0], a[1]), Var()); }},
	{"dias_ate_a_conta", [](const Args& a) -> Var { return Var(Impostos::dias_ate_a_conta(a[0])); }},
}, &Impostos::preparar);

}  // namespace doutor
