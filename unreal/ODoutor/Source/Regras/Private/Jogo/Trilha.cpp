// Escrito por ferramentas/gd_para_cpp.py a partir de regras/trilha.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Trilha.h"

#include "Jogo/Cidades.h"

namespace doutor {

// Decide que música combina com o momento. As listas de músicas estão em textos/musicas.json.


// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Trilha::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
}

// A ordem importa: a primeira resposta que serve ganha. Vazio é silêncio.
Tex Trilha::do_momento(Var agora) {
	if (agora.at("consulta")) {
		return "consulta"_t;
	}
	if (agora.at("perseguido")) {
		return "perseguicao"_t;
	}
	if (agora.at("em_casa")) {
		return "casa"_t;
	}
	if (agora.at("forro") || agora.at("roda")) {
		return ""_t;  // quem toca são os músicos da praça, a roda de capoeira ou alguém na rua. A trilha não toca por cima deles
	}
	if (agora.at("noite")) {
		return "noite"_t;
	}
	if (Var::lista({"chuva"_t, "verde"_t}).contem(agora.at("tempo"))) {
		return "verde"_t;
	}
	return Cidades::LISTA.at(agora.at("cidade")).at("id");
}

// Que verso a gravação está cantando neste segundo. Antes da voz, -1.
Int Trilha::verso(Var musica, Flu segundos) {
	Fixo numero = floori_((Var(segundos * musica.at("bpm")) / 60.0 - musica.at("entrada")) / musica.at("batidas_por_verso"));
	return clampi_(numero, -1, musica.at("letra").size() - 1);
}

// Uma música da lista, menos a que acabou de tocar.
Var Trilha::sortear(Var lista, Var anterior) {
	Fixo outras = lista.filter(funcao([=](Var item) -> Var { return item != anterior; }));
	return (outras.is_empty() ? Var(lista.front()) : Var(outras.pick_random()));
}

static const Classe::Registro registro_Trilha("trilha", {
	{"do_momento", [](const Args& a) -> Var { return Var(Trilha::do_momento(a[0])); }},
	{"verso", [](const Args& a) -> Var { return Var(Trilha::verso(a[0], a[1])); }},
	{"sortear", [](const Args& a) -> Var { return Var(Trilha::sortear(a[0], a[1])); }},
}, &Trilha::preparar);

}  // namespace doutor
