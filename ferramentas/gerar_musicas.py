"""Fabrica as músicas do jogo com contas. Todas são composições originais.

    pip install numpy
    python ferramentas/gerar_musicas.py                # todas
    python ferramentas/gerar_musicas.py romance casa   # só estas

Os forrós têm voz cantada. A voz vem de ferramentas/gerar_canto.py, que pede mais programas.
Que música toca em cada lugar está em textos/musicas.json, dentro do jogo.

Notas são números: 60 é o dó do meio, 62 é ré, 69 é o lá de 440 Hz. Doze números acima, a
mesma nota mais aguda. Uma melodia é uma fila de (nota, batidas). None é silêncio.
"""
import json
import sys
from multiprocessing import Pool
from zlib import crc32

import numpy as np

import gerar_sons as sons
from gerar_sons import PASTA, TAXA, cair, corda, filtro, onda, ruido, somar

VOLUME = 0.09  # a energia média de toda música. A mesma para todas: nenhuma assusta quando entra


# --- Instrumentos ------------------------------------------------------------

def zabumba(forte=True):
    if forte:
        return cair(onda(np.linspace(95, 48, int(0.4 * TAXA)), 0.4), 0.08)
    return cair(filtro(ruido(0.12), 700, 3500), 0.012) * 0.5


def triangulo(aberto):
    return cair(onda(4200, 0.3) + 0.6 * onda(6900, 0.3), 0.07 if aberto else 0.018)


def viola(nota, segundos, volume=1.0):
    dura = max(1.6, segundos + 0.6)
    uma, outra = corda(nota, dura, 0.8), corda(nota + 0.08, dura, 0.8)  # a viola tem cordas em pares
    n = min(len(uma), len(outra))
    return volume * (uma[:n] + 0.5 * outra[:n])


def frequencia(nota, segundos, tremor, demora=0.18):
    """A altura da nota, com o vibrato que só aparece quando ela já soou um pouco."""
    t = np.arange(int(segundos * TAXA)) / TAXA
    entrada = np.clip((t - demora) / 0.25, 0, 1)
    return 440 * 2 ** ((nota - 69 + tremor * entrada * np.sin(2 * np.pi * 5.3 * t)) / 12)


def contorno(segundos, ataque, soltura):
    """Sobe do silêncio, fica, e volta ao silêncio."""
    t = np.arange(int(segundos * TAXA)) / TAXA
    return np.minimum(1, t / ataque) * np.minimum(1, (segundos - t) / soltura)


def pifano(nota, segundos, volume=1.0):
    """Flauta de taboca: quase um seno puro, mais o sopro que escapa."""
    f = frequencia(nota, segundos, 0.18)
    som = onda(f, segundos) + 0.22 * onda(2 * f, segundos) + 0.1 * onda(3 * f, segundos)
    centro = 440 * 2 ** ((nota - 69) / 12)
    som += 0.5 * filtro(ruido(segundos), centro * 0.8, centro * 2.5)[: len(som)]
    return som * contorno(segundos, 0.035, 0.07) * volume * 0.42


def rabeca(nota, segundos, volume=1.0):
    """O arco puxa e solta a corda. Isso dá uma onda em dente de serra: harmônicos 1, 1/2, 1/3..."""
    f = frequencia(nota, segundos, 0.22)
    centro = 440 * 2 ** ((nota - 69) / 12)
    som = np.zeros(int(segundos * TAXA))
    for k in range(1, 14):
        if centro * k < TAXA / 2.3:
            # O corpo de madeira reforça perto de 500 e de 2.200 hertz.
            corpo = 0.35 + np.exp(-((centro * k - 500) / 350) ** 2) + 0.6 * np.exp(-((centro * k - 2200) / 700) ** 2)
            som += onda(f * k, segundos) * corpo / k
    som += 0.12 * filtro(ruido(segundos), 1500, 5000)[: len(som)]
    return som * contorno(segundos, min(0.09, segundos / 3), 0.09) * volume * 0.5


def sanfona(nota, segundos, volume=1.0):
    """Duas palhetas quase iguais por nota. A pequena diferença faz o som ondular."""
    f = 440 * 2 ** ((nota - 69) / 12)
    som = np.zeros(int(segundos * TAXA))
    for desvio in (1.0, 1.0045):
        for k in range(1, 9):
            if f * k < TAXA / 2.2:
                som += onda(f * k * desvio, segundos) * (0.9 if k % 2 else 0.6) / k ** 1.1
    t = np.linspace(0, 1, len(som))
    fole = np.minimum(1, t * segundos / 0.035) * np.minimum(1, (1 - t) * segundos / 0.06)
    return som * fole * volume * 0.35


SOLISTAS = {"viola": viola, "sanfona": sanfona, "pifano": pifano, "rabeca": rabeca}


# --- Arranjo -----------------------------------------------------------------

# Em que ponto de cada compasso (de 4 batidas) entram o grave, o estalo e o triângulo aberto.
LEVADAS = {
    "xote": {"grave": [0, 1.5, 2, 3.5], "estalo": [1, 3], "aberto": [0.5, 1.5, 2.5, 3.5], "resfolego": [0.5, 1.5, 2.5, 3.5]},
    "baiao": {"grave": [0, 0.75, 2, 2.75], "estalo": [1.5, 3.5], "aberto": [0.5, 1.5, 2.5, 3.5], "resfolego": [0.75, 1.5, 2.75, 3.5]},
    "arrasta": {"grave": [0, 1, 2, 3], "estalo": [0.5, 1.5, 2.5, 3.5], "aberto": [0.5, 1.5, 2.5, 3.5], "resfolego": [0.5, 1.5, 2.5, 3.5]},
    "xaxado": {"grave": [0, 0.5, 2, 2.5], "estalo": [1, 3], "aberto": [1.5, 3.5], "resfolego": [1.5, 3.5]},
    "toada": {"grave": [], "estalo": [], "aberto": [], "resfolego": []},
}
ACORDES = {
    "D": [50, 57, 62, 66, 69], "C": [48, 55, 60, 64, 67], "G": [43, 55, 59, 62, 67], "F": [41, 53, 57, 60, 65],
    "A": [45, 57, 61, 64, 69], "Bb": [46, 53, 58, 62, 65], "Am": [45, 57, 60, 64, 69], "Bm": [47, 54, 59, 62, 66],
    "Dm": [50, 57, 62, 65, 69], "Em": [40, 55, 59, 64, 67], "Gm": [43, 55, 58, 62, 67],
    "E7": [52, 56, 59, 62, 64, 68], "A7": [45, 55, 61, 64, 69], "G7": [43, 53, 59, 62, 67],
}


def notas_no_tempo(frases, batidas):
    """Repete a melodia até encher a música. Devolve (quando, nota, batidas, volta)."""
    quando, volta = 0, 0
    while quando < batidas - 0.01:
        for nota, dura in frases:
            if nota is not None and quando < batidas - 0.01:
                yield quando, nota, dura, volta
            quando += dura
        volta += 1


def arranjo(levada, bpm, acordes, frases, solos, base="viola", percussao=1.0, dupla=False, solo=0.8):
    """acordes: um por compasso de 4 batidas. solos: quem faz a melodia em cada volta."""
    batida = 60 / bpm
    total = len(acordes) * 4 * batida
    som = np.zeros(int((total + 3) * TAXA))
    jeito = LEVADAS[levada]
    for compasso, nome in enumerate(acordes):
        notas = ACORDES[nome]
        inicio = compasso * 4 * batida
        somar(som, corda(notas[0] - (12 if notas[0] > 45 else 0), 2.2, 0.25), inicio, 0.9)
        somar(som, corda(notas[1] - 12, 1.7, 0.25), inicio + 2 * batida, 0.65)
        if percussao:
            for quando in jeito["grave"]:
                somar(som, zabumba(), inicio + quando * batida, (0.95 if quando in (0, 2) else 0.6) * percussao)
            for quando in jeito["estalo"]:
                somar(som, zabumba(False), inicio + quando * batida, 0.9 * percussao)
            for i in range(8):
                somar(som, triangulo(i / 2 in jeito["aberto"]), inicio + i * batida / 2, 0.05 * percussao)
        if base == "sanfona":  # a mão esquerda da sanfona: acordes curtos
            for quando in jeito["resfolego"]:
                for nota in notas[2:]:
                    somar(som, sanfona(nota, 0.3 * batida, 0.16), inicio + quando * batida)
        if base == "viola":
            for i, dedo in enumerate([0, 2, 3, 4, 3, 2, 3, 2]):
                atraso = sons.acaso.uniform(0, 0.012)  # ninguém toca no tempo exato
                somar(som, corda(notas[dedo], 2.2, 0.45), inicio + i * batida / 2 + atraso, sons.acaso.uniform(0.28, 0.38))
    for quando, nota, dura, volta in notas_no_tempo(frases, len(acordes) * 4):
        quem = solos[volta % len(solos)]
        tocar = SOLISTAS[quem]
        t = quando * batida + sons.acaso.uniform(0, 0.012)
        somar(som, tocar(nota, dura * batida * 0.95, solo), t)
        if dupla or (quem == "sanfona" and dura >= 1):  # a segunda voz, uma terça ou sexta abaixo
            acorde = ACORDES[acordes[int(quando // 4)]]
            baixo = max(n + 12 * k for n in acorde for k in (0, 1, 2) if n + 12 * k <= nota - 3)
            somar(som, tocar(baixo, dura * batida * 0.95, solo * 0.47), t)
    return sala(dobrar_o_fim(som, total))


def dobrar_o_fim(som, total):
    """O que ainda soa depois do fim volta para o começo, e a música repete sem corte."""
    corpo = som[: int(total * TAXA)].copy()
    resto = som[int(total * TAXA):]
    corpo[: len(resto)] += resto
    return corpo


def sala(som):
    """Eco simples: as paredes devolvem o som mais fraco."""
    corpo = som.copy()
    for atraso, volume in [(0.09, 0.18), (0.21, 0.1), (0.34, 0.05)]:
        corpo += volume * np.roll(corpo, int(atraso * TAXA))
    return corpo


def igualar(som):
    """Todas com a mesma energia média. tanh amacia os picos que passariam do limite."""
    return np.tanh(som * VOLUME / np.sqrt(np.mean(som ** 2)))


def conferir(nome, acordes, frases):
    """No tempo forte de cada compasso a melodia tem de pisar numa nota do acorde."""
    quando, fora = 0, []
    while quando < len(acordes) * 4 - 0.01:
        for nota, dura in frases:
            if nota is not None and quando % 4 == 0 and quando < len(acordes) * 4:
                if nota % 12 not in {n % 12 for n in ACORDES[acordes[int(quando // 4)]]}:
                    fora.append((quando // 4, nota))
            quando += dura
    assert quando == len(acordes) * 4, f"{nome}: a melodia tem {quando} batidas e a base {len(acordes) * 4}"
    assert not fora, f"{nome}: notas fora do acorde {fora}"


# --- As músicas --------------------------------------------------------------
# nome: (levada, batidas por minuto, acordes, melodia, opções do arranjo)

MUSICAS = {
    # Só do menu inicial. Nenhuma outra música usa esta melodia.
    "tema": ("toada", 66, ["D", "C", "G", "D", "D", "C", "Am", "D"], [
        (69, 1.5), (71, .5), (72, 1), (71, 1), (69, 2), (66, 2), (67, 1.5), (69, .5), (67, 1), (64, 1), (62, 4),
        (69, 1.5), (71, .5), (72, 1), (74, 1), (76, 2), (74, 1), (72, 1), (71, 1), (69, 1), (67, 1), (64, 1), (62, 4)],
        {"solos": ["viola"], "percussao": 0, "solo": 0.9}),
    # A vila de dia.
    "manha": ("baiao", 92, ["G", "G", "F", "G", "C", "G", "F", "G"] * 2, [
        (74, 1), (71, .5), (74, .5), (79, 1), (74, 1), (71, .5), (72, .5), (74, 1), (71, 1), (67, 1),
        (69, 1), (72, .5), (69, .5), (77, 1), (72, 1), (71, 1.5), (69, .5), (67, 1), (None, 1),
        (76, 1), (79, .5), (76, .5), (72, 1), (76, 1), (74, 1), (71, .5), (72, .5), (74, 2),
        (72, .5), (69, .5), (65, 1), (69, 1), (72, 1), (71, .5), (69, .5), (67, 2), (None, 1)],
        {"solos": ["pifano", "viola"], "percussao": 0.4, "solo": 0.6}),
    "feira": ("arrasta", 112, ["D", "G", "D", "C", "D", "G", "C", "D"] * 2, [
        (69, .5), (74, .5), (78, 1), (76, .5), (74, .5), (69, 1), (71, .5), (74, .5), (79, 1), (78, .5), (76, .5), (74, 1),
        (78, 1), (76, .5), (74, .5), (69, 1), (66, 1), (67, 1.5), (69, .5), (72, 1), (None, 1),
        (74, .5), (74, .5), (78, 1), (81, 1), (78, 1), (79, 1), (78, .5), (76, .5), (74, 1), (71, 1),
        (72, .5), (76, .5), (79, 1), (76, .5), (72, .5), (67, 1), (69, 1), (66, 1), (62, 1), (None, 1)],
        {"solos": ["pifano"], "percussao": 0.45, "dupla": True, "solo": 0.5}),
    "sesta": ("toada", 72, ["Em", "C", "G", "D", "Em", "C", "D", "G"] * 2, [
        (71, 2), (67, 1), (69, 1), (72, 1.5), (71, .5), (67, 2), (71, 1), (74, 1), (71, 1), (67, 1), (69, 3), (None, 1),
        (76, 2), (74, 1), (71, 1), (72, 1), (76, 1), (74, 1), (72, 1), (69, 1.5), (71, .5), (66, 2), (67, 3), (None, 1)],
        {"solos": ["viola", "rabeca"], "percussao": 0, "solo": 0.6}),
    # As outras cidades.
    "pedra": ("baiao", 100, ["Am", "Am", "D", "Am", "C", "G", "Em", "Am"] * 2, [
        (69, 1), (72, .5), (71, .5), (69, 1), (64, 1), (69, .5), (71, .5), (72, 1), (76, 2),
        (74, 1), (78, .5), (76, .5), (74, 1), (69, 1), (72, 1), (71, .5), (69, .5), (69, 1), (None, 1),
        (79, 1), (76, 1), (72, 1), (76, 1), (74, 1.5), (71, .5), (67, 1), (71, 1),
        (71, 1), (74, .5), (71, .5), (67, 1), (64, 1), (69, 3), (None, 1)],
        {"solos": ["rabeca", "viola"], "percussao": 0.45, "solo": 0.6}),
    "serra": ("xote", 80, ["C", "Am", "Dm", "G7", "C", "F", "G7", "C"] * 2, [
        (76, 1.5), (74, .5), (72, 1), (67, 1), (69, 1), (72, 1), (76, 2), (77, 1.5), (76, .5), (74, 1), (69, 1),
        (71, 1), (74, 1), (77, 1), (None, 1), (79, 1.5), (77, .5), (76, 1), (72, 1),
        (77, 1), (76, .5), (74, .5), (72, 1), (69, 1), (71, 1), (74, 1), (67, 1), (71, 1), (72, 3), (None, 1)],
        {"solos": ["sanfona", "pifano"], "base": "sanfona", "percussao": 0.4, "solo": 0.5}),
    # De noite.
    "noite": ("toada", 58, ["Am", "F", "C", "G", "Am", "F", "E7", "Am"] * 2, [
        (69, 3), (71, 1), (72, 2), (69, 2), (67, 3), (64, 1), (67, 2), (None, 2),
        (76, 3), (74, 1), (72, 2), (77, 2), (76, 1), (74, 1), (71, 1), (68, 1), (69, 3), (None, 1)],
        {"solos": ["viola", "pifano"], "percussao": 0, "solo": 0.45}),
    "sereno": ("toada", 63, ["G", "Em", "C", "D", "G", "Em", "D", "G"] * 2, [
        (71, 1), (74, 1), (71, 2), (67, 1), (71, 1), (64, 2), (72, 1.5), (71, .5), (67, 2), (69, 3), (None, 1),
        (74, 1), (79, 1), (74, 2), (76, 1.5), (74, .5), (71, 2), (69, 1), (72, 1), (66, 2), (67, 3), (None, 1)],
        {"solos": ["viola", "rabeca"], "percussao": 0, "solo": 0.45}),
    # Depois da chuva de 1880.
    "verde": ("baiao", 104, ["G", "D", "C", "G", "Em", "C", "D", "G"] * 2, [
        (67, .5), (71, .5), (74, 1), (79, 1), (74, 1), (78, 1), (74, .5), (78, .5), (81, 2),
        (79, 1), (76, .5), (74, .5), (72, 1), (76, 1), (74, 2), (71, 1), (None, 1),
        (76, .5), (79, .5), (76, 1), (71, 1), (76, 1), (76, 1), (79, 1), (84, 1), (79, 1),
        (81, 1), (78, .5), (76, .5), (74, 1), (69, 1), (71, .5), (69, .5), (67, 2), (None, 1)],
        {"solos": ["sanfona", "pifano"], "base": "sanfona", "percussao": 0.5, "solo": 0.5}),
    # Dentro: a consulta e a casa do Bento.
    "consulta": ("toada", 60, ["Dm", "Bb", "F", "C", "Dm", "Gm", "A7", "Dm"], [
        (62, 3), (65, 1), (62, 2), (65, 2), (65, 3), (69, 1), (67, 3), (None, 1),
        (69, 3), (67, 1), (67, 2), (70, 2), (69, 2), (64, 1), (61, 1), (62, 3), (None, 1)],
        {"solos": ["viola"], "percussao": 0, "solo": 0.4}),
    "casa": ("toada", 66, ["G", "D", "Em", "C", "G", "D", "C", "G"] * 2, [
        (74, 1.5), (71, .5), (67, 2), (69, 1), (74, 1), (66, 2), (67, 1), (71, 1), (76, 2), (72, 3), (None, 1),
        (79, 1.5), (74, .5), (71, 2), (78, 1), (74, 1), (69, 2), (67, 1), (72, 1), (76, 1), (72, 1), (71, 3), (None, 1)],
        {"solos": ["viola", "sanfona"], "percussao": 0, "solo": 0.45}),
    # A história.
    "estrada": ("toada", 92, ["Dm", "C", "Dm", "C", "Bb", "C", "A7", "Dm"] * 2, [
        (74, 1), (69, .5), (72, .5), (74, 2), (72, 1), (67, 1), (64, 2),
        (65, .5), (67, .5), (69, 1), (74, 1), (69, 1), (72, 3), (None, 1),
        (74, 1), (70, 1), (77, 2), (76, 1), (72, 1), (67, 2), (69, 1), (73, 1), (76, 1), (73, 1), (74, 3), (None, 1)],
        {"solos": ["viola", "pifano"], "percussao": 0, "solo": 0.65}),
    "comica": ("arrasta", 126, ["D", "A7", "D", "A7", "G", "D", "A7", "D"] * 2, "velorio",
        {"solos": ["pifano"], "percussao": 0.6, "dupla": True, "solo": 0.5}),
    # A história pede: na capela, a rabeca toca a música do velório de Zé, e agora ninguém ri.
    "capela": ("toada", 58, ["D", "A7", "D", "A7", "G", "D", "A7", "D"], "velorio",
        {"solos": ["rabeca"], "percussao": 0, "solo": 0.55}),
    "romance": ("xote", 66, ["C", "Am", "F", "G7", "Em", "Am", "G7", "C"] * 2, [
        (72, 1.5), (74, .5), (76, 2), (76, 1), (72, 1), (69, 2), (69, 1.5), (72, .5), (77, 2), (74, 3), (None, 1),
        (76, 1), (79, 1), (71, 2), (72, 1.5), (71, .5), (69, 2), (71, 1), (74, 1), (77, 1), (74, 1), (72, 3), (None, 1)],
        {"solos": ["sanfona", "viola"], "percussao": 0, "solo": 0.45}),
    "luto": ("toada", 50, ["Am", "Em", "F", "E7", "Am", "Dm", "E7", "Am"], [
        (69, 3), (72, 1), (71, 3), (67, 1), (69, 2), (65, 2), (64, 3), (None, 1),
        (76, 3), (72, 1), (74, 2), (69, 2), (71, 2), (68, 2), (69, 3), (None, 1)],
        {"solos": ["rabeca"], "percussao": 0, "solo": 0.5}),
    "lembranca": ("toada", 60, ["F", "C", "Dm", "Bb", "F", "Gm", "C", "F"], [
        (72, 2), (69, 2), (67, 3), (64, 1), (65, 1), (69, 1), (74, 2), (70, 3), (None, 1),
        (77, 2), (72, 2), (70, 1.5), (69, .5), (67, 2), (64, 1), (67, 1), (72, 1), (70, 1), (69, 3), (None, 1)],
        {"solos": ["pifano"], "percussao": 0, "solo": 0.5}),
    "bando": ("xaxado", 112, ["Em", "Em", "D", "Em", "G", "D", "Am", "Em"] * 2, [
        (64, .5), (67, .5), (71, 1), (71, .5), (69, .5), (67, 1), (76, 1), (74, .5), (71, .5), (67, 1), (71, 1),
        (69, 1), (66, .5), (69, .5), (74, 1), (69, 1), (71, 1), (67, 1), (64, 1), (None, 1),
        (74, 1), (71, .5), (74, .5), (79, 1), (74, 1), (78, 1), (74, .5), (69, .5), (66, 1), (69, 1),
        (72, 1), (71, .5), (69, .5), (64, 1), (69, 1), (67, .5), (66, .5), (64, 2), (None, 1)],
        {"solos": ["viola", "rabeca"], "percussao": 0.5, "solo": 0.6}),
    # Perigo.
    "tensao": ("toada", 60, ["Dm", "C", "Bb", "A7", "Dm", "Gm", "A7", "Dm"], [
        (69, 3), (67, .5), (65, .5), (64, 3), (None, 1), (62, 2), (65, 2), (64, 3), (None, 1),
        (74, 3), (72, .5), (69, .5), (70, 3), (None, 1), (67, 1), (64, 1), (61, 2), (62, 3), (None, 1)],
        {"solos": ["sanfona"], "percussao": 0, "solo": 0.7}),
    "perseguicao": ("baiao", 138, ["Dm", "Dm", "C", "Dm", "Bb", "C", "A7", "Dm"] * 2, [
        (62, .5), (62, .5), (65, .5), (62, .5), (69, .5), (67, .5), (65, .5), (60, .5),
        (62, .5), (62, .5), (65, .5), (67, .5), (69, 1), (74, 1),
        (72, .5), (72, .5), (67, .5), (72, .5), (76, .5), (74, .5), (72, .5), (67, .5), (69, .5), (67, .5), (65, .5), (64, .5), (62, 2),
        (70, .5), (70, .5), (74, .5), (70, .5), (77, 1), (74, 1), (72, .5), (72, .5), (76, .5), (72, .5), (79, 1), (76, 1),
        (73, .5), (76, .5), (73, .5), (69, .5), (67, .5), (69, .5), (64, .5), (61, .5), (62, 2), (62, 2)],
        {"solos": ["viola", "rabeca"], "percussao": 0.9, "solo": 0.6}),
    "tiroteio": ("arrasta", 156, ["Am", "Am", "G", "Am", "F", "G", "E7", "Am"] * 2, [
        (69, .5), (69, .5), (72, .5), (69, .5), (76, .5), (74, .5), (72, .5), (71, .5), (69, .5), (71, .5), (72, .5), (74, .5), (76, 1), (69, 1),
        (67, .5), (67, .5), (71, .5), (67, .5), (74, .5), (72, .5), (71, .5), (69, .5), (69, .5), (72, .5), (71, .5), (67, .5), (69, 2),
        (77, .5), (76, .5), (72, .5), (69, .5), (77, 1), (72, 1), (79, .5), (77, .5), (74, .5), (71, .5), (79, 1), (74, 1),
        (80, .5), (76, .5), (74, .5), (71, .5), (68, .5), (71, .5), (74, .5), (76, .5), (69, .5), (76, .5), (72, .5), (71, .5), (69, 2)],
        {"solos": ["rabeca", "viola"], "percussao": 1.0, "solo": 0.55}),
}
MELODIAS = {"velorio": [
    (74, .5), (78, .5), (74, .5), (69, .5), (74, 1), (None, 1), (73, .5), (76, .5), (73, .5), (69, .5), (73, 1), (None, 1),
    (74, .5), (78, .5), (81, .5), (78, .5), (74, .5), (69, .5), (66, 1), (67, .5), (69, .5), (73, .5), (76, .5), (73, 1), (None, 1),
    (79, .5), (78, .5), (79, .5), (74, .5), (71, 1), (74, 1), (78, .5), (76, .5), (78, .5), (74, .5), (69, 1), (74, 1),
    (76, .5), (73, .5), (69, .5), (73, .5), (76, .5), (73, .5), (69, 1), (74, 1), (69, 1), (62, 1), (None, 1)]}


# --- Forró -------------------------------------------------------------------
# O xote é lento, o baião anda, o arrasta-pé corre. As letras estão em textos/forro.json.

ENTRADA = 4  # compassos só de sanfona antes da voz: os quatro últimos, que preparam a volta
FORROS = {
    # Juntar e gastar: um xote que não decide.
    "moeda": ("xote", 84, ["G", "C", "D", "G", "G", "C", "D", "G", "Em", "Am", "D", "G", "C", "G", "D", "G"], [
        (67, 1), (71, .5), (69, .5), (67, 1), (62, 1), (64, 1), (67, .5), (69, .5), (72, 2),
        (74, .5), (72, .5), (69, 1), (66, 1), (69, 1), (71, 3), (None, 1),
        (74, 1), (71, .5), (74, .5), (71, 1), (67, 1), (72, 1), (71, .5), (69, .5), (67, 2),
        (66, .5), (69, .5), (72, 1), (69, 1), (66, 1), (67, 3), (None, 1),
        (71, 1.5), (69, .5), (67, 1), (64, 1), (69, 1.5), (67, .5), (64, 2),
        (66, 1), (69, 1), (74, 1), (72, 1), (71, 3), (69, 1),
        (72, 1), (76, 1), (74, .5), (72, .5), (71, 1), (74, 1.5), (71, .5), (67, 2),
        (69, .5), (72, .5), (69, 1), (66, 1), (62, 1), (67, 3), (None, 1)]),
    # Enriquecer a qualquer custo: baião com a sétima abaixada, que puxa para o sertão.
    "cerca": ("baiao", 108, ["D", "D", "C", "D", "D", "G", "C", "D", "Bm", "G", "Am", "D", "G", "C", "Am", "D"], [
        (62, .5), (66, .5), (69, 1), (69, .5), (71, .5), (72, 1), (69, 1.5), (66, .5), (62, 2),
        (64, .5), (67, .5), (72, 1), (71, .5), (67, .5), (64, 1), (66, 1.5), (64, .5), (62, 2),
        (74, 1), (72, .5), (71, .5), (69, 1), (66, 1), (67, 1.5), (71, .5), (74, 2),
        (72, .5), (71, .5), (67, 1), (64, 1), (60, 1), (62, 3), (None, 1),
        (71, 1), (74, 1), (78, 1), (74, 1), (74, 1.5), (71, .5), (67, 2),
        (72, .5), (71, .5), (69, 1), (64, 1), (60, 1), (66, 1.5), (67, .5), (69, 2),
        (71, 1), (74, 1), (71, 1), (67, 1), (67, .5), (72, .5), (76, 1), (72, 2),
        (69, .5), (67, .5), (64, 1), (60, 1), (64, 1), (62, 3), (None, 1)]),
    # O bode do coronel: arrasta-pé para rir.
    "barao": ("arrasta", 150, ["A", "A", "E7", "A", "A", "D", "E7", "A"] * 2, [
        (69, .5), (73, .5), (76, .5), (73, .5), (69, 1), (76, 1), (73, .5), (76, .5), (81, .5), (76, .5), (73, 2),
        (74, .5), (71, .5), (68, .5), (71, .5), (74, 1), (76, 1), (73, 1), (69, 1), (69, 2),
        (81, .5), (80, .5), (81, .5), (76, .5), (73, 1), (76, 1), (78, .5), (74, .5), (69, .5), (74, .5), (78, 2),
        (76, .5), (74, .5), (71, .5), (68, .5), (71, 1), (68, 1), (69, 1), (76, 1), (69, 2)]),
    # O mesmo fogo assa o pão e queima o roçado: xote em tom menor.
    "fogo": ("xote", 76, ["Am", "Dm", "G", "C", "F", "Dm", "E7", "Am"] * 2, [
        (69, 1.5), (71, .5), (72, 1), (76, 1), (74, 1.5), (72, .5), (69, 2),
        (71, 1), (74, .5), (72, .5), (71, 1), (67, 1), (72, 2), (67, 1), (None, 1),
        (69, 1), (72, 1), (77, 1), (76, 1), (74, 1.5), (77, .5), (74, 1), (69, 1),
        (71, .5), (74, .5), (71, 1), (68, 1), (64, 1), (69, 3), (None, 1)]),
}


def forro(nome):
    """A mesma melodia para a sanfona e para quem canta. Quando entra a voz, a sanfona abaixa."""
    levada, bpm, acordes, frases = FORROS[nome]
    batida = 60 / bpm
    base = arranjo(levada, bpm, acordes[-ENTRADA:] + acordes, [(None, 1)], ["sanfona"], base="sanfona")
    notas = [n for n in notas_no_tempo(frases, len(acordes) * 4)]
    solo, voz = np.zeros(len(base) + 3 * TAXA), np.zeros(len(base) + 3 * TAXA)
    inicio = (len(acordes) - ENTRADA) * 4
    for quando, nota, dura, _ in notas:
        if quando >= inicio:
            somar(solo, sanfona(nota, dura * batida * 0.95, 0.75), (quando - inicio) * batida)
        somar(solo, sanfona(nota, dura * batida * 0.95, 0.09), (quando + ENTRADA * 4) * batida)
    import gerar_canto
    letra = next(f for f in json.loads((PASTA.parent.parent / "textos" / "forro.json").read_text("utf-8"))
                 if f["arquivo"] == "forro_" + nome)
    for i, verso in enumerate(letra["letra"]):
        comeco = i * letra["batidas_por_verso"]
        canto = gerar_canto.cantar(letra["canta"], verso, notas, comeco, letra["batidas_por_verso"], bpm, TAXA)
        # O canto traz um respiro antes da primeira batida, para a consoante chegar antes dela.
        somar(voz, canto, (comeco + ENTRADA * 4) * batida - gerar_canto.ANTES)
    total = len(base) / TAXA
    medio = np.sqrt(np.mean(base ** 2))
    # Entre 1.500 e 5.000 hertz ficam as consoantes: é o que faz entender a letra.
    voz += 0.9 * filtro(voz, 1500, 5000)[: len(voz)]
    voz *= 2.6 * medio / np.sqrt(np.mean(voz[np.abs(voz) > 0.05 * np.abs(voz).max()] ** 2))
    return base + sala(dobrar_o_fim(solo, total)) + sala(dobrar_o_fim(voz, total))


def fazer(nome):
    sons.acaso = np.random.default_rng(crc32(nome.encode()))  # cada música com a sua semente
    if nome in FORROS:
        conferir(nome, *FORROS[nome][2:])
        sons.guardar("forro_" + nome, igualar(forro(nome)), None)
        return
    levada, bpm, acordes, frases, opcoes = MUSICAS[nome]
    if isinstance(frases, str):
        frases = MELODIAS[frases]
    if nome != "tema":  # o tema pisa fora do acorde de propósito, e resolve depois
        conferir(nome, acordes, frases)
    sons.guardar("musica_" + nome, igualar(arranjo(levada, bpm, acordes, frases, **opcoes)), None)


if __name__ == "__main__":
    with Pool() as equipe:
        equipe.map(fazer, sys.argv[1:] or [*MUSICAS, *FORROS], chunksize=1)
