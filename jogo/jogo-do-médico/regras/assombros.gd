extends RefCounted
# As assombrações: o que pode acontecer numa noite, e com que chance. Ninguém é obrigado a viver nenhuma:
# dá para passar direto, ir embora no meio ou desligar todas nas opções.

const IDS: Array[String] = ["sino", "procissao", "poco", "tropel", "rede", "pegadas"]
const LUGARES := {
	"sino": Vector3(1.4, 0, -24.4),  # ao lado da porta da capela
	"procissao": Vector3(0.6, 0, -2),
	"poco": Vector3(-1.6, 0, 112.5),
	"tropel": Vector3(3, 0, 232),
	"rede": Vector3(-45, 0, 430),
	"pegadas": Vector3(-40, 0, 609.2),
}
const BASE := 40  # de cada cem noites
const COM_CACHACA := 20
const COM_FRAQUEZA := 15
const POR_ESCOLHA := 5  # quem acredita vê mais; quem explica vê menos
const VIVEU := "viveu"
const EXPLICOU := "explicou"


# A chance desta noite, de 10 a 90 em cem. Nunca é certeza, para um lado nem para o outro.
static func chance(marcas: Array, bebado: bool, fraco: bool) -> int:
	return clampi(BASE + (COM_CACHACA if bebado else 0) + (COM_FRAQUEZA if fraco else 0)
		+ POR_ESCOLHA * (quantos(marcas, VIVEU) - quantos(marcas, EXPLICOU)), 10, 90)


static func quantos(marcas: Array, como: String) -> int:
	return IDS.filter(func(id: String) -> bool: return marca(id, como) in marcas).size()


static func marca(id: String, como: String) -> String:
	return "assombro_%s_%s" % [id, como]


static func resolvido(id: String, marcas: Array) -> bool:
	return marca(id, VIVEU) in marcas or marca(id, EXPLICOU) in marcas


# Um número de 0 a 99 que depende só do lugar e da data. Fechar o jogo e abrir de novo não muda a sorte.
static func sorte(id: String, data: int) -> int:
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("%s em %d" % [id, data])
	return dado.randi_range(0, 99)


# As que podem aparecer nesta noite. Na rua da capela, uma de cada vez.
static func da_noite(data: int, marcas: Array, cem: int) -> Array[String]:
	var lista: Array[String] = []
	for id in IDS:
		if not resolvido(id, marcas) and sorte(id, data) < cem and not (id == "procissao" and "sino" in lista):
			lista.append(id)
	return lista


# Quantos segundos a voz leva para bater no fundo e voltar. O som anda 340 metros por segundo.
static func eco(metros: float) -> float:
	return 2.0 * metros / 340.0


# Quantos segundos leva o vai e vem de uma corda pendurada, com este comprimento em metros.
static func vaivem(comprimento: float) -> float:
	return TAU * sqrt(comprimento / 9.8)


# O que Bento pensa disso tudo, depois das seis.
static func fecho(marcas: Array) -> String:
	var viveu := quantos(marcas, VIVEU)
	var explicou := quantos(marcas, EXPLICOU)
	if viveu + explicou < IDS.size():
		return ""
	return "meio" if viveu == explicou else ("crente" if viveu > explicou else "cetico")
