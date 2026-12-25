extends RefCounted
# A capoeira: os golpes, o que cada um faz e quando a aula valeu.
# Só números, para dar para testar sem abrir o jogo. Quem ensina é vila/roda.gd.

# Um golpe por lição, nesta ordem. Os campos são os mesmos de regras/briga.gd, e mais três:
# "descanso" são os segundos até poder repetir, "volta" acerta quem estiver em roda, e "tonteia" tira o outro da luta por um instante.
const GOLPES: Array[Dictionary] = [
	{"id": "rasteira", "nome": "Rasteira", "gesto": "rasteira", "dano": 1, "folego": 14, "empurra": 1.5, "alcance": 1.9, "descanso": 4.0, "preparo": 0.16, "tonteia": 1.8},
	{"id": "meia_lua", "nome": "Meia-lua", "gesto": "meia_lua", "dano": 2, "folego": 20, "empurra": 4.0, "alcance": 2.3, "descanso": 7.0, "preparo": 0.2, "volta": true},
	{"id": "martelo", "nome": "Martelo", "gesto": "martelo", "dano": 3, "folego": 24, "empurra": 7.0, "alcance": 1.8, "descanso": 9.0, "preparo": 0.24},
]
const PARA_APRENDER := 3  # respostas certas
const PODE_ERRAR := 3
const CASTIGO := -20  # com honra menor que esta, o mestre não ensina
const CRIME := 1890  # o Código Penal deste ano pôs a capoeira de rua na lei: artigo 402
const SUSPEITA := 8  # o que a polícia pensa de quem joga na rua depois disso
const ESQUIVA_MAIS_BARATA := 0.5  # quem ginga gasta metade do fôlego para sair do caminho


# "seguir", "aprendeu" ou "amanha".
static func aula(certos: int, erros: int) -> String:
	if certos >= PARA_APRENDER:
		return "aprendeu"
	return "amanha" if erros >= PODE_ERRAR else "seguir"


# Por que o mestre não ensina agora, ou "" se ensina.
static func recusa(grau: int, honra: int, ja_treinou: bool, vida: int) -> String:
	if honra < CASTIGO:
		return "honra"
	if ja_treinou:
		return "amanha"
	if vida < 20:
		return "vida"
	return "sabe_tudo" if grau >= GOLPES.size() else ""


static func suspeita(ano: int) -> int:
	return SUSPEITA if ano >= CRIME else 0


# Quanto do descanso já passou, de 0 a 1: é o que a barrinha do golpe mostra.
static func pronto(golpe: int, falta: float) -> float:
	return 1.0 - clampf(falta / float(GOLPES[golpe].descanso), 0.0, 1.0)
