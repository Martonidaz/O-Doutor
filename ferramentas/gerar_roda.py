"""Fabrica as músicas da roda de capoeira. São composições originais, na forma tradicional:
um canta sozinho, e a roda inteira responde.

    pip install numpy kokoro-onnx==0.6.1 onnx pyworld "setuptools<81"
    python ferramentas/gerar_roda.py             # todas
    python ferramentas/gerar_roda.py angola      # só esta

As letras estão em textos/capoeira.json, no jogo. O canto vem de gerar_canto.py, e os instrumentos,
de contas. A roda não tem viola nem acorde: o berimbau dá duas notas, e o canto anda em volta delas.
"""
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from zlib import crc32

import numpy as np

import gerar_canto
import gerar_sons as sons
from gerar_musicas import igualar, sala
from gerar_sons import PASTA, TAXA, cair, filtro, onda, ruido, somar

GRAVE, AGUDA = 146.8, 164.8  # hertz: o arame solto (ré) e com a pedra apertada (mi)
FIM = 1.5  # segundos para o último arame acabar de soar
ENTRE_NOTAS = 0.012  # segundos: ninguém toca no tempo exato


# --- Instrumentos ------------------------------------------------------------

def arame(nota, segundos, chia=False):
    """Um arame de aço vibra na nota e nos múltiplos dela. Os múltiplos somem antes."""
    som = sum(cair(onda(nota * k * (1 + 0.0006 * k * k), segundos), 0.32 / k ** 0.7) / k for k in range(1, 9))
    if chia:  # a pedra só encosta: o arame bate nela e zumbe
        som = 0.5 * (cair(som, 0.05) + 0.5 * cair(filtro(ruido(segundos), 1500, 6000), 0.03)[: len(som)])
    return som * np.minimum(1, np.arange(len(som)) / 60)


def couro(comeca, acaba, segundos, meia_vida, tapa):
    """Um tambor: a nota escorrega para baixo enquanto a pele relaxa, e a mão faz um estalo."""
    nota = acaba + (comeca - acaba) * np.exp(-np.arange(int(segundos * TAXA)) / TAXA / 0.03)
    som = cair(onda(nota, segundos), meia_vida)
    return som + tapa * cair(filtro(ruido(segundos), 500, 3000), 0.012)[: len(som)]


def platinelas(meia_vida):
    """As rodelas de lata do pandeiro."""
    return cair(filtro(ruido(0.25), 5000, 10000), meia_vida)


def palma():
    """Três mãos nunca batem juntas: são três estalos com um tiquinho de atraso."""
    som = np.zeros(int(0.16 * TAXA))
    for _ in range(3):
        meio = sons.acaso.uniform(1100, 1700)
        somar(som, cair(filtro(ruido(0.1), meio * 0.7, meio * 1.7), 0.011), sons.acaso.uniform(0, 0.02))
    return som


# Em que ponto do compasso de 4 batidas cada um toca. Quem é o quê: x chia, g grave, a aguda.
TOQUES = {
    "angola": {"berimbau": [(0, "x"), (0.5, "x"), (1, "g"), (2, "a")], "virada": [(3, "a"), (3.5, "g")],
               "atabaque": [(0, 1.0), (1.5, 0.5), (2, 0.8), (3.5, 0.5)], "palmas": [0, 1, 2, 3]},
    "sao_bento": {"berimbau": [(0, "x"), (0.5, "x"), (1, "a"), (2, "g"), (3, "g")], "virada": [(2.5, "a"), (3.5, "a")],
                  "atabaque": [(0, 1.0), (0.75, 0.5), (1.5, 0.7), (2, 0.9), (3, 0.6), (3.5, 0.5)], "palmas": [0, 1, 2]},
    "benguela": {"berimbau": [(0, "x"), (0.5, "x"), (1, "a"), (2, "g"), (3, "x")], "virada": [(2.5, "a"), (3.5, "g")],
                 "atabaque": [(0, 1.0), (1.5, 0.6), (2.5, 0.8), (3, 0.5)], "palmas": [0, 1, 2, 3]},
    "samba": {"berimbau": [(0, "g"), (0.75, "a"), (1.5, "a"), (2, "x"), (2.5, "g"), (3.25, "a")], "virada": [(3.5, "g")],
              "atabaque": [(0, 1.0), (0.75, 0.6), (1.5, 0.8), (2, 0.5), (2.75, 0.7), (3.5, 0.8)], "palmas": [0, 1, 2, 3]},
}


def bateria(toque, bpm, batidas):
    batida = 60 / bpm
    jeito = TOQUES[toque]
    som = np.zeros(int((batidas * batida + 3) * TAXA))

    def bater(instrumento, quando, volume):
        somar(som, instrumento, max(0, quando * batida + sons.acaso.uniform(0, ENTRE_NOTAS)), volume)

    for compasso in range(batidas // 4):
        inicio = compasso * 4
        notas = jeito["berimbau"] + (jeito["virada"] if compasso % 4 == 3 else [])
        for quando, qual in notas:
            bater(arame(AGUDA if qual == "a" else GRAVE, 1.0, qual == "x"), inicio + quando, 0.6)
        for quando, forca in jeito["atabaque"]:
            bater(couro(150, 82, 0.4, 0.09, 0.5), inicio + quando, 0.75 * forca)
        for i in range(16):  # o pandeiro corre em quartos de batida e respira na segunda metade de cada uma
            bater(platinelas(0.03 if i % 4 else 0.05), inicio + i / 4, [0.4, 0.13, 0.28, 0.18][i % 4])
        for i in (0, 2.5):
            bater(couro(260, 190, 0.2, 0.05, 0.3), inicio + i, 0.35)
        for i in jeito["palmas"]:
            bater(palma(), inicio + i, 1.3)
    return som


# --- As músicas --------------------------------------------------------------
# Cada verso tem 8 batidas e uma frase de (nota, batidas). 62 é o ré, a casa do berimbau.

FRASES = {
    "ie": [(69, 1), (74, 5), (72, 1), (69, 1)],
    "sobe": [(69, 1), (69, 1), (71, 1), (69, 1), (66, 1), (67, 1), (69, 2)],
    "desce": [(69, 1), (67, 1), (66, 1), (64, 1), (66, 1), (64, 1), (62, 2)],
    "alto": [(74, 1.5), (72, .5), (71, 1), (69, 1), (71, 1), (69, 1), (66, 2)],
    "pousa": [(66, 1), (67, 1), (69, 1), (66, 1), (64, 1), (64, 1), (62, 2)],
    "viva": [(69, 1), (74, 2), (72, 1), (69, 2), (69, 2)],
    "camara": [(69, 1), (74, 1), (72, 1), (69, 1), (67, 1), (64, 1), (62, 2)],
    "mare": [(66, 1), (69, 1), (69, 1), (67, 1), (66, 1), (64, 1), (62, 2)],
    "chao": [(74, 1), (71, 1), (69, 1), (71, 1), (69, 1), (66, 1), (62, 2)],
    "corre": [(69, 1), (71, 1), (74, 1), (71, 1), (69, 1), (71, 1), (69, 2)],
    "chama": [(71, 1), (71, 1), (69, 1), (66, 1), (67, 1), (66, 1), (64, 2)],
    "conta": [(62, 1), (66, 1), (69, 1), (69, 1), (67, 1), (66, 1), (64, 2)],
    "fecha": [(66, 1), (64, 1), (62, 1), (64, 1), (66, 1), (67, 1), (69, 2)],
    "cabaca": [(74, 1), (72, 1), (69, 1), (72, 1), (69, 1), (67, 1), (69, 2)],
    "onda": [(69, 1), (71, 1), (74, 1.5), (71, .5), (69, 1), (67, 1), (66, 2)],
    "volta": [(71, 1), (69, 1), (67, 1), (66, 1), (67, 1), (69, 1), (64, 2)],
    "jangada": [(62, 1), (64, 1), (66, 1), (69, 1), (71, 1.5), (69, .5), (69, 2)],
    "poeira": [(69, .5), (71, .5), (69, 1), (66, 1), (69, 1), (74, 1), (71, 1), (69, 2)],
    "pe": [(74, 1), (74, 1), (72, 1), (69, 1), (67, 1), (64, 1), (62, 2)],
    "roda": [(66, .5), (69, .5), (71, 1), (74, 1), (76, 1), (74, 1), (71, 1), (69, 2)],
    "saia": [(74, 1.5), (71, .5), (69, 1), (66, 1), (64, 1), (66, 1), (62, 2)],
}
MELODIAS = {
    "angola": ["ie", "sobe", "desce", "alto", "pousa", "viva", "camara", "viva", "camara",
               "sobe", "mare", "alto", "mare", "sobe", "mare", "alto", "mare"],
    "sao_bento": ["corre", "chao", "chama", "chao", "corre", "chao", "chama", "chao", "corre", "chao", "chama", "chao"],
    "cabaca": ["ie", "conta", "fecha", "conta", "desce", "cabaca", "fecha", "cabaca",
               "conta", "cabaca", "fecha", "cabaca", "conta", "cabaca", "alto", "cabaca"],
    "jangada": ["onda", "jangada", "volta", "jangada"] * 3,
    "poeira": ["poeira", "pe", "chama", "pe"] * 3,
    "samba": ["roda", "saia", "corre", "saia"] * 3,
}
SOLISTA = {"mistura": {"pm_alex": 0.5, "am_onyx": 0.5}, "oitava": -1}
CORO = [  # três homens na oitava de baixo e uma mulher na de cima, cada um com o seu atraso
    ({"mistura": {"pm_santa": 1.0}, "oitava": -1}, 0.0, 1.0),
    ({"mistura": {"am_adam": 0.5, "pm_santa": 0.5}, "oitava": -1}, 0.022, 0.9),
    ({"mistura": {"am_michael": 0.5, "pm_alex": 0.5}, "oitava": -1}, 0.035, 0.8),
    ({"mistura": {"pf_dora": 1.0}, "oitava": 0}, 0.015, 0.6),
]


def igual(voz):
    """Cada verso com a mesma força, medida só onde há voz."""
    return voz / np.sqrt(np.mean(voz[np.abs(voz) > 0.05 * np.abs(voz).max()] ** 2))


def cantar_verso(pedido):
    """Um verso, por uma voz ou pela roda toda. É o que demora, e por isso cada um vai a um processador."""
    texto, frase, coro, bpm = pedido
    notas, quando = [], 0
    for nota, dura in FRASES[frase]:
        notas.append((quando, nota, dura))
        quando += dura
    assert quando == 8, frase
    if not coro:
        return igual(gerar_canto.cantar(SOLISTA, texto, notas, 0, 8, bpm, TAXA))
    junto = np.zeros(int((8 * 60 / bpm + 1) * TAXA))
    for quem, atraso, volume in CORO:
        somar(junto, igual(gerar_canto.cantar(quem, texto, notas, 0, 8, bpm, TAXA)), atraso, volume)
    return 1.1 * igual(junto)


def fazer(ficha, equipe):
    nome, toque = ficha["arquivo"].removeprefix("roda_"), ficha["toque"]
    sons.acaso = np.random.default_rng(crc32(nome.encode()))
    bpm, letra, entrada = ficha["bpm"], ficha["letra"], ficha["entrada"]
    batida = 60 / bpm
    batidas = entrada + len(letra) * 8
    assert batidas % 4 == 0 and len(letra) == len(MELODIAS[nome]), nome
    fundo = bateria(toque, bpm, batidas)
    voz = np.zeros(len(fundo))
    versos = equipe.map(cantar_verso, [(texto, MELODIAS[nome][i], i in ficha["coro"], bpm) for i, texto in enumerate(letra)])
    for i, verso in enumerate(versos):
        # O canto traz um respiro antes da primeira batida, para a consoante chegar antes dela.
        somar(voz, verso, (entrada + i * 8) * batida - gerar_canto.ANTES)
    voz += 0.9 * filtro(voz, 1500, 5000)[: len(voz)]  # aí ficam as consoantes: é o que faz entender a letra
    voz *= 2.4 * np.sqrt(np.mean(fundo ** 2)) / np.sqrt(np.mean(voz[np.abs(voz) > 0.05 * np.abs(voz).max()] ** 2))
    dura = int((batidas * batida + FIM) * TAXA)
    fim = np.clip((dura - np.arange(dura)) / TAXA / 0.6, 0, 1)  # acaba sem estalo
    sons.guardar(ficha["arquivo"], igualar((fundo[:dura] + sala(voz[:dura])) * fim), None)


if __name__ == "__main__":
    fichas = json.loads((PASTA.parent.parent / "textos" / "capoeira.json").read_text("utf-8"))["musicas"]
    fichas = [ficha for lista in fichas.values() for ficha in lista]
    with ProcessPoolExecutor(3) as equipe:
        for ficha in fichas:
            if not sys.argv[1:] or ficha["arquivo"].removeprefix("roda_") in sys.argv[1:]:
                fazer(ficha, equipe)
