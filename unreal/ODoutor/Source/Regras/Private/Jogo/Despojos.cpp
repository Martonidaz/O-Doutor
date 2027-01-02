// Escrito por ferramentas/gd_para_cpp.py a partir de regras/despojos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Despojos.h"


namespace doutor {

// O que fica de cada bicho: couro, pele, escama, dente, carne e sebo. Tudo vai para a despensa.
// O preço de cada coisa e o que se faz com ela estão em regras/oficio.gd, e os nomes, em textos/propriedade.json.
// 
// Para um bicho novo: uma linha em DEIXA, com a chave igual ao "tipo" dele em vila/bicho.gd ou ao nome em regras/caca.gd.

Var Despojos::DEIXA;
// Os que brigam, de regras/feras.gd.
// Os que só fogem.
// A caça miúda, de regras/caca.gd.
// Quantos golpes de dano 1 aguenta quem não briga. A garrucha tira 4: um tiro certo derruba qualquer um destes.
Var Despojos::FOLEGO;
// O bicho grande deixa mais, e o mirrado deixa menos. Cada número soma ao de DEIXA. O couro é um só: bicho nenhum tem dois.
Var Despojos::PORTE;
// Cangati e jundiá são de couro liso. Agulha e cavala têm escama miúda demais para servir.
Var Despojos::COM_ESCAMA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Despojos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	DEIXA = Var::dicio({
		{"cobra", Var::dicio({{"couro_de_cobra", 1}})},
		{"teiu", Var::dicio({{"couro_de_teiu", 1}, {"sebo", 1}, {"caca", 1}})},
		{"caititu", Var::dicio({{"couro_de_caititu", 1}, {"caca", 2}})},
		{"jacare", Var::dicio({{"couro_de_jacare", 1}, {"caca", 2}})},
		{"onca", Var::dicio({{"pele_de_onca", 1}, {"dente", 1}})},
		{"pintada", Var::dicio({{"pele_de_pintada", 1}, {"dente", 1}})},
		{"veado", Var::dicio({{"couro_de_veado", 1}, {"caca", 3}})},
		{"raposa", Var::dicio({{"pele_de_raposa", 1}})},
		{"tatu", Var::dicio({{"casco_de_tatu", 1}, {"caca", 1}})},
		{"prea", Var::dicio({{"caca", 1}, {"couro_miudo", 1}})},
		{"moco", Var::dicio({{"caca", 2}, {"couro_miudo", 1}})},
		{"cutia", Var::dicio({{"caca", 2}, {"couro_miudo", 1}, {"sebo", 1}})}
	});
	FOLEGO = Var::dicio({{"veado", 4}, {"raposa", 2}, {"tatu", 2}});
	PORTE = Var::dicio({
		{"grande", Var::dicio({
			{"cobra", Var::dicio({{"sebo", 1}})},
			{"teiu", Var::dicio({{"sebo", 1}, {"caca", 1}})},
			{"caititu", Var::dicio({{"caca", 2}})},
			{"jacare", Var::dicio({{"caca", 2}, {"sebo", 1}})},
			{"onca", Var::dicio({{"dente", 1}, {"sebo", 1}})},
			{"pintada", Var::dicio({{"dente", 2}, {"sebo", 1}})},
			{"veado", Var::dicio({{"caca", 2}})},
			{"raposa", Var::dicio({{"sebo", 1}})},
			{"tatu", Var::dicio({{"caca", 1}})}
		})},
		{"mirrado", Var::dicio({
			{"teiu", Var::dicio({{"sebo", -1}})},
			{"caititu", Var::dicio({{"caca", -1}})},
			{"jacare", Var::dicio({{"caca", -1}})},
			{"onca", Var::dicio({{"dente", -1}})},
			{"veado", Var::dicio({{"caca", -1}})},
			{"tatu", Var::dicio({{"caca", -1}})}
		})}
	});
	COM_ESCAMA = Var::lista({"piaba"_t, "piau"_t, "traira"_t, "curimata"_t, "cioba"_t, "garoupa"_t});
}

// O que sai deste bicho, já com o porte. O que dá zero não entra na lista.
Var Despojos::de(Tex bicho, Tex porte) {
	Var muda = PORTE.get(porte, Var::dicio({})).get(bicho, Var::dicio({}));
	Fixo lista = Var::dicio({});
	for (Tex coisa : cada(DEIXA.at(bicho).keys() + muda.keys())) {
		Int quantos = Int(DEIXA.at(bicho).get(coisa, 0)) + Int(muda.get(coisa, 0));
		if (quantos > 0) {
			lista[coisa] = quantos;
		}
	}
	return lista;
}

void Despojos::levar(Tex bicho, Var partida, Tex porte) {
	Fixo lista = de(bicho, porte);
	for (Tex coisa : cada(lista)) {
		partida.at("Oficio").chama("por", {coisa, lista.at(coisa), partida});
	}
}

// Um punhado de escamas para cada posta do peixe.
Int Despojos::escamas(Tex peixe, Int postas) {
	return (COM_ESCAMA.contem(peixe) ? Var(postas) : Var(0));
}

static const Classe::Registro registro_Despojos("despojos", {
	{"de", [](const Args& a) -> Var { return a.size() <= 1 ? Var(Despojos::de(a[0])) : Var(Despojos::de(a[0], a[1])); }},
	{"levar", [](const Args& a) -> Var { return a.size() <= 2 ? (Despojos::levar(a[0], a[1]), Var()) : (Despojos::levar(a[0], a[1], a[2]), Var()); }},
	{"escamas", [](const Args& a) -> Var { return Var(Despojos::escamas(a[0], a[1])); }},
}, &Despojos::preparar);

}  // namespace doutor
