extends RefCounted
# Os impostos do doutor. De sete em sete dias chega uma conta, e ela tem dia certo para ser paga.
# Atrasou, cresce. Cresceu demais, o fiscal vem buscar. Os textos estão em textos/impostos.json.

const Casa = preload("res://regras/casa.gd")
const Politica = preload("res://regras/politica.gd")
const Escambo = preload("res://regras/escambo.gd")

const PERIODO := 7  # dias entre uma conta e outra
const PRAZO := 4  # dias para pagar sem multa
const ALIQUOTA := 0.1  # a parte do que você ganhou na semana
const MINIMO := 2  # quem não ganhou nada paga isto
const DECIMA := 3  # o que o dono de uma casa paga a mais
const MULTA := 0.1  # uma vez só, no primeiro dia de atraso
const JUROS := 0.05  # a cada dia de atraso, sobre o que já se deve
const NA_PORTA := 5  # com tantos dias de atraso, o nome vai para a porta da coletoria
const PENHORA := 10  # e com tantos, o fiscal leva o que achar
const CHANCE_DA_MALHA := 30  # em cem, a chance de descobrirem quem declarou a metade
const CASTIGO := 3  # quem é pego paga três vezes o que escondeu
const MAIS_PRAZO := 3  # dias que o coletor dá a quem o convence


static func nova() -> Dictionary:
	return {"renda": 0, "contas": [], "malha": 0, "recados": []}


static func valor_da_conta(renda: int, tem_casa: bool) -> int:
	return maxi(MINIMO, ceili(renda * ALIQUOTA)) + (DECIMA if tem_casa else 0)


static func atraso(conta: Dictionary, dia: int) -> int:
	return maxi(0, dia - int(conta.vence))


# No prazo é o valor da conta. Depois entra a multa, e os juros de cada dia caem sobre o total do dia anterior.
static func hoje(conta: Dictionary, dia: int) -> int:
	var dias := atraso(conta, dia)
	if dias == 0:
		return conta.valor
	return ceili(conta.valor * (1.0 + MULTA) * pow(1.0 + JUROS, dias) - 0.0001)  # sem isto, 11,0000001 viraria 12


static func pagar(qual: int, partida: Object) -> bool:
	var conta: Dictionary = partida.fisco.contas[qual]
	var custo := hoje(conta, partida.dia)
	if partida.dinheiro < custo:
		return false
	partida.dinheiro -= custo
	partida.fisco.contas.remove_at(qual)
	if atraso(conta, partida.dia) == 0:
		partida.aplicar({"dinheiro": 0, "honra": 2, "fama": 1})
		partida.levantar_suspeita(-5)
	return true


# Declarar a metade: paga menos agora, e à noite alguém confere os livros.
static func metade(conta: Dictionary) -> int:
	return ceili(conta.valor / 2.0)


static func pode_esconder(qual: int, partida: Object) -> bool:
	var conta: Dictionary = partida.fisco.contas[qual]
	return atraso(conta, partida.dia) == 0 and partida.fisco.malha == 0 and partida.dinheiro >= metade(conta)


static func esconder(qual: int, partida: Object) -> bool:
	if not pode_esconder(qual, partida):
		return false
	var conta: Dictionary = partida.fisco.contas[qual]
	partida.dinheiro -= metade(conta)
	partida.fisco.malha = conta.valor - metade(conta)
	partida.fisco.contas.remove_at(qual)
	return true


# Uma tentativa por conta. Só adianta antes de o nome ir para a porta.
static func pode_pedir(conta: Dictionary) -> bool:
	return not conta.pediu and not conta.na_porta


static func pedir_prazo(qual: int, partida: Object) -> bool:
	var conta: Dictionary = partida.fisco.contas[qual]
	conta.pediu = true
	if not partida.convencer("coletoria"):
		return false
	conta.vence = maxi(conta.vence, partida.dia) + MAIS_PRAZO
	return true


# Roda quando o dia vira: quem declarou a metade é conferido, as contas atrasadas pesam, e a nova chega.
static func amanhecer(partida: Object) -> void:
	var fisco: Dictionary = partida.fisco
	fisco.recados = []
	conferir_livros(partida)
	for conta: Dictionary in fisco.contas.duplicate():
		var dias := atraso(conta, partida.dia)
		if dias >= PENHORA:
			penhorar(conta, partida)
		elif dias >= NA_PORTA and not conta.na_porta:
			conta.na_porta = true
			partida.aplicar({"dinheiro": 0, "honra": -4, "fama": -4})
			partida.levantar_suspeita(15, "imposto")
			recado("na_porta", {"valor": hoje(conta, partida.dia), "dias": PENHORA - dias}, partida)
		elif dias > 0:
			recado("atrasada", {"valor": hoje(conta, partida.dia), "dias": dias}, partida)
		elif conta.vence == partida.dia:
			recado("vence_hoje", {"valor": conta.valor}, partida)
	if partida.dia % PERIODO == 1:
		var valor := Politica.imposto(valor_da_conta(fisco.renda, Casa.e_dono(partida)), partida)
		if valor == 0:  # o bode comeu o livro
			fisco.renda = 0
			return
		fisco.contas.append({"valor": valor, "renda": fisco.renda, "dono": Casa.e_dono(partida), "chegou": partida.dia,
			"vence": partida.dia + PRAZO, "na_porta": false, "pediu": false})
		fisco.renda = 0
		recado("chegou", {"valor": valor, "dias": PRAZO}, partida)


static func recado(chave: String, dados: Dictionary, partida: Object) -> void:
	partida.fisco.recados.append({"chave": chave, "dados": dados})


static func conferir_livros(partida: Object) -> void:
	var escondido: int = partida.fisco.malha
	if escondido == 0:
		return
	partida.fisco.malha = 0
	if partida.dado.randf() * 100 >= CHANCE_DA_MALHA:
		return
	var castigo := escondido * CASTIGO
	# Vira uma conta nova, para pagar em dois dias: ninguém fica com dinheiro negativo.
	partida.fisco.contas.append({"valor": castigo, "renda": 0, "dono": false, "chegou": partida.dia, "vence": partida.dia + 2, "na_porta": false, "pediu": true})
	partida.levantar_suspeita(20, "imposto")
	partida.aplicar({"dinheiro": 0, "honra": -3, "fama": -2})
	recado("malha", {"valor": castigo}, partida)


# Primeiro o dinheiro, depois os bens, do mais caro para o mais barato. O que ainda faltar vira caso de polícia.
static func penhorar(conta: Dictionary, partida: Object) -> void:
	var falta := hoje(conta, partida.dia)
	var moedas := mini(partida.dinheiro, falta)
	partida.dinheiro -= moedas
	falta -= moedas
	var levados := []
	var bens := Escambo.bens(partida)
	bens.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.preco > b.preco)
	for bem: Dictionary in bens:
		if falta <= 0:
			break
		Escambo.tirar(bem, partida)
		falta -= Escambo.na_venda(bem)
		levados.append(bem.id)
	partida.fisco.contas.erase(conta)
	if falta > 0:
		partida.levantar_suspeita(40, "imposto")
	recado("penhora_e_policia" if falta > 0 else "penhora", {"valor": moedas, "levados": levados}, partida)


static func dias_ate_a_conta(dia: int) -> int:
	return PERIODO - (dia - 1) % PERIODO
