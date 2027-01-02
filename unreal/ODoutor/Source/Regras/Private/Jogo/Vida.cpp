// Escrito por ferramentas/gd_para_cpp.py a partir de regras/vida.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Vida.h"

#include "Jogo/Missoes.h"
#include "Jogo/Sentimentos.h"

namespace doutor {

// A vida dos moradores: o que o tempo faz com cada um enquanto o médico dorme.
// Só regras e números, para dar para testar sem abrir o jogo. Tudo fica guardado em Partida.povo.
// Quem é quem está em textos/vida.json. O que se vê na rua está em vila/vida.gd.
// 
// Cada noite dormida vale uma quinzena de vida: com um dia por noite, ninguém veria uma gravidez até o fim.
// A idade segue a folhinha: quando a história pula anos, todo mundo envelhece junto.

Var Vida::ARQUIVO;
Var Vida::DIAS_POR_QUINZENA;
Var Vida::QUINZENAS_POR_ANO;
// --- Corpo
Var Vida::GRAVIDEZ;
// quinzenas: nove meses
Var Vida::CHANCE_DE_GRAVIDEZ;
// por quinzena, para quem é casada e tem idade
Var Vida::IDADE_FERTIL;
Var Vida::VOLTA_DO_PESO;
// quanto o corpo anda, por quinzena, na direção do peso que a vida pede
Var Vida::BALANCO_DO_PESO;
// o tanto que muda por acaso
Var Vida::NOTA_SE_PESO;
// daqui em diante a vila repara
// --- Morte: a lei de Gompertz. O risco dobra a cada nove anos, mais ou menos.
Var Vida::RISCO_AOS_30;
// por ano
Var Vida::SUBIDA_DO_RISCO;
// --- Laços, de -100 a 100
Var Vida::PUXA;
// quanto o laço anda, por quinzena, na direção da afinidade de opinião
Var Vida::ACASO_DO_LACO;
Var Vida::TETO_DO_LACO;
// dois que pensam igual em tudo chegam aqui
Var Vida::BRIGADOS;
Var Vida::PAZ;
// uma rixa só acaba, e só pode virar notícia de novo, depois de voltar até aqui
Var Vida::CHANCE_DE_BRIGA;
// por dia, se há quem não se suporte
Var Vida::APAIXONADOS;
Var Vida::CHANCE_DE_NAMORO;
// por par e por quinzena
Var Vida::NOIVADO;
// noites entre a notícia do namoro e o casamento
Var Vida::LUTO;
// quinzenas
// --- Quem vai e quem vem
Var Vida::CHANCE_DE_PARTIR;
// por quinzena, na vila inteira
Var Vida::CASAS_DEMAIS;
// com tantas casas vazias sobra trabalho e roçado, e ninguém mais quer ir
Var Vida::PROMESSA_DE_FICAR;
// quinzenas que o morador convencido espera antes de pensar nisso outra vez
Var Vida::DESCANSO_DA_CASA;
// quinzenas vazia antes de aparecer alguém
Var Vida::CHANCE_DE_CHEGAR;
Var Vida::NOTICIAS_POR_MANHA;
Var Vida::PAGINAS;
// quantas novidades o livro guarda
// A medicina leva estes para a capital em vez de enterrar, e a história precisa deles.
Var Vida::NAO_SAEM;
Var Vida::tudo;
// O que não muda numa pessoa: nascimento, ofício, opiniões e a dor de cada um.
// --- Começar -----------------------------------------------------------------
// Quem pensa ao contrário já não se dava antes de o doutor chegar: isso não é notícia.
// Uma partida de antes deste sistema começa a contar daqui.
// --- Perguntas ---------------------------------------------------------------
// Está viva e mora aqui? Pergunta também à medicina, que tem a lista dela de quem morreu, e à história.
// O laço entre dois é um número só, então a chave é a mesma nos dois sentidos.
// As opiniões de cada um são uma flecha com três medidas: igreja, coronel e ciência.
// O cosseno do ângulo entre duas flechas vale 1 se apontam para o mesmo lado e -1 se apontam ao contrário.
// quem não tem opinião não concorda nem discorda
// De quem o jogo ainda precisa agora: caso pendente, notícia de hoje, vez na fila, favor, inimigo ou devoto do doutor.
Var Vida::pacientes;
// O número da ficha de cada paciente em textos/consulta.json, ou -1 para quem nunca adoece no consultório.
// As fichas de quem ainda mora aqui. É com elas que se embaralha a fila do consultório.
// Pedidos que só fazem sentido enquanto a pessoa é solteira.
Var Vida::SO_SOLTEIROS;
// O favor ainda vale? Precisa haver quem pede e quem recebe.
// Os da história não morrem de velhos nem vão embora.
// quem namora o doutor não noiva com outro, não parte e não morre de velho
// Quem namora ou casou com um dos dois irmãos: as contas são de regras/namoro.gd.
// O que a pessoa responde quando perguntam o que dói: o que ela vive agora vale mais que a dor antiga.
// Como o paciente chega ao consultório. Filó não pode querer casar no sábado depois de casada.
// --- A conversa de dois moradores --------------------------------------------
// O assunto em que os dois têm opinião mais forte. Devolve as falas na ordem, começando por "a".
// --- As contas do tempo ------------------------------------------------------
// O risco de morrer num ano, aos tantos anos. exp cresce sempre na mesma proporção.
// Escapar do ano é escapar das 24 quinzenas dele, uma atrás da outra. Por isso a raiz, e não a divisão.
// O peso que a vida pede: 0 é o do começo do jogo, 0,1 é um décimo a mais de largura.
// na seca falta comida
// Cada corpo é um: a mesma pessoa tende sempre para o mesmo lado.
// --- A noite -----------------------------------------------------------------
// As mais importantes primeiro, e só duas: o resto está no livro da vila.
// O que ficou de ontem se resolve sozinho, com ou sem o doutor.
// o doutor pode ter lhe dado o que esperar
// Quem morreu esta noite nas mãos do doutor ainda vai ser velado hoje.
// "visivel" é a última quinzena: só ela põe gente na rua esperando o doutor. As outras acontecem longe dos olhos.
// Um passo na direção do peso pedido e um tropeço ao acaso.
// nascem 105 meninos para cada 100 meninas
// --- Entre eles --------------------------------------------------------------
// Cada laço anda um pedaço do caminho até a afinidade de ideias e balança um pouco por acaso.
// São muitos pares, então só os que já saíram do lugar ficam guardados.
// tantos encontros por quinzena quantos são os moradores
// Dois limites em vez de um: com um só, um laço que treme em volta dele viraria notícia toda noite.
// Dois que não se suportam acabam se encontrando. Na rua, uma briga por dia basta.
// Quem não tem boneco próprio na rua: só para estes a vila arma encontros.
// Fizeram as pazes, de verdade ou por enquanto.
// o doutor ainda está com o vestido debaixo do braço
// um namoro de cada vez, para a vila dar conta dos comentários
// O bilhete que o doutor levou de Juca a Rita vale mais que a sorte.
// Quem não é da história muda para a casa do outro. Se os dois são livres, ela muda para a dele.
// o fim da história pergunta
// o noivo é de fora da vila, e não tem ficha
// --- Ir embora e chegar ------------------------------------------------------
// O número da casa de quem tem casa própria, ou -1 para quem mora com alguém.
Var Vida::primeiras;
// casal vai junto
// Quem mora na casa de quem saiu passa a ser o dono dela.
// Os amigos também ficam de luto, por menos tempo.
// A primeira casa a ficar vazia é a da família da rua de trás: a vila nova começa cedo para todos.
// Convencido pelo doutor, desfaz a trouxa.
// Numa casa queimada ou em obra ninguém se muda: quem cuida disso é a Partida.
// --- O livro da vila ---------------------------------------------------------
Var Vida::antigos_nomes;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Vida::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ARQUIVO = "res://textos/vida.json"_t;
	DIAS_POR_QUINZENA = 15;
	QUINZENAS_POR_ANO = 24.0;
	GRAVIDEZ = 18;
	CHANCE_DE_GRAVIDEZ = 0.05;
	IDADE_FERTIL = Var::vector2i(18, 39);
	VOLTA_DO_PESO = 0.08;
	BALANCO_DO_PESO = 0.012;
	NOTA_SE_PESO = 0.12;
	RISCO_AOS_30 = 0.004;
	SUBIDA_DO_RISCO = 0.075;
	PUXA = 0.10;
	ACASO_DO_LACO = 5.0;
	TETO_DO_LACO = 60.0;
	BRIGADOS = -35;
	PAZ = 0;
	CHANCE_DE_BRIGA = 0.2;
	APAIXONADOS = 40;
	CHANCE_DE_NAMORO = 0.035;
	NOIVADO = 4;
	LUTO = 6;
	CHANCE_DE_PARTIR = Var::dicio({{"seca", 0.07}, {"verde", 0.03}});
	CASAS_DEMAIS = 4;
	PROMESSA_DE_FICAR = 40;
	DESCANSO_DA_CASA = 2;
	CHANCE_DE_CHEGAR = 0.6;
	NOTICIAS_POR_MANHA = 2;
	PAGINAS = 40;
	NAO_SAEM = Var::lista({"Tonho"_t, "Luzia"_t, "Januario"_t, "Tiao"_t, "Filo"_t, "Iria"_t, "Venancio"_t, "Belmira"_t, "Osorio"_t});
	tudo = Var::dicio({});
	pacientes = Var::lista({});
	SO_SOLTEIROS = Var::dicio({
		{"vestido_da_filo", Var::lista({"Filo"_t})},
		{"bilhete_do_juca", Var::lista({"Juca"_t, "Rita"_t})},
		{"carta_de_amor", Var::lista({"Bastiao"_t, "Rita"_t})}
	});
	primeiras = Var::dicio({});
	antigos_nomes = Var::dicio({});
}

Var Vida::ler() {
	if (tudo.is_empty()) {
		tudo = JSON::parse_string(FileAccess::get_file_as_string(ARQUIVO));
	}
	return tudo;
}

Var Vida::ficha(Tex id) {
	if (ler().at("vindos").has(id)) {
		return tudo.at("vindos").at(id).at("vida");
	}
	return tudo.at("gente").get(id, Var::dicio({}));
}

Var Vida::costume(Tex id, Var lista) {
	return lista.at(Sentimentos::costume(id, lista.size()));
}

Var Vida::nova(Var p) {
	Fixo povo = Var::dicio({{"ate", p.at("data")}, {"gente", Var::dicio({})}, {"lacos", Var::dicio({})}, {"foram", Var::dicio({})}, {"vagas", Var::dicio({})}, {"novidades", Var::lista({})}, {"cenas", Var::lista({})}, {"noivos", Var::lista({Var::dicio({{"quem", "Filo"_t}, {"com", ""_t}, {"falta", 5}})})}, {"quinzenas", 0}, {"rixas", Var::lista({})}});
	Var moradores_ = ler().at("gente");
	for (Tex id : cada(moradores_)) {
		povo.at("gente")[id] = pessoa(moradores_.at(id));
	}
	for (Tex a : cada(moradores_)) {
		for (Tex b : cada(moradores_)) {
			if (a < b && afinidade_de_ideias(a, b) <= BRIGADOS) {
				povo.at("rixas").append(chave(a, b));
			}
		}
	}
	return povo;
}

Var Vida::pessoa(Var quem) {
	return Var::dicio({{"estado", quem.at("estado")}, {"com", ""_t}, {"peso", 0.0}, {"avisado", 0.0}, {"gravida", 0}, {"filhos", Var::lista({})}, {"luto", 0}, {"fica", 0}, {"mora", ""_t}});
}

Var Vida::garantir(Var p) {
	if (p.at("povo").is_empty()) {
		p["povo"] = nova(p);
	}
	return p.at("povo");
}

Bol Vida::mora(Var p, Tex id) {
	if (p.at("povo").get("foram"_t, Var::dicio({})).has(id) || (p.contem("obitos"_t) && p.get("obitos"_t).contem(id)) || p.at("marcas").contem(id.to_lower() + "_morreu"_t)) {
		return false;
	}
	return !ler().at("vindos").has(id) || p.at("povo").get("gente"_t, Var::dicio({})).has(id);
}

Var Vida::moradores(Var p) {
	return p.at("povo").at("gente").keys().filter(funcao([=](Tex id) -> Var { return mora(p, id); }));
}

Int Vida::idade(Var p, Tex id) {
	return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, p.at("ano"), Int(ficha(id).at("nasceu"))}.valor();
}

Tex Vida::chave(Tex a, Tex b) {
	return (a < b ? Var(a + "|"_t + b) : Var(b + "|"_t + a));
}

Int Vida::laco(Var p, Tex a, Tex b) {
	return roundi_(EmOrdem{[&](const Var& o1, const Var& o2) { return p.at("povo").at("lacos").get(o1, o2); }, chave(a, b), afinidade_de_ideias(a, b)}.valor());
}

void Vida::mudar_laco(Var p, Tex a, Tex b, Flu quanto) {
	p.at("povo").at("lacos")[chave(a, b)] = clampf_(EmOrdem{[&](const Var& o1, const Var& o2) { return p.at("povo").at("lacos").get(o1, o2); }, chave(a, b), afinidade_de_ideias(a, b)}.valor() + quanto, -100.0, 100.0);
}

Flu Vida::afinidade_de_ideias(Tex a, Tex b) {
	Var va = ficha(a).at("opina");
	Var vb = ficha(b).at("opina");
	Fixo u = Var::vector3(va.at(0), va.at(1), va.at(2));
	Fixo v = Var::vector3(vb.at(0), vb.at(1), vb.at(2));
	if (u.is_zero_approx() || v.is_zero_approx()) {
		return 0.0;
	}
	return TETO_DO_LACO * u.dot(v) / (u.length() * v.length());
}

Bol Vida::ocupado(Var p, Tex id) {
	if ((p.at("favor") != ""_t && !ler().at("vindos").has(id)) || p.at("inimigos").contem(id) || p.at("fieis").contem(id) || p.at("juras").has(id)) {
		return true;
	}
	if (Missoes::precisam_de(p, id)) {
		return true;
	}
	if (EmOrdem{[&](const Var& o1, const Var& o2) { return o2.contem(o1); }, posicao_na_fila(id), p.at("fila").slice(0, p.at("vagas"))}.valor()) {
		return true;
	}
	return (p.at("pendentes") + p.at("noticias")).any(funcao([=](Var caso) -> Var { return caso.at("paciente") == id; }));
}

Int Vida::posicao_na_fila(Tex id) {
	if (pacientes.is_empty()) {
		pacientes = JSON::parse_string(FileAccess::get_file_as_string("res://textos/consulta.json"_t)).at("pacientes").map(funcao([=](Var ficha_) -> Var { return ficha_.at("id"); }));
	}
	return pacientes.find(id);
}

Var Vida::fichas_da_vila(Var p) {
	posicao_na_fila(""_t);
	return range_(pacientes.size()).filter(funcao([=](Int i) -> Var { return mora(p, pacientes.at(i)); }));
}

Bol Vida::favor_vale(Var p, Var favor) {
	if (!mora(p, favor.at("quem")) || (favor.at("leva_a") != Var() && !mora(p, favor.at("leva_a")))) {
		return false;
	}
	return sao_solteiros(p, favor.at("id"));
}

Bol Vida::sao_solteiros(Var p, Tex pedido) {
	return SO_SOLTEIROS.get(pedido, Var::lista({})).all(funcao([=](Tex id) -> Var { return p.at("povo").is_empty() || p.at("povo").at("gente").at(id).at("estado") == "solteiro"_t; }));
}

Bol Vida::livre(Var p, Tex id) {
	return !ficha(id).get("fica"_t, false) && !NAO_SAEM.contem(id) && !ficha(id).has("parte"_t) && !ocupado(p, id);
}

Bol Vida::em_cena(Var p, Tex id) {
	if (e_do_doutor(p, id)) {
		return true;
	}
	return p.at("povo").at("cenas").any(funcao([=](Var cena) -> Var { return cena.at("quem") == id || cena.get("com"_t, ""_t) == id; })) || p.at("povo").at("noivos").any(funcao([=](Var par) -> Var { return par.at("quem") == id || par.at("com") == id; }));
}

Bol Vida::e_do_doutor(Var p, Tex id) {
	return (p.contem("coracao"_t) && p.get("coracao"_t).at("com") == id) || (p.contem("dupla"_t) && p.get("dupla"_t).at("outro").at("coracao").at("com") == id);
}

Tex Vida::dor(Var p, Tex id) {
	Var dela = p.at("povo").at("gente").at(id);
	Var estados = ler().at("estados");
	if (p.at("povo").at("cenas").any(funcao([=](Var cena) -> Var { return cena.at("tipo") == "partida"_t && cena.at("quem") == id; }))) {
		return costume(id, estados.at("partida"));
	}
	if (dela.at("luto") > 0) {
		return costume(id, estados.at("luto"));
	}
	if (dela.at("gravida") > 0) {
		return costume(id, estados.at("gravida"));
	}
	if (dela.at("estado") == "casado"_t && (dela.at("com") != ""_t || id == "Filo"_t)) {
		return costume(id, estados.at("casado"));
	}
	if (p.at("povo").at("lacos").keys().any(funcao([=](Tex par) -> Var { return par.split("|"_t).contem(id) && p.at("povo").at("lacos").at(par) <= BRIGADOS; }))) {
		return costume(id, estados.at("brigado"));
	}
	return ficha(id).at("dor");
}

Tex Vida::chegada(Var p, Var paciente) {
	if (paciente.has("chegada_casada"_t) && p.at("povo").at("gente").at(paciente.at("id")).at("estado") == "casado"_t) {
		return paciente.at("chegada_casada");
	}
	return paciente.at("chegada");
}

Var Vida::conversa(Tex a, Tex b) {
	for (Var dupla : cada(ler().at("duplas"))) {
		if (dupla.at("quem") == Var::lista({a, b})) {
			return dupla.at("falas");
		}
	}
	Var temas = ler().at("opinioes").keys();
	Fixo forca = funcao([=](Int i) -> Var { return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, absf_(ficha(a).at("opina").at(i)) * 2, absf_(ficha(b).at("opina").at(i))}.valor(); });
	Fixo melhor = 0;
	for (Var i : cada(temas.size())) {
		if (ficha(a).at("opina").at(i) != 0 && (ficha(a).at("opina").at(melhor) == 0 || EmOrdem{[&](const Var& o1, const Var& o2) { return o1 > o2; }, forca.call(i), forca.call(melhor)}.valor())) {
			melhor = i;
		}
	}
	Flu de_a = ficha(a).at("opina").at(melhor);
	Flu de_b = ficha(b).at("opina").at(melhor);
	if (de_a == 0) {
		return Var::lista({});
	}
	Fixo combina = Var(de_a * de_b) >= 0;
	Var replicas = ler().at("replicas");
	Fixo falas = Var::lista({opiniao(a, temas.at(melhor), de_a), costume(b, (combina ? Var(replicas.at("concorda")) : Var(replicas.at("discorda"))))});
	if (de_b != 0) {
		falas = Var::lista({falas.at(0), opiniao(b, temas.at(melhor), de_b), costume(a, (combina ? Var(replicas.at("concorda")) : Var(replicas.at("discorda"))))});
	}
	falas.append(costume((Var(falas.size() % 2) == 0 ? Var(a) : Var(b)), (combina ? Var(replicas.at("fecha_bem")) : Var(replicas.at("fecha_mal")))));
	return falas;
}

Tex Vida::opiniao(Tex id, Tex tema, Flu quanto) {
	return costume(id, ler().at("opinioes").at(tema).at((quanto > 0 ? Var("a"_t) : Var("contra"_t))));
}

Flu Vida::risco_por_ano(Int anos) {
	return minf_(RISCO_AOS_30 * exp_(SUBIDA_DO_RISCO * (anos - 30)), 0.9);
}

Flu Vida::risco_por_quinzena(Int anos) {
	return 1.0 - pow_(1.0 - risco_por_ano(anos), 1.0 / QUINZENAS_POR_ANO);
}

Flu Vida::peso_pedido(Var p, Tex id) {
	Var dela = p.at("povo").at("gente").at(id);
	Fixo pede = (p.at("ano") < 1880 ? Var(-0.12) : Var(0.08));
	pede += (dela.at("estado") == "casado"_t ? Var(0.08) : Var(0.0));
	pede -= (dela.at("luto") > 0 ? Var(0.12) : Var(0.0));
	return pede + 0.05 * (Sentimentos::costume(id, 7) - 3);
}

void Vida::amanhecer(Var p) {
	Fixo povo = garantir(p);
	Fixo quinzenas = maxi_(1, floori_((p.at("data") - Int(povo.at("ate"))) / Flu(DIAS_POR_QUINZENA)));
	povo["ate"] = p.at("data");
	Int contadas = povo.at("novidades").size();
	fechar_cenas(p);
	for (Var i : cada(quinzenas)) {
		passar_quinzena(p, i == (quinzenas - 1));
	}
	avisar(p, povo.at("novidades").slice(mini_(contadas, povo.at("novidades").size())));
	if (povo.at("novidades").size() > PAGINAS) {
		povo["novidades"] = povo.at("novidades").slice(-PAGINAS);
	}
	Fixo daqui = fichas_da_vila(p);
	p.at("fila").assign(p.at("fila").filter(funcao([=](Int i) -> Var { return daqui.contem(i); })));
	if (p.at("fila").is_empty()) {
		p["fila"] = p.chama("embaralhar", {daqui});
	}
}

void Vida::avisar(Var p, Var novas) {
	Fixo ordem = Var::lista({"casa_hoje"_t, "morreu"_t, "quer_partir"_t, "chega"_t, "nasceu"_t, "familia_partiu"_t, "casou"_t, "partiu"_t});
	novas.sort_custom(funcao([=](Var a, Var b) -> Var { return posmod_(ordem.find(a.at("tipo")), 99) < posmod_(ordem.find(b.at("tipo")), 99); }));
	for (Var nova_ : cada(novas.slice(0, NOTICIAS_POR_MANHA))) {
		p.at("avisos").append(nova_.at("texto"));
	}
}

void Vida::fechar_cenas(Var p) {
	for (Var cena : cada(p.at("povo").at("cenas").duplicate())) {
		if (const Var caso_ = cena.at("tipo"); true) {
			if (caso_ == "partida"_t) {
				if (!ocupado(p, cena.at("quem"))) {
					sair(p, cena.at("quem"), "partiu"_t);
				}
			} else if (caso_ == "casamento"_t) {
				casar(p, cena.at("quem"), cena.at("com"));
			}
		}
	}
	p.at("povo")["cenas"] = p.at("povo").at("cenas").filter(funcao([=](Var cena) -> Var { return cena.get("data"_t, 0) == p.at("data"); }));
}

void Vida::passar_quinzena(Var p, Bol visivel) {
	p.at("povo")["quinzenas"] += 1;
	for (Tex id : cada(moradores(p))) {
		viver_quinzena(p, id, visivel);
	}
	andar_lacos(p);
	noivar(p, visivel);
	brigar(p, visivel);
	partir(p, visivel);
	chegar(p, visivel);
}

void Vida::viver_quinzena(Var p, Tex id, Bol visivel) {
	Var dado = p.at("destino");
	Var dela = p.at("povo").at("gente").at(id);
	dela["luto"] = maxi_(0, dela.at("luto") - 1);
	dela["fica"] = maxi_(0, dela.at("fica") - 1);
	dela["peso"] = clampf_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, dela.at("peso"), VOLTA_DO_PESO * (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, peso_pedido(p, id), dela.at("peso")}.valor())}.valor(), dado.chama("randfn", {0.0, BALANCO_DO_PESO})}.valor(), -0.25, 0.3);
	if (absf_(dela.at("peso") - dela.at("avisado")) >= NOTA_SE_PESO) {
		contar(p, (dela.at("peso") < dela.at("avisado") ? Var("emagreceu"_t) : Var((ficha(id).at("ela") ? Var("engordou_ela"_t) : Var("engordou"_t)))), id);
		dela["avisado"] = dela.at("peso");
	}
	if (dela.at("gravida") > 0) {
		dela["gravida"] -= 1;
		if (dela.at("gravida") == 0) {
			nascer(p, id);
		}
	} else if (pode_engravidar(p, id) && dado.chama("randf", {}) < CHANCE_DE_GRAVIDEZ) {
		dela["gravida"] = GRAVIDEZ;
		contar(p, "engravidou"_t, id);
	}
	if (livre(p, id) && !em_cena(p, id) && dela.at("gravida") == 0 && EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, dado.chama("randf", {}), risco_por_quinzena(idade(p, id))}.valor()) {
		sair(p, id, "morreu"_t, visivel);
	}
}

Bol Vida::pode_engravidar(Var p, Tex id) {
	Var dela = p.at("povo").at("gente").at(id);
	Fixo anos = idade(p, id);
	return ficha(id).at("ela") && ficha(id).get("filhos"_t, true) && dela.at("estado") == "casado"_t && dela.at("filhos").size() < 4 && !e_do_doutor(p, id) && anos >= IDADE_FERTIL.at("x") && anos <= IDADE_FERTIL.at("y");
}

void Vida::nascer(Var p, Tex id) {
	Var dado = p.at("destino");
	Var textos = ler().at("textos").at("criancas");
	Fixo menina = dado.chama("randf", {}) < 0.49;
	Tex nome_ = textos.at((menina ? Var("ela"_t) : Var("ele"_t))).at(dado.chama("randi", {}) % 6);
	Fixo filho = Var::dicio({{"nome", nome_}, {"nasceu", p.at("data")}, {"ela", menina}});
	p.at("povo").at("gente").at(id).at("filhos").append(filho);
	Tex outro = p.at("povo").at("gente").at(id).at("com");
	if (outro != ""_t) {
		p.at("povo").at("gente").at(outro).at("filhos").append(filho);
	}
	contar(p, "nasceu"_t, id, ""_t, Var::dicio({{"crianca", textos.at((menina ? Var("fala_dela"_t) : Var("fala_de"_t))).format(Var::dicio({{"nome", nome_}}))}}));
}

void Vida::andar_lacos(Var p) {
	Fixo gente = moradores(p);
	for (Var k : cada(gente.size())) {
		Tex a = gente.at(k);
		Tex b = gente.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, p.at("destino").chama("randi", {}), gente.size()}.valor());
		if (a == b) {
			continue;
		}
		Fixo par = chave(a, b);
		mudar_laco(p, a, b, EmOrdem{[&](const Var& o1, const Var& o2) { return o1 + o2; }, PUXA * (EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, afinidade_de_ideias(a, b), laco(p, a, b)}.valor()), p.at("destino").chama("randfn", {0.0, ACASO_DO_LACO})}.valor());
		if (laco(p, a, b) <= BRIGADOS && !p.at("povo").at("rixas").contem(par)) {
			p.at("povo").at("rixas").append(par);
			contar(p, "brigou"_t, a, b);
		} else if (laco(p, a, b) >= PAZ) {
			p.at("povo").at("rixas").erase(par);
		}
	}
}

void Vida::brigar(Var p, Bol visivel) {
	if (!visivel || p.at("destino").chama("randf", {}) >= CHANCE_DE_BRIGA) {
		return;
	}
	Var pares = p.at("povo").at("lacos").keys().filter(funcao([=](Tex par) -> Var {
		return p.at("povo").at("lacos").at(par) <= BRIGADOS && copia_de(par.split("|"_t)).all(funcao([=](Tex id) -> Var { return mora(p, id) && pode_ir_a_rua(id) && !em_cena(p, id) && !ocupado(p, id); }));
	}));
	if (pares.is_empty()) {
		return;
	}
	Var par = pares.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, p.at("destino").chama("randi", {}), pares.size()}.valor()).split("|"_t);
	p.at("povo").at("cenas").append(Var::dicio({{"tipo", "briga"_t}, {"quem", par.at(0)}, {"com", par.at(1)}}));
}

Bol Vida::pode_ir_a_rua(Tex id) {
	return !Var::lista({"Juca"_t, "Zefa"_t, "Honorio"_t, "Nicolau"_t, "Celeste"_t, "Elias"_t, "Salustiano"_t, "Ze"_t, "vizinho_30"_t}).contem(id);
}

void Vida::fazer_as_pazes(Var p, Tex a, Tex b) {
	mudar_laco(p, a, b, 45);
	contar(p, "pazes"_t, a, b);
}

Bol Vida::podem_casar(Var p, Tex a, Tex b) {
	for (Tex id : cada(Var::lista({a, b}))) {
		Var dele = p.at("povo").at("gente").at(id);
		if (!ficha(id).get("casa_se"_t, false) || !Var::lista({"solteiro"_t, "viuvo"_t}).contem(dele.at("estado")) || dele.at("luto") > 0 || em_cena(p, id) || idade(p, id) < 18) {
			return false;
		}
	}
	Fixo diferenca = absi_(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 - o2; }, idade(p, a), idade(p, b)}.valor());
	return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 != o2; }, ficha(a).at("ela"), ficha(b).at("ela")}.valor() && diferenca <= 16 && laco(p, a, b) >= APAIXONADOS && !(ficha(a).get("fica"_t, false) && ficha(b).get("fica"_t, false));
}

void Vida::noivar(Var p, Bol visivel) {
	for (Var par : cada(p.at("povo").at("noivos").duplicate())) {
		if (SO_SOLTEIROS.get(p.at("favor"), Var::lista({})).contem(par.at("quem"))) {
			continue;
		}
		par["falta"] -= 1;
		if (!mora(p, par.at("quem")) || (par.at("com") != ""_t && !mora(p, par.at("com")))) {
			p.at("povo").at("noivos").erase(par);
		} else if (par.at("falta") <= 0) {
			p.at("povo").at("noivos").erase(par);
			if (visivel) {
				contar(p, "casa_hoje"_t, par.at("quem"), par.at("com"));
				p.at("povo").at("cenas").append(Var::dicio({{"tipo", "casamento"_t}, {"quem", par.at("quem")}, {"com", par.at("com")}}));
			} else {
				casar(p, par.at("quem"), par.at("com"));
			}
		}
	}
	if (!p.at("povo").at("noivos").is_empty()) {
		return;
	}
	if (p.at("marcas").contem("juca_e_rita"_t) && podem_casar_sem_laco(p, "Juca"_t, "Rita"_t)) {
		mudar_laco(p, "Juca"_t, "Rita"_t, 60);
		comecar_namoro(p, "Juca"_t, "Rita"_t);
		return;
	}
	Fixo solteiros = moradores(p).filter(funcao([=](Tex id) -> Var { return ficha(id).get("casa_se"_t, false); }));
	for (Var i : cada(solteiros.size())) {
		for (Var j : cada(range_(i + 1, solteiros.size()))) {
			if (podem_casar(p, solteiros.at(i), solteiros.at(j)) && p.at("destino").chama("randf", {}) < CHANCE_DE_NAMORO) {
				comecar_namoro(p, solteiros.at(i), solteiros.at(j));
				return;
			}
		}
	}
}

Bol Vida::podem_casar_sem_laco(Var p, Tex a, Tex b) {
	return Var::lista({a, b}).all(funcao([=](Tex id) -> Var { return mora(p, id) && Var::lista({"solteiro"_t, "viuvo"_t}).contem(p.at("povo").at("gente").at(id).at("estado")) && !em_cena(p, id); }));
}

void Vida::comecar_namoro(Var p, Tex a, Tex b) {
	p.at("povo").at("noivos").append(Var::dicio({{"quem", a}, {"com", b}, {"falta", NOIVADO}}));
	contar(p, "namoro"_t, a, b);
}

void Vida::casar(Var p, Tex a, Tex b) {
	if (!mora(p, a) || (b != ""_t && !mora(p, b))) {
		return;
	}
	p.at("povo").at("gente").at(a)["estado"] = "casado"_t;
	p.at("povo").at("gente").at(a)["com"] = b;
	contar(p, "casou"_t, a, b);
	if (a == "Filo"_t && !p.at("marcas").contem("filo_casou"_t)) {
		p.at("marcas").append("filo_casou"_t);
	}
	if (b == ""_t) {
		return;
	}
	p.at("povo").at("gente").at(b)["estado"] = "casado"_t;
	p.at("povo").at("gente").at(b)["com"] = a;
	mudar_laco(p, a, b, 30);
	Fixo muda = (ficha(b).get("fica"_t, false) || (!ficha(a).get("fica"_t, false) && ficha(a).at("ela")) ? Var(a) : Var(b));
	esvaziar(p, muda);
	p.at("povo").at("gente").at(muda)["mora"] = (muda == a ? Var(b) : Var(a));
}

Int Vida::casa_de(Var p, Tex id) {
	if (p.at("povo").get("gente"_t, Var::dicio({})).get(id, Var::dicio({})).get("mora"_t, ""_t) != ""_t) {
		return -1;
	}
	if (p.at("povo").get("casas"_t, Var::dicio({})).has(id)) {
		return p.at("povo").at("casas").at(id);
	}
	return (id.begins_with("vizinho_"_t) ? Var(Int(id.get_slice("_"_t, 1))) : Var(Int(casas_do_comeco().get(id, -1))));
}

Var Vida::casas_do_comeco() {
	if (primeiras.is_empty()) {
		Var antigos = JSON::parse_string(FileAccess::get_file_as_string("res://textos/moradas.json"_t)).at("moradores");
		for (Tex id : cada(antigos)) {
			primeiras[id] = Int(antigos.at(id).at("casa"));
		}
	}
	return primeiras;
}

void Vida::esvaziar(Var p, Tex id) {
	Fixo casa = casa_de(p, id);
	if (casa >= 0) {
		p.at("povo").at("vagas")[str_(casa)] = 0;
	}
}

void Vida::sair(Var p, Tex id, Tex como, Bol visivel) {
	Var dela = garantir(p).at("gente").get_or_add(id, pessoa(ficha(id)));
	Tex outro = dela.at("com");
	if (como == "partiu"_t && outro != ""_t && mora(p, outro) && livre(p, outro)) {
		dela["com"] = ""_t;
		p.at("povo").at("gente").at(outro)["com"] = ""_t;
		sair(p, outro, como);
		outro = ""_t;
	}
	Fixo herdeiro = ""_t;
	for (Tex id_ : cada(moradores(p))) {
		if (p.at("povo").at("gente").at(id_).at("mora") == id) {
			herdeiro = id_;
		}
	}
	Fixo casa = casa_de(p, id);
	if (herdeiro != ""_t && mora(p, herdeiro)) {
		p.at("povo").at("gente").at(herdeiro)["mora"] = ""_t;
		p.at("povo").get_or_add("casas"_t, Var::dicio({}))[herdeiro] = casa;
	} else {
		esvaziar(p, id);
	}
	p.at("povo").at("foram")[id] = Var::dicio({{"como", como}, {"data", p.at("data")}, {"idade", idade(p, id)}});
	contar(p, (como == "morreu"_t && visivel ? Var("morreu"_t) : Var((como == "morreu"_t ? Var("morreu_longe"_t) : Var("partiu"_t)))), id);
	if (como == "morreu"_t && visivel) {
		p.at("povo").at("cenas").append(Var::dicio({{"tipo", "velorio"_t}, {"quem", id}, {"data", p.at("data")}}));
	}
	if (outro != ""_t && mora(p, outro)) {
		p.at("povo").at("gente").at(outro).merge(Var::dicio({{"estado", "viuvo"_t}, {"com", ""_t}, {"luto", LUTO}}), true);
	}
	for (Tex amigo : cada(moradores(p))) {
		if (como == "morreu"_t && laco(p, id, amigo) >= 45 && p.at("povo").at("gente").at(amigo).at("luto") == 0) {
			p.at("povo").at("gente").at(amigo)["luto"] = 2;
		}
	}
	p.chama("esquecer", {id});
}

void Vida::partir(Var p, Bol visivel) {
	if (mora(p, "vizinho_30"_t) && p.at("povo").at("gente").has("vizinho_30"_t) && EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, p.at("povo").at("quinzenas"), Int(ficha("vizinho_30"_t).at("parte"))}.valor()) {
		p.at("povo").at("foram")["vizinho_30"] = Var::dicio({{"como", "partiu"_t}, {"data", p.at("data")}, {"idade", idade(p, "vizinho_30"_t)}});
		p.at("povo").at("vagas")["30"] = 0;
		contar(p, "familia_partiu"_t, "vizinho_30"_t);
	}
	if (p.at("povo").at("vagas").size() >= CASAS_DEMAIS || EmOrdem{[&](const Var& o1, const Var& o2) { return o1 >= o2; }, p.at("destino").chama("randf", {}), CHANCE_DE_PARTIR.at((p.at("ano") < 1880 ? Var("seca"_t) : Var("verde"_t)))}.valor()) {
		return;
	}
	Fixo podem = moradores(p).filter(funcao([=](Tex id) -> Var {
		return livre(p, id) && !em_cena(p, id) && p.at("povo").at("gente").at(id).at("fica") == 0 && p.at("povo").at("gente").at(id).at("gravida") == 0 && (p.at("povo").at("gente").at(id).at("com") == ""_t || livre(p, p.at("povo").at("gente").at(id).at("com"))) && !p.chama("tem_afinidade", {id, "compadre"_t});
	}));
	if (podem.is_empty()) {
		return;
	}
	Tex quem = podem.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, p.at("destino").chama("randi", {}), podem.size()}.valor());
	if (visivel) {
		contar(p, "quer_partir"_t, quem);
		p.at("povo").at("cenas").append(Var::dicio({{"tipo", "partida"_t}, {"quem", quem}}));
	} else {
		sair(p, quem, "partiu"_t);
	}
}

void Vida::ficar(Var p, Tex id) {
	p.at("povo").at("gente").at(id)["fica"] = PROMESSA_DE_FICAR;
	tirar_cena(p, id);
	contar(p, "ficou"_t, id);
}

void Vida::tirar_cena(Var p, Tex id) {
	p.at("povo")["cenas"] = p.at("povo").at("cenas").filter(funcao([=](Var cena) -> Var { return cena.at("quem") != id; }));
}

Var Vida::quem_falta_chegar(Var p) {
	return ler().at("vindos").keys().filter(funcao([=](Tex id) -> Var { return !p.at("povo").at("gente").has(id); }));
}

void Vida::chegar(Var p, Bol visivel) {
	for (Tex casa : cada(p.at("povo").at("vagas"))) {
		p.at("povo").at("vagas")[casa] += 1;
	}
	Fixo faltam = quem_falta_chegar(p);
	Var prontas = p.at("povo").at("vagas").keys().filter(funcao([=](Tex casa) -> Var { return p.at("povo").at("vagas").at(casa) > DESCANSO_DA_CASA && !(p.contem("obras"_t) && p.get("obras"_t).has("casa:"_t + casa)); }));
	if (faltam.is_empty() || prontas.is_empty() || p.at("destino").chama("randf", {}) >= CHANCE_DE_CHEGAR) {
		return;
	}
	Tex id = faltam.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, p.at("destino").chama("randi", {}), faltam.size()}.valor());
	Tex casa = prontas.at(0);
	p.at("povo").at("vagas").erase(casa);
	p.at("povo").at("gente")[id] = pessoa(ficha(id));
	p.at("povo").get_or_add("casas"_t, Var::dicio({}))[id] = Int(casa);
	contar(p, (visivel ? Var("chega"_t) : Var("chegou"_t)), id);
	if (visivel) {
		p.at("povo").at("cenas").append(Var::dicio({{"tipo", "chegada"_t}, {"quem", id}}));
	}
}

Tex Vida::nome(Tex id) {
	if (ler().at("vindos").has(id)) {
		return tudo.at("vindos").at(id).at("nome");
	}
	return nomes_do_comeco().get(id, id);
}

Var Vida::nomes_do_comeco() {
	if (antigos_nomes.is_empty()) {
		Var da_vila = JSON::parse_string(FileAccess::get_file_as_string("res://textos/vila.json"_t)).at("nomes");
		Var antigos = JSON::parse_string(FileAccess::get_file_as_string("res://textos/moradas.json"_t));
		for (Var ficha_ : cada(JSON::parse_string(FileAccess::get_file_as_string("res://textos/consulta.json"_t)).at("pacientes"))) {
			antigos_nomes[ficha_.at("id")] = ficha_.at("nome");
		}
		for (Tex id : cada(antigos.at("moradores"))) {
			antigos_nomes[id] = antigos.at("moradores").at(id).get("nome"_t, da_vila.get(id, antigos_nomes.get(id, id))).get_slice(","_t, 0);
		}
		antigos_nomes["vizinho_30"] = "Dona Mundica"_t;  // o primeiro nome da lista de vizinhos
	}
	return antigos_nomes;
}

void Vida::contar(Var p, Tex tipo, Tex id, Tex outro, Var mais) {
	Var dela = p.at("povo").at("gente").at(id);
	Fixo campos = Var::dicio({{"nome", nome(id)}, {"Mae", nome(id)}, {"outro", (outro ? Var(nome(outro)) : Var(""_t))}, {"e_outro", (outro ? Var(" e "_t + nome(outro)) : Var(""_t))}, {"idade", idade(p, id)}, {"de", ler().at("vindos").get(id, Var::dicio({})).get("de"_t, ""_t)}});
	Tex molde = ler().at("textos").at("novidade").at(tipo);
	if (tipo == "casou"_t && outro == ""_t) {
		molde = ler().at("textos").at("novidade").at("casou_so");
	}
	campos.merge(mais, true);
	p.at("povo").at("novidades").append(Var::dicio({{"data", p.at("data")}, {"tipo", tipo}, {"texto", molde.format(campos)}, {"quem", id}, {"peso", dela.at("peso")}}));
}

// --- O corpo que muda --------------------------------------------------------
// De 85 centímetros aos dois anos até 1,55 m aos catorze, em linha reta.
Flu Vida::altura_de_crianca(Int anos) {
	return lerpf_(0.85, 1.55, clampf_(Var(anos - 2) / 12.0, 0.0, 1.0));
}

// O quanto o cabelo já embranqueceu: nada aos 35, tudo aos 75.
Flu Vida::brancura(Int anos) {
	return clampf_(Var(anos - 35) / 40.0, 0.0, 1.0);
}

// O que mudou na aparência desde 1878, para somar à ficha de textos/aparencias.json.
Var Vida::corpo(Var p, Tex id) {
	Var dela = p.at("povo").at("gente").at(id);
	Fixo agora = idade(p, id);
	Fixo antes = 1878 - Int(ficha(id).at("nasceu"));
	Fixo mudou = Var::dicio({{"porte", dela.at("peso")}, {"barriga", maxf_(0.0, dela.at("peso")) * 0.35}, {"altura", -0.0025 * maxi_(0, agora - maxi_(antes, 50))}, {"postura", 0.012 * maxi_(0, agora - maxi_(antes, 55))}, {"rugas", agora >= 55}, {"luto", dela.at("luto") > 0}});
	// A ficha já mostra o cabelo de 1878. Falta só o branco que veio depois.
	mudou["branco"] = (brancura(agora) - brancura(antes)) / maxf_(0.01, 1.0 - brancura(antes));
	if (dela.at("gravida") > 0) {
		// Só aparece depois do terceiro mês, e cresce até o fim.
		mudou["barriga"] += 0.2 * smoothstep_(0.3, 1.0, 1.0 - dela.at("gravida") / Flu(GRAVIDEZ));
	}
	return mudou;
}

static const Classe::Registro registro_Vida("vida", {
	{"ler", [](const Args& a) -> Var { return Var(Vida::ler()); }},
	{"ficha", [](const Args& a) -> Var { return Var(Vida::ficha(a[0])); }},
	{"costume", [](const Args& a) -> Var { return Var(Vida::costume(a[0], a[1])); }},
	{"nova", [](const Args& a) -> Var { return Var(Vida::nova(a[0])); }},
	{"pessoa", [](const Args& a) -> Var { return Var(Vida::pessoa(a[0])); }},
	{"garantir", [](const Args& a) -> Var { return Var(Vida::garantir(a[0])); }},
	{"mora", [](const Args& a) -> Var { return Var(Vida::mora(a[0], a[1])); }},
	{"moradores", [](const Args& a) -> Var { return Var(Vida::moradores(a[0])); }},
	{"idade", [](const Args& a) -> Var { return Var(Vida::idade(a[0], a[1])); }},
	{"chave", [](const Args& a) -> Var { return Var(Vida::chave(a[0], a[1])); }},
	{"laco", [](const Args& a) -> Var { return Var(Vida::laco(a[0], a[1], a[2])); }},
	{"mudar_laco", [](const Args& a) -> Var { return (Vida::mudar_laco(a[0], a[1], a[2], a[3]), Var()); }},
	{"afinidade_de_ideias", [](const Args& a) -> Var { return Var(Vida::afinidade_de_ideias(a[0], a[1])); }},
	{"ocupado", [](const Args& a) -> Var { return Var(Vida::ocupado(a[0], a[1])); }},
	{"posicao_na_fila", [](const Args& a) -> Var { return Var(Vida::posicao_na_fila(a[0])); }},
	{"fichas_da_vila", [](const Args& a) -> Var { return Var(Vida::fichas_da_vila(a[0])); }},
	{"favor_vale", [](const Args& a) -> Var { return Var(Vida::favor_vale(a[0], a[1])); }},
	{"sao_solteiros", [](const Args& a) -> Var { return Var(Vida::sao_solteiros(a[0], a[1])); }},
	{"livre", [](const Args& a) -> Var { return Var(Vida::livre(a[0], a[1])); }},
	{"em_cena", [](const Args& a) -> Var { return Var(Vida::em_cena(a[0], a[1])); }},
	{"e_do_doutor", [](const Args& a) -> Var { return Var(Vida::e_do_doutor(a[0], a[1])); }},
	{"dor", [](const Args& a) -> Var { return Var(Vida::dor(a[0], a[1])); }},
	{"chegada", [](const Args& a) -> Var { return Var(Vida::chegada(a[0], a[1])); }},
	{"conversa", [](const Args& a) -> Var { return Var(Vida::conversa(a[0], a[1])); }},
	{"opiniao", [](const Args& a) -> Var { return Var(Vida::opiniao(a[0], a[1], a[2])); }},
	{"risco_por_ano", [](const Args& a) -> Var { return Var(Vida::risco_por_ano(a[0])); }},
	{"risco_por_quinzena", [](const Args& a) -> Var { return Var(Vida::risco_por_quinzena(a[0])); }},
	{"peso_pedido", [](const Args& a) -> Var { return Var(Vida::peso_pedido(a[0], a[1])); }},
	{"amanhecer", [](const Args& a) -> Var { return (Vida::amanhecer(a[0]), Var()); }},
	{"avisar", [](const Args& a) -> Var { return (Vida::avisar(a[0], a[1]), Var()); }},
	{"fechar_cenas", [](const Args& a) -> Var { return (Vida::fechar_cenas(a[0]), Var()); }},
	{"passar_quinzena", [](const Args& a) -> Var { return (Vida::passar_quinzena(a[0], a[1]), Var()); }},
	{"viver_quinzena", [](const Args& a) -> Var { return (Vida::viver_quinzena(a[0], a[1], a[2]), Var()); }},
	{"pode_engravidar", [](const Args& a) -> Var { return Var(Vida::pode_engravidar(a[0], a[1])); }},
	{"nascer", [](const Args& a) -> Var { return (Vida::nascer(a[0], a[1]), Var()); }},
	{"andar_lacos", [](const Args& a) -> Var { return (Vida::andar_lacos(a[0]), Var()); }},
	{"brigar", [](const Args& a) -> Var { return (Vida::brigar(a[0], a[1]), Var()); }},
	{"pode_ir_a_rua", [](const Args& a) -> Var { return Var(Vida::pode_ir_a_rua(a[0])); }},
	{"fazer_as_pazes", [](const Args& a) -> Var { return (Vida::fazer_as_pazes(a[0], a[1], a[2]), Var()); }},
	{"podem_casar", [](const Args& a) -> Var { return Var(Vida::podem_casar(a[0], a[1], a[2])); }},
	{"noivar", [](const Args& a) -> Var { return (Vida::noivar(a[0], a[1]), Var()); }},
	{"podem_casar_sem_laco", [](const Args& a) -> Var { return Var(Vida::podem_casar_sem_laco(a[0], a[1], a[2])); }},
	{"comecar_namoro", [](const Args& a) -> Var { return (Vida::comecar_namoro(a[0], a[1], a[2]), Var()); }},
	{"casar", [](const Args& a) -> Var { return (Vida::casar(a[0], a[1], a[2]), Var()); }},
	{"casa_de", [](const Args& a) -> Var { return Var(Vida::casa_de(a[0], a[1])); }},
	{"casas_do_comeco", [](const Args& a) -> Var { return Var(Vida::casas_do_comeco()); }},
	{"esvaziar", [](const Args& a) -> Var { return (Vida::esvaziar(a[0], a[1]), Var()); }},
	{"sair", [](const Args& a) -> Var { return a.size() <= 3 ? (Vida::sair(a[0], a[1], a[2]), Var()) : (Vida::sair(a[0], a[1], a[2], a[3]), Var()); }},
	{"partir", [](const Args& a) -> Var { return (Vida::partir(a[0], a[1]), Var()); }},
	{"ficar", [](const Args& a) -> Var { return (Vida::ficar(a[0], a[1]), Var()); }},
	{"tirar_cena", [](const Args& a) -> Var { return (Vida::tirar_cena(a[0], a[1]), Var()); }},
	{"quem_falta_chegar", [](const Args& a) -> Var { return Var(Vida::quem_falta_chegar(a[0])); }},
	{"chegar", [](const Args& a) -> Var { return (Vida::chegar(a[0], a[1]), Var()); }},
	{"nome", [](const Args& a) -> Var { return Var(Vida::nome(a[0])); }},
	{"nomes_do_comeco", [](const Args& a) -> Var { return Var(Vida::nomes_do_comeco()); }},
	{"contar", [](const Args& a) -> Var { return a.size() <= 3 ? (Vida::contar(a[0], a[1], a[2]), Var()) : a.size() <= 4 ? (Vida::contar(a[0], a[1], a[2], a[3]), Var()) : (Vida::contar(a[0], a[1], a[2], a[3], a[4]), Var()); }},
	{"altura_de_crianca", [](const Args& a) -> Var { return Var(Vida::altura_de_crianca(a[0])); }},
	{"brancura", [](const Args& a) -> Var { return Var(Vida::brancura(a[0])); }},
	{"corpo", [](const Args& a) -> Var { return Var(Vida::corpo(a[0], a[1])); }},
}, &Vida::preparar);

}  // namespace doutor
