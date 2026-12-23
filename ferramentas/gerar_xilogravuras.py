"""Entalha os ícones do varal de cordel: jogo/jogo-do-médico/varal/xilogravuras.svg

    pip install shapely numpy
    python ferramentas/gerar_xilogravuras.py

Na xilogravura, o artista cava a madeira. O que fica alto recebe tinta e sai preto;
o que foi cavado sai da cor do papel. Aqui é igual: cada ícone é "tinta" menos "cortes".
Todos cabem em um quadrado de 64 por 64. O x cresce para a direita, e o y, para baixo.
"""
from math import cos, pi, sin
from pathlib import Path

import numpy as np
from shapely import affinity
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union

LADO = 64
COLUNAS = 4
PASTA = next((Path(__file__).parent.parent / "jogo").glob("jogo-do-m*")) / "varal"
acaso = np.random.default_rng(1878)  # semente fixa: a mão treme sempre do mesmo jeito


# --- Ferramentas -------------------------------------------------------------

def forma(*pontos):
    return Polygon(pontos)


def bola(x, y, raio, raio_y=None):
    """Um círculo; com raio_y, uma elipse."""
    return affinity.scale(Point(x, y).buffer(1, 24), raio, raio_y or raio)


def traco(largura, *pontos):
    """Uma linha grossa que passa pelos pontos."""
    return LineString(pontos).buffer(largura / 2, cap_style="round")


def goiva(x1, y1, x2, y2, largura=2.4):
    """O corte da goiva: entra largo na madeira e sai fino, como uma folha."""
    tamanho = ((x2 - x1) ** 2 + (y2 - y1) ** 2) ** 0.5
    # (nx, ny) é a direção perpendicular ao corte, com tamanho 1.
    nx, ny = -(y2 - y1) / tamanho, (x2 - x1) / tamanho
    meio_x, meio_y = x1 + (x2 - x1) * 0.35, y1 + (y2 - y1) * 0.35
    m = largura / 2
    return Polygon([(x1, y1), (meio_x + nx * m, meio_y + ny * m), (x2, y2), (meio_x - nx * m, meio_y - ny * m)])


def curva(inicio, puxa, fim, partes=14):
    """Pontos de uma curva de Bézier: "puxa" atrai a linha sem que ela passe por ele."""
    lista = []
    for i in range(partes + 1):
        t = i / partes
        lista.append(tuple((1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c for a, b, c in zip(inicio, puxa, fim)))
    return lista


def folha(x, y, graus, tamanho=12, largura=6):
    """Uma folha com a nervura cavada. Zero grau aponta para a direita."""
    corpo = Polygon(curva((0, 0), (tamanho / 2, -largura), (tamanho, 0)) + curva((tamanho, 0), (tamanho / 2, largura), (0, 0)))
    corpo = corpo.difference(goiva(1.5, 0, tamanho - 2, 0, 1.5))
    return affinity.translate(affinity.rotate(corpo, graus, origin=(0, 0)), x, y)


def raios(x, y, perto, longe, quantos, largura):
    """Triângulos em volta de um centro, como os do sol."""
    lista = []
    for i in range(quantos):
        a = 2 * pi * i / quantos
        fim = longe if i % 2 == 0 else longe - 4
        passo = largura / perto
        lista.append(Polygon([(x + cos(a - passo) * perto, y + sin(a - passo) * perto),
                              (x + cos(a) * fim, y + sin(a) * fim),
                              (x + cos(a + passo) * perto, y + sin(a + passo) * perto)]))
    return unary_union(lista)


def gravar(tinta, cortes=()):
    return unary_union(tinta).difference(unary_union(list(cortes)))


# --- Os ícones ---------------------------------------------------------------

def data():
    """A folhinha de parede, com o sol do dia estampado."""
    bloco = forma((9, 13), (55, 12), (56, 57), (8, 58))
    return gravar([gravar([bloco], [forma((13, 26), (51, 25.5), (52, 53), (12.5, 54))]),
                   bola(32, 40, 5.5), raios(32, 40, 7, 13, 12, 1.8),
                   traco(4, (20, 7), (20, 16)), traco(4, (44, 7), (44, 16))],
                  [bola(20, 18, 2.4), bola(44, 18, 2.4), goiva(27, 19, 38, 18.6, 2.4)])


def sol():
    """O sol com rosto, que aparece em tanto folheto."""
    rosto = gravar([bola(32, 32, 15)],
                   [bola(26.5, 29, 2.6, 1.9), bola(37.5, 29, 2.6, 1.9), goiva(32, 29, 32, 36, 1.8),
                    Polygon(curva((25, 37), (32, 45), (39, 37)) + curva((39, 37), (32, 40.5), (25, 37)))])
    pupilas = [bola(26.5, 29, 1.1), bola(37.5, 29, 1.1)]
    return gravar([rosto, *pupilas, raios(32, 32, 17.5, 31, 16, 2.9)])


def lua():
    """A lua de perfil e três estrelas."""
    cheia = bola(30, 32, 24).difference(bola(41, 28, 20))
    nariz = forma((20.5, 28), (27, 34), (21.5, 36))
    estrelas = [gravar([raios(x, y, r * 0.42, r, 8, r * 0.17), bola(x, y, r * 0.45)]) for x, y, r in [(42, 22, 8.5), (53, 37, 5.5), (39, 41, 4.5)]]
    return gravar([cheia, nariz, *estrelas],
                  [bola(17, 26, 1.7), goiva(11, 20, 9.5, 36, 1.8), goiva(13, 42, 25, 51, 2), goiva(16, 38, 21, 43, 1.6), goiva(17, 15, 13, 22, 1.8)])


def dinheiro():
    """Uma pilha de patacões e um em pé."""
    pecas, cortes = [], []
    for i in range(4):
        y = 53 - i * 7
        pecas.append(unary_union([bola(23, y, 16, 5), bola(23, y - 4, 16, 5), forma((7, y - 4), (39, y - 4), (39, y), (7, y))]))
        cortes += [traco(1.3, *curva((7, y - 4), (23, y + 3.2), (39, y - 4)))]
        cortes += [goiva(x, y - 0.5 + (1.6 if 14 < x < 32 else 0), x, y + 3, 1.2) for x in (13, 19, 27, 33)]
    cortes.append(bola(23, 28, 11, 2.6))
    pe = gravar([bola(46, 40, 14)], [bola(46, 40, 11.4).difference(bola(46, 40, 10)), goiva(46, 32, 46, 48, 3), goiva(40.5, 40, 51.5, 40, 3)])
    pilha = gravar(pecas, cortes)
    return gravar([pilha.difference(bola(46, 40, 15.6)), pe, bola(23, 28, 7, 1.2)])


def vida():
    """O coração em chamas dos santinhos e dos ex-votos."""
    coracao = Polygon(curva((32, 60), (4, 42), (9, 28)) + curva((9, 28), (17, 15), (32, 28)) + curva((32, 28), (47, 15), (55, 28)) + curva((55, 28), (60, 42), (32, 60)))
    chama = Polygon(curva((25, 23), (20, 14), (28, 11)) + curva((28, 11), (30, 8), (29, 2)) + curva((29, 2), (39, 7), (37, 14)) + curva((37, 14), (41, 12), (40, 10)) + curva((40, 10), (45, 18), (39, 23)) + [(32, 29)])
    return gravar([coracao, chama],
                  [goiva(14, 31, 23, 48, 3), goiva(19, 27, 29, 47, 2.6), goiva(50, 31, 42, 47, 3), goiva(45, 27, 37, 47, 2.6), goiva(33, 11, 32, 21, 3.4),
                   traco(1.6, (23, 24.4), (32, 30.6), (41, 24.4))])


def fama():
    """A trombeta que espalha a notícia."""
    corpo = Polygon([(7, 41), (9, 46)] + curva((9, 46), (34, 38), (45, 52)) + [(52, 14)] + curva((52, 14), (38, 32), (7, 41)))
    boca = affinity.rotate(bola(49, 32, 5, 20), 10)
    sopros = [traco(2.6, (58, 20), (62, 17)), traco(2.6, (59, 32), (63, 32)), traco(2.6, (57, 44), (61, 47))]
    bandeira = gravar([forma((15, 43), (36, 40), (36, 61), (25.5, 55), (16, 62))], [raios(26, 48.5, 1.6, 6.5, 8, 0.9), bola(26, 48.5, 1.5)])
    return gravar([corpo, boca, bandeira.difference(corpo.buffer(1.3)), *sopros],
                  [affinity.rotate(bola(49.5, 32, 2.6, 16.5), 10), goiva(42, 29, 14, 41, 2.2), goiva(42, 39, 26, 38.5, 2)])


def honra():
    """A balança: de um lado o que se fez, do outro o que se devia fazer."""
    pecas = [traco(4, (32, 10), (32, 54)), traco(3.6, (9, 19), (32, 14), (55, 19)), bola(32, 9, 4.6),
             forma((19, 60), (22, 53), (42, 53), (45, 60))]
    cortes = [bola(32, 9, 1.7), goiva(24, 57, 40, 57, 1.8)]
    for x in (13, 51):
        pecas += [traco(1.7, (x, 19), (x - 9, 40)), traco(1.7, (x, 19), (x + 9, 40)),
                  Polygon([(x - 12, 39), (x + 12, 39)] + curva((x + 12, 39), (x, 57), (x - 12, 39)))]
        cortes += [goiva(x - 7, 42.6, x + 7, 42.6, 2)]
    return gravar(pecas, cortes)


def medicina():
    """O bordão de Esculápio, com a cobra enrolada."""
    bordao = forma((29.4, 5), (34.6, 5), (34, 62), (30, 62))
    # O seno vai e volta entre -1 e 1: é o zigue-zague da cobra, que estreita perto do rabo.
    cobra = [(32 + (15 - 0.16 * i) * sin(0.42 + i * 0.262), 13 + i * 1.02) for i in range(44)]
    corpo = LineString(cobra)
    escamas = [goiva(x - 1.3, y, x + 1.3, y, 1.6) for x, y in [corpo.interpolate(d).coords[0] for d in np.arange(12, corpo.length - 4, 5.5)]]
    contorno = corpo.buffer(4)
    cabeca = affinity.rotate(bola(39, 12.5, 8, 4.8), -6)
    lingua = [traco(1.5, (32, 13.5), (24, 14.5)), traco(1.5, (24, 14.5), (19, 11.5)), traco(1.5, (24, 14.5), (19.5, 18))]
    return gravar([gravar([bordao, bola(32, 5, 4)], [contorno, cabeca.buffer(1.6)]), corpo.buffer(2.7), cabeca, *lingua],
                  [bola(38, 11, 1.6), *escamas])


def oratoria():
    """O cantador de chapéu de couro, com a palavra saindo da boca."""
    cabeca = Polygon([(10, 60), (12, 47), (13, 27), (36, 27), (36.5, 33), (42, 39.5), (37, 41.5), (38.5, 44), (33, 47), (38, 50), (36, 55), (27, 55), (28, 60)])
    chapeu = Polygon(curva((3, 27), (24, 33), (46, 24)) + curva((46, 24), (36, 4), (22, 5)) + curva((22, 5), (8, 7), (3, 27)))
    voz = [traco(3, (44, 48), (52, 48)), traco(3, (43, 42), (53, 36)), traco(3, (43, 54), (53, 60)), traco(3, (57, 31), (60, 29)), traco(3, (57, 48), (61, 48))]
    return gravar([cabeca, chapeu, *voz],
                  [bola(30.5, 35, 2.8, 1.9), goiva(18, 34, 17, 53, 2.4), goiva(23, 41, 22, 54, 2), traco(1.6, *curva((5, 24.5), (24, 28.5), (44, 21.5))),
                   raios(27, 15, 1.6, 7, 8, 0.8), bola(27, 15, 1.4), goiva(13, 12, 9, 20, 2)]).union(bola(31, 35, 1.1))


def plantas():
    """O mandacaru com a flor: quando ela abre, o povo espera chuva."""
    pecas = [traco(11, (32, 17), (32, 60)), traco(8, (32, 44), (16, 43), (15, 26)), traco(8, (32, 38), (48, 37), (49, 21)),
             forma((6, 62), (12, 57), (52, 57), (58, 62))]
    flor = [folha(32, 12, g, 10, 4) for g in (-150, -120, -90, -60, -30)]
    cortes = [goiva(29.5, 17, 29.5, 54, 1.9), goiva(34.5, 54, 34.5, 17, 1.9), goiva(15, 26, 15, 40, 1.8), goiva(49, 21, 49, 34, 1.8), goiva(19, 43.4, 27, 43.8, 1.6), goiva(45, 37.4, 38, 37.8, 1.6)]
    espinhos = [traco(1.3, (x, y), (x + d, y - 2)) for x, y, d in [(26.5, 24, -4), (26.5, 33, -4), (37.5, 30, 4), (26.5, 52, -4), (37.5, 48, 4), (11, 32, -4), (53, 27, 4), (11, 38, -4), (53, 33, 4)]]
    return gravar(pecas + flor + espinhos, cortes)


def alquimia():
    """O alambique no fogo, pingando na garrafa."""
    panela = Polygon(curva((8, 40), (8, 25), (23, 25)) + curva((23, 25), (38, 25), (38, 40)) + [(35, 47), (11, 47)])
    capelo = Polygon([(18, 26), (17, 16)] + curva((17, 16), (22, 5), (31, 11)) + [(28, 26)])
    cano = traco(3.8, *curva((28, 12), (50, 12), (51, 34)))
    fogo = [Polygon(curva((x, 61), (x - 6, 55), (x + 1, 48)) + curva((x + 1, 48), (x + 6, 56), (x, 61))) for x in (13, 23, 33)]
    garrafa = Polygon([(48.5, 40), (53.5, 40), (53.5, 45), (58, 50), (58, 61), (44, 61), (44, 50), (48.5, 45)])
    return gravar([panela, capelo, cano, *fogo, garrafa, bola(51, 37, 1.4, 1.9)],
                  [goiva(13, 38, 22, 29, 3), goiva(14, 43, 32, 43, 1.8), goiva(21, 22, 23, 13, 2), traco(1.4, (18, 26), (28, 26)), goiva(47, 53, 55, 53, 2.2), goiva(47, 57, 55, 57, 1.8)])


def ervas():
    """Um ramo colhido, amarrado no pé."""
    ramo = [traco(2.6, *curva((30, 60), (33, 36), (32, 14)))]
    for y, lado in [(46, 1), (42, -1), (34, 1), (30, -1), (22, 1), (18, -1)]:
        ramo.append(folha(32, y, -35 if lado == 1 else -145, 23, 9))
    ramo.append(folha(32, 17, -90, 15, 7))
    return gravar(ramo + [traco(4, (24, 53), (38, 54)), traco(2.2, (38, 54), (44, 60)), traco(2.2, (37, 54), (46, 54))])


def tonico():
    """A garrafa do Tônico, com rótulo e rolha."""
    vidro = Polygon([(26, 14), (38, 14), (38, 25)] + curva((38, 25), (48, 29), (48, 36)) + [(48, 60), (16, 60)] + curva((16, 36), (16, 29), (26, 25)))
    rotulo = forma((20, 37), (44, 37), (44, 54), (20, 54))
    estrela = unary_union([raios(32, 45.5, 2.8, 8, 8, 1.4), bola(32, 45.5, 3)])
    return gravar([vidro.difference(rotulo), estrela, forma((27, 4), (37, 4), (36, 12), (28, 12))],
                  [goiva(21, 34, 27, 28, 2.2), goiva(29, 16, 29, 24, 1.8), goiva(20, 57, 44, 57, 1.4)])


def doses():
    """O pilão, onde a erva vira remédio."""
    copo = Polygon([(12, 26), (52, 26), (47, 45), (38, 50), (43, 60), (21, 60), (26, 50), (17, 45)])
    mao = affinity.rotate(unary_union([forma((29, 0), (35, 0), (36, 28), (28, 28)), bola(32, 2, 4.6)]), 24, origin=(32, 28))
    return gravar([copo.difference(bola(32, 27, 16.5, 3)), mao, bola(32, 26.5, 20, 1.4).difference(bola(32, 27.5, 17, 2))],
                  [goiva(18, 34, 23, 45, 2.6), goiva(26, 35, 29, 46, 2.2), goiva(46, 34, 41, 45, 2.6), goiva(37, 35, 35, 46, 2.2), goiva(26, 56.5, 38, 56.5, 1.8)])


def papel():
    """O folheto em branco. Sai branco do arquivo, e o jogo multiplica pela cor do papel."""
    return forma((2, 2), (62, 2), (62, 62), (2, 62))


def moldura():
    """O fio preto em volta da capa. Vai por cima do papel, no mesmo quadrado."""
    return papel().buffer(-2.2, join_style="mitre").difference(papel().buffer(-3.7, join_style="mitre"))


def prendedor():
    """O prendedor de roupa que segura o folheto no barbante."""
    return forma((24, 2), (40, 2), (38, 62), (26, 62))


def corte_do_prendedor():
    return unary_union([forma((31, 26), (33, 26), (33.6, 60), (30.4, 60)), forma((26, 20), (38, 20), (38, 24), (26, 24))])


# A mesma ordem está em ICONES, no varal.gd.
ICONES = [data, sol, lua, dinheiro, vida, fama, honra, medicina, oratoria, plantas, alquimia, ervas, tonico, doses]


# --- Do desenho para o arquivo -----------------------------------------------

def tremer(anel, passo=2.2, mao=0.16):
    """Refaz a borda com um ponto a cada "passo", cada um um pouco fora do lugar: é madeira, não régua."""
    linha = LineString(anel.simplify(0.15).coords)
    passos = max(8, int(linha.length / passo))
    distancias = set(np.linspace(0, linha.length, passos, endpoint=False))
    # As quinas ficam: sem elas, a ponta da goiva sai redonda.
    distancias |= {linha.project(Point(p)) for p in linha.coords[:-1]}
    pontos = [linha.interpolate(d).coords[0] for d in sorted(distancias)]
    return [(x + acaso.normal(0, mao), y + acaso.normal(0, mao)) for x, y in pontos]


def caminho(desenho, passo=2.2, mao=0.16):
    pedacos = []
    for parte in getattr(desenho, "geoms", [desenho]):
        if parte.area < 0.6:
            continue  # lasca pequena demais para aparecer
        for anel in [parte.exterior, *parte.interiors]:
            pedacos.append("M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in tremer(anel, passo, mao)) + "z")
    return "".join(pedacos)


def main():
    PASTA.mkdir(exist_ok=True)
    linhas = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{LADO * COLUNAS}" height="{LADO * COLUNAS}">']
    for i, icone in enumerate(ICONES):
        x, y = i % COLUNAS * LADO, i // COLUNAS * LADO
        desenho = icone().intersection(forma((1, 1), (63, 1), (63, 63), (1, 63)))
        linhas.append(f'<path id="{icone.__name__}" transform="translate({x},{y})" fill="#1d1512" fill-rule="evenodd" d="{caminho(desenho)}"/>')
    # As duas últimas casas são o papel e o prendedor: em uma imagem só, o jogo desenha tudo de uma vez.
    for i, cor, desenho in [(14, "#ffffff", papel()), (14, "#1d1512", moldura()), (15, "#a8743c", prendedor()), (15, "#3a2414", corte_do_prendedor())]:
        x, y = i % COLUNAS * LADO, i // COLUNAS * LADO
        linhas.append(f'<path transform="translate({x},{y})" fill="{cor}" fill-rule="evenodd" d="{caminho(desenho)}"/>')
    linhas.append("</svg>\n")
    (PASTA / "xilogravuras.svg").write_text("\n".join(linhas))


if __name__ == "__main__":
    main()
