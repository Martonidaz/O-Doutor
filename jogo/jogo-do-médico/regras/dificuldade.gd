extends RefCounted
# A dificuldade de cada pessoa: como ela briga, o quanto resiste a cada conversa e o que traz no bolso.
# Só números, para dar para testar sem abrir o jogo. A dos bichos está em regras/feras.gd.
#
# De qualquer parte do jogo:
#     Dificuldade.de("Zefa").intimidar     quantos pontos ela tira da chance de meter medo nela
#     Dificuldade.briga(ficha)             os números de briga de uma ficha
#
# "persuadir", "convencer", "mentir" e "intimidar" são pontos de cem que saem da chance do médico.
# Com número negativo, a pessoa é mais fácil do que as outras. "persuadir" vale no meio de uma briga,
# e "convencer", numa conversa.
# "forca" soma na vida e no dano. "bolso" são as moedas, da menor à maior, e "leva" vai para a despensa.
# "luta" é o estilo. A lista é a mesma da animação, em textos/tracos.json.

# Os estilos mudam o que o jogador precisa fazer. "vida" soma. "dano", "espera" e "passo" multiplicam.
# "preparo": segundos entre armar o golpe e bater, que é o tempo de se defender.
# "emenda": a chance de um golpe puxar outro. "guarda": soma na chance de ele segurar o seu.
const ESTILOS := {
	"murro": {"vida": 0, "dano": 1.0, "preparo": 0.55, "espera": 1.0, "emenda": 0.35, "guarda": 0.0, "passo": 1.0},
	"touro": {"vida": 2, "dano": 1.35, "preparo": 0.7, "espera": 1.3, "emenda": 0.15, "guarda": -0.05, "passo": 0.85},
	"galo": {"vida": -1, "dano": 0.8, "preparo": 0.45, "espera": 0.75, "emenda": 0.5, "guarda": -0.05, "passo": 1.1},
	"gato": {"vida": -1, "dano": 0.9, "preparo": 0.45, "espera": 0.9, "emenda": 0.35, "guarda": 0.12, "passo": 1.15},
	"capoeira": {"vida": 0, "dano": 1.1, "preparo": 0.48, "espera": 0.9, "emenda": 0.5, "guarda": 0.05, "passo": 1.1},
	"encolhido": {"vida": -1, "dano": 0.7, "preparo": 0.65, "espera": 1.5, "emenda": 0.1, "guarda": 0.2, "passo": 0.9},
	"faca": {"vida": 0, "dano": 1.25, "preparo": 0.5, "espera": 1.0, "emenda": 0.25, "guarda": 0.0, "passo": 1.05},
	"bengala": {"vida": -1, "dano": 1.0, "preparo": 0.65, "espera": 1.25, "emenda": 0.1, "guarda": 0.1, "passo": 0.75},
	"matuto": {"vida": 1, "dano": 1.1, "preparo": 0.62, "espera": 1.1, "emenda": 0.2, "guarda": 0.0, "passo": 0.95},
	"manso": {"vida": 0, "dano": 0.6, "preparo": 0.68, "espera": 1.6, "emenda": 0.05, "guarda": 0.1, "passo": 0.9},
	"moleque": {"vida": -1, "dano": 0.7, "preparo": 0.42, "espera": 0.7, "emenda": 0.45, "guarda": -0.1, "passo": 1.15},
}
const POR_FORCA := 0.1  # cada ponto de força muda o dano em um décimo
const JEITOS: Array[String] = ["persuadir", "convencer", "mentir", "intimidar"]
# Quem ninguém conhece. Serve para as contas que não são com uma pessoa só, como um discurso.
const NEUTRA := {"luta": "murro", "forca": 0, "persuadir": 0, "convencer": 0, "mentir": 0, "intimidar": 0, "bolso": Vector2i(1, 6)}
const ESTRANHO := 10  # quem não está na lista varia até isto, para mais ou para menos
# Quem é mandado para matar não briga feito menino, e o rapaz nervoso não briga feito touro. As chaves são os humores de regras/briga.gd.
const ESTILOS_DO_HUMOR := {
	"frio": ["murro", "touro", "faca", "capoeira", "gato"],
	"medroso": ["encolhido", "manso", "moleque", "matuto", "galo"],
}
const BOLSOS: Array[Vector2i] = [Vector2i(0, 2), Vector2i(1, 4), Vector2i(1, 6), Vector2i(2, 7), Vector2i(4, 10)]

# A chave é o id que o jogo usa. "apelidos", em textos/aparencias.json, liga o id ao nome inteiro.
const GENTE := {
	"Juca": {"luta": "moleque", "forca": 0, "persuadir": -10, "convencer": -8, "mentir": -10, "intimidar": 0, "bolso": Vector2i(2, 7)},  # tropeiro, bom de conversa
	"Joao": {"luta": "moleque", "forca": -1, "persuadir": -12, "convencer": -12, "mentir": 15, "intimidar": -5, "bolso": Vector2i(0, 3)},  # mentiroso conhece mentira
	"Zefa": {"luta": "touro", "forca": 1, "persuadir": 0, "convencer": 6, "mentir": 12, "intimidar": 18, "bolso": Vector2i(1, 4), "leva": {"ervas": 2}},  # rezadeira não tem medo de doutor
	"Inacia": {"luta": "moleque", "forca": -1, "persuadir": -4, "convencer": 4, "mentir": 18, "intimidar": 6, "bolso": Vector2i(0, 2)},  # pergunta tudo duas vezes
	"Inácia, moça": {"luta": "gato", "forca": 0, "persuadir": -2, "convencer": 6, "mentir": 20, "intimidar": 10, "bolso": Vector2i(1, 5)},
	"Doutora Inácia": {"luta": "murro", "forca": 0, "persuadir": 0, "convencer": 8, "mentir": 24, "intimidar": 14, "bolso": Vector2i(4, 10), "leva": {"ervas": 1}},
	"Elias": {"luta": "manso", "forca": 0, "persuadir": -14, "convencer": 4, "mentir": 10, "intimidar": 12, "bolso": Vector2i(1, 5)},  # perdoa depressa, mas tem fé
	"Cônego Teles": {"luta": "encolhido", "forca": 0, "persuadir": 6, "convencer": 14, "mentir": 16, "intimidar": 2, "bolso": Vector2i(8, 18)},
	"Honorio": {"luta": "galo", "forca": 1, "persuadir": 16, "convencer": 20, "mentir": 14, "intimidar": 22, "bolso": Vector2i(12, 24)},  # manda mais do que escuta
	"Teodorico": {"luta": "faca", "forca": 2, "persuadir": 20, "convencer": 22, "mentir": 18, "intimidar": 24, "bolso": Vector2i(12, 26)},  # foi à guerra
	"Hermengarda": {"luta": "manso", "forca": 0, "persuadir": 18, "convencer": 18, "mentir": 25, "intimidar": 25, "bolso": Vector2i(14, 28)},  # a mais difícil do sertão
	"Florencio": {"luta": "galo", "forca": -1, "persuadir": -10, "convencer": -12, "mentir": -6, "intimidar": -14, "bolso": Vector2i(6, 14)},  # concorda com o último que falou
	"Tiburcio": {"luta": "moleque", "forca": -1, "persuadir": -8, "convencer": -4, "mentir": 16, "intimidar": -16, "bolso": Vector2i(3, 9)},  # vende opinião e tem medo de dono
	"Nicolau": {"luta": "touro", "forca": 0, "persuadir": -6, "convencer": 10, "mentir": 20, "intimidar": -4, "bolso": Vector2i(6, 15), "leva": {"acucar": 1}},  # negociante
	"Celeste": {"luta": "manso", "forca": 0, "persuadir": -12, "convencer": 12, "mentir": 22, "intimidar": 20, "bolso": Vector2i(0, 2)},  # só teme a Deus
	"Salustiano": {"luta": "gato", "forca": -1, "persuadir": -8, "convencer": 8, "mentir": 25, "intimidar": -10, "bolso": Vector2i(3, 10), "leva": {"aguardente": 1}},  # quem engana não se engana
	"Tonho": {"luta": "matuto", "forca": 0, "persuadir": -10, "convencer": -12, "mentir": -6, "intimidar": 2, "bolso": Vector2i(1, 5)},  # deve a vida ao doutor
	"Rita": {"luta": "matuto", "forca": 1, "persuadir": 0, "convencer": 4, "mentir": 14, "intimidar": 8, "bolso": Vector2i(1, 5), "leva": {"sebo": 1}},  # sabe da roupa suja de todos
	"Firmino": {"luta": "touro", "forca": 3, "persuadir": 14, "convencer": 18, "mentir": 10, "intimidar": 20, "bolso": Vector2i(2, 7)},  # ferreiro, não confia em médico
	"Belmira": {"luta": "touro", "forca": 0, "persuadir": -8, "convencer": -10, "mentir": 8, "intimidar": -2, "bolso": Vector2i(2, 6), "leva": {"acucar": 1}},  # troca tudo por uma notícia
	"Chico": {"luta": "encolhido", "forca": -1, "persuadir": -6, "convencer": -6, "mentir": -12, "intimidar": -12, "bolso": Vector2i(0, 1)},  # retirante, tem medo da rua
	"Quiteria": {"luta": "bengala", "forca": 0, "persuadir": 4, "convencer": 10, "mentir": 10, "intimidar": 16, "bolso": Vector2i(0, 3), "leva": {"ervas": 2}},
	"Bastiao": {"luta": "touro", "forca": 2, "persuadir": 0, "convencer": 2, "mentir": 14, "intimidar": 10, "bolso": Vector2i(1, 5)},  # conhece gente falsa pelo cheiro
	"Luzia": {"luta": "gato", "forca": 0, "persuadir": 4, "convencer": 12, "mentir": 20, "intimidar": 10, "bolso": Vector2i(2, 6)},  # professora
	"Januario": {"luta": "galo", "forca": 1, "persuadir": 8, "convencer": 10, "mentir": 6, "intimidar": -8, "bolso": Vector2i(3, 9), "leva": {"couro_miudo": 1}},  # vive com medo do patrão
	"Nazinha": {"luta": "bengala", "forca": -1, "persuadir": -10, "convencer": -4, "mentir": 6, "intimidar": 20, "bolso": Vector2i(0, 2)},  # na idade dela, medo de quê
	"Zulmira": {"luta": "matuto", "forca": 0, "persuadir": 0, "convencer": 4, "mentir": 10, "intimidar": 4, "bolso": Vector2i(1, 5)},
	"Tiao": {"luta": "capoeira", "forca": 1, "persuadir": -2, "convencer": -6, "mentir": -4, "intimidar": 0, "bolso": Vector2i(0, 3), "leva": {"acucar": 1}},
	"Perpetua": {"luta": "manso", "forca": 0, "persuadir": 4, "convencer": 8, "mentir": 8, "intimidar": 4, "bolso": Vector2i(1, 4)},
	"Osorio": {"luta": "encolhido", "forca": -1, "persuadir": -6, "convencer": -14, "mentir": -8, "intimidar": -6, "bolso": Vector2i(0, 12)},  # aposta até na sua palavra
	"Filo": {"luta": "gato", "forca": 0, "persuadir": -4, "convencer": -6, "mentir": -10, "intimidar": -4, "bolso": Vector2i(1, 5)},  # noiva, quer acreditar
	"Damasio": {"luta": "faca", "forca": 2, "persuadir": 16, "convencer": 16, "mentir": 6, "intimidar": 18, "bolso": Vector2i(2, 6), "leva": {"couro_miudo": 2}},  # vaqueiro, trata-se com pólvora
	"Iria": {"luta": "encolhido", "forca": -1, "persuadir": -6, "convencer": 0, "mentir": 4, "intimidar": -14, "bolso": Vector2i(0, 2)},  # vive assustada
	"Seu Amaro, o marido": {"luta": "murro", "forca": 2, "persuadir": 18, "convencer": 20, "mentir": 10, "intimidar": 6, "bolso": Vector2i(2, 7), "leva": {"aguardente": 1}},
	"Venancio": {"luta": "capoeira", "forca": 0, "persuadir": -10, "convencer": -8, "mentir": -4, "intimidar": 0, "bolso": Vector2i(1, 5)},
	"Socorro": {"luta": "murro", "forca": 2, "persuadir": -2, "convencer": 2, "mentir": 6, "intimidar": 8, "bolso": Vector2i(0, 3)},  # carrega água para três famílias
	"Ambrosio": {"luta": "manso", "forca": -1, "persuadir": -8, "convencer": -2, "mentir": 4, "intimidar": -12, "bolso": Vector2i(1, 4), "leva": {"aguardente": 1}},  # sacristão
	"Ze": {"luta": "galo", "forca": -1, "persuadir": -4, "convencer": -10, "mentir": -14, "intimidar": 4, "bolso": Vector2i(0, 2), "leva": {"aguardente": 1}},
	"Neves": {"luta": "matuto", "forca": 0, "persuadir": 6, "convencer": 8, "mentir": 12, "intimidar": 10, "bolso": Vector2i(2, 6)},
	"Cravina": {"luta": "murro", "forca": 1, "persuadir": 6, "convencer": 6, "mentir": 14, "intimidar": 12, "bolso": Vector2i(3, 9)},
	"Vintém": {"luta": "moleque", "forca": -1, "persuadir": -6, "convencer": -6, "mentir": 8, "intimidar": -4, "bolso": Vector2i(0, 2)},
	"Faísca": {"luta": "capoeira", "forca": 0, "persuadir": 0, "convencer": -2, "mentir": 10, "intimidar": 4, "bolso": Vector2i(0, 2)},
	"Gravura": {"luta": "encolhido", "forca": -1, "persuadir": -8, "convencer": -4, "mentir": 2, "intimidar": -12, "bolso": Vector2i(0, 1)},
	"Sete-Bolsos": {"luta": "touro", "forca": 0, "persuadir": -4, "convencer": 0, "mentir": 12, "intimidar": 0, "bolso": Vector2i(1, 7)},  # o nome já diz
	"Raimundo": {"luta": "matuto", "forca": 0, "persuadir": -8, "convencer": -4, "mentir": -4, "intimidar": -6, "bolso": Vector2i(0, 3)},
	"Raimundo, doente": {"luta": "matuto", "forca": -1, "persuadir": -12, "convencer": -10, "mentir": -6, "intimidar": -12, "bolso": Vector2i(0, 2)},
	"Das Dores, menina": {"luta": "encolhido", "forca": -1, "persuadir": -8, "convencer": -4, "mentir": 0, "intimidar": -12, "bolso": Vector2i(0, 0)},
	"Das Dores": {"luta": "gato", "forca": 0, "persuadir": 0, "convencer": 2, "mentir": 8, "intimidar": 4, "bolso": Vector2i(1, 4)},
	"Ismael, menino": {"luta": "moleque", "forca": -1, "persuadir": -10, "convencer": -8, "mentir": -8, "intimidar": -8, "bolso": Vector2i(0, 0)},
	"Ismael, 12 anos": {"luta": "moleque", "forca": -1, "persuadir": -4, "convencer": -2, "mentir": 2, "intimidar": -4, "bolso": Vector2i(0, 1)},
	"Ismael": {"luta": "murro", "forca": 1, "persuadir": 2, "convencer": 4, "mentir": 10, "intimidar": 8, "bolso": Vector2i(1, 5)},
	"O menino": {"luta": "moleque", "forca": -1, "persuadir": -10, "convencer": -10, "mentir": -10, "intimidar": -12, "bolso": Vector2i(0, 0)},
	"Um tropeiro": {"luta": "faca", "forca": 1, "persuadir": 4, "convencer": 6, "mentir": 12, "intimidar": 10, "bolso": Vector2i(3, 10), "leva": {"couro_miudo": 1}},  # tropeiro
	"Capitão Sereno": {"luta": "faca", "forca": 2, "persuadir": 8, "convencer": 12, "mentir": 20, "intimidar": 25, "bolso": Vector2i(10, 22), "leva": {"couro_de_veado": 1}},  # chefe de cangaço
	"Rosa Punhal": {"luta": "faca", "forca": 1, "persuadir": 12, "convencer": 10, "mentir": 18, "intimidar": 22, "bolso": Vector2i(5, 14)},
	"Pé-de-Vento": {"luta": "gato", "forca": 0, "persuadir": -4, "convencer": 0, "mentir": 6, "intimidar": 2, "bolso": Vector2i(2, 8)},
	"Boca-Miúda": {"luta": "touro", "forca": 3, "persuadir": 10, "convencer": 4, "mentir": -6, "intimidar": 18, "bolso": Vector2i(2, 8)},  # forte e fácil de enganar
	"Tião Navalha": {"luta": "faca", "forca": 1, "persuadir": 18, "convencer": 16, "mentir": 14, "intimidar": 20, "bolso": Vector2i(4, 12)},
	"Cabo Nonato": {"luta": "murro", "forca": 1, "persuadir": 2, "convencer": 6, "mentir": 4, "intimidar": 8, "bolso": Vector2i(2, 7)},
	"Comendador Eustáquio": {"luta": "galo", "forca": 0, "persuadir": 12, "convencer": 18, "mentir": 12, "intimidar": 4, "bolso": Vector2i(14, 28)},
	"Leôncio Brandão": {"luta": "murro", "forca": 0, "persuadir": 14, "convencer": 20, "mentir": 24, "intimidar": 12, "bolso": Vector2i(10, 22)},
	"Doutor Anselmo": {"luta": "murro", "forca": 0, "persuadir": 6, "convencer": 14, "mentir": 22, "intimidar": 4, "bolso": Vector2i(6, 16), "leva": {"ervas": 1}},
	"Teresa, aos doze anos": {"luta": "moleque", "forca": -1, "persuadir": -4, "convencer": 0, "mentir": 8, "intimidar": 2, "bolso": Vector2i(0, 1)},
	"Bento, aos doze anos": {"luta": "moleque", "forca": -1, "persuadir": -4, "convencer": 0, "mentir": 8, "intimidar": 2, "bolso": Vector2i(0, 1)},
	"Uma moça de bigode": {"luta": "galo", "forca": 0, "persuadir": -2, "convencer": 2, "mentir": 14, "intimidar": 8, "bolso": Vector2i(1, 5)},
	"Clara Vidal": {"luta": "murro", "forca": 0, "persuadir": 4, "convencer": 10, "mentir": 18, "intimidar": 12, "bolso": Vector2i(4, 10)},
	"Uma velha": {"luta": "bengala", "forca": -1, "persuadir": -6, "convencer": -2, "mentir": 4, "intimidar": 10, "bolso": Vector2i(0, 2)},
	"Um romeiro": {"luta": "encolhido", "forca": 0, "persuadir": -12, "convencer": -8, "mentir": -12, "intimidar": 4, "bolso": Vector2i(0, 3)},
	"O tenente": {"luta": "murro", "forca": 1, "persuadir": 10, "convencer": 14, "mentir": 12, "intimidar": 20, "bolso": Vector2i(4, 11)},
	"Uma mãe": {"luta": "matuto", "forca": 0, "persuadir": -4, "convencer": 0, "mentir": 2, "intimidar": 6, "bolso": Vector2i(0, 3)},
	"Mestre Quirino": {"luta": "capoeira", "forca": 0, "persuadir": -8, "convencer": 0, "mentir": 14, "intimidar": 18, "bolso": Vector2i(0, 4)},
	"Tia Bernarda": {"luta": "touro", "forca": 1, "persuadir": 0, "convencer": 4, "mentir": 12, "intimidar": 14, "bolso": Vector2i(1, 5)},
	"Seu Anselmo": {"luta": "gato", "forca": 0, "persuadir": 0, "convencer": 4, "mentir": 8, "intimidar": 4, "bolso": Vector2i(2, 6)},
	"Rufina": {"luta": "capoeira", "forca": 1, "persuadir": 2, "convencer": 4, "mentir": 10, "intimidar": 12, "bolso": Vector2i(1, 5)},
	"Sabino": {"luta": "touro", "forca": 2, "persuadir": 8, "convencer": 8, "mentir": 6, "intimidar": 14, "bolso": Vector2i(1, 5)},
	"Rodolfo Teófilo": {"luta": "encolhido", "forca": -1, "persuadir": 2, "convencer": 16, "mentir": 22, "intimidar": 14, "bolso": Vector2i(3, 8)},
	"José Napoleão": {"luta": "murro", "forca": 2, "persuadir": 6, "convencer": 10, "mentir": 12, "intimidar": 22, "bolso": Vector2i(1, 5)},
	"Tia Simoa": {"luta": "murro", "forca": 1, "persuadir": 4, "convencer": 10, "mentir": 14, "intimidar": 20, "bolso": Vector2i(1, 4)},
	"Chico da Matilde": {"luta": "capoeira", "forca": 2, "persuadir": 4, "convencer": 8, "mentir": 12, "intimidar": 24, "bolso": Vector2i(1, 5)},  # fechou um porto
	"Joana": {"luta": "gato", "forca": 0, "persuadir": 2, "convencer": 4, "mentir": 6, "intimidar": 4, "bolso": Vector2i(0, 3)},
	"O filho de Joana": {"luta": "moleque", "forca": -1, "persuadir": -8, "convencer": -8, "mentir": -6, "intimidar": -10, "bolso": Vector2i(0, 0)},
	"um vaqueiro": {"luta": "matuto", "forca": 1, "persuadir": 0, "convencer": 0, "mentir": -2, "intimidar": 6, "bolso": Vector2i(1, 5), "leva": {"couro_miudo": 1}},
	"uma moça": {"luta": "gato", "forca": 0, "persuadir": 0, "convencer": 2, "mentir": 4, "intimidar": 0, "bolso": Vector2i(0, 3)},
	"Seu Libório": {"luta": "encolhido", "forca": -1, "persuadir": -6, "convencer": -4, "mentir": -4, "intimidar": -4, "bolso": Vector2i(0, 3)},
	"Gaudêncio": {"luta": "galo", "forca": 1, "persuadir": 8, "convencer": 6, "mentir": 0, "intimidar": 2, "bolso": Vector2i(3, 9)},
	"Major Cipriano": {"luta": "murro", "forca": 1, "persuadir": 12, "convencer": 14, "mentir": 10, "intimidar": 14, "bolso": Vector2i(8, 18)},
	"Beata Umbelina": {"luta": "encolhido", "forca": -1, "persuadir": 10, "convencer": 16, "mentir": -6, "intimidar": 12, "bolso": Vector2i(1, 4)},
	"Zé Mandacaru": {"luta": "faca", "forca": 2, "persuadir": 14, "convencer": 10, "mentir": 10, "intimidar": 20, "bolso": Vector2i(3, 10), "leva": {"couro_miudo": 1}},
	"Sem-Sombra": {"luta": "gato", "forca": 0, "persuadir": 20, "convencer": 18, "mentir": 20, "intimidar": 25, "bolso": Vector2i(4, 12)},
	"Dona Cicuta": {"luta": "faca", "forca": 0, "persuadir": 12, "convencer": 14, "mentir": 24, "intimidar": 16, "bolso": Vector2i(4, 12), "leva": {"ervas": 3}},
	"Gonçalo": {"luta": "touro", "forca": 1, "persuadir": -2, "convencer": 2, "mentir": 4, "intimidar": 8, "bolso": Vector2i(1, 5), "leva": {"couro_miudo": 1}},
	"Dimas": {"luta": "matuto", "forca": -1, "persuadir": -8, "convencer": -8, "mentir": -12, "intimidar": -6, "bolso": Vector2i(0, 2)},
	"Beppe Rossi": {"luta": "galo", "forca": 0, "persuadir": -6, "convencer": -4, "mentir": 4, "intimidar": 2, "bolso": Vector2i(3, 8)},
	"Dona Chiquinha do Serro": {"luta": "matuto", "forca": 1, "persuadir": -4, "convencer": 0, "mentir": 6, "intimidar": 6, "bolso": Vector2i(2, 7)},
	"Mestre Bilal": {"luta": "murro", "forca": 0, "persuadir": 4, "convencer": 10, "mentir": 18, "intimidar": 16, "bolso": Vector2i(2, 6)},
	"Dona Ifigênia": {"luta": "touro", "forca": 2, "persuadir": 2, "convencer": 4, "mentir": 8, "intimidar": 14, "bolso": Vector2i(2, 6)},
	"Seu Jacó Benchimol": {"luta": "manso", "forca": 0, "persuadir": -4, "convencer": 8, "mentir": 16, "intimidar": 0, "bolso": Vector2i(6, 15)},
	"Dona Genoveva Prates": {"luta": "murro", "forca": 0, "persuadir": 8, "convencer": 12, "mentir": 14, "intimidar": 12, "bolso": Vector2i(5, 12)},
	"Mister Reed": {"luta": "murro", "forca": 0, "persuadir": 4, "convencer": 6, "mentir": 2, "intimidar": 6, "bolso": Vector2i(8, 18)},
	"Dona Jaci Kariri": {"luta": "gato", "forca": 0, "persuadir": 0, "convencer": 6, "mentir": 16, "intimidar": 16, "bolso": Vector2i(0, 3), "leva": {"ervas": 2}},
	"Seu Manuel Padeiro": {"luta": "touro", "forca": 1, "persuadir": -4, "convencer": -2, "mentir": 2, "intimidar": 4, "bolso": Vector2i(2, 7), "leva": {"acucar": 1}},
	"Dona Zoraide": {"luta": "gato", "forca": 0, "persuadir": 4, "convencer": 6, "mentir": 24, "intimidar": 4, "bolso": Vector2i(3, 9)},
	"Seu Zeferino": {"luta": "faca", "forca": 1, "persuadir": 4, "convencer": 4, "mentir": 8, "intimidar": 10, "bolso": Vector2i(2, 7), "leva": {"couro_miudo": 2}},
	"Donana": {"luta": "bengala", "forca": -1, "persuadir": -4, "convencer": 2, "mentir": 8, "intimidar": 12, "bolso": Vector2i(0, 3)},
	"Zabelê": {"luta": "faca", "forca": 0, "persuadir": 2, "convencer": 4, "mentir": 10, "intimidar": 12, "bolso": Vector2i(1, 5)},
	"Mestra Amália": {"luta": "manso", "forca": 0, "persuadir": -2, "convencer": 4, "mentir": 10, "intimidar": 6, "bolso": Vector2i(1, 5)},
	"Mestre Aniceto": {"luta": "capoeira", "forca": 1, "persuadir": -4, "convencer": 0, "mentir": 8, "intimidar": 14, "bolso": Vector2i(1, 4)},
	"Um homem de longe": {"luta": "faca", "forca": 1, "persuadir": 14, "convencer": 14, "mentir": 18, "intimidar": 20, "bolso": Vector2i(6, 14)},
	# Os valentes de cada cidade, pelo id de textos/rixas.json.
	"trovoada": {"luta": "touro", "forca": 2, "persuadir": 8, "convencer": 8, "mentir": -4, "intimidar": 22, "bolso": Vector2i(3, 9)},
	"ferro": {"luta": "touro", "forca": 3, "persuadir": 10, "convencer": 10, "mentir": 6, "intimidar": 24, "bolso": Vector2i(3, 8)},
	"sete": {"luta": "faca", "forca": 1, "persuadir": 14, "convencer": 12, "mentir": 16, "intimidar": 20, "bolso": Vector2i(4, 11)},
	"mare": {"luta": "galo", "forca": 1, "persuadir": 4, "convencer": 2, "mentir": -6, "intimidar": 12, "bolso": Vector2i(1, 7), "leva": {"aguardente": 1}},
	"canhao": {"luta": "murro", "forca": 3, "persuadir": 18, "convencer": 16, "mentir": 12, "intimidar": 25, "bolso": Vector2i(5, 12)},
	# Quem só tem ofício.
	"o guarda": {"luta": "murro", "forca": 1, "persuadir": 8, "convencer": 12, "mentir": 4, "intimidar": 16, "bolso": Vector2i(2, 7)},
	"um feirante": {"luta": "matuto", "forca": 0, "persuadir": -4, "convencer": 0, "mentir": 12, "intimidar": -2, "bolso": Vector2i(4, 11)},
	"um menino": {"luta": "moleque", "forca": -1, "persuadir": -8, "convencer": -8, "mentir": -4, "intimidar": -8, "bolso": Vector2i(0, 1)},
	"um músico": {"luta": "gato", "forca": -1, "persuadir": -8, "convencer": -6, "mentir": -4, "intimidar": -6, "bolso": Vector2i(1, 5)},
	"quem dança": {"luta": "capoeira", "forca": 0, "persuadir": -10, "convencer": -8, "mentir": -6, "intimidar": -2, "bolso": Vector2i(1, 4)},
	# Os bêbados do boteco, pelo id de textos/acasos.json. Zé está lá em cima.
	"Gaspar": {"luta": "galo", "forca": 0, "persuadir": -6, "convencer": -4, "mentir": -10, "intimidar": 6, "bolso": Vector2i(0, 3), "leva": {"aguardente": 1}},
	"Belarmino": {"luta": "encolhido", "forca": -1, "persuadir": -12, "convencer": -8, "mentir": -6, "intimidar": -10, "bolso": Vector2i(1, 4)},
	"Deodato": {"luta": "touro", "forca": 2, "persuadir": 8, "convencer": 4, "mentir": -12, "intimidar": 16, "bolso": Vector2i(0, 2)},
}


# A ficha de alguém. Um nome que não está na lista ganha uma ficha própria, sempre a mesma.
static func de(quem: String) -> Dictionary:
	if quem == "":
		return NEUTRA
	return GENTE[quem] if GENTE.has(quem) else de_estranho(hash(quem))


# Cada conta lê um pedaço diferente do mesmo número: é como tirar vários dados de uma semente só.
static func de_estranho(semente: int, humor := "") -> Dictionary:
	var estilos: Array = ESTILOS_DO_HUMOR.get(humor, ESTILOS.keys())
	var ficha := {"luta": estilos[sorteio(semente, 0) % estilos.size()], "forca": sorteio(semente, 1) % 4 - 1}
	for i in JEITOS.size():
		ficha[JEITOS[i]] = sorteio(semente, 2 + i) % (2 * ESTRANHO + 1) - ESTRANHO
	ficha["bolso"] = BOLSOS[sorteio(semente, 6) % BOLSOS.size()]
	return ficha


# Um gerador congruente: multiplica, divide por um número primo e fica com o resto. Cada volta embaralha mais,
# e a mesma semente dá sempre os mesmos números.
static func sorteio(semente: int, qual: int) -> int:
	var n := absi(semente) % 2147483646 + 1
	for volta in qual + 4:
		n = n * 48271 % 2147483647
	return n


# Os números do estilo, já com a força. "fraqueza" vai de 0, com saúde, a 1, muito doente:
# tira até 2 de vida, 40% do dano e 30% do passo, e deixa a espera entre os golpes até 50% maior.
static func briga(ficha: Dictionary, fraqueza := 0.0) -> Dictionary:
	var estilo: Dictionary = ESTILOS[ficha.luta]
	return estilo.merged({
		"vida": int(estilo.vida) + int(ficha.forca) - roundi(2.0 * fraqueza),
		"dano": float(estilo.dano) * (1.0 + POR_FORCA * int(ficha.forca)) * (1.0 - 0.4 * fraqueza),
		"espera": float(estilo.espera) * (1.0 + 0.5 * fraqueza),
		"passo": float(estilo.passo) * (1.0 - 0.3 * fraqueza),
	}, true)


# A vida de quem tem "vida" num dia comum. Ninguém cai com menos de dois golpes.
static func vida(base: int, ficha: Dictionary, fraqueza := 0.0) -> int:
	return maxi(2, base + int(briga(ficha, fraqueza).vida))


# "jeito" pode ser o de uma conversa ou o de uma briga. Pedir desculpa é um modo de persuadir.
static func resiste(ficha: Dictionary, jeito: String) -> int:
	return int(ficha.get("persuadir" if jeito == "desculpar" else jeito, 0))


# Quem foi roubado há pouco não juntou nada de novo. De quem ninguém conhece não há como saber.
static func tem_no_bolso(quem: String, partida: Object) -> bool:
	return quem == "" or partida.aconteceu("cometeu_roubo", quem, partida.Crimes.DIAS_ENTRE_ROUBOS) == 0


# Esvazia o bolso de quem caiu. As moedas são sorteadas entre os dois números da ficha, e o resto vai para a despensa.
static func esvaziar(ficha: Dictionary, partida: Object) -> Dictionary:
	var moedas: int = partida.dado.randi_range(ficha.bolso.x, ficha.bolso.y)
	partida.dinheiro += moedas
	for coisa: String in ficha.get("leva", {}):
		partida.Oficio.por(coisa, ficha.leva[coisa], partida)
	return {"moedas": moedas, "leva": ficha.get("leva", {})}
