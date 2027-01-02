// Escrito por ferramentas/gd_para_cpp.py a partir de regras/estado.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Estado.h"


namespace doutor {

// Como o doutor está agora: bêbado, sóbrio, doente, limpo, de pijama. E quanto cada estado pesa no jogo.
// Aqui só há contas. Quem guarda o corpo é a Partida, e os textos estão em textos/asseio.json.

// palavra: pontos na chance de convencer.     porta: pontos na acolhida de quem abre a porta.
// honra e fama: o que cada consulta custa.     pergunta: 1 é uma pergunta a menos por consulta.
// folego: quantas vezes o fôlego normal.       risco: quantas vezes o risco normal de adoecer.
Var Estado::PESOS;
// a cachaça solta a língua
// Quantas noites cada cuidado aguenta.
Var Estado::PRAZOS;
Var Estado::NOITE_NO_CHAO;
// a cadeia, a sarjeta e o chão da rua sujam por mais duas noites
Var Estado::SEM_APERTO;
// de fome e de sede: até aqui o corpo não reclama
// Na rua de pijama: a primeira pessoa que vê espalha mais. Depois da última, não há mais quem se espante.
Var Estado::VEXAME;
Var Estado::VEXAME_DE_NOVO;
Var Estado::VEXAMES_POR_DIA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Estado::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	PESOS = Var::dicio({
		{"alegre", Var::dicio({{"palavra", 10}})},
		{"tonto", Var::dicio({{"palavra", 10}, {"pergunta", 1}, {"honra", -1}})},
		{"bebado", Var::dicio({{"palavra", -10}, {"porta", -20}, {"pergunta", 1}, {"honra", -3}, {"fama", -3}, {"folego", 0.7}})},
		{"ressaca", Var::dicio({{"palavra", -5}, {"pergunta", 1}, {"folego", 0.8}})},
		{"doente", Var::dicio({{"palavra", -5}, {"porta", -10}, {"pergunta", 1}, {"fama", -1}})},
		{"pijama", Var::dicio({{"palavra", -15}, {"porta", -15}, {"fama", -3}})},
		{"sujo", Var::dicio({{"palavra", -10}, {"porta", -10}, {"fama", -2}, {"risco", 1.3}})},
		{"desgrenhado", Var::dicio({{"palavra", -5}, {"porta", -5}})},
		{"bem", Var::dicio({{"palavra", 5}, {"folego", 1.15}})}
	});
	PRAZOS = Var::dicio({{"banho", 4}, {"barba", 5}, {"cabelo", 20}});
	NOITE_NO_CHAO = 2;
	SEM_APERTO = 35;
	VEXAME = Var::dicio({{"fama", -3}, {"suspeita", 10}});
	VEXAME_DE_NOVO = Var::dicio({{"fama", -1}, {"suspeita", 6}});
	VEXAMES_POR_DIA = 6;
}

Tex Estado::de_bebida(Flu embriaguez) {
	return (embriaguez > 0.5 ? Var("bebado"_t) : Var((embriaguez > 0.35 ? Var("tonto"_t) : Var((embriaguez > 0.2 ? Var("alegre"_t) : Var(""_t))))));
}

// Tudo o que vale agora. Mais de um estado pode valer junto: bêbado, sujo e de pijama.
Var Estado::quais(Var partida) {
	Var lista = Var::lista({});
	Fixo bebida = de_bebida(partida.at("embriaguez"));
	if (bebida != ""_t) {
		lista.append(bebida);
	}
	for (Var par : cada(Var::lista({Var::lista({"ressaca"_t, partida.at("ressaca")}), Var::lista({"doente"_t, partida.at("doente") != ""_t}), Var::lista({"pijama"_t, partida.at("de_pijama")}), Var::lista({"sujo"_t, passou(partida.at("asseio"), "banho"_t)}), Var::lista({"desgrenhado"_t, passou(partida.at("asseio"), "barba"_t) || passou(partida.at("asseio"), "cabelo"_t)})}))) {
		if (par.at(1)) {
			lista.append(par.at(0));
		}
	}
	// Só quem não tem nada disso, tomou banho hoje e está alimentado se sente bem.
	if (lista.is_empty() && partida.at("asseio").at("banho") == 0 && partida.at("fome") <= SEM_APERTO && partida.at("sede") <= SEM_APERTO) {
		lista.append("bem"_t);
	}
	return lista;
}

Bol Estado::passou(Var asseio, Tex cuidado) {
	return asseio.get(cuidado, 0) >= PRAZOS.at(cuidado);  // ela não tem "barba" na lista
}

// Pontos se somam.
Int Estado::soma(Var estados, Tex campo) {
	Fixo total = 0;
	for (Var estado : cada(estados)) {
		total += Int(PESOS.at(estado).get(campo, 0));
	}
	return total;
}

// Vezes se multiplicam. Sem nenhum estado, dá 1, que não muda nada.
Flu Estado::vezes(Var estados, Tex campo) {
	Fixo total = 1.0;
	for (Var estado : cada(estados)) {
		total *= Flu(PESOS.at(estado).get(campo, 1.0));
	}
	return total;
}

// O que as pessoas comentam primeiro, da coisa que mais chama a atenção para a que menos chama.
Tex Estado::comentario(Var estados) {
	for (Tex estado : cada(Var::lista({"pijama"_t, "bebado"_t, "sujo"_t}))) {
		if (estados.contem(estado)) {
			return estado;
		}
	}
	return ""_t;
}

static const Classe::Registro registro_Estado("estado", {
	{"de_bebida", [](const Args& a) -> Var { return Var(Estado::de_bebida(a[0])); }},
	{"quais", [](const Args& a) -> Var { return Var(Estado::quais(a[0])); }},
	{"passou", [](const Args& a) -> Var { return Var(Estado::passou(a[0], a[1])); }},
	{"soma", [](const Args& a) -> Var { return Var(Estado::soma(a[0], a[1])); }},
	{"vezes", [](const Args& a) -> Var { return Var(Estado::vezes(a[0], a[1])); }},
	{"comentario", [](const Args& a) -> Var { return Var(Estado::comentario(a[0])); }},
}, &Estado::preparar);

}  // namespace doutor
