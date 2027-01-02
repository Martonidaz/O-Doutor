// Escrito por ferramentas/gd_para_cpp.py a partir de vila/tracos.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Tracos.h"


namespace doutor {

// O que faz cada pessoa ser uma só: uns quarenta números e um punhado de palavras.
// A ficha (textos/aparencias.json) diz como alguém é "por alto": altura, roupa, cabelo, o nome do andar.
// Aqui entra o resto: o formato do queixo, o nariz torto, a cicatriz, a marca do chapéu na testa, como balança
// o braço, como fica parado, que cacoete tem e como briga. A mesma semente dá sempre a mesma pessoa.
// 
// Por que duas pessoas não saem iguais: são 53 números sorteados de modo igual entre -1 e 1. Num só número, dois
// estranhos ficam a 0,67 um do outro em média. A distância de verdade junta os 53 (Pitágoras, com 53 lados), e
// testes/testar_gente.gd mede a menor distância entre todos os pares para provar que ninguém ficou perto demais.

Var Tracos::ARQUIVO;
// No rosto: 0 é o rosto médio, e -1 e 1 são as pontas. Quem dá forma a eles é vila/rosto.gd.
Var Tracos::ROSTO;
// No corpo. Quem dá forma a eles é vila/corpo.gd.
Var Tracos::CORPO;
// No jeito de andar: veja pessoal(), em regras/passada.gd.
Var Tracos::ANDAR;
Var Tracos::MARCAS;
Var Tracos::REPOUSOS;
Var Tracos::CACOETES;
Var Tracos::LUTAS;
Var Tracos::fixos;
Var Tracos::prontos;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Tracos::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	ARQUIVO = "res://textos/tracos.json"_t;
	ROSTO = Var::lista({
		"testa"_t,
		"testa_frente"_t,
		"macas"_t,
		"mandibula"_t,
		"queixo_largo"_t,
		"queixo_frente"_t,
		"papada"_t,
		"arco"_t,
		"olho_fundo"_t,
		"olho_longe"_t,
		"olho_alto"_t,
		"olho_tamanho"_t,
		"olho_canto"_t,
		"olheira"_t,
		"sobrancelha_grossa"_t,
		"sobrancelha_alta"_t,
		"sobrancelha_arco"_t,
		"nariz_ponte"_t,
		"nariz_frente"_t,
		"nariz_ponta"_t,
		"nariz_dorso"_t,
		"nariz_torto"_t,
		"nariz_asas"_t,
		"boca_larga"_t,
		"boca_alta"_t,
		"labios"_t,
		"sorriso"_t,
		"bochecha"_t,
		"covinha"_t,
		"torto"_t,
		"orelha"_t,
		"cabelo_alto"_t
	});
	CORPO = Var::lista({
		"altura"_t,
		"peso"_t,
		"largo"_t,
		"pescoco"_t,
		"ombro_caido"_t,
		"peito"_t,
		"quadril"_t,
		"bracos"_t,
		"pernas"_t,
		"pele"_t,
		"pele_quente"_t
	});
	ANDAR = Var::lista({
		"abre"_t,
		"balanca"_t,
		"ginga"_t,
		"torce"_t,
		"inclina"_t,
		"cabeca"_t,
		"abertos"_t,
		"cotovelo"_t,
		"um_lado"_t,
		"pontas"_t
	});
	MARCAS = Var::lista({
		"corte_face"_t,
		"corte_sobrancelha"_t,
		"corte_labio"_t,
		"corte_queixo"_t,
		"corte_testa"_t,
		"corte_nariz"_t,
		"pinta"_t,
		"verruga"_t,
		"bexigas"_t,
		"manchas"_t,
		"queimadura"_t,
		"vitiligo"_t,
		"melasma"_t,
		"nascenca"_t,
		"olho_branco"_t
	});
	REPOUSOS = Var::lista({"solto"_t, "cintura"_t, "um_cintura"_t, "cruzados"_t, "atras"_t, "queixo"_t, "cinto"_t, "juntas"_t, "avental"_t});
	CACOETES = Var::lista({
		"cocar_cabeca"_t,
		"ajeitar_chapeu"_t,
		"enxugar_testa"_t,
		"olhar_lados"_t,
		"balancar_cabeca"_t,
		"cocar_barba"_t,
		"esfregar_maos"_t,
		"olhar_ceu"_t,
		"bater_pe"_t,
		"estalar_pescoco"_t,
		"ombros"_t,
		"benzer"_t
	});
	LUTAS = Var::lista({
		"murro"_t,
		"touro"_t,
		"galo"_t,
		"gato"_t,
		"capoeira"_t,
		"encolhido"_t,
		"faca"_t,
		"bengala"_t,
		"matuto"_t,
		"manso"_t,
		"moleque"_t
	});
	fixos = Var::dicio({});
	prontos = Var::dicio({});
}

Var Tracos::ler() {
	if (fixos.is_empty()) {
		fixos = JSON::parse_string(FileAccess::get_file_as_string(ARQUIVO));
	}
	return fixos;
}

// Os traços de quem tem nome. A idade não muda o rosto: "Ismael, menino" e "Ismael" têm a mesma semente.
Var Tracos::de_nome(Tex nome, Var ficha) {
	Tex guardado = nome + str_(ficha.get("rugas"_t, false));
	if (!prontos.has(guardado)) {
		prontos[guardado] = EmOrdem{[&](const Var& o1, const Var& o3) { return sortear(o1, ficha, o3); }, nome.get_slice(","_t, 0), ler().get(nome, Var::dicio({}))}.valor();
	}
	return prontos.at(guardado);
}

// "fixo" é o que a história já decidiu sobre a pessoa. O que ela não disse, o dado diz.
Var Tracos::sortear(Var semente, Var ficha, Var fixo) {
	Fixo dado = novo<Dado>();
	dado["seed"] = hash_("tracos %s"_t % semente);
	Fixo t = Var::dicio({});
	for (Var campo : cada(ROSTO + CORPO)) {
		t[campo] = snappedf_(dado.chama("randf_range", {-1.0, 1.0}), 0.001);
	}
	Fixo andar = Var::dicio({});
	for (Var campo : cada(ANDAR)) {
		andar[campo] = snappedf_(dado.chama("randf_range", {-1.0, 1.0}), 0.001);
	}
	t["andar"] = andar;
	// No sertão quase todo mundo trabalha no sol, e quem usa chapéu o usa por isso.
	t["sol"] = fixo.get("sol"_t, snappedf_(clampf_(dado.chama("randfn", {0.62, 0.24}), 0.05, 1.0), 0.001));
	Bol velho = ficha.get("rugas"_t, false);
	Bol dela = ficha.get("usa_saia"_t, false);
	Var marcas = fixo.get("marcas"_t, sortear_marcas(dado, velho, dela));
	t["marcas"] = marcas.map(funcao([=](Tex marca) -> Var {
		return Var::lista({marca.get_slice(" "_t, 0), (marca.ends_with("esquerda"_t) ? Var(1.0) : Var(-1.0)), snappedf_(dado.chama("randf_range", {-1.0, 1.0}), 0.001), snappedf_(dado.chama("randf_range", {-1.0, 1.0}), 0.001)});
	}));
	t["repouso"] = fixo.get("repouso"_t, escolher(dado, REPOUSOS, (!dela ? Var(Var::lista({"avental"_t})) : Var(Var::lista({"cinto"_t})))));
	t["cacoete"] = fixo.get("cacoete"_t, escolher(dado, CACOETES, (dela ? Var(Var::lista({"cocar_barba"_t})) : Var(Var::lista({}))) + (ficha.get("usa_chapeu"_t, false) ? Var(Var::lista({})) : Var(Var::lista({"ajeitar_chapeu"_t})))));
	t["de_quanto"] = snappedf_(dado.chama("randf_range", {7.0, 19.0}), 0.01);  // segundos entre um cacoete e outro
	t["fala"] = Var::lista({snappedf_(dado.chama("randf_range", {0.65, 1.35}), 0.001), snappedf_(dado.chama("randf_range", {0.75, 1.3}), 0.001)});  // o tamanho e a pressa do gesto
	t["luta"] = Var::dicio({{"estilo", fixo.get("luta"_t, (velho && dado.chama("randf", {}) < 0.5 ? Var("bengala"_t) : Var(escolher(dado, LUTAS, (ficha.get("altura"_t, 1.6) > 1.45 ? Var(Var::lista({"bengala"_t, "moleque"_t})) : Var(Var::lista({"bengala"_t, "touro"_t})))))))}, {"canhoto", fixo.get("canhoto"_t, dado.chama("randf", {}) < 0.1)}, {"gira", snappedf_(dado.chama("randf_range", {-9.0, 9.0}), 0.01)}, {"sobe", snappedf_(dado.chama("randf_range", {-13.0, 13.0}), 0.01)}, {"dobra", snappedf_(dado.chama("randf_range", {-14.0, 14.0}), 0.01)}, {"abre", snappedf_(dado.chama("randf_range", {-8.0, 8.0}), 0.01)}, {"curva", snappedf_(dado.chama("randf_range", {-0.09, 0.09}), 0.001)}, {"agacha", snappedf_(dado.chama("randf_range", {0.0, 0.14}), 0.001)}, {"balanca", snappedf_(dado.chama("randf_range", {0.4, 1.6}), 0.001)}, {"ritmo", snappedf_(dado.chama("randf_range", {0.7, 1.5}), 0.001)}});
	// uma pessoa em cada dez
	return t;
}

Var Tracos::sortear_marcas(Var dado, Bol velho, Bol dela) {
	Var lista = Var::lista({});
	// A chance de cada uma. A bexiga (varíola) ainda corria solta: a de 1878 matou milhares de retirantes.
	Fixo chances = Var::dicio({{"pinta", 0.5}, {"verruga", 0.12}, {"bexigas", 0.14}, {"manchas", (velho ? Var(0.6) : Var(0.0))}, {"queimadura", 0.04}, {"vitiligo", 0.03}, {"melasma", (dela ? Var(0.18) : Var(0.0))}, {"nascenca", 0.03}, {"olho_branco", (velho ? Var(0.1) : Var(0.015))}, {"corte_face", (dela ? Var(0.03) : Var(0.1))}, {"corte_sobrancelha", (dela ? Var(0.05) : Var(0.13))}, {"corte_labio", 0.06}, {"corte_queixo", 0.08}, {"corte_testa", 0.08}, {"corte_nariz", 0.05}});
	for (Tex qual : cada(chances)) {
		Fixo bola = dado.chama("randf", {});
		Fixo lado = (dado.chama("randf", {}) < 0.5 ? Var(" esquerda"_t) : Var(" direita"_t));
		if (bola < chances.at(qual) && lista.size() < 3) {
			lista.append(qual + lado);
		}
	}
	return lista;
}

Tex Tracos::escolher(Var dado, Var lista, Var menos) {
	Fixo qual = lista.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, dado.chama("randi", {}), lista.size()}.valor());
	while (menos.contem(qual)) {
		qual = lista.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, dado.chama("randi", {}), lista.size()}.valor());
	}
	return qual;
}

static const Classe::Registro registro_Tracos("tracos", {
	{"ler", [](const Args& a) -> Var { return Var(Tracos::ler()); }},
	{"de_nome", [](const Args& a) -> Var { return Var(Tracos::de_nome(a[0], a[1])); }},
	{"sortear", [](const Args& a) -> Var { return a.size() <= 2 ? Var(Tracos::sortear(a[0], a[1])) : Var(Tracos::sortear(a[0], a[1], a[2])); }},
	{"sortear_marcas", [](const Args& a) -> Var { return Var(Tracos::sortear_marcas(a[0], a[1], a[2])); }},
	{"escolher", [](const Args& a) -> Var { return Var(Tracos::escolher(a[0], a[1], a[2])); }},
}, &Tracos::preparar);

}  // namespace doutor
