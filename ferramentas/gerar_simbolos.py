"""Desenha os quatro símbolos do controle do PlayStation numa fonte só nossa.

As duas fontes do jogo não têm ✕ ○ □ △. Uma fonte de 1 KB com só essas letras entra como reserva delas.
    python3 ferramentas/gerar_simbolos.py   (precisa de: pip install fonttools)
"""
from math import cos, pi, sin
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

CORPO = 1000  # a letra é desenhada num quadrado de 1000 por 1000
MEIO = (480, 380)  # o centro do símbolo, na altura do meio das maiúsculas
SAIDA = Path(__file__).parent.parent / "jogo" / "jogo-do-médico" / "controle" / "simbolos.ttf"


def poligono(lados: int, raio: float, giro: float) -> list[tuple[int, int]]:
    """Os cantos de um polígono regular, no sentido do relógio."""
    angulos = [giro - 2 * pi * i / lados for i in range(lados)]
    return [(round(MEIO[0] + raio * cos(a)), round(MEIO[1] + raio * sin(a))) for a in angulos]


def desenhar(*contornos: list[tuple[int, int]]):
    caneta = TTGlyphPen(None)
    for pontos in contornos:
        caneta.moveTo(pontos[0])
        for ponto in pontos[1:]:
            caneta.lineTo(ponto)
        caneta.closePath()
    return caneta.glyph()


def anel(lados: int, fora: float, dentro: float, giro: float):
    """O contorno de dentro anda ao contrário: é assim que a fonte sabe que ali é buraco."""
    return desenhar(poligono(lados, fora, giro), poligono(lados, dentro, giro)[::-1])


def xis():
    """Um sinal de mais com doze cantos, girado em 45 graus."""
    b, g = 500, 62  # o comprimento e a metade da grossura de cada braço
    mais = [(-g, b), (g, b), (g, g), (b, g), (b, -g), (g, -g), (g, -b), (-g, -b), (-g, -g), (-b, -g), (-b, g), (-g, g)]
    c = cos(pi / 4)
    return desenhar([(round(MEIO[0] + c * (x - y)), round(MEIO[1] + c * (x + y))) for x, y in mais])


letras = {
    ".notdef": desenhar(poligono(4, 300, pi / 4)),
    "xis": xis(),
    "bola": anel(48, 430, 310, 0),
    "quadrado": anel(4, 540, 385, pi / 4),
    "triangulo": anel(3, 540, 300, pi / 2),
}
fonte = FontBuilder(CORPO, isTTF=True)
fonte.setupGlyphOrder(list(letras))
fonte.setupCharacterMap({0x2715: "xis", 0x25CB: "bola", 0x25A1: "quadrado", 0x25B3: "triangulo"})
fonte.setupGlyf(letras)
fonte.setupHorizontalMetrics({nome: (960, fonte.font["glyf"][nome].xMin) for nome in letras})
fonte.setupHorizontalHeader(ascent=900, descent=-200)
fonte.setupNameTable({"familyName": "Simbolos do Doutor", "styleName": "Regular"})
fonte.setupOS2(sTypoAscender=900, sTypoDescender=-200, usWinAscent=900, usWinDescent=200)
fonte.setupPost()
fonte.save(SAIDA)
print(SAIDA.name, SAIDA.stat().st_size, "bytes")
