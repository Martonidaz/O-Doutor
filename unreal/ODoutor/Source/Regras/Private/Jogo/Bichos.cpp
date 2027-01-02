// Escrito por ferramentas/gd_para_cpp.py a partir de regras/bichos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Bichos.h"


namespace doutor {

// O temperamento de cada bicho, a fome e a amizade. Só contas: quem desenha é vila/bicho.gd e vila/cavalo.gd.
// As chances de aceitar carinho e de atacar vêm de regras/habilidades.gd, com o nível de "animais" do médico.

// "arisco" é quanto ele foge da mão, e "bravo" é quanto ele avança: os dois vão de 0 a 100.
// "dano" é quanto dói. "fome" é quanto ela cresce por noite. "custo" são as moedas de uma refeição.
// As outras colunas são quanto cada agrado aproxima: cada espécie gosta de uma coisa.
Var Bichos::JEITO;
// Quem tem nome tem gênio próprio. Baleia e Alazão conhecem Bento desde o primeiro dia.
Var Bichos::GENIO;
// A quantos metros cada um avança. Quem não está aqui só ataca quando é tocado.
Var Bichos::GUARDA;
Var Bichos::AMIGO;
// com esta amizade o cachorro segue o médico e ninguém mais o morde
Var Bichos::FOME_INICIAL;
Var Bichos::COM_FOME;
// daqui para cima ele pede comida
Var Bichos::FRACO;
// daqui para cima ele anda mais devagar
Var Bichos::MAGOA;
// a amizade que se perde em cada noite de barriga vazia
Var Bichos::PRESSA_COM_FOME;
// Os que têm dono ou vivem na rua com a gente. Bater num deles é crime; os outros são do mato.
Var Bichos::MANSOS;
Var Bichos::APANHOU;
// a amizade que se perde com um golpe
// Os bichos do mato e do terreiro: [tipo, cor, onde, até onde ele se afasta].
Var Bichos::NO_MAPA;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Bichos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	JEITO = Var::dicio({
		{"cavalo", Var::dicio({
			{"arisco", 20},
			{"bravo", 8},
			{"dano", 15},
			{"fome", 20},
			{"custo", 1},
			{"carinho", 5},
			{"comida", 8},
			{"escova", 10}
		})},
		{"jumento", Var::dicio({
			{"arisco", 5},
			{"bravo", 5},
			{"dano", 12},
			{"fome", 10},
			{"custo", 0},
			{"carinho", 10},
			{"comida", 6},
			{"escova", 4}
		})},
		{"boi", Var::dicio({
			{"arisco", 15},
			{"bravo", 10},
			{"dano", 20},
			{"fome", 20},
			{"custo", 1},
			{"carinho", 4},
			{"comida", 10},
			{"escova", 6}
		})},
		{"cachorro", Var::dicio({
			{"arisco", 25},
			{"bravo", 30},
			{"dano", 8},
			{"fome", 25},
			{"custo", 1},
			{"carinho", 20},
			{"comida", 15}
		})},
		{"gato", Var::dicio({
			{"arisco", 45},
			{"bravo", 10},
			{"dano", 3},
			{"fome", 10},
			{"custo", 1},
			{"carinho", 10},
			{"comida", 20}
		})},
		{"bode", Var::dicio({
			{"arisco", 20},
			{"bravo", 35},
			{"dano", 10},
			{"fome", 0},
			{"custo", 0},
			{"carinho", 10},
			{"comida", 10}
		})},
		{"ovelha", Var::dicio({
			{"arisco", 40},
			{"bravo", 0},
			{"dano", 0},
			{"fome", 0},
			{"custo", 0},
			{"carinho", 12},
			{"comida", 10}
		})},
		{"porco", Var::dicio({
			{"arisco", 50},
			{"bravo", 15},
			{"dano", 8},
			{"fome", 0},
			{"custo", 0},
			{"carinho", 8},
			{"comida", 15}
		})},
		{"onca", Var::dicio({{"arisco", 100}, {"bravo", 85}, {"dano", 22}})},
		{"cobra", Var::dicio({{"arisco", 100}, {"bravo", 90}, {"dano", 18}})},
		{"caititu", Var::dicio({{"arisco", 100}, {"bravo", 55}, {"dano", 10}})},
		{"pintada", Var::dicio({{"arisco", 100}, {"bravo", 95}, {"dano", 26}})},
		{"jacare", Var::dicio({{"arisco", 100}, {"bravo", 80}, {"dano", 20}})},
		{"teiu", Var::dicio({{"arisco", 100}, {"bravo", 40}, {"dano", 7}})}
	});
	GENIO = Var::dicio({
		{"Baleia", Var::dicio({{"arisco", 0}, {"bravo", 0}})},
		{"Piaba", Var::dicio({{"arisco", 15}, {"bravo", 0}})},
		{"Mimi", Var::dicio({{"arisco", 20}, {"bravo", 0}})},
		{"alazao", Var::dicio({{"arisco", 0}, {"bravo", 0}})},
		{"mansinha", Var::dicio({{"arisco", 0}, {"bravo", 0}})},
		{"corisco", Var::dicio({{"arisco", 60}, {"bravo", 55}})}
	});
	GUARDA = Var::dicio({
		{"onca", 7.0},
		{"cobra", 1.6},
		{"cachorro", 3.0},
		{"bode", 1.8},
		{"caititu", 5.0},
		{"pintada", 8.0},
		{"jacare", 4.0},
		{"teiu", 2.2}
	});
	AMIGO = 20;
	FOME_INICIAL = 20;
	COM_FOME = 50;
	FRACO = 80;
	MAGOA = 15;
	PRESSA_COM_FOME = 0.7;
	MANSOS = Var::lista({"cachorro"_t, "gato"_t, "galinha"_t, "jumento"_t, "cabra"_t, "bode"_t, "ovelha"_t, "porco"_t, "cavalo"_t, "boi"_t});
	APANHOU = 40;
	NO_MAPA = Var::lista({
		Var::lista({"onca"_t, "b98a55"_t, Var::vector3(-46, 0, 327), 9.0}),
		Var::lista({"onca"_t, "a87c4a"_t, Var::vector3(44, 0, 336), 9.0}),
		Var::lista({"cobra"_t, "7a6238"_t, Var::vector3(-22, 0, 98), 2.0}),
		Var::lista({"cobra"_t, "6b5a34"_t, Var::vector3(26, 0, 162), 2.0}),
		Var::lista({"cobra"_t, "7d6a40"_t, Var::vector3(-30, 0, 338), 2.0}),
		Var::lista({"raposa"_t, "a08468"_t, Var::vector3(20, 0, 104), 7.0}),
		Var::lista({"raposa"_t, "8f7660"_t, Var::vector3(-28, 0, 424), 7.0}),
		Var::lista({"tatu"_t, "7a6a58"_t, Var::vector3(32, 0, 150), 5.0}),
		Var::lista({"tatu"_t, "6d5f50"_t, Var::vector3(-27, 0, 236), 5.0}),
		Var::lista({"veado"_t, "a4774c"_t, Var::vector3(-40, 0, 338), 8.0}),
		Var::lista({"veado"_t, "966b43"_t, Var::vector3(36, 0, 330), 8.0}),
		Var::lista({"bode"_t, "e8e0d0"_t, Var::vector3(21, 0, 222), 3.0}),
		Var::lista({"bode"_t, "5a4638"_t, Var::vector3(-17, 0, 118), 4.0}),
		Var::lista({"ovelha"_t, "efe8d8"_t, Var::vector3(20, 0, 208), 3.0}),
		Var::lista({"ovelha"_t, "e2d8c4"_t, Var::vector3(21, 0, 206), 3.0}),
		Var::lista({"pintada"_t, "c8944a"_t, Var::vector3(-44, 0, 206), 8.0}),
		Var::lista({"caititu"_t, "4a423a"_t, Var::vector3(30, 0, 88), 6.0}),
		Var::lista({"caititu"_t, "5a5046"_t, Var::vector3(31, 0, 90), 6.0}),
		Var::lista({"caititu"_t, "4a423a"_t, Var::vector3(-34, 0, 470), 6.0}),
		Var::lista({"teiu"_t, "4a4a3c"_t, Var::vector3(-24, 0, 58), 4.0}),
		Var::lista({"teiu"_t, "56503e"_t, Var::vector3(24, 0, 196), 4.0}),
		Var::lista({"cobra"_t, "7a6238"_t, Var::vector3(24, 0, 60), 2.0}),
		Var::lista({"porco"_t, "3c3430"_t, Var::vector3(-17, 0, 402), 3.0}),
		Var::lista({"porco"_t, "c8a08c"_t, Var::vector3(-15, 0, 404), 3.0})
	});
}

// O gênio dele: o da espécie, e por cima o que é só dele.
Var Bichos::jeito(Tex nome, Tex tipo) {
	return JEITO.get(tipo, Var::dicio({{"arisco", 100}, {"bravo", 0}, {"dano", 0}})).merged(GENIO.get(nome, Var::dicio({})), true);
}

// A ficha guardada na partida. Só passa a existir quando o médico mexe com o bicho.
Var Bichos::ficha(Var partida, Tex nome) {
	if (!partida.at("bichos").has(nome)) {
		partida.at("bichos")[nome] = Var::dicio({{"amizade", 0}, {"fome", FOME_INICIAL}});
	}
	return partida.at("bichos").at(nome);
}

Int Bichos::amizade(Var partida, Tex nome) {
	return partida.at("bichos").get(nome, Var::dicio({{"amizade", 0}})).at("amizade");
}

Int Bichos::fome(Var partida, Tex nome) {
	return partida.at("bichos").get(nome, Var::dicio({{"fome", FOME_INICIAL}})).at("fome");
}

// Quanto a amizade cresce, até 100. Só o primeiro agrado de cada tipo no dia conta.
void Bichos::agradar(Var partida, Tex nome, Tex tipo, Tex como) {
	Fixo dele = ficha(partida, nome);
	if (como == "comida"_t) {
		dele["fome"] = maxi_(0, dele.at("fome") - 60);
	}
	Fixo ja = "%s:%s"_t % Var::lista({como, nome});
	if (!partida.at("feito_hoje").contem(ja)) {
		partida.at("feito_hoje").append(ja);
		dele["amizade"] = mini_(100, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, dele.at("amizade"), Int(jeito(nome, tipo).get(como, 0))}.valor());
	}
	partida.chama("aprender_com_bicho", {nome});
	if (dele.at("amizade") >= AMIGO && Var::lista({"cachorro"_t, "gato"_t}).contem(tipo) && !partida.at("amigos").contem(nome)) {
		partida.at("amigos").append(nome);
	}
}

// Devolve "aceitou", "recusou" ou "atacou". São dois sorteios: primeiro se ele deixa, depois se ele avança.
Tex Bichos::fazer_carinho(Var partida, Tex nome, Tex tipo) {
	Fixo dele = jeito(nome, tipo);
	Fixo gosta = amizade(partida, nome);
	if (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, partida.at("corpo").chama("randf", {}) * 100, partida.chama("chance_de_carinho", {gosta, dele.at("arisco")})}.valor()) {
		agradar(partida, nome, tipo, "carinho"_t);
		return "aceitou"_t;
	}
	return (avanca(partida, nome, tipo) ? Var("atacou"_t) : Var("recusou"_t));
}

Bol Bichos::manso(Tex tipo) {
	return MANSOS.contem(tipo);
}

// O médico bateu nele. O bicho não entende por quê, e a vila também não.
void Bichos::maltratar(Var partida, Tex nome, Bol visto) {
	Fixo dele = ficha(partida, nome);
	dele["amizade"] = maxi_(-100, mini_(dele.at("amizade"), 0) - APANHOU);
	partida.at("amigos").erase(nome);
	partida.chama("cometer", {"maus_tratos"_t, ""_t, visto});
}

Bol Bichos::avanca(Var partida, Tex nome, Tex tipo) {
	return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, partida.at("corpo").chama("randf", {}) * 100, EmOrdem{[&](const Var& o1, const Var& o2) { return partida.chama("chance_de_ataque", {o1, o2}); }, amizade(partida, nome), jeito(nome, tipo).at("bravo")}.valor()}.valor();
}

Bol Bichos::pode_dar_comida(Var partida, Tex nome, Tex tipo) {
	return fome(partida, nome) > 0 && EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, partida.at("dinheiro"), Int(jeito(nome, tipo).get("custo"_t, 0))}.valor();
}

Bol Bichos::dar_comida(Var partida, Tex nome, Tex tipo) {
	if (!pode_dar_comida(partida, nome, tipo)) {
		return false;
	}
	partida["dinheiro"] -= Int(jeito(nome, tipo).at("custo"));
	agradar(partida, nome, tipo, "comida"_t);
	return true;
}

// Uma noite sem comida aumenta a fome. Barriga vazia de todo custa amizade.
// Depois da seca há capim na beira da estrada: o animal pasta sozinho e a fome cresce pela metade.
void Bichos::passar_a_noite(Var partida, Tex nome, Tex tipo) {
	Fixo dele = ficha(partida, nome);
	Int cresce = Int(jeito(nome, tipo).get("fome"_t, 0));
	if (partida.at("ano") >= 1880 && Var::lista({"cavalo"_t, "jumento"_t, "boi"_t}).contem(tipo)) {
		cresce = ceili_(cresce / 2.0);
	}
	dele["fome"] = mini_(100, dele.at("fome") + cresce);
	if (dele.at("fome") >= 100) {
		dele["amizade"] = maxi_(-100, dele.at("amizade") - MAGOA);
	}
}

Flu Bichos::pressa(Var partida, Tex nome) {
	return (fome(partida, nome) >= FRACO ? Var(PRESSA_COM_FOME) : Var(1.0));
}

// A fome e a amizade em palavras, que é como se percebe um bicho.
Tex Bichos::estado_da_fome(Int quanta) {
	if (quanta >= FRACO) {
		return "faminto"_t;
	}
	return (quanta >= COM_FOME ? Var("com_fome"_t) : Var("satisfeito"_t));
}

Tex Bichos::estado_da_amizade(Int quanta) {
	if (quanta < 0) {
		return "magoado"_t;
	}
	if (quanta >= 60) {
		return "seu"_t;
	}
	return (quanta >= AMIGO ? Var("amigo"_t) : Var("estranho"_t));
}

static const Classe::Registro registro_Bichos("bichos", {
	{"jeito", [](const Args& a) -> Var { return Var(Bichos::jeito(a[0], a[1])); }},
	{"ficha", [](const Args& a) -> Var { return Var(Bichos::ficha(a[0], a[1])); }},
	{"amizade", [](const Args& a) -> Var { return Var(Bichos::amizade(a[0], a[1])); }},
	{"fome", [](const Args& a) -> Var { return Var(Bichos::fome(a[0], a[1])); }},
	{"agradar", [](const Args& a) -> Var { return (Bichos::agradar(a[0], a[1], a[2], a[3]), Var()); }},
	{"fazer_carinho", [](const Args& a) -> Var { return Var(Bichos::fazer_carinho(a[0], a[1], a[2])); }},
	{"manso", [](const Args& a) -> Var { return Var(Bichos::manso(a[0])); }},
	{"maltratar", [](const Args& a) -> Var { return (Bichos::maltratar(a[0], a[1], a[2]), Var()); }},
	{"avanca", [](const Args& a) -> Var { return Var(Bichos::avanca(a[0], a[1], a[2])); }},
	{"pode_dar_comida", [](const Args& a) -> Var { return Var(Bichos::pode_dar_comida(a[0], a[1], a[2])); }},
	{"dar_comida", [](const Args& a) -> Var { return Var(Bichos::dar_comida(a[0], a[1], a[2])); }},
	{"passar_a_noite", [](const Args& a) -> Var { return (Bichos::passar_a_noite(a[0], a[1], a[2]), Var()); }},
	{"pressa", [](const Args& a) -> Var { return Var(Bichos::pressa(a[0], a[1])); }},
	{"estado_da_fome", [](const Args& a) -> Var { return Var(Bichos::estado_da_fome(a[0])); }},
	{"estado_da_amizade", [](const Args& a) -> Var { return Var(Bichos::estado_da_amizade(a[0])); }},
}, &Bichos::preparar);

}  // namespace doutor
