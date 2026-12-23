"""Entalha a capa do menu inicial: os arquivos .svg de jogo/jogo-do-médico/menu/

    pip install shapely numpy
    python ferramentas/gerar_capa.py

Usa as mesmas ferramentas dos ícones do varal. A capa sai em pedaços, para o jogo poder mexer cada um:
  fundo.svg     a serra e a vila, que ficam paradas
  chao.svg      a estrada com os cactos, que passa sem parar e emenda nela mesma
  bonecos.svg   o sol, o Bento e o bode, cortados em partes como um boneco de papel
  gravuras.svg  as quatro figuras dos folhetos do menu
  papeis.svg    as folhas de papel dos painéis e dos botões, e as peças dos controles
E também o ícone do jogo: icon.svg, para o computador, e a pasta icone/, para o Android.
Aqui uma unidade é um ponto da tela de 1280 por 720.
"""
from math import cos, pi, sin

import numpy as np
from shapely import affinity
from shapely.geometry import LineString, Polygon
from shapely.ops import unary_union

from gerar_xilogravuras import PASTA, acaso, bola, caminho, curva, folha, forma, goiva, raios, traco

MENU = PASTA.parent / "menu"
TINTA, PAPEL = "#1d1512", "#e8ae3a"
LARGURA, ALTURA = 1600, 720


def juntar(pecas):
    """Uma curva pode cruzar com ela mesma; buffer(0) refaz o contorno antes de juntar."""
    return unary_union([peca.buffer(0) for peca in pecas])


def gravar(tinta, cortes=()):
    return juntar(tinta).difference(juntar(cortes))


def por(desenho, x, y, tamanho=1.0, giro=0):
    """Leva um desenho feito em volta do (0, 0) para o lugar dele."""
    desenho = affinity.scale(affinity.rotate(desenho, giro, origin=(0, 0)), tamanho, tamanho, origin=(0, 0))
    return affinity.translate(desenho, x, y)


def suave(*pontos, partes=12):
    """Um contorno fechado e redondo que passa no meio de cada par de pontos."""
    lista = []
    for i, puxa in enumerate(pontos):
        antes, depois = pontos[i - 1], pontos[(i + 1) % len(pontos)]
        inicio = ((antes[0] + puxa[0]) / 2, (antes[1] + puxa[1]) / 2)
        fim = ((depois[0] + puxa[0]) / 2, (depois[1] + puxa[1]) / 2)
        lista += curva(inicio, puxa, fim, partes)[:-1]
    return Polygon(lista).buffer(0)


def linhas_da_goiva(area, passo, comprimento, largura, inclina=0.0):
    """Enche uma área preta de cortes deitados, desencontrados como tijolos."""
    x0, y0, x1, y1 = area.bounds
    cortes, linha = [], 0
    for y in np.arange(y0, y1, passo):
        linha += 1
        x = x0 - (linha % 2) * comprimento * 0.6
        while x < x1:
            c = comprimento * acaso.uniform(0.5, 1.1)
            corte = goiva(x, y + acaso.normal(0, passo * 0.12), x + c, y + inclina * c, largura * acaso.uniform(0.6, 1.1))
            if area.contains(corte):
                cortes.append(corte)
            x += c + acaso.uniform(0.25, 0.7) * comprimento
    return cortes


# --- A serra e a vila --------------------------------------------------------

def serra(pontos, base, passo=13):
    morro = Polygon([(pontos[0][0], base), *pontos, (pontos[-1][0], base)])
    crista = LineString(pontos)
    cortes = []
    # Os cortes descem da crista, cada vez mais deitados para longe do pico.
    for d in np.arange(10, crista.length - 10, passo):
        x, y = crista.interpolate(d).coords[0]
        fundo = base - y
        if fundo < 30:
            continue
        c = min(fundo * 0.75, 95) * acaso.uniform(0.55, 1.0)
        cortes.append(goiva(x, y + 7, x + acaso.uniform(-10, 14), y + 7 + c, 5.5))
    return morro.difference(unary_union(cortes))


def casa(x, base, largura, altura, porta=0.3):
    telhado = forma((x - 7, base - altura), (x + 9, base - altura - 26), (x + largura - 9, base - altura - 26), (x + largura + 7, base - altura))
    telhas = [goiva(x + 6 + i * 11, base - altura - 23, x + 3 + i * 11, base - altura - 3, 3) for i in range(int((largura - 6) / 11))]
    parede = forma((x, base - altura), (x + largura, base - altura), (x + largura, base), (x, base))
    miolo = parede.buffer(-3, join_style="mitre")
    abertura = [forma((x + largura * porta, base - altura * 0.68), (x + largura * porta + 13, base - altura * 0.68), (x + largura * porta + 13, base), (x + largura * porta, base)),
                forma((x + largura * 0.7, base - altura * 0.66), (x + largura * 0.7 + 11, base - altura * 0.66), (x + largura * 0.7 + 11, base - altura * 0.34), (x + largura * 0.7, base - altura * 0.34))]
    return unary_union([telhado.difference(unary_union(telhas)), parede.difference(miolo), *abertura])


def igreja(x, base):
    nave = forma((x, base), (x, base - 92), (x + 38, base - 134), (x + 76, base - 92), (x + 76, base))
    torre = forma((x + 76, base), (x + 76, base - 142), (x + 95, base - 178), (x + 114, base - 142), (x + 114, base))
    porta = unary_union([forma((x + 27, base), (x + 27, base - 40), (x + 49, base - 40), (x + 49, base)), bola(x + 38, base - 40, 11)])
    sino = unary_union([forma((x + 87, base - 104), (x + 87, base - 124), (x + 103, base - 124), (x + 103, base - 104)), bola(x + 95, base - 124, 8)])
    cruzes = [traco(4.5, (cx, cy), (cx, cy - 26)) for cx, cy in [(x + 38, base - 130), (x + 95, base - 174)]]
    cruzes += [traco(4.5, (cx - 8, cy - 17), (cx + 8, cy - 17)) for cx, cy in [(x + 38, base - 130), (x + 95, base - 174)]]
    riscos = [goiva(x + 6 + i * 7, base - 88 - (i if i < 5 else 9 - i) * 6, x + 6 + i * 7, base - 60, 2.6) for i in range(10)]
    riscos += [goiva(x + 82 + i * 6.5, base - 90, x + 82 + i * 6.5, base - 14, 2.8) for i in range(5)]
    riscos += [goiva(x + 7, base - 50 + i * 9, x + 23, base - 50 + i * 9, 2.6) for i in range(6)]
    riscos += [goiva(x + 70, base - 50 + i * 9, x + 54, base - 50 + i * 9, 2.6) for i in range(6)]
    return gravar([nave, torre, *cruzes], [bola(x + 38, base - 76, 8), porta.difference(porta.buffer(-3.2)), sino.difference(bola(x + 95, base - 114, 5, 7)), *riscos])


def urubu(x, y, t):
    asa = Polygon(curva((0, 0), (-20, -20), (-46, -4)) + curva((-46, -4), (-20, -9), (0, 7)))
    outra = affinity.scale(asa, -1, 1, origin=(0, 0))
    return por(unary_union([asa, outra, bola(0, 3, 5, 7)]), x, y, t)


def fundo():
    chapada = serra([(300, 520), (420, 470), (560, 452), (700, 466), (800, 418), (850, 412), (1010, 414), (1060, 455), (1180, 480), (1300, 440), (1420, 470), (1600, 425), (1640, 430)], 640)
    longe = serra([(-40, 500), (90, 455), (200, 470), (330, 440), (430, 480), (560, 520)], 640)
    vila = [casa(1150, 566, 78, 46), igreja(1240, 566), casa(1372, 566, 92, 50, 0.2), casa(1480, 566, 70, 44)]
    claro = unary_union(vila).buffer(7)
    montes = unary_union([chapada, longe]).difference(claro)
    ceu = [urubu(1470, 190, 0.8), urubu(1535, 130, 0.55), urubu(1420, 110, 0.45)]
    # Atrás das casas, por dentro das paredes, não passa a serra.
    return unary_union([montes, *vila, *ceu])


# --- A estrada ---------------------------------------------------------------

def mandacaru(x, base, t):
    pecas = [traco(46, (0, 6), (0, -190)), traco(30, (0, -70), (-58, -74), (-60, -150)), traco(30, (0, -100), (52, -104), (55, -196))]
    cortes = []
    for cx, topo, fim in [(-12, -196, -4), (0, -204, -2), (12, -196, -4), (-66, -152, -84), (-55, -152, -88), (49, -198, -114), (60, -198, -110)]:
        for y in np.arange(topo, fim, 34):
            cortes.append(goiva(cx, y, cx, min(y + 30, fim + 2), 5))
    cortes += [goiva(-46, -74, -26, -70, 5), goiva(42, -104, 26, -100, 5)]
    espinhos = [traco(2.2, (lado * 23, y), (lado * 31, y - 5)) for lado in (-1, 1) for y in range(-180, -10, 24) if not (lado == -1 and -90 < y < -55) and not (lado == 1 and -120 < y < -85)]
    flor = [folha(0, -208, g, 26, 9) for g in (-150, -120, -90, -60, -30)]
    return por(gravar([*pecas, *espinhos, *flor], cortes), x, base, t)


def xiquexique(x, base, t):
    bracos = [traco(17, *curva((0, 0), (dx * 0.8, -10), (dx, -h))) for dx, h in [(-46, 46), (-24, 74), (0, 88), (26, 70), (48, 42)]]
    cortes = [goiva(dx * 0.96, -h + 3, dx * 0.7, -h * 0.3, 5) for dx, h in [(-46, 46), (-24, 74), (0, 88), (26, 70), (48, 42)]]
    return por(gravar(bracos, cortes), x, base, t)


def caveira(x, base, t):
    """A caveira de boi da estrada seca."""
    cabeca = suave((-14, -50), (14, -50), (17, -28), (9, 0), (-9, 0), (-17, -28))
    chifres = [Polygon(curva((l * 12, -46), (l * 44, -50), (l * 40, -80)) + curva((l * 40, -80), (l * 30, -58), (l * 10, -36))) for l in (-1, 1)]
    return por(gravar([cabeca, *chifres], [bola(-7, -34, 4, 5), bola(7, -34, 4, 5), goiva(-3, -8, -3, -18, 3), goiva(3, -8, 3, -18, 3)]), x, base, t)


def chao():
    """As duas pontas têm a mesma altura, para o fim emendar no começo."""
    # O seno que dá voltas inteiras na largura volta ao valor de onde saiu.
    beira = [(x, 588 + 7 * sin(2 * pi * x / LARGURA * 3) + 4 * sin(2 * pi * x / LARGURA * 7)) for x in range(0, LARGURA + 1, 20)]
    terra = Polygon([(0, ALTURA), *beira, (LARGURA, ALTURA)])
    estrada = terra.intersection(forma((0, 612), (LARGURA, 612), (LARGURA, 668), (0, 668)))
    cortes = linhas_da_goiva(estrada, 11, 90, 6.5)
    cortes += linhas_da_goiva(terra.intersection(forma((0, 676), (LARGURA, 676), (LARGURA, 716), (0, 716))), 14, 34, 4)
    capim = []
    for x in np.arange(25, LARGURA - 20, 37):
        x += acaso.uniform(-9, 9)
        for d in (-7, 0, 8):
            capim.append(goiva(x, 598, x + d * 1.6, 598 - acaso.uniform(16, 27), 5))
    plantas = [mandacaru(210, 598, 0.92), xiquexique(560, 596, 0.8), caveira(880, 594, 1.0), mandacaru(1190, 598, 0.7), xiquexique(1440, 598, 1.0)]
    return unary_union([terra.difference(unary_union(cortes)), *capim, *plantas])


# --- Os bonecos --------------------------------------------------------------

def rosto_do_sol():
    cara = gravar([bola(0, 0, 74)], [bola(0, 0, 68).difference(bola(0, 0, 63))])
    boca = Polygon(curva((-30, 22), (0, 58), (30, 22)) + curva((30, 22), (0, 38), (-30, 22)))
    olhos = [Polygon(curva((l * 12, -12), (l * 26, -30), (l * 41, -12)) + curva((l * 41, -12), (l * 26, -2), (l * 12, -12))) for l in (-1, 1)]
    sobrancelhas = [goiva(l * 8, -25, l * 46, -29, 7) for l in (-1, 1)]
    bochechas = [goiva(l * 50, 6 + i * 8, l * 32, 9 + i * 7, 4) for l in (-1, 1) for i in range(3)]
    nariz = [traco(4, (-5, -14), (-10, 14), (3, 16))]
    return gravar([gravar([cara], [boca, *olhos, *sobrancelhas, *bochechas, *nariz]), *[bola(l * 26, -14, 7) for l in (-1, 1)]])


def raios_do_sol():
    """Um raio reto, um raio que serpenteia, e assim por diante."""
    pecas = []
    for i in range(24):
        if i % 2 == 0:
            raio = gravar([forma((-13, -84), (13, -84), (0, -158))], [goiva(0, -88, 0, -140, 7)])
        else:
            meio = [(6 * sin((y - 84) / 48 * 2 * pi), -y) for y in range(84, 133, 4)]
            raio = Polygon([(x - 6.5 * (1 - i / 14), y) for i, (x, y) in enumerate(meio)] + [(x + 6.5 * (1 - i / 14), y) for i, (x, y) in reversed(list(enumerate(meio)))]).buffer(0)
        pecas.append(affinity.rotate(raio, i * 15, origin=(0, 0)))
    return unary_union(pecas)


def bento_corpo():
    """Do pescoço ao quadril, de lado, olhando para a direita. O (0, 0) é o quadril."""
    paleto = suave((-34, 32), (-36, -40), (-30, -118), (0, -132), (27, -112), (31, -40), (36, 30), (0, 36))
    pescoco = forma((-9, -112), (-9, -146), (13, -146), (13, -112))
    cabeca = Polygon([(-24, -152), (-25, -186), (-14, -204), (12, -206), (24, -196), (25, -180), (37, -164), (26, -161), (28, -152), (23, -149), (25, -142), (18, -133), (0, -132), (-16, -138)])
    cabelo = suave((-27, -160), (-32, -196), (-16, -222), (14, -221), (34, -200), (8, -193), (-7, -186), (-9, -160))
    orelha = bola(-7, -164, 5, 8)
    lenco = forma((-13, -124), (18, -126), (14, -116), (24, -104), (10, -108), (-8, -112))
    cortes = [goiva(-22, -104 + i * 3, -26 + i * 2, 22, 6) for i in range(1)]
    cortes += [goiva(-12, -100, -14, 24, 6), goiva(-1, -96, 0, -46, 5), goiva(17, -100, 22, 24, 6), goiva(6, -30, 9, 26, 5)]
    cortes += [bola(8, -84 + i * 24, 2.6) for i in range(4)]
    rosto = [Polygon(curva((8, -178), (15, -184), (21, -177)) + curva((21, -177), (15, -173), (8, -178))), goiva(5, -188, 23, -186, 4),
             goiva(27, -149, 14, -148, 3), goiva(-17, -156, -15, -141, 4), goiva(1, -168, 2, -146, 3.4), goiva(6, -166, 6, -142, 3.4), goiva(13, -160, 12, -152, 2.6)]
    fios = [goiva(-27, -184 + i * 9, -13, -190 + i * 11, 4) for i in range(4)] + [goiva(-18, -211, 10, -212, 4), goiva(-10, -203, 20, -205, 4)]
    corpo = gravar([paleto, pescoco], [*cortes, lenco.buffer(3)])
    return gravar([corpo, gravar([lenco], [goiva(-8, -119, 13, -120, 3)]), gravar([cabeca], [*rosto, cabelo.buffer(2.4), orelha.buffer(2)]), orelha, gravar([cabelo.difference(orelha.buffer(2))], fios), bola(15, -178, 2.8)])


def bento_perna():
    """O (0, 0) é o quadril; o pé aponta para a direita."""
    calca = Polygon([(-19, -10), (19, -10), (16, 60), (13, 118), (-13, 118), (-15, 60)])
    bota = suave((-15, 112), (13, 110), (14, 130), (40, 137), (42, 152), (10, 153), (-20, 153))
    return gravar([calca, bota], [goiva(-8, 4, -7, 108, 5), goiva(3, 0, 3, 112, 4.6), traco(3, (-16, 116), (14, 115)), goiva(-10, 126, 4, 146, 5), goiva(-14, 148, 34, 148.5, 2.6)])


def bento_braco():
    """O (0, 0) é o ombro. A mão carrega a maleta."""
    manga = Polygon([(-15, -8), (13, -8), (15, 50), (13, 86), (-10, 86), (-14, 45)])
    mao = suave((-9, 84), (12, 84), (13, 103), (0, 108), (-10, 102))
    maleta = suave((-52, 116), (-46, 110), (46, 110), (54, 116), (54, 176), (46, 180), (-46, 180), (-54, 176))
    alca = traco(6, *curva((-20, 112), (0, 84), (20, 112)))
    cruz = unary_union([traco(8, (0, 130), (0, 164)), traco(8, (-17, 147), (17, 147))])
    disco = bola(0, 147, 25)
    maleta = gravar([maleta.difference(disco), cruz], [traco(3, (-54, 124), (54, 124)), *[goiva(l * 48, 132 + i * 9, l * 29, 134 + i * 8, 4) for l in (-1, 1) for i in range(5)]])
    return gravar([gravar([manga], [goiva(-6, 0, -4, 76, 5), goiva(5, 2, 5, 72, 4.6), traco(3, (-11, 78), (14, 78))]), mao, alca, maleta])


def bode_corpo():
    """Barão, o bode do coronel. O (0, 0) é o meio da barriga; ele olha para a direita."""
    tronco = suave((-74, -34), (-20, -40), (40, -38), (72, -30), (66, 14), (20, 26), (-40, 24), (-76, 12))
    pescoco = suave((36, -24), (66, 4), (98, -52), (86, -88), (56, -62))
    cabeca = suave((62, -98), (84, -112), (100, -98), (134, -72), (128, -56), (104, -60), (76, -66))
    chifres = [traco(9, *curva((80, -102), (66, -146), (34, -142))), traco(7, *curva((90, -104), (84, -152), (52, -160)))]
    orelha = folha(70, -92, 165, 36, 11)
    barba = Polygon([(100, -60), (120, -58), (108, -24)])
    rabo = Polygon(curva((-68, -30), (-90, -44), (-88, -66)) + curva((-88, -66), (-72, -52), (-56, -34)))
    pelos = [goiva(x + acaso.normal(0, 2), y, x - 11, y + 17, 5) for y in (-28, -10, 6) for x in range(-54 + (y % 4) * 4, 62, 17)]
    pelos += [goiva(80 - i * 5, -76 + i * 14, 66 - i * 6, -66 + i * 16, 5) for i in range(4)]
    aneis = [traco(2.4, (x, y), (x + dx, y + dy)) for x, y, dx, dy in [(71, -122, 10, -4), (62, -134, 8, -6), (52, -141, 3, -9)]]
    olho = bola(98, -88, 5.4, 4)
    return gravar([gravar([tronco, pescoco, rabo], pelos), gravar([cabeca, *chifres, barba], [olho, goiva(130, -66, 114, -65, 3), goiva(104, -52, 108, -34, 3.4), orelha.buffer(3), *aneis]), orelha, bola(99, -88, 2.4)])


def bode_perna():
    coxa = Polygon([(-12, -8), (12, -8), (8, 26), (6, 58), (-5, 58), (-7, 26)])
    casco = Polygon([(-7, 56), (7, 56), (12, 70), (-8, 70)])
    return gravar([coxa, casco], [goiva(0, -2, 0, 48, 4), traco(2, (-7, 58), (8, 58))])


# Cada parte com o quadro dela na folha: x, y, largura e altura, e onde fica o (0, 0) dentro do quadro.
# A mesma lista está em PARTES, no capa.gd.
BONECOS = {
    "raios": (raios_do_sol, (0, 0, 340, 340), (170, 170)),
    "rosto": (rosto_do_sol, (340, 0, 170, 170), (85, 85)),
    "corpo": (bento_corpo, (520, 0, 110, 290), (60, 236)),
    "perna": (bento_perna, (640, 0, 90, 180), (35, 18)),
    "braco": (bento_braco, (740, 0, 130, 206), (65, 14)),
    "bode": (bode_corpo, (0, 350, 250, 210), (100, 172)),
    "pata": (bode_perna, (340, 180, 40, 90), (18, 14)),
}
FOLHA_DOS_BONECOS = (880, 560)


# --- As figuras dos folhetos, em quadros de 100 por 100 ----------------------

def continuar():
    """A estrada que segue até a vila."""
    morro = Polygon([(4, 50), *curva((4, 50), (28, 28), (52, 42)), *curva((52, 42), (76, 30), (96, 46)), (96, 96), (4, 96)])
    estrada = Polygon([(48, 44), (54, 44), *curva((54, 44), (30, 58), (62, 72)), *curva((62, 72), (78, 82), (74, 96)), (30, 96), *curva((30, 96), (40, 82), (28, 72)), *curva((28, 72), (22, 56), (48, 44))])
    passos = [bola(x, y, r, r * 1.5) for x, y, r in [(45, 91, 3.4), (58, 84, 3), (46, 77, 2.6), (39, 67, 2.2), (41, 59, 1.7), (45, 53, 1.3)]]
    capela = unary_union([forma((44, 43), (44, 31), (51, 24), (58, 31), (58, 43)), traco(2, (51, 25), (51, 15)), traco(2, (47.5, 19), (54.5, 19))])
    mato = [goiva(x, y, x + 13, y + 1, 2.6) for x, y in [(8, 56), (12, 66), (7, 76), (11, 86), (68, 52), (78, 60), (72, 68), (82, 76), (80, 88)]]
    return gravar([morro.difference(estrada), *passos, gravar([capela], [forma((49, 43), (49, 36), (53, 36), (53, 43))]), gravar([raios(80, 18, 7, 16, 12, 2.2), bola(80, 18, 5.4)])], mato)


def novo():
    """A maleta nova, com o sol nascendo atrás."""
    maleta = suave((14, 54), (20, 50), (80, 50), (86, 54), (86, 88), (80, 92), (20, 92), (14, 88))
    disco = bola(50, 73, 14)
    cruz = unary_union([traco(5.5, (50, 64), (50, 82)), traco(5.5, (41, 73), (59, 73))])
    sol = [Polygon([(50 + cos(a - 0.07) * 27, 48 + sin(a - 0.07) * 27), (50 + cos(a) * 45, 48 + sin(a) * 45), (50 + cos(a + 0.07) * 27, 48 + sin(a + 0.07) * 27)]) for a in np.linspace(-pi * 0.98, -pi * 0.02, 11)]
    alca = traco(5, *curva((36, 52), (50, 26), (64, 52)))
    return gravar([maleta.difference(disco), cruz, alca, *sol], [traco(2, (14, 60), (37, 60)), traco(2, (63, 60), (86, 60)), *[goiva(l, 66 + i * 6, m, 67 + i * 5.5, 2.6) for l, m in ((18, 33), (82, 67)) for i in range(4)]])


def opcoes():
    """A goiva e o formão cruzados: as ferramentas de quem ajusta a gravura."""
    def ferramenta(ponta):
        cabo = suave((-7, 40), (-9, 20), (-6, 4), (6, 4), (9, 20), (7, 40), (0, 46))
        ferro = Polygon([(-3.4, 4), (-3.4, -28), *ponta, (3.4, -28), (3.4, 4)])
        return gravar([cabo, ferro], [traco(2, (-8, 8), (8, 8)), goiva(-2, 14, -2, 40, 3), goiva(3, 14, 3, 38, 2.4), goiva(0, 0, 0, -26, 1.8)])
    uma = por(ferramenta([(-8, -34), (-8, -46), (8, -46), (8, -34)]), 50, 50, 1, 40)
    outra = por(ferramenta([(-6, -34), (0, -48), (6, -34)]), 50, 50, 1, -40)
    lascas = [Polygon(curva((x, y), (x + 8, y - 9), (x + 13, y + 2)) + curva((x + 13, y + 2), (x + 7, y - 4), (x, y))) for x, y in [(43, 18), (12, 50), (76, 52), (44, 86)]]
    return gravar([uma.difference(outra.buffer(2)), outra, *lascas])


def sair():
    """A rede armada, para quem vai descansar."""
    pano = Polygon(curva((14, 38), (50, 96), (86, 38)) + curva((86, 38), (50, 66), (14, 38)))
    punhos = [traco(1.8, (9, 27), (18 + i * 3, 42 + i * 4)) for i in range(3)] + [traco(1.8, (91, 27), (82 - i * 3, 42 + i * 4)) for i in range(3)]
    esteios = [traco(6, (8, 14), (8, 94)), traco(6, (92, 14), (92, 94))]
    franjas = [traco(1.8, (x, 60 + 6 * (1 - ((x - 50) / 26) ** 2)), (x - 1, 74 + 6 * (1 - ((x - 50) / 26) ** 2))) for x in range(28, 74, 5)]
    lua = bola(50, 22, 14).difference(bola(57, 19, 12))
    estrelas = [gravar([raios(x, y, 1.7, 6.5, 8, 0.9), bola(x, y, 1.8)]) for x, y in [(28, 18), (71, 15), (66, 34)]]
    return gravar([pano, *punhos, *esteios, *franjas, lua, *estrelas, traco(3, (2, 94), (98, 94))],
                  [goiva(24 + i * 9, 50 + 7 * (1 - ((i - 3) / 3) ** 2), 29 + i * 7, 60 + 5 * (1 - ((i - 3) / 3) ** 2), 3) for i in range(7)])


GRAVURAS = [continuar, novo, opcoes, sair]


# --- Papéis e controles, em quadros de 64 por 64 -----------------------------

def quadro(folga):
    return forma((folga, folga), (64 - folga, folga), (64 - folga, 64 - folga), (folga, 64 - folga))


def fio(folga, grosso):
    return quadro(folga).difference(quadro(folga + grosso))


def caixa_marcada():
    return unary_union([fio(12, 4), traco(6, (21, 32), (30, 42)), traco(6, (30, 42), (50, 12))])


def puxador():
    """O que se arrasta na barra de volume: um sol pequeno."""
    return gravar([bola(32, 32, 13), raios(32, 32, 15, 29, 12, 2.9)], [bola(32, 32, 5)])


# Cada quadro é uma lista de camadas: a cor e o desenho. A ordem está em tema_cordel.tres.
PAPEIS = [
    [("#efe2c0", quadro(2)), (TINTA, fio(2, 3.4)), (TINTA, fio(8, 1.4))],  # o painel
    [(PAPEL, quadro(2)), (TINTA, fio(2, 2.6))],  # o botão
    [(TINTA, quadro(2)), (PAPEL, fio(5.5, 1.6))],  # o botão escolhido: a madeira ao contrário
    [("#cdbf9c", quadro(2)), ("#8a7d66", fio(2, 2))],  # o botão que não se pode apertar
    [(TINTA, fio(12, 4))],
    [(TINTA, caixa_marcada())],
    [("#efe2c0", bola(32, 32, 15)), (TINTA, puxador())],
]


# --- O ícone do jogo, em um quadro de 108 por 108 -----------------------------

# O Android corta o ícone em círculo, gota ou quadrado, conforme o celular. Só um círculo de raio 33, no meio, nunca é cortado.
LADO = 108
VERMELHO = "#b23a28"


def icone():
    """A maleta do doutor na frente do sol. São poucas peças e grossas, para se ler em um centímetro. O (0, 0) é o centro."""
    maleta = suave((-24, 2), (-20, -1), (20, -1), (24, 2), (24, 23), (20, 26), (-20, 26), (-24, 23))
    disco = bola(0, 12.5, 10)
    cruz = unary_union([traco(5, (0, 5.5), (0, 19.5)), traco(5, (-7, 12.5), (7, 12.5))])
    alca = bola(0, 0, 11.5, 13).difference(bola(0, 0, 7.3, 8.8)).intersection(forma((-20, -20), (20, -20), (20, 2), (-20, 2)))
    cortes = [goiva(l * 21.5, 4 + i * 4.6, l * 12.6, 4.6 + i * 4.4, 2.2) for l in (-1, 1) for i in range(5)]
    tinta = gravar([maleta.difference(disco), cruz, alca], cortes)
    pontas = [affinity.rotate(forma((-3.2, -22), (3.2, -22), (0, -31 if i % 2 else -28)), (i - 5) * 18, origin=(0, 0)) for i in range(11)]
    sol = juntar([bola(0, 0, 20), *pontas]).difference(juntar([maleta, alca]).buffer(1.6))
    return sol.intersection(forma((-40, -40), (40, -40), (40, 3), (-40, 3))), tinta


def escrever_icones():
    def pintar(cor_do_sol, cor_da_tinta):
        meio = f'transform="translate({LADO / 2},{LADO / 2 + 2})" fill-rule="evenodd"'
        return "\n".join(f'<path {meio} fill="{cor}" d="{caminho(peca, 2.2, 0.07)}"/>' for cor, peca in zip((cor_do_sol, cor_da_tinta), icone()))

    def salvar(arquivo, lado, folga, *partes):
        quadro_visto = f"{folga} {folga} {LADO - 2 * folga} {LADO - 2 * folga}"
        arquivo.parent.mkdir(exist_ok=True)
        arquivo.write_text("\n".join([f'<svg xmlns="http://www.w3.org/2000/svg" width="{lado}" height="{lado}" viewBox="{quadro_visto}">', *partes, "</svg>\n"]))
    folga = 16  # sem o corte do Android, o desenho pode chegar mais perto da borda
    papel = f'<rect x="{folga}" y="{folga}" width="{LADO - 2 * folga}" height="{LADO - 2 * folga}" rx="15" fill="{PAPEL}"/>'
    tinta = pintar(VERMELHO, TINTA)
    android = MENU.parent / "icone"
    salvar(MENU.parent / "icon.svg", 256, folga, papel, tinta)
    salvar(android / "inteiro.svg", 192, folga, papel, tinta)
    salvar(android / "frente.svg", 432, 0, tinta)
    salvar(android / "fundo.svg", 432, 0, f'<rect width="{LADO}" height="{LADO}" fill="{PAPEL}"/>')
    salvar(android / "uma_cor.svg", 432, 0, pintar("#ffffff", "#ffffff"))  # o Android pinta com a cor do tema
    # Com este arquivo, o Godot não põe a pasta dentro do jogo: só o exportador a usa.
    (android / ".gdignore").write_text("")


# --- Do desenho para o arquivo -----------------------------------------------

def escrever(nome, largura, altura, pecas):
    """Cada peça é (x, y, desenho). Por baixo da tinta vai uma sobra de papel, que separa o preto do preto."""
    linhas = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{largura}" height="{altura}">']
    for x, y, desenho, sobra, passo in pecas:
        muda = f'transform="translate({x},{y})" fill-rule="evenodd"'
        if sobra:
            cheio = unary_union([Polygon(p.exterior) for p in getattr(desenho, "geoms", [desenho])]).buffer(sobra).simplify(0.6)
            linhas.append(f'<path {muda} fill="{PAPEL}" d="{caminho(cheio, 6, 0.2)}"/>')
        linhas.append(f'<path {muda} fill="{TINTA}" d="{caminho(desenho, passo, passo * 0.075)}"/>')
    linhas.append("</svg>\n")
    (MENU / nome).write_text("\n".join(linhas))


def main():
    inteiro = forma((0, 0), (LARGURA, 0), (LARGURA, ALTURA), (0, ALTURA))
    escrever("fundo.svg", LARGURA, ALTURA, [(0, 0, fundo().intersection(inteiro), 0, 6)])
    # A borda reta do chão não treme, senão a emenda aparece: ele é feito com sobra e recortado pela tela.
    escrever("chao.svg", LARGURA, ALTURA, [(0, 0, chao().union(forma((-9, 588), (3, 588), (3, 729), (-9, 729))).union(forma((1597, 588), (1609, 588), (1609, 729), (1597, 729))), 5, 6)])
    escrever("bonecos.svg", *FOLHA_DOS_BONECOS, [(x + ox, y + oy, faz(), 0 if nome == "raios" else 5, 4) for nome, (faz, (x, y, _, _), (ox, oy)) in BONECOS.items()])
    escrever("gravuras.svg", 400, 100, [(i * 100, 0, faz(), 0, 2.6) for i, faz in enumerate(GRAVURAS)])
    linhas = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{64 * len(PAPEIS)}" height="64">']
    for i, camadas in enumerate(PAPEIS):
        linhas += [f'<path transform="translate({i * 64},0)" fill="{cor}" fill-rule="evenodd" d="{caminho(desenho, 3, 0.28)}"/>' for cor, desenho in camadas]
    (MENU / "papeis.svg").write_text("\n".join([*linhas, "</svg>\n"]))
    escrever_icones()


if __name__ == "__main__":
    main()
