// Escrito por ferramentas/gd_para_cpp.py a partir de regras/missoes.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Missoes.h"

#include "Jogo/Vida.h"

namespace doutor {

// As contas das missões: quando cada uma se oferece, o que cada escolha muda e quando uma tarefa falha.
// Aqui não há tela nem boneco. O texto está em textos/missoes.json, e quem encena é vila/missoes.gd.

Var Missoes::COMECO;
Var Missoes::ESTRANHOS_POR_DIA;
Var Missoes::PEDIDOS_POR_DIA;
Var Missoes::CORRENDO;
// metros por segundo: o médico anda a 3 e corre a 6
Var Missoes::RACHA;
// quanto o barro racha por segundo de corrida; 1 é quebrado
Var Missoes::DESCONFIA;
// quanto a desconfiança sobe por segundo à vista
Var Missoes::ESQUECE;
// quanto ela desce por segundo fora da vista
Var Missoes::LONGE_DEMAIS;
// metros: daí em diante o médico perde quem está seguindo
// --- Quando uma missão aparece -----------------------------------------------
// "agora" é o retrato da partida feito por retrato(). Cada chave de "quando" é uma exigência, e todas têm de valer.
// pelo menos isto
// uma faixa: [de, até]
// {"id da missão": dias desde que acabou}
Var Missoes::gente;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Missoes::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	COMECO = "inicio"_t;
	ESTRANHOS_POR_DIA = 2;
	PEDIDOS_POR_DIA = 2;
	CORRENDO = 4.0;
	RACHA = 0.55;
	DESCONFIA = 0.8;
	ESQUECE = 0.2;
	LONGE_DEMAIS = 34.0;
	gente = Var::dicio({});
}

Bol Missoes::pode(Var quando, Var agora) {
	for (Tex chave : cada(quando)) {
		Var pede = quando.at(chave);
		if (const Var caso_ = chave; true) {
			if (caso_ == "dia"_t || caso_ == "boato"_t || caso_ == "rival"_t) {
				if (agora.at(chave) < Int(pede)) {
					return false;
				}
			} else if (caso_ == "honra"_t || caso_ == "fama"_t || caso_ == "ano"_t) {
				if (agora.at(chave) < Int(pede.at(0)) || agora.at(chave) > Int(pede.at(1))) {
					return false;
				}
			} else if (caso_ == "cidade"_t) {
				if (agora.at("cidade") != Int(pede)) {
					return false;
				}
			} else if (caso_ == "periodo"_t || caso_ == "tempo"_t) {
				if (!pede.contem(agora.at(chave))) {
					return false;
				}
			} else if (caso_ == "se"_t) {
				if (!pede.all(funcao([=](Tex marca) -> Var { return agora.at("marcas").contem(marca); }))) {
					return false;
				}
			} else if (caso_ == "se_alguma"_t) {
				if (!pede.any(funcao([=](Tex marca) -> Var { return agora.at("marcas").contem(marca); }))) {
					return false;
				}
			} else if (caso_ == "se_nao"_t) {
				if (pede.any(funcao([=](Tex marca) -> Var { return agora.at("marcas").contem(marca); }))) {
					return false;
				}
			} else if (caso_ == "intimidade"_t) {
				for (Tex quem : cada(pede)) {
					if (agora.at("intimidade").get(quem, 0) < Int(pede.at(quem))) {
						return false;
					}
				}
			} else if (caso_ == "sabe"_t) {
				if (!agora.at("sabem").has(pede)) {
					return false;
				}
			} else if (caso_ == "alguem_ataca"_t) {
				if (!agora.at("sabem").values().contem("ataca"_t)) {
					return false;
				}
			} else if (caso_ == "apos"_t) {
				for (Tex id : cada(pede)) {
					if (!acabou(agora.at("missoes"), id) || (agora.at("dia") - Int(agora.at("missoes").at(id).at("dia"))) < Int(pede.at(id))) {
						return false;
					}
				}
			} else {
				push_error_("Exigência que ninguém conhece: "_t + chave);
				return false;
			}
		}
	}
	return true;
}

Var Missoes::retrato(Var partida, Tex periodo, Tex tempo) {
	return Var::dicio({{"dia", partida.at("dia")}, {"ano", partida.at("ano")}, {"honra", partida.at("honra")}, {"fama", partida.at("fama")}, {"cidade", partida.at("cidade")}, {"marcas", partida.at("marcas")}, {"intimidade", partida.at("intimidade")}, {"missoes", partida.at("missoes")}, {"sabem", partida.at("sabem")}, {"boato", partida.at("boato")}, {"rival", partida.at("rival")}, {"periodo", periodo}, {"tempo", tempo}, {"partida", partida}});
}

Bol Missoes::acabou(Var missoes, Tex id) {
	return missoes.has(id) && missoes.at(id).at("passo") == ""_t;
}

Bol Missoes::andando(Var missoes, Tex id) {
	return missoes.has(id) && missoes.at(id).at("passo") != ""_t;
}

// o id de cada missão e de quem ela precisa
Var Missoes::gente_de(Tex id) {
	if (gente.is_empty()) {
		for (Var missao : cada(JSON::parse_string(FileAccess::get_file_as_string("res://textos/missoes.json"_t)).at("missoes"))) {
			gente[missao.at("id")] = Var::lista({missao.get("quem"_t, ""_t)}) + missao.at("passos").values().map(funcao([=](Var passo) -> Var { return passo.get("com"_t, ""_t); }));
		}
	}
	return gente.get(id, Var::lista({}));
}

// Quem morreu, foi embora ou já casou não pode mais fazer a parte dele.
Bol Missoes::ha_gente(Var partida, Tex id) {
	return gente_de(id).all(partida.at("vivo")) && Vida::sao_solteiros(partida, id);
}

// Há uma missão em andamento que ainda passa por esta pessoa?
Bol Missoes::precisam_de(Var partida, Tex quem) {
	return partida.at("missoes").keys().any(funcao([=](Tex id) -> Var { return andando(partida.at("missoes"), id) && gente_de(id).contem(quem); }));
}

void Missoes::perder(Var partida, Tex quem) {
	for (Tex id : cada(partida.at("missoes").keys())) {
		if (andando(partida.at("missoes"), id) && gente_de(id).contem(quem)) {
			ir_para(partida, id, ""_t, "morreu"_t);
		}
	}
}

// As que se oferecem agora. As tramas aparecem sempre que podem. Estranhos e pedidos, só alguns por dia:
// a ordem sai de uma conta com o nome e o dia, então é a mesma o dia inteiro e outra amanhã.
Var Missoes::ofertas(Var lista, Var agora) {
	Fixo livres = lista.filter(funcao([=](Var missao) -> Var {
		if (andando(agora.at("missoes"), missao.at("id")) || !ha_gente(agora.at("partida"), missao.at("id"))) {
			return false;
		}
		if (acabou(agora.at("missoes"), missao.at("id"))) {
			Fixo volta = Int(missao.get("repete"_t, 0));
			if (volta == 0 || (agora.at("dia") - Int(agora.at("missoes").at(missao.at("id")).at("dia"))) < volta) {
				return false;
			}
		}
		return pode(missao.at("quando"), agora);
	}));
	Fixo escolhidas = Var::lista({});
	for (Tex tipo : cada(Var::lista({"estranho"_t, "pedido"_t}))) {
		Fixo deste = livres.filter(funcao([=](Var missao) -> Var { return missao.at("tipo") == tipo; }));
		deste.sort_custom(funcao([=](Var a, Var b) -> Var { return EmOrdem{[&](const Var& o1, const Var& o2) { return o1 < o2; }, sorte(a.at("id"), agora.at("dia")), sorte(b.at("id"), agora.at("dia"))}.valor(); }));
		escolhidas += deste.slice(0, (tipo == "estranho"_t ? Var(ESTRANHOS_POR_DIA) : Var(PEDIDOS_POR_DIA)));
	}
	return livres.filter(funcao([=](Var missao) -> Var { return !Var::lista({"estranho"_t, "pedido"_t}).contem(missao.at("tipo")); })) + escolhidas;
}

// Um número de 0 a 99 que parece ao acaso, mas é sempre o mesmo para o mesmo nome e o mesmo dia.
// hash() sozinho não serve: de um dia para o outro todos os nomes andam juntos, e a ordem quase não muda.
// rand_from_seed() embaralha o número, e a fila de amanhã não tem nada a ver com a de hoje.
Int Missoes::sorte(Tex nome, Int dia) {
	return rand_from_seed_(hash_("%s no dia %d"_t % Var::lista({nome, dia}))).at(0) % 100;
}

// --- O que uma escolha muda --------------------------------------------------
// Mentir é convencer com o risco de já ser conhecido como mentiroso. Quem gosta de você acredita mais.
Int Missoes::chance_de_mentir(Int convencer, Int intimidade, Int boato) {
	return clampi_(convencer + roundi_(intimidade / 5.0) - roundi_(boato / 4.0), 5, 95);
}

// Só mete medo quem tem fama de ruim.
Int Missoes::chance_de_intimidar(Int honra, Int suspeita) {
	return clampi_(30 - roundi_(honra / 2.5) + roundi_(suspeita / 5.0), 5, 90);
}

Int Missoes::chance(Tex jeito, Var partida, Tex quem) {
	if (const Var caso_ = jeito; true) {
		if (caso_ == "mentir"_t) {
			return EmOrdem{[&](const Var& o1, const Var& o2, const Var& o3) { return chance_de_mentir(o1, o2, o3); }, partida.chama("chance_de_convencer", {}), partida.at("intimidade").get(quem, 0), partida.at("boato")}.valor();
		} else if (caso_ == "intimidar"_t) {
			if (partida.has_method("chance_de_intimidar"_t)) {
				return partida.chama("chance_de_intimidar", {});
			}
			return chance_de_intimidar(partida.at("honra"), partida.at("suspeita"));
		}
	}
	return partida.chama("chance_de_convencer", {});
}

// Dá para pagar o que a resposta e a falha dela custam?
Bol Missoes::pode_escolher(Var partida, Var resposta) {
	Fixo custo = maxi_(-Int(resposta.get("dinheiro"_t, 0)), -Int(resposta.get("falha"_t, Var::dicio({})).get("dinheiro"_t, 0)));
	return partida.at("dinheiro") >= custo && partida.at("mala").at("ervas") >= -Int(resposta.get("ervas"_t, 0)) && (!resposta.has("se"_t) || partida.at("marcas").contem(resposta.at("se")));
}

void Missoes::aplicar(Var partida, Var resposta) {
	partida.chama("aplicar", {Var::dicio({{"dinheiro", maxi_(Int(resposta.get("dinheiro"_t, 0)), -partida.at("dinheiro"))}, {"honra", Int(resposta.get("honra"_t, 0))}, {"fama", Int(resposta.get("fama"_t, 0))}})});
	partida.chama("levantar_suspeita", {Int(resposta.get("suspeita"_t, 0))});
	if (resposta.has("vida"_t)) {  // uma missão machuca, mas não derruba
		partida["vida"] = clampi_(partida.at("vida") + Int(resposta.at("vida")), mini_(partida.at("vida"), 10), 100);
	}
	partida.at("mala")["ervas"] = maxi_(0, partida.at("mala").at("ervas") + Int(resposta.get("ervas"_t, 0)));
	for (Tex quem : cada(resposta.get("intimidade"_t, Var::dicio({})))) {
		partida.chama("aproximar", {quem, Int(resposta.at("intimidade").at(quem))});
	}
	if (resposta.has("pratica"_t)) {
		partida.chama("praticar", {resposta.at("pratica"), partida.at("PONTOS_POR_USO")});
	}
	if (resposta.has("marca"_t)) {
		partida.at("marcas").append(resposta.at("marca"));
	}
	if (resposta.has("item"_t) && !partida.at("itens").contem(resposta.at("item"))) {
		partida.at("itens").append(resposta.at("item"));
	}
	if (resposta.has("recado"_t)) {
		partida.at("recados").append(resposta.at("recado"));
	}
	if (resposta.has("boato"_t)) {
		partida["boato"] = clampi_(partida.at("boato") + Int(resposta.at("boato")), 0, 100);
	}
	if (resposta.has("rival"_t) && partida.at("rival") >= 0) {
		partida["rival"] = clampi_(partida.at("rival") + Int(resposta.at("rival")), 0, 100);
	}
	if (resposta.has("rival_chega"_t)) {
		partida["rival"] = Int(resposta.at("rival_chega"));
	}
	if (resposta.has("rival_sai"_t)) {
		partida["rival"] = -1;
	}
	for (Tex quem : cada(resposta.get("sabe"_t, Var::dicio({})))) {
		partida.at("sabem")[quem] = resposta.at("sabe").at(quem);
	}
	if (resposta.has("esquece"_t)) {
		partida.at("sabem").erase(resposta.at("esquece"));
	}
}

// --- Andar na missão ---------------------------------------------------------
// Vai para o passo seguinte ou, com "" , acaba. O dia guardado é o do começo do passo.
void Missoes::ir_para(Var partida, Tex id, Tex passo, Tex como) {
	partida.at("missoes")[id] = Var::dicio({{"passo", passo}, {"dia", partida.at("dia")}, {"fim", como}});
}

// Um passo de espera acabou?
Bol Missoes::esperou(Var passo, Var estado, Int dia) {
	return passo.at("tipo") == "esperar"_t && (dia - Int(estado.at("dia"))) >= Int(passo.at("dias"));
}

// Uma carta escrita ou um desafio de versos: cada rodada vale pontos, e a soma escolhe o resultado.
// "resultados" vem do que pede mais pontos para o que pede menos.
Var Missoes::resultado(Var resultados, Int pontos) {
	for (Var candidato : cada(resultados)) {
		if (pontos >= Int(candidato.at("minimo"))) {
			return candidato;
		}
	}
	return resultados.back();
}

// --- Tarefas que podem dar errado --------------------------------------------
// O barro aguenta passo. Corrida, não: cada segundo correndo abre mais a rachadura, e ela não fecha.
Flu Missoes::rachar(Flu rachadura, Flu velocidade, Flu delta) {
	return minf_(1.0, rachadura + (velocidade > CORRENDO ? Var(RACHA * delta) : Var(0.0)));
}

// Quem é seguido desconfia aos poucos e esquece mais devagar ainda.
Flu Missoes::desconfiar(Flu quanto, Bol viu, Flu delta) {
	return clampf_(quanto + (viu ? Var(DESCONFIA) : Var(-ESQUECE)) * delta, 0.0, 1.0);
}

static const Classe::Registro registro_Missoes("missoes", {
	{"pode", [](const Args& a) -> Var { return Var(Missoes::pode(a[0], a[1])); }},
	{"retrato", [](const Args& a) -> Var { return Var(Missoes::retrato(a[0], a[1], a[2])); }},
	{"acabou", [](const Args& a) -> Var { return Var(Missoes::acabou(a[0], a[1])); }},
	{"andando", [](const Args& a) -> Var { return Var(Missoes::andando(a[0], a[1])); }},
	{"gente_de", [](const Args& a) -> Var { return Var(Missoes::gente_de(a[0])); }},
	{"ha_gente", [](const Args& a) -> Var { return Var(Missoes::ha_gente(a[0], a[1])); }},
	{"precisam_de", [](const Args& a) -> Var { return Var(Missoes::precisam_de(a[0], a[1])); }},
	{"perder", [](const Args& a) -> Var { return (Missoes::perder(a[0], a[1]), Var()); }},
	{"ofertas", [](const Args& a) -> Var { return Var(Missoes::ofertas(a[0], a[1])); }},
	{"sorte", [](const Args& a) -> Var { return Var(Missoes::sorte(a[0], a[1])); }},
	{"chance_de_mentir", [](const Args& a) -> Var { return Var(Missoes::chance_de_mentir(a[0], a[1], a[2])); }},
	{"chance_de_intimidar", [](const Args& a) -> Var { return Var(Missoes::chance_de_intimidar(a[0], a[1])); }},
	{"chance", [](const Args& a) -> Var { return Var(Missoes::chance(a[0], a[1], a[2])); }},
	{"pode_escolher", [](const Args& a) -> Var { return Var(Missoes::pode_escolher(a[0], a[1])); }},
	{"aplicar", [](const Args& a) -> Var { return (Missoes::aplicar(a[0], a[1]), Var()); }},
	{"ir_para", [](const Args& a) -> Var { return a.size() <= 3 ? (Missoes::ir_para(a[0], a[1], a[2]), Var()) : (Missoes::ir_para(a[0], a[1], a[2], a[3]), Var()); }},
	{"esperou", [](const Args& a) -> Var { return Var(Missoes::esperou(a[0], a[1], a[2])); }},
	{"resultado", [](const Args& a) -> Var { return Var(Missoes::resultado(a[0], a[1])); }},
	{"rachar", [](const Args& a) -> Var { return Var(Missoes::rachar(a[0], a[1], a[2])); }},
	{"desconfiar", [](const Args& a) -> Var { return Var(Missoes::desconfiar(a[0], a[1], a[2])); }},
}, &Missoes::preparar);

}  // namespace doutor
