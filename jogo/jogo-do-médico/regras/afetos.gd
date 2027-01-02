extends RefCounted
# Quem gosta de quem: os puxa-sacos, os admiradores, os amores calados, as invejas e as implicâncias da vila.
# Só regras. Os pares e as falas estão em textos/afetos.json; quem mostra é vila/afetos.gd.
#
# regras/vida.gd já calcula um laço entre dois moradores pelas opiniões deles. Isso diz se combinam.
# Aqui entra o que opinião não explica, e que tem direção: Januário bajula o coronel, e o coronel nem repara.

const Vida = preload("res://regras/vida.gd")
const Preconceito = preload("res://regras/preconceito.gd")

const ARQUIVO := "res://textos/afetos.json"
# Quanto cada afeto empurra o laço entre os dois, e quanto do que você faz a um chega no outro.
const TIPOS := {
	"bajula": {"laco": 25, "eco": 0.3},
	"admira": {"laco": 20, "eco": 0.3},
	"ama": {"laco": 20, "eco": 0.3},
	"despeito": {"laco": -25, "eco": -0.2},
	"preconceito": {"laco": -30, "eco": 0.0},
}
const ECO_DE_CASADO := 0.4
const MAGOA := -10  # o eco sozinho não passa daqui: ninguém vira inimigo porque você ajudou um rival
const PALAVRA := 24  # o que um recado bem dado faz pelo laço de dois que se gostam
const DIAS_ENTRE_RECADOS := 3

# Os que puxam o saco do doutor enquanto ele está por cima.
const DO_DOUTOR: Array[String] = ["Nicolau", "Osorio", "Ambrosio", "Belmira", "Januario"]
const POR_CIMA := 75  # de fama: daqui para cima eles aparecem
const POR_BAIXO := 45  # daqui para baixo, somem
const CHANCE_DE_PUXAR := 0.35  # por noite, um de cada vez

static var tudo := {}


static func ler() -> Dictionary:
	if tudo.is_empty():
		tudo = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return tudo


# Os afetos que ainda valem: os dois moram aqui, e ninguém fez aquele acabar. Amor calado de quem casou acabou.
static func de(p: Object, quem: String) -> Array:
	return ler().afetos.filter(func(afeto: Dictionary) -> bool: return afeto.quem == quem and vale(p, afeto))


static func vale(p: Object, afeto: Dictionary) -> bool:
	if chave(afeto) in p.relacoes.acabou or not Vida.mora(p, afeto.quem) or not Vida.mora(p, afeto.por):
		return false
	return afeto.tipo != "ama" or [afeto.quem, afeto.por].all(func(id: String) -> bool: return p.povo.gente[id].estado != "casado")


static func chave(afeto: Dictionary) -> String:
	return afeto.quem + ">" + afeto.por


# O que soma ao laço dos dois, nos dois sentidos.
static func no_laco(p: Object, a: String, b: String) -> int:
	var soma := 0
	for afeto: Dictionary in ler().afetos:
		if [afeto.quem, afeto.por] in [[a, b], [b, a]] and not chave(afeto) in p.relacoes.acabou:
			soma += TIPOS[afeto.tipo].laco
	return soma


# --- O eco -------------------------------------------------------------------

# Você agradou ou ofendeu alguém, e quem gosta dessa pessoa soube. Devolve {"Ambrosio": 3, ...}.
# Só um passo: o eco não tem eco, senão uma grosseria daria a volta na vila inteira.
static func eco(p: Object, quem: String, quanto: int) -> Dictionary:
	var ouvem := {}
	if p.povo.is_empty() or not p.povo.gente.has(quem):
		return ouvem
	for afeto: Dictionary in ler().afetos:
		if afeto.por == quem and vale(p, afeto):
			ouvem[afeto.quem] = ate_a_magoa(p, afeto.quem, roundi(quanto * TIPOS[afeto.tipo].eco))
	var par: String = p.povo.gente[quem].com
	if par != "" and Vida.mora(p, par):
		ouvem[par] = ate_a_magoa(p, par, roundi(quanto * ECO_DE_CASADO))
	return ouvem


static func ate_a_magoa(p: Object, quem: String, soma: int) -> int:
	return maxi(soma, mini(0, MAGOA - p.afinidade(quem)))


# --- Os puxa-sacos do doutor -------------------------------------------------

static func amanhecer(p: Object) -> void:
	var puxam: Array = p.relacoes.puxa
	if p.fama < POR_BAIXO and not puxam.is_empty():
		for quem: String in puxam:
			if p.vivo(quem):
				p.intimidade[quem] = clampi(p.afinidade(quem) - 10, -100, 100)
		p.avisos.append("afeto:sumiram:" + puxam[0])
		puxam.clear()
	elif p.fama >= POR_CIMA:
		var novos := DO_DOUTOR.filter(func(quem: String) -> bool:
			return not quem in puxam and p.vivo(quem) and p.afinidade(quem) > -15 and Preconceito.estado(p, quem) != "aberto")
		if not novos.is_empty() and p.destino.randf() < CHANCE_DE_PUXAR:
			puxam.append(novos[0])
			p.avisos.append("afeto:chegou:" + novos[0])


# --- Dar uma mãozinha --------------------------------------------------------

static func pode_levar(p: Object, afeto: Dictionary) -> bool:
	return afeto.tipo == "ama" and chave(afeto) in p.relacoes.sabe and not Vida.em_cena(p, afeto.quem) and not Vida.em_cena(p, afeto.por) \
		and p.dia >= p.relacoes.disse.get(chave(afeto), 0)


# Um recado entre dois que se gostam. Com laço alto, regras/vida.gd faz o resto: namoro, data e casamento.
static func levar(p: Object, afeto: Dictionary) -> bool:
	p.relacoes.disse[chave(afeto)] = p.dia + DIAS_ENTRE_RECADOS
	var deu: bool = p.convencer()
	Vida.mudar_laco(p, afeto.quem, afeto.por, PALAVRA if deu else -4)
	p.conviver(afeto.quem, {"intimidade": 6 if deu else 1})
	return deu


# Discordar de quem implica com outro por preconceito. Dá para mudar a cabeça de alguém, mas essa pessoa não agradece.
static func discordar(p: Object, afeto: Dictionary) -> bool:
	p.relacoes.disse[chave(afeto)] = p.dia + DIAS_ENTRE_RECADOS
	var deu: bool = p.tentar_jeito("convencer", afeto.quem)
	if deu:
		p.relacoes.acabou.append(chave(afeto))
		Vida.mudar_laco(p, afeto.quem, afeto.por, 25)
		p.conviver(afeto.por, {"intimidade": 8, "honra": 2})
	else:
		p.aproximar(afeto.quem, -3)
	return deu


static func pode_discordar(p: Object, afeto: Dictionary) -> bool:
	return afeto.tipo == "preconceito" and chave(afeto) in p.relacoes.sabe and p.dia >= p.relacoes.disse.get(chave(afeto), 0)
