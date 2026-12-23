extends RefCounted
# As regras da consulta. Aqui não há tela nem texto: só números e decisões.
# Os números são inventados para o jogo; não são dados médicos.

# De cada 100 pessoas com febre na vila, 30 têm maleita.
const CHANCE_INICIAL := 0.30
# De cada 100 pessoas COM maleita, 90 têm calafrio dia sim, dia não.
const CALAFRIO_SE_DOENTE := 0.90
# De cada 100 pessoas SEM maleita, 20 também têm esse calafrio.
const CALAFRIO_SE_OUTRA_FEBRE := 0.20


# Teorema de Bayes: a chance de maleita depois de saber se há calafrio.
static func chance_de_maleita(tem_calafrio: bool) -> float:
	var sinal_se_doente := CALAFRIO_SE_DOENTE if tem_calafrio else 1.0 - CALAFRIO_SE_DOENTE
	var sinal_se_outra := CALAFRIO_SE_OUTRA_FEBRE if tem_calafrio else 1.0 - CALAFRIO_SE_OUTRA_FEBRE
	var doentes_com_sinal := CHANCE_INICIAL * sinal_se_doente
	var outros_com_sinal := (1.0 - CHANCE_INICIAL) * sinal_se_outra
	return doentes_com_sinal / (doentes_com_sinal + outros_com_sinal)


# Sorteia a verdade (doente) e depois a pista (calafrio), que depende dela.
static func sortear_paciente(dado: RandomNumberGenerator) -> Dictionary:
	var doente := dado.randf() < CHANCE_INICIAL
	var chance_do_calafrio := CALAFRIO_SE_DOENTE if doente else CALAFRIO_SE_OUTRA_FEBRE
	return {"doente": doente, "calafrio": dado.randf() < chance_do_calafrio}


# O que cada escolha muda em dinheiro e honra. "acertou" diz se o remédio dado
# era o certo: o tônico nunca é, e quem admite não dá remédio nenhum (null).
static func resolver(acao: String, doente: bool) -> Dictionary:
	match acao:
		"tratar":
			# O quinino custa 4. O paciente curado paga 10.
			if doente:
				return {"acertou": true, "dinheiro": 6, "honra": 10}
			return {"acertou": false, "dinheiro": -4, "honra": -5}
		"admitir":
			return {"acertou": null, "dinheiro": 0, "honra": 3}
		"tonico":
			# Enganar quem estava mesmo doente pesa o dobro.
			return {"acertou": false, "dinheiro": 12, "honra": -20 if doente else -10}
	push_error("Ação desconhecida: " + acao)
	return {}
