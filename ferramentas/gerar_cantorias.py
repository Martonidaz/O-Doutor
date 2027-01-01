"""Fabrica as músicas que os moradores tocam e cantam na rua. São composições originais.

    pip install numpy kokoro-onnx==0.6.1 onnx pyworld "setuptools<81"
    python ferramentas/gerar_cantorias.py             # todas
    python ferramentas/gerar_cantorias.py viola       # só esta

As letras estão em textos/cantorias.json, no jogo. Cada música tem uma pessoa só e um instrumento só,
porque na rua é assim. Os instrumentos vêm de gerar_musicas.py e gerar_roda.py, e o canto, de gerar_canto.py.
"""
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from zlib import crc32

import numpy as np

import gerar_canto
import gerar_sons as sons
from gerar_musicas import ACORDES, igualar, pifano, rabeca, sala, sanfona
from gerar_roda import AGUDA, GRAVE, arame, couro, igual, palma, platinelas
from gerar_sons import PASTA, TAXA, cair, corda, filtro, onda, ruido, somar

VOZ = {"rabeca": 3.8, "lavar": 3.8, "pandeiro": 3.2}  # quantas vezes a voz ganha do instrumento. Nos outros, 2,6
FIM = 2.0  # segundos para a última nota acabar de soar

# Cada verso tem 8 batidas: dois acordes, de 4 cada, e uma frase de (nota, batidas).
# A nota que cai na batida 0 e na batida 4 pertence ao acorde, e "conferir" vigia isso.
CANCOES = {
    "viola": [
        ("G", "C", [(67, 1), (71, 1), (74, 1), (71, 1), (72, 1), (71, 1), (69, 1), (67, 1)]),
        ("D", "G", [(69, 1), (72, 1), (69, 1), (66, 1), (67, 1), (69, 1), (71, 2)]),
        ("Em", "C", [(71, 1), (71, 1), (74, 1), (71, 1), (72, 1.5), (71, .5), (67, 2)]),
        ("Am", "D", [(69, 1), (72, 1), (71, 1), (69, 1), (66, 1), (67, 1), (69, 2)]),
        ("C", "G", [(76, 1.5), (74, .5), (72, 1), (74, 1), (74, 1), (71, 1), (67, 2)]),
        ("D", "G", [(69, 1), (71, 1), (72, 1), (69, 1), (67, 1), (69, 1), (67, 2)])],
    "rabeca": [
        ("Dm", "C", [(69, 1), (69, 1), (72, 1), (69, 1), (67, 1), (65, 1), (64, 2)]),
        ("Dm", "Am", [(65, 1), (67, 1), (69, 1), (65, 1), (64, 1), (62, 1), (64, 2)]),
        ("F", "C", [(72, 1), (72, 1), (74, 1), (72, 1), (72, 1), (69, 1), (67, 2)]),
        ("Gm", "Dm", [(70, 1), (69, 1), (67, 1), (65, 1), (69, 1), (67, 1), (65, 2)]),
        ("Dm", "C", [(74, 1.5), (72, .5), (69, 1), (72, 1), (67, 1), (69, 1), (67, 2)]),
        ("Am", "Dm", [(64, 1), (65, 1), (67, 1), (64, 1), (62, 1), (64, 1), (62, 2)])],
    "sanfona": [
        ("C", "F", [(67, .5), (72, .5), (76, 1), (74, 1), (72, 1), (69, 1), (72, 1), (69, 2)]),
        ("G7", "C", [(71, 1), (74, 1), (71, .5), (69, .5), (67, 1), (72, 1.5), (71, .5), (72, 2)]),
        ("Am", "Em", [(76, 1), (72, .5), (76, .5), (76, 1), (74, 1), (71, 1), (74, 1), (71, 2)]),
        ("F", "G7", [(69, 1), (72, 1), (69, .5), (67, .5), (65, 1), (67, 1), (69, 1), (71, 2)]),
        ("F", "C", [(77, 1), (76, .5), (74, .5), (72, 1), (69, 1), (76, 1), (72, 1), (67, 2)]),
        ("G7", "C", [(74, 1), (71, .5), (74, .5), (77, 1), (74, 1), (72, 1), (71, 1), (72, 2)])],
    "pifano": [
        ("D", "D", [(74, .5), (78, .5), (81, 1), (78, .5), (76, .5), (74, 1), (78, .5), (76, .5), (74, .5), (71, .5), (69, 2)]),
        ("G", "D", [(71, .5), (74, .5), (79, 1), (78, .5), (76, .5), (74, 1), (78, 1), (76, .5), (78, .5), (74, 2)]),
        ("C", "D", [(76, .5), (79, .5), (84, 1), (81, .5), (79, .5), (76, 1), (78, .5), (81, .5), (78, .5), (76, .5), (74, 1), (None, 1)]),
        ("D", "G", [(81, 1), (78, .5), (81, .5), (78, 1), (74, 1), (79, .5), (78, .5), (76, .5), (74, .5), (71, 2)]),
        ("D", "D", [(74, .5), (78, .5), (81, 1), (83, .5), (81, .5), (78, 1), (81, .5), (78, .5), (76, .5), (78, .5), (74, 1), (None, 1)]),
        ("C", "D", [(76, 1), (72, .5), (76, .5), (79, 1), (76, 1), (78, .5), (76, .5), (74, 1), (74, 2)])],
    "pandeiro": [
        ("D", "G", [(69, .5), (69, .5), (74, 1), (71, 1), (69, 1), (71, 1), (69, 1), (67, 2)]),
        ("A", "D", [(69, 1), (69, 1), (67, 1), (64, 1), (66, 1), (64, 1), (62, 2)]),
        ("D", "C", [(74, 1), (74, 1), (72, 1), (69, 1), (72, 1), (69, 1), (67, 2)]),
        ("A", "D", [(69, 1), (69, 1), (67, 1), (64, 1), (66, 1), (64, 1), (62, 2)])] * 2,
    "berimbau": [  # o berimbau só tem duas notas: o canto anda em volta do ré
        ("D", "D", [(69, 1), (69, 1), (72, 1), (69, 1), (69, 1), (67, 1), (66, 2)]),
        ("D", "D", [(66, 1), (67, 1), (69, 1), (66, 1), (66, 1), (64, 1), (62, 2)]),
        ("D", "D", [(74, 2), (72, 1), (69, 1), (69, 1), (71, 1), (69, 2)]),
        ("D", "D", [(69, 1), (67, 1), (66, 1), (67, 1), (69, 1), (66, 1), (62, 2)]),
        ("D", "D", [(66, 1), (69, 1), (74, 1), (72, 1), (69, 1), (72, 1), (69, 2)]),
        ("D", "D", [(69, 1), (67, 1), (66, 1), (64, 1), (66, 1), (64, 1), (62, 2)])],
    "lavar": [
        ("F", "C", [(69, 1), (72, 1), (72, 1), (69, 1), (67, 1), (69, 1), (67, 2)]),
        ("Dm", "F", [(69, 1), (69, 1), (67, 1), (65, 1), (69, 1), (67, 1), (65, 2)]),
        ("F", "Bb", [(72, 1), (72, 1), (74, 1), (72, 1), (70, 1), (69, 1), (65, 2)]),
        ("C", "F", [(67, 1), (69, 1), (70, 1), (67, 1), (69, 1), (67, 1), (65, 2)]),
        ("F", "F", [(69, 1), (72, 1), (72, 1), (69, 1), (69, 1), (67, 1), (65, 2)])],
    "enxada": [
        ("Am", "Am", [(69, 1), (69, 1), (72, 1), (69, 1), (69, 1), (67, 1), (64, 2)]),
        ("G", "Am", [(67, 1), (67, 1), (69, 1), (67, 1), (64, 1), (67, 1), (69, 2)]),
        ("C", "G", [(72, 1), (72, 1), (74, 1), (72, 1), (71, 1), (69, 1), (67, 2)]),
        ("C", "Am", [(67, 1), (69, 1), (72, 1), (69, 1), (69, 1), (67, 1), (64, 2)]),
        ("G", "Am", [(67, 1), (69, 1), (71, 1), (67, 1), (69, 1), (64, 1), (69, 2)])],
}


def conferir(nome, cancao):
    for numero, (um, dois, frase) in enumerate(cancao):
        quando = 0
        for nota, dura in frase:
            if quando in (0, 4):
                acorde = ACORDES[um if quando == 0 else dois]
                assert nota % 12 in {n % 12 for n in acorde}, f"{nome}, verso {numero}: {nota} fora do acorde"
            quando += dura
        assert quando == 8, f"{nome}, verso {numero}: {quando} batidas"


# --- O que as mãos fazem -----------------------------------------------------
# Cada função recebe "por(som, batida, volume)", que põe um som na gravação, e os acordes, um por compasso.

def de_viola(por, acordes, batida, _):
    for compasso, nome in enumerate(acordes):
        notas = ACORDES[nome]
        por(corda(notas[0], 2.2, 0.3), compasso * 4, 0.7)
        for i, dedo in enumerate([0, 2, 3, 4, 3, 2, 4, 3]):
            por(corda(notas[dedo], 2.0, 0.5), compasso * 4 + i / 2, sons.acaso.uniform(0.3, 0.42))


def de_rabeca(por, acordes, batida, melodia):
    """O arco pega duas cordas vizinhas. Embaixo do canto ele segura o acorde, e acompanha a melodia de leve."""
    for compasso, nome in enumerate(acordes):
        for metade in (0, 2):
            for nota in ACORDES[nome][1:3]:
                por(rabeca(nota, 1.95 * batida, 0.34), compasso * 4 + metade)
    for quando, nota, dura, cantam in melodia:
        por(rabeca(nota, dura * batida * 0.95, 0.22 if cantam else 0.7), quando)


def de_sanfona(por, acordes, batida, melodia):
    for compasso, nome in enumerate(acordes):
        for quando in (0, 2):
            por(sanfona(ACORDES[nome][0], 0.5 * batida, 0.5), compasso * 4 + quando)
        for quando in (1, 1.5, 3, 3.5):
            for nota in ACORDES[nome][2:]:
                por(sanfona(nota, 0.3 * batida, 0.2), compasso * 4 + quando)
    for quando, nota, dura, cantam in melodia:
        por(sanfona(nota, dura * batida * 0.95, 0.12 if cantam else 0.7), quando)


def de_pifano(por, _, batida, melodia):
    for quando, nota, dura, _ in melodia:
        por(pifano(nota, dura * batida * 0.93), quando)


def de_pandeiro(por, acordes, *_):
    for compasso in range(len(acordes)):
        for i in range(16):
            por(platinelas(0.035 if i % 4 else 0.06), compasso * 4 + i / 4, [0.6, 0.2, 0.45, 0.3][i % 4])
        for quando, forca in ((0, 1.0), (1.5, 0.7), (2.5, 0.9), (3, 0.5)):
            por(couro(260, 180, 0.25, 0.06, 0.4), compasso * 4 + quando, 0.8 * forca)
        for quando in (1, 2, 3):
            por(palma(), compasso * 4 + quando, 0.7)


def de_berimbau(por, acordes, *_):
    for compasso in range(len(acordes)):
        notas = [(0, "x"), (0.5, "x"), (1, "g"), (2, "a")] + ([(3, "a"), (3.5, "g")] if compasso % 2 else [])
        for quando, qual in notas:
            por(arame(AGUDA if qual == "a" else GRAVE, 1.2, qual == "x"), compasso * 4 + quando, 0.8)


def de_lavar(por, acordes, *_):
    """A roupa molhada bate na tábua, e a água escorre."""
    for compasso in range(len(acordes)):
        for quando in (1, 3):
            por(cair(filtro(ruido(0.3), 250, 1800), 0.03), compasso * 4 + quando, 1.0)
            por(cair(filtro(ruido(0.5), 1500, 6000), 0.09), compasso * 4 + quando + 0.08, 0.22)


def de_enxada(por, acordes, *_):
    """O ferro entra na terra: um baque surdo e um tinido curto."""
    for compasso in range(len(acordes)):
        for quando in (0, 2):
            por(cair(filtro(ruido(0.3), 60, 500), 0.05), compasso * 4 + quando, 1.6)
            por(cair(onda(2350, 0.2), 0.02), compasso * 4 + quando, 0.12)


MAOS = {"viola": de_viola, "rabeca": de_rabeca, "sanfona": de_sanfona, "pifano": de_pifano, "pandeiro": de_pandeiro,
        "berimbau": de_berimbau, "lavar": de_lavar, "enxada": de_enxada}


# --- Juntar ------------------------------------------------------------------

def fazer(ficha):
    nome = ficha["arquivo"].removeprefix("canto_")
    cancao = CANCOES[nome]
    conferir(nome, cancao)
    sons.acaso = np.random.default_rng(crc32(nome.encode()))
    bpm, entrada, letra = ficha["bpm"], ficha["entrada"], ficha["letra"]
    assert entrada % 4 == 0 and (not letra or len(letra) == len(cancao)), nome
    batida = 60 / bpm
    # A entrada usa o fim da canção: quem ouve já sabe para onde a música volta. Sem letra, a melodia toca duas vezes.
    versos = ([(cancao[-1], False)] if entrada == 8 else []) + [(verso, bool(letra)) for verso in cancao * (1 if letra else 2)]
    vazio = entrada if entrada < 8 else 0
    acordes, melodia = [cancao[0][0]] * (vazio // 4), []
    for numero, ((um, dois, frase), cantam) in enumerate(versos):
        acordes += [um, dois]
        quando = vazio + numero * 8
        for nota, dura in frase:
            if nota is not None:
                melodia.append((quando, nota, dura, cantam))
            quando += dura
    segundos = len(acordes) * 4 * batida + FIM
    base = np.zeros(int((segundos + 3) * TAXA))

    def por(som, quando, volume=1.0):
        somar(base, som, quando * batida + sons.acaso.uniform(0, 0.012), volume)

    MAOS[nome](por, acordes, batida, melodia)
    som = base
    if letra:
        voz = np.zeros(len(base))
        for i, verso in enumerate(letra):
            notas, quando = [], 0
            for nota, dura in cancao[i][2]:
                notas.append((quando, nota, dura))
                quando += dura
            # O canto traz um respiro antes da primeira batida, para a consoante chegar antes dela.
            somar(voz, igual(gerar_canto.cantar(ficha["canta"], verso, notas, 0, 8, bpm, TAXA)),
                  (entrada + i * 8) * batida - gerar_canto.ANTES)
        voz += 0.9 * filtro(voz, 1500, 5000)[: len(voz)]  # aí ficam as consoantes: é o que faz entender a letra
        voz *= VOZ.get(nome, 2.6) * np.sqrt(np.mean(base ** 2)) / np.sqrt(np.mean(voz[np.abs(voz) > 0.05 * np.abs(voz).max()] ** 2))
        som = base + voz
    som = sala(som[: int(segundos * TAXA)])
    sobra = np.minimum(1, (segundos - np.arange(len(som)) / TAXA) / 0.8)  # acaba sem estalo
    sons.guardar(ficha["arquivo"], igualar(som * np.clip(sobra, 0, 1)), None)


if __name__ == "__main__":
    fichas = json.loads((PASTA.parent.parent / "textos" / "cantorias.json").read_text("utf-8"))["musicas"]
    with ProcessPoolExecutor(3) as equipe:
        list(equipe.map(fazer, [f for f in fichas if not sys.argv[1:] or f["arquivo"].removeprefix("canto_") in sys.argv[1:]]))
