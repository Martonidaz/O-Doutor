extends RefCounted
# As regras da consulta. Aqui não há tela nem texto: só números e decisões.
# Os números são inventados para o jogo; não são dados médicos.

# De cada 100 pessoas com febre na vila, 30 têm maleita.
const CHANCE_INICIAL := 0.30
# De cada 100 pessoas COM maleita, 90 têm calafrio dia sim, dia não.
const CALAFRIO_SE_DOENTE := 0.90
# De cada 100 pessoas SEM maleita, 20 também têm esse calafrio.
const CALAFRIO_SE_OUTRA_FEBRE := 0.20
# O mesmo para o baço inchado, que só se percebe apalpando (medicina 2).
const BACO_SE_DOENTE := 0.70
const BACO_SE_OUTRA_FEBRE := 0.10
const PAGAMENTO := 10  # o que paga quem foi curado
# O que uma dose de quinino custa em cada nível de plantas, do 1 ao 5.
const CUSTO_DO_QUININO: Array[int] = [4, 2, 1, 1, 1]
const PRECO_DO_TONICO := 12
const TONICO_POR_NIVEL := 2  # ervas dão cor e gosto de remédio, e ele vende mais caro


# Teorema de Bayes: a chance de maleita depois de saber se há calafrio.
static func chance_de_maleita(tem_calafrio: bool) -> float:
	var sinal_se_doente := CALAFRIO_SE_DOENTE if tem_calafrio else 1.0 - CALAFRIO_SE_DOENTE
	var sinal_se_outra := CALAFRIO_SE_OUTRA_FEBRE if tem_calafrio else 1.0 - CALAFRIO_SE_OUTRA_FEBRE
	var doentes_com_sinal := CHANCE_INICIAL * sinal_se_doente
	var outros_com_sinal := (1.0 - CHANCE_INICIAL) * sinal_se_outra
	return doentes_com_sinal / (doentes_com_sinal + outros_com_sinal)


# Bayes de novo, partindo da chance que já se tinha antes da nova pista.
static func atualizar(chance: float, sinal_se_doente: float, sinal_se_outra: float) -> float:
	var doentes := chance * sinal_se_doente
	var outros := (1.0 - chance) * sinal_se_outra
	return doentes / (doentes + outros)


static func chance_com_baco(tem_calafrio: bool, inchado: bool) -> float:
	return atualizar(chance_de_maleita(tem_calafrio),
		BACO_SE_DOENTE if inchado else 1.0 - BACO_SE_DOENTE,
		BACO_SE_OUTRA_FEBRE if inchado else 1.0 - BACO_SE_OUTRA_FEBRE)


static func custo_do_quinino(plantas: int) -> int:
	return CUSTO_DO_QUININO[plantas - 1]


static func preco_do_tonico(plantas: int) -> int:
	return PRECO_DO_TONICO + TONICO_POR_NIVEL * (plantas - 1)


# Sorteia a verdade (doente) e depois a pista (calafrio), que depende dela.
static func sortear_paciente(dado: RandomNumberGenerator) -> Dictionary:
	var doente := dado.randf() < CHANCE_INICIAL
	var chance_do_calafrio := CALAFRIO_SE_DOENTE if doente else CALAFRIO_SE_OUTRA_FEBRE
	var chance_do_baco := BACO_SE_DOENTE if doente else BACO_SE_OUTRA_FEBRE
	return {
		"doente": doente,
		"calafrio": dado.randf() < chance_do_calafrio,
		"baco": dado.randf() < chance_do_baco,
	}


# O que cada escolha muda em dinheiro e honra. "acertou" diz se o remédio dado
# era o certo: o tônico nunca é, e quem admite não dá remédio nenhum (null).
static func resolver(acao: String, doente: bool, plantas := 1) -> Dictionary:
	match acao:
		"tratar":
			if doente:
				return {"acertou": true, "dinheiro": PAGAMENTO - custo_do_quinino(plantas), "honra": 10}
			return {"acertou": false, "dinheiro": -custo_do_quinino(plantas), "honra": -5}
		"admitir":
			return {"acertou": null, "dinheiro": 0, "honra": 3}
		"tonico":
			# Enganar quem estava mesmo doente pesa o dobro.
			return {"acertou": false, "dinheiro": preco_do_tonico(plantas), "honra": -20 if doente else -10}
	push_error("Ação desconhecida: " + acao)
	return {}
