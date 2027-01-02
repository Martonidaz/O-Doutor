// Escrito por ferramentas/gd_para_cpp.py a partir de regras/dupla.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Dupla.h"

#include "Jogo/Namoro.h"

namespace doutor {

// Os dois protagonistas: ele e ela, irmãos, que chegaram juntos com a mala do doutor Anselmo.
// O jogador escolhe com quem começa e troca quando quer. O dinheiro, a fama e a história são dos dois.
// O corpo é de cada um: a fome, a doença, o banho e a roupa. O coração também.

Var Dupla::ELE;
Var Dupla::ELA;
Var Dupla::NOMES;
// estes dois têm voz gravada
Var Dupla::LETRAS_DO_NOME;
// O que cada um leva no próprio corpo. São nomes de variáveis da Partida.
Var Dupla::DO_CORPO;
// Uma letra que não se vê. Dentro de um nome, ela diz: este é o outro, não troque pelo nome de quem joga.
Var Dupla::MARCA;
Var Dupla::DESCANSO;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Dupla::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ELE = 0;
	ELA = 1;
	NOMES = Var::lista({"Bento"_t, "Teresa"_t});
	LETRAS_DO_NOME = 16;
	DO_CORPO = Var::lista({
		"vida"_t,
		"fome"_t,
		"sede"_t,
		"folego"_t,
		"embriaguez"_t,
		"ressaca"_t,
		"doente"_t,
		"cama"_t,
		"asseio"_t,
		"de_pijama"_t,
		"aparencia"_t,
		"chapeu_tirado"_t,
		"arma"_t,
		"coracao"_t
	});
	MARCA = "\u200b"_t;
	DESCANSO = 60;
}

// quanto de vida volta por noite para quem ficou em casa
// Um dicionário só, que vai inteiro para o arquivo da partida.
Var Dupla::nova(Var quem, Var nomes) {
	return Var::dicio({{"agora", quem}, {"nomes", nomes.duplicate()}, {"outro", corpo_novo(1 - quem, false)}});
}

// Quem começa a história veste o paletó do doutor. Quem fica veste a própria camisa.
Var Dupla::corpo_novo(Int quem, Bol de_paleto) {
	Fixo roupa = Var::dicio({{"roupa", "camisa"_t}, {"chapeu", "sem_chapeu"_t}, {"barba", "limpo"_t}, {"pescoco", "sem_pescoco"_t}, {"lembranca", "sem_lembranca"_t}, {"cabelo", (quem == ELA ? Var("comprido"_t) : Var("curto"_t))}});
	if (de_paleto) {
		roupa.merge(Var::dicio({{"roupa", "anselmo"_t}, {"chapeu", "preto"_t}}), true);
	}
	return Var::dicio({{"vida", 100}, {"fome", 20}, {"sede", 20}, {"folego", 1.0}, {"embriaguez", 0.0}, {"ressaca", false}, {"doente", ""_t}, {"cama", 0}, {"asseio", asseio_novo(quem)}, {"de_pijama", false}, {"aparencia", roupa}, {"chapeu_tirado", "preto"_t}, {"arma", ""_t}, {"coracao", Namoro::novo_()}});
}

// Ela não faz a barba: o cuidado nem existe na lista dela.
Var Dupla::asseio_novo(Int quem) {
	return (quem == ELA ? Var(Var::dicio({{"banho", 1}, {"cabelo", 1}})) : Var(Var::dicio({{"banho", 1}, {"barba", 1}, {"cabelo", 1}})));
}

// --- Os nomes ----------------------------------------------------------------
// Tira quebras de linha e chaves, que os textos do jogo usam, e corta o que passa da conta. Vazio é o nome de sempre.
Tex Dupla::limpar_nome(Tex nome, Int quem) {
	Fixo limpo = ""_t;
	for (Var letra : cada(nome)) {
		if (letra.unicode_at(0) >= 32 && letra.unicode_at(0) != 127 && !Var::lista({"{"_t, "}"_t, "|"_t, MARCA}).contem(letra)) {
			limpo += letra;
		}
	}
	limpo = limpo.strip_edges().left(LETRAS_DO_NOME).strip_edges();
	return (limpo != ""_t ? Var(limpo) : Var(NOMES.at(quem)));
}

Tex Dupla::nome_de(Int quem, Var dupla) {
	return dupla.at("nomes").at(quem);
}

// O nome de quem não está na mão do jogador, pronto para entrar num texto.
Tex Dupla::nome_do_outro(Var dupla) {
	return proteger(dupla.at("nomes").at(1 - dupla.at("agora")), dupla.at("nomes").at(dupla.at("agora")));
}

// Quem joga com Teresa lê "Teresa" onde está escrito "Bento". O irmão dela, que é Bento mesmo, precisa da marca.
Tex Dupla::proteger(Tex nome, Tex de_quem_joga) {
	if (de_quem_joga == NOMES.at(ELE)) {
		return nome;
	}
	return nome.replace(NOMES.at(ELE), NOMES.at(ELE).at(0) + MARCA + NOMES.at(ELE).substr(1));
}

// --- A troca -----------------------------------------------------------------
// Guarda o corpo de quem estava jogando e põe na partida o corpo do outro.
void Dupla::trocar(Var partida) {
	Fixo sai = corpo_de_agora(partida);
	Var entra = partida.at("dupla").at("outro");
	for (Var campo : cada(DO_CORPO)) {
		partida.chama("set", {campo, entra.at(campo)});
	}
	if (partida.at("arma") != ""_t && !partida.chama("armas", {}).contem(partida.at("arma"))) {
		partida["arma"] = ""_t;  // a arma era dos dois, e já não está mais com eles
	}
	partida.at("dupla")["outro"] = sai;
	partida.at("dupla")["agora"] = 1 - partida.at("dupla").at("agora");
}

Var Dupla::corpo_de_agora(Var partida) {
	Fixo corpo = Var::dicio({});
	for (Var campo : cada(DO_CORPO)) {
		corpo[campo] = partida.get(campo);
	}
	return corpo;
}

// Uma noite de quem ficou em casa: come, dorme, toma banho e sara um pouco.
void Dupla::descansar(Var dupla) {
	Var corpo = dupla.at("outro");
	corpo["vida"] = mini_(100, corpo.at("vida") + DESCANSO);
	corpo.merge(Var::dicio({{"fome", 20}, {"sede", 20}, {"folego", 1.0}, {"embriaguez", 0.0}, {"ressaca", false}, {"de_pijama", false}}), true);
	corpo["asseio"] = asseio_novo(1 - dupla.at("agora")).merged(Var::dicio({{"cabelo", corpo.at("asseio").get("cabelo"_t, 0) + 1}}), true);
	if (corpo.at("asseio").at("cabelo") > 15) {
		corpo.at("asseio")["cabelo"] = 0;  // corta sozinho antes de alguém reparar
	}
	if (corpo.at("coracao").at("com") != ""_t) {  // o namoro de quem ficou em casa não esfria, e o casamento espera por ele
		corpo.at("coracao")["dia"] += 1;
		corpo.at("coracao")["gesto"] += 1;
	}
	if (corpo.at("doente") != ""_t) {
		corpo["cama"] -= 1;
		if (corpo.at("cama") <= 0) {
			corpo["doente"] = ""_t;
			corpo["cama"] = 0;
		}
	}
}

// Uma partida de antes dos dois, ou com um pedaço faltando, ganha o que falta.
Var Dupla::conferir(Var lida) {
	Int quem = (str_(lida.get("agora"_t, ELE)) == str_(ELA) ? Var(ELA) : Var(ELE));
	Fixo pronta = nova(quem);
	Var nomes = lida.get("nomes"_t, Var::lista({}));
	if (nomes.e_do_tipo("Array") && nomes.size() == 2) {
		for (Var i : cada(2)) {
			pronta.at("nomes")[i] = limpar_nome(str_(nomes.at(i)), i);
		}
	}
	Var outro = lida.get("outro"_t, Var::dicio({}));
	if (outro.e_do_tipo("Dictionary")) {
		for (Var campo : cada(DO_CORPO)) {
			if (typeof_(outro.get(campo)) == typeof_(pronta.at("outro").at(campo))) {
				if (outro.at(campo).e_do_tipo("Dictionary")) {
					pronta.at("outro").at(campo).merge(outro.at(campo), true);
				} else {
					pronta.at("outro")[campo] = outro.at(campo);
				}
			}
		}
	}
	return pronta;
}

static const Classe::Registro registro_Dupla("dupla", {
	{"nova", [](const Args& a) -> Var { return a.size() <= 0 ? Var(Dupla::nova()) : a.size() <= 1 ? Var(Dupla::nova(a[0])) : Var(Dupla::nova(a[0], a[1])); }},
	{"corpo_novo", [](const Args& a) -> Var { return Var(Dupla::corpo_novo(a[0], a[1])); }},
	{"asseio_novo", [](const Args& a) -> Var { return Var(Dupla::asseio_novo(a[0])); }},
	{"limpar_nome", [](const Args& a) -> Var { return Var(Dupla::limpar_nome(a[0], a[1])); }},
	{"nome_de", [](const Args& a) -> Var { return Var(Dupla::nome_de(a[0], a[1])); }},
	{"nome_do_outro", [](const Args& a) -> Var { return Var(Dupla::nome_do_outro(a[0])); }},
	{"proteger", [](const Args& a) -> Var { return Var(Dupla::proteger(a[0], a[1])); }},
	{"trocar", [](const Args& a) -> Var { return (Dupla::trocar(a[0]), Var()); }},
	{"corpo_de_agora", [](const Args& a) -> Var { return Var(Dupla::corpo_de_agora(a[0])); }},
	{"descansar", [](const Args& a) -> Var { return (Dupla::descansar(a[0]), Var()); }},
	{"conferir", [](const Args& a) -> Var { return Var(Dupla::conferir(a[0])); }},
}, &Dupla::preparar);

}  // namespace doutor
