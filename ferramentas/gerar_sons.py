"""Fabrica todos os sons e músicas do jogo com contas, sem gravação de ninguém.

    pip install numpy
    python ferramentas/gerar_sons.py

Precisa também do ffmpeg, que transforma o som em .ogg, um arquivo menor.
Som é uma lista de números: a posição do alto-falante, 22.050 vezes por segundo.
"""
import subprocess
from pathlib import Path

import numpy as np

TAXA = 22050
PASTA = next((Path(__file__).parent.parent / "jogo").glob("jogo-do-m*")) / "som" / "arquivos"
acaso = np.random.default_rng(1878)  # semente fixa: gera sempre os mesmos sons


# --- Peças -------------------------------------------------------------------

def tempo(segundos):
    return np.arange(int(segundos * TAXA)) / TAXA


def ruido(segundos):
    return acaso.uniform(-1, 1, int(segundos * TAXA))


def filtro(som, grave, agudo):
    """Deixa passar só as frequências entre grave e agudo, em hertz."""
    espectro = np.fft.rfft(som)
    hertz = np.fft.rfftfreq(len(som), 1 / TAXA)
    # Bordas macias: um corte seco no espectro faz o som apitar.
    ganho = 1 / (1 + (hertz / agudo) ** 6)
    if grave > 0:
        ganho *= 1 - 1 / (1 + (hertz / grave) ** 6)
    return np.fft.irfft(espectro * ganho, len(som))


def cair(som, meia_vida):
    """O volume cai pela metade a cada meia_vida segundos."""
    return som * 0.5 ** (np.arange(len(som)) / TAXA / meia_vida)


def onda(frequencia, segundos):
    """Um seno. A frequência pode ser um número ou uma lista que muda no tempo."""
    n = int(segundos * TAXA)
    fase = np.cumsum(np.broadcast_to(frequencia, n)) / TAXA
    return np.sin(2 * np.pi * fase)


def somar(fundo, som, inicio, volume=1.0):
    i = int(inicio * TAXA)
    fim = min(len(fundo), i + len(som))
    if fim > i:
        fundo[i:fim] += som[: fim - i] * volume


def emendar(som, segundos=1.0):
    """Mistura o fim com o começo, para o som repetir sem degrau."""
    n = int(segundos * TAXA)
    subida = np.linspace(0, 1, n)
    corpo = som[:-n].copy()
    corpo[:n] = som[:n] * subida + som[-n:] * (1 - subida)
    return corpo


def corda(nota, segundos, brilho=0.5):
    """Karplus-Strong: um estalo dando voltas numa corda e perdendo o agudo a cada volta."""
    # A volta tem um número inteiro de amostras. Com 4 vezes mais amostras, a nota erra menos.
    fina = 4 * TAXA
    frequencia = 440 * 2 ** ((nota - 69) / 12)  # 69 é o lá de 440 Hz; 12 notas dobram
    volta = int(round(fina / frequencia - 1.5))  # a média abaixo atrasa 1,5 amostra
    n = int(segundos * fina)
    estalo = np.repeat(acaso.uniform(-1, 1, volta // 4 + 1), 4)[:volta]
    volta_atual = brilho * estalo + (1 - brilho) * np.roll(estalo, 4)
    pedacos = [volta_atual]
    for _ in range(n // volta + 1):
        # Média de quatro vizinhos: apaga primeiro as ondas curtas, que são as agudas.
        media = sum(np.roll(volta_atual, k) for k in range(4)) / 4
        volta_atual = 0.996 * media
        pedacos.append(volta_atual)
    som = np.concatenate(pedacos)[: n // 4 * 4].reshape(-1, 4).mean(axis=1)
    return som * np.minimum(1, np.linspace(6, 0, len(som)))


def guardar(nome, som, volume=0.8):
    som = np.asarray(som, dtype=float)
    som = som / max(1e-9, np.abs(som).max()) * volume
    PASTA.mkdir(parents=True, exist_ok=True)
    pronto = (som * 32767).astype("<i2").tobytes()
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(TAXA), "-ac", "1", "-i", "-",
         "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "3", str(PASTA / f"{nome}.ogg")],
        input=pronto, check=True)
    print(f"{nome}: {len(som) / TAXA:.1f} s")


# --- Efeitos -----------------------------------------------------------------

def passos():
    for i in range(4):
        som = np.zeros(int(0.22 * TAXA))
        somar(som, cair(filtro(ruido(0.2), 60, 700 + 120 * i), 0.025), 0)
        somar(som, cair(filtro(ruido(0.12), 900, 3500), 0.02), 0.05, 0.25)
        guardar(f"passo{i}", som, 0.5)


def portas():
    t = tempo(0.9)
    rangido = 95 + 60 * np.sin(2 * np.pi * 1.3 * t) + 25 * np.sin(2 * np.pi * 7 * t)
    fase = np.cumsum(rangido) / TAXA
    som = filtro((fase % 1) ** 6, 350, 3200) * np.sin(np.pi * t / 0.9) ** 0.6
    guardar("porta_abre", som, 0.35)
    baque = cair(onda(np.linspace(130, 60, int(0.4 * TAXA)), 0.4), 0.06)
    somar(baque, cair(filtro(ruido(0.2), 200, 1800), 0.02), 0, 0.8)
    guardar("porta_fecha", baque, 0.7)
    batidas = np.zeros(int(0.9 * TAXA))
    for i in range(3):
        toque = cair(onda(210, 0.2), 0.02)
        somar(toque, cair(filtro(ruido(0.1), 300, 2500), 0.008), 0)
        somar(batidas, toque, i * 0.22)
    guardar("bater", batidas, 0.6)


def sino_de_vidro(notas, segundos, meia_vida):
    som = np.zeros(int(segundos * TAXA))
    for frequencia, volume in notas:
        somar(som, cair(onda(frequencia, segundos), meia_vida * 1200 / frequencia), 0, volume)
    return som


def objetos():
    folhas = np.zeros(int(0.7 * TAXA))
    for i in range(14):
        somar(folhas, cair(filtro(ruido(0.12), 1500, 7000), 0.02), acaso.uniform(0, 0.55), acaso.uniform(0.3, 1))
    guardar("folhas", folhas, 0.45)
    guardar("vidro", sino_de_vidro([(2100, 1), (3380, 0.6), (5200, 0.4)], 0.6, 0.12), 0.4)
    quebra = np.zeros(int(0.9 * TAXA))
    somar(quebra, cair(filtro(ruido(0.3), 1500, 9000), 0.03), 0)
    for i in range(16):
        caco = sino_de_vidro([(acaso.uniform(2200, 6500), 1)], 0.3, 0.1)
        somar(quebra, caco, acaso.uniform(0, 0.45), acaso.uniform(0.1, 0.5))
    guardar("quebra", quebra, 0.6)
    liquido = np.zeros(int(0.9 * TAXA))
    for i in range(16):
        f = acaso.uniform(350, 900)
        bolha = cair(onda(np.linspace(f, f * 1.7, int(0.07 * TAXA)), 0.07), 0.02)
        somar(liquido, bolha, i * 0.05 + acaso.uniform(0, 0.02), acaso.uniform(0.4, 1))
    guardar("liquido", liquido, 0.4)
    moeda = np.zeros(int(0.8 * TAXA))
    for i, quando in enumerate([0, 0.11, 0.17, 0.2]):
        somar(moeda, sino_de_vidro([(3100 + 90 * i, 1), (4650, 0.7), (7300, 0.4)], 0.5, 0.16), quando, 0.8**i)
    guardar("moeda", moeda, 0.35)
    madeira = cair(onda(np.linspace(190, 120, int(0.3 * TAXA)), 0.3), 0.03)
    somar(madeira, cair(filtro(ruido(0.15), 200, 1500), 0.02), 0, 0.9)
    guardar("madeira", madeira, 0.6)
    golpe = cair(onda(np.linspace(120, 45, int(0.25 * TAXA)), 0.25), 0.04)
    somar(golpe, cair(filtro(ruido(0.1), 300, 2200), 0.012), 0, 0.7)
    guardar("golpe", golpe, 0.8)
    apito = onda(2350 + 90 * np.sign(onda(24, 0.8)), 0.8) + 0.15 * filtro(ruido(0.8), 1500, 5000)
    guardar("apito", apito * np.minimum(1, np.linspace(0, 30, len(apito))) * np.minimum(1, np.linspace(12, 0, len(apito))), 0.35)
    casco = cair(onda(np.linspace(420, 180, int(0.12 * TAXA)), 0.12), 0.012)
    somar(casco, cair(filtro(ruido(0.1), 100, 1400), 0.018), 0, 0.8)
    guardar("casco", casco, 0.6)
    sino = np.zeros(int(4 * TAXA))
    for parcial, volume, meia in [(0.5, 0.5, 1.5), (1, 1, 1.0), (1.19, 0.6, 0.7), (1.5, 0.35, 0.5), (2, 0.5, 0.4), (2.74, 0.25, 0.25)]:
        somar(sino, cair(onda(392 * parcial, 4), meia), 0, volume)
    guardar("sino", sino, 0.5)


def garganta(frequencia, formantes, segundos, aspereza=0.0):
    """Cordas vocais (dente de serra) passando pela boca (duas ou três ressonâncias)."""
    n = int(segundos * TAXA)
    f = np.broadcast_to(frequencia, n) * (1 + aspereza * filtro(ruido(segundos), 0, 60) * 4)
    serra = 2 * ((np.cumsum(f) / TAXA) % 1) - 1
    som = np.zeros(n)
    for centro, largura, volume in formantes:
        som += volume * filtro(serra, centro - largura, centro + largura)
    return som * np.sin(np.pi * np.linspace(0, 1, n)) ** 0.5


def bichos():
    n = int(0.22 * TAXA)
    curva = np.concatenate([np.linspace(330, 520, n // 4), np.linspace(520, 230, n - n // 4)])
    au = garganta(curva, [(700, 250, 1), (1300, 350, 0.8), (2600, 600, 0.3)], 0.22, 0.4)
    au += 0.25 * filtro(ruido(0.22), 500, 3000) * np.sin(np.pi * np.linspace(0, 1, n))
    latido = np.zeros(int(0.65 * TAXA))
    somar(latido, au, 0)
    somar(latido, au, 0.33, 0.85)
    guardar("latido", latido, 0.6)
    n = int(0.8 * TAXA)
    curva = np.concatenate([np.linspace(480, 760, n // 3), np.linspace(760, 470, n - n // 3)])
    miado = garganta(curva, [(850, 300, 0.7), (1700, 500, 1), (3000, 600, 0.3)], 0.8)
    guardar("miado", miado, 0.35)
    bufo = filtro(ruido(0.7), 150, 1800) * np.sin(np.pi * np.linspace(0, 1, int(0.7 * TAXA))) * (0.6 + 0.4 * onda(28, 0.7))
    guardar("cavalo", bufo, 0.5)


def falas():
    """Sílabas sem sentido, para quando o computador não tem uma voz em português."""
    vogais = {"a": (750, 1250), "e": (480, 1900), "i": (300, 2200), "o": (480, 900), "u": (330, 750)}
    for i, (f1, f2) in enumerate(vogais.values()):
        n = int(0.15 * TAXA)
        silaba = garganta(np.linspace(150, 128, n), [(f1, 110, 1), (f2, 160, 0.6), (2700, 300, 0.2)], 0.15)
        somar(silaba, cair(filtro(ruido(0.03), 800, 4000), 0.006), 0, 0.15)
        guardar(f"silaba{i}", silaba, 0.5)


# --- Ambientes ---------------------------------------------------------------

def vento(segundos):
    t = tempo(segundos)
    sopro = 0.55 + 0.45 * np.sin(2 * np.pi * t / 9.0) * np.sin(2 * np.pi * t / 5.3)
    return filtro(ruido(segundos), 90, 420) * sopro


def ambientes():
    dia = vento(33) * 0.9
    cigarra = filtro(ruido(33), 4300, 5600) * (0.5 + 0.5 * onda(37, 33)) * np.clip(onda(1 / 16, 33), 0, 1)
    dia += 0.16 * cigarra
    for i in range(16):
        base = acaso.uniform(2300, 3600)
        canto = np.zeros(int(1.2 * TAXA))
        for k in range(acaso.integers(2, 6)):
            subida = np.linspace(base, base * acaso.choice([0.8, 1.25]), int(0.09 * TAXA))
            somar(canto, onda(subida, 0.09) * np.hanning(len(subida)), k * 0.15)
        somar(dia, canto, acaso.uniform(1, 30), acaso.uniform(0.02, 0.07))
    guardar("ambiente_dia", emendar(dia, 2), 0.5)

    noite = vento(25) * 0.5
    for f, volume, ritmo in [(4100, 0.05, 2.1), (4650, 0.035, 2.7), (3700, 0.03, 1.6)]:
        pulso = np.clip(onda(ritmo, 25), 0, 1) * (0.5 + 0.5 * np.sign(onda(31, 25)))
        noite += volume * onda(f, 25) * filtro(pulso, 0, 300)
    for i in range(110):  # estalos da fogueira
        somar(noite, cair(filtro(ruido(0.05), 700, 6000), 0.005), acaso.uniform(0, 24.5), acaso.uniform(0.1, 0.7))
    guardar("ambiente_noite", emendar(noite, 2), 0.5)


# --- Músicas -----------------------------------------------------------------
# Notas em números: 62 é ré. O modo usa a sétima abaixada (dó natural sobre ré),
# comum na viola nordestina.

def zabumba(forte=True):
    if forte:
        return cair(onda(np.linspace(95, 48, int(0.4 * TAXA)), 0.4), 0.08)
    return cair(filtro(ruido(0.12), 700, 3500), 0.012) * 0.5


def triangulo(aberto):
    return cair(onda(4200, 0.3) + 0.6 * onda(6900, 0.3), 0.07 if aberto else 0.018)


ACORDES = {"D": [50, 57, 62, 66, 69], "C": [48, 55, 60, 64, 67], "G": [43, 55, 59, 62, 67], "Am": [45, 57, 60, 64, 69], "Bm": [47, 54, 59, 62, 66], "Dm": [50, 57, 62, 65, 69]}
# Cada melodia é uma fila de (nota, tempos). None é silêncio.
MELODIA = [(69, 1.5), (71, 0.5), (72, 1), (71, 1), (69, 2), (66, 2), (67, 1.5), (69, 0.5), (67, 1), (64, 1), (62, 4),
           (69, 1.5), (71, 0.5), (72, 1), (74, 1), (76, 2), (74, 1), (72, 1), (71, 1), (69, 1), (67, 1), (64, 1), (62, 4)]


def musica(acordes, batidas_por_minuto, melodia, dedilhado, percussao, volume_melodia=0.8):
    batida = 60 / batidas_por_minuto
    total = len(acordes) * 4 * batida
    som = np.zeros(int((total + 3) * TAXA))
    for compasso, nome in enumerate(acordes):
        notas = ACORDES[nome]
        inicio = compasso * 4 * batida
        somar(som, corda(notas[0] - 12, 2.5, 0.25), inicio, 0.9)
        somar(som, corda(notas[1] - 12, 1.8, 0.25), inicio + 2 * batida, 0.6)
        for i, dedo in enumerate(dedilhado):
            if dedo is not None:
                atraso = acaso.uniform(0, 0.012)  # ninguém toca no tempo exato
                somar(som, corda(notas[dedo], 1.6, 0.45), inicio + i * batida / 2 + atraso, acaso.uniform(0.28, 0.4))
        if percussao:
            # Baião: o grave cai no 1 e na metade do 2.
            for quando in [0, 1.5, 2, 3.5]:
                somar(som, zabumba(), inicio + quando * batida, 0.8 * percussao)
            for quando in [1, 3]:
                somar(som, zabumba(False), inicio + quando * batida, 1.0 * percussao)
            for i in range(8):
                somar(som, triangulo(i % 4 == 2), inicio + i * batida / 2, 0.05 * percussao)
    quando = 0
    while melodia and quando < len(acordes) * 4:
        for nota, dura in melodia:
            if nota is not None and quando < len(acordes) * 4:
                t = quando * batida + acaso.uniform(0, 0.015)
                somar(som, corda(nota, 2.2, 0.8), t, volume_melodia)
                somar(som, corda(nota + 0.08, 2.2, 0.8), t, volume_melodia * 0.5)  # viola tem cordas em pares
            quando += dura
    # O que sobra depois do fim volta para o começo, e a música repete sem corte.
    corpo = som[: int(total * TAXA)].copy()
    resto = som[int(total * TAXA) :]
    corpo[: len(resto)] += resto
    # Eco simples: a sala devolve o som mais fraco.
    for atraso, volume in [(0.11, 0.22), (0.23, 0.13), (0.37, 0.07)]:
        corpo += volume * np.roll(corpo, int(atraso * TAXA))
    return corpo


def musicas():
    ciclo = ["D", "C", "G", "D", "D", "C", "Am", "D"]
    guardar("musica_tema", musica(ciclo, 66, MELODIA, [1, 2, 3, 4, 3, 2, 3, 2], 0, 0.9), 0.6)
    calma = [(None, 8)] + MELODIA[:11] + [(None, 8)]
    guardar("musica_vila", musica(ciclo + ["Bm", "G", "Am", "D"] + ciclo, 84, calma, [1, 3, 2, 4, None, 3, 2, 3], 0.35, 0.55), 0.5)
    corrida = [(62, 0.5), (62, 0.5), (65, 0.5), (62, 0.5), (69, 0.5), (67, 0.5), (65, 0.5), (60, 0.5)]
    guardar("musica_perseguicao", musica(["Dm", "Dm", "C", "Dm"] * 2, 138, corrida, [1, 2, 3, 2, 1, 3, 4, 3], 1.0, 0.5), 0.6)


# --- Forró -------------------------------------------------------------------
# Composições originais deste jogo. O xote é lento, o baião anda, o arrasta-pé corre,
# e a toada quase não tem ritmo. As letras estão em textos/forro.json.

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


# Em que ponto de cada compasso (de 4 batidas) entram o grave, o estalo e o triângulo aberto.
LEVADAS = {
    "xote": {"grave": [0, 1.5, 2, 3.5], "estalo": [1, 3], "aberto": [0.5, 1.5, 2.5, 3.5], "resfolego": [0.5, 1.5, 2.5, 3.5]},
    "baiao": {"grave": [0, 0.75, 2, 2.75], "estalo": [1.5, 3.5], "aberto": [0.5, 1.5, 2.5, 3.5], "resfolego": [0.75, 1.5, 2.75, 3.5]},
    "arrasta": {"grave": [0, 1, 2, 3], "estalo": [0.5, 1.5, 2.5, 3.5], "aberto": [0.5, 1.5, 2.5, 3.5], "resfolego": [0.5, 1.5, 2.5, 3.5]},
    "toada": {"grave": [], "estalo": [], "aberto": [], "resfolego": []},
}
ACORDES.update({"Em": [40, 55, 59, 64, 67], "E7": [52, 56, 59, 62, 64, 68], "A": [45, 57, 61, 64, 69], "A7": [45, 55, 61, 64, 69], "F": [41, 53, 57, 60, 65], "E": [40, 52, 56, 59, 64], "G7": [43, 53, 59, 62, 67], "Gm": [43, 55, 58, 62, 67], "Bb": [46, 53, 58, 62, 65]})


def forro(levada, acordes, bpm, frases):
    """acordes: um por compasso. frases: a melodia, uma lista de (nota, batidas)."""
    batida = 60 / bpm
    total = len(acordes) * 4 * batida
    som = np.zeros(int((total + 3) * TAXA))
    jeito = LEVADAS[levada]
    for compasso, nome in enumerate(acordes):
        notas = ACORDES[nome]
        inicio = compasso * 4 * batida
        somar(som, corda(notas[0] - (12 if notas[0] > 45 else 0), 2.0, 0.25), inicio, 1.0)
        somar(som, corda(notas[1] - 12, 1.6, 0.25), inicio + 2 * batida, 0.8)
        for quando in jeito["grave"]:
            somar(som, zabumba(), inicio + quando * batida, 0.95 if quando in (0, 2) else 0.6)
        for quando in jeito["estalo"]:
            somar(som, zabumba(False), inicio + quando * batida, 0.9)
        for i in range(8 if levada != "toada" else 0):
            somar(som, triangulo(i / 2 in jeito["aberto"]), inicio + i * batida / 2, 0.05)
        for quando in jeito["resfolego"]:  # a mão esquerda da sanfona: acordes curtos
            for nota in notas[2:]:
                somar(som, sanfona(nota, 0.3 * batida, 0.16), inicio + quando * batida)
        if levada == "toada":
            for i, dedo in enumerate([0, 2, 3, 4, 3, 2, 3, 2]):
                somar(som, corda(notas[dedo], 2.4, 0.45), inicio + i * batida / 2, 0.35)
    quando = 0
    while quando < len(acordes) * 4 - 0.01:
        for nota, dura in frases:
            if nota is not None and quando < len(acordes) * 4:
                somar(som, sanfona(nota, dura * batida * 0.95, 0.75), quando * batida + acaso.uniform(0, 0.012))
                if dura >= 1:  # nota longa ganha a terça ou a sexta por baixo
                    acorde = ACORDES[acordes[int(quando // 4)]]
                    baixo = max((n + 12 * k for n in acorde for k in (0, 1, 2) if n + 12 * k <= nota - 3))
                    somar(som, sanfona(baixo, dura * batida * 0.95, 0.35), quando * batida)
            quando += dura
    corpo = som[: int(total * TAXA)].copy()
    resto = som[int(total * TAXA):]
    corpo[: len(resto)] += resto
    for atraso, volume in [(0.09, 0.18), (0.21, 0.1)]:
        corpo += volume * np.roll(corpo, int(atraso * TAXA))
    return corpo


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


FORROS = {
    # Juntar e gastar: um xote que não decide.
    "forro_moeda": ("xote", 84, ["G", "C", "D", "G", "G", "C", "D", "G", "Em", "Am", "D", "G", "C", "G", "D", "G"], [
        (67, 1), (71, .5), (69, .5), (67, 1), (62, 1), (64, 1), (67, .5), (69, .5), (72, 2),
        (74, .5), (72, .5), (69, 1), (66, 1), (69, 1), (71, 3), (None, 1),
        (74, 1), (71, .5), (74, .5), (71, 1), (67, 1), (72, 1), (71, .5), (69, .5), (67, 2),
        (66, .5), (69, .5), (72, 1), (69, 1), (66, 1), (67, 3), (None, 1),
        (71, 1.5), (69, .5), (67, 1), (64, 1), (69, 1.5), (67, .5), (64, 2),
        (66, 1), (69, 1), (74, 1), (72, 1), (71, 3), (69, 1),
        (72, 1), (76, 1), (74, .5), (72, .5), (71, 1), (74, 1.5), (71, .5), (67, 2),
        (69, .5), (72, .5), (69, 1), (66, 1), (62, 1), (67, 3), (None, 1)]),
    # Enriquecer a qualquer custo: baião com a sétima abaixada, que puxa para o sertão.
    "forro_cerca": ("baiao", 108, ["D", "D", "C", "D", "D", "G", "C", "D", "Bm", "G", "Am", "D", "G", "C", "Am", "D"], [
        (62, .5), (66, .5), (69, 1), (69, .5), (71, .5), (72, 1), (69, 1.5), (66, .5), (62, 2),
        (64, .5), (67, .5), (72, 1), (71, .5), (67, .5), (64, 1), (66, 1.5), (64, .5), (62, 2),
        (74, 1), (72, .5), (71, .5), (69, 1), (66, 1), (67, 1.5), (71, .5), (74, 2),
        (72, .5), (71, .5), (67, 1), (64, 1), (60, 1), (62, 3), (None, 1),
        (71, 1), (74, 1), (78, 1), (74, 1), (74, 1.5), (71, .5), (67, 2),
        (72, .5), (71, .5), (69, 1), (64, 1), (60, 1), (66, 1.5), (67, .5), (69, 2),
        (71, 1), (74, 1), (71, 1), (67, 1), (67, .5), (72, .5), (76, 1), (72, 2),
        (69, .5), (67, .5), (64, 1), (60, 1), (64, 1), (62, 3), (None, 1)]),
    # O bode do coronel: arrasta-pé para rir.
    "forro_barao": ("arrasta", 150, ["A", "A", "E7", "A", "A", "D", "E7", "A"] * 2, [
        (69, .5), (73, .5), (76, .5), (73, .5), (69, 1), (76, 1), (73, .5), (76, .5), (81, .5), (76, .5), (73, 2),
        (74, .5), (71, .5), (68, .5), (71, .5), (74, 1), (76, 1), (73, 1), (69, 1), (69, 2),
        (81, .5), (80, .5), (81, .5), (76, .5), (73, 1), (76, 1), (78, .5), (74, .5), (69, .5), (74, .5), (78, 2),
        (76, .5), (74, .5), (71, .5), (68, .5), (71, 1), (68, 1), (69, 1), (76, 1), (69, 2)]),
    # O mesmo fogo assa o pão e queima o roçado: xote em tom menor.
    "forro_fogo": ("xote", 76, ["Am", "Dm", "G", "C", "F", "Dm", "E7", "Am"] * 2, [
        (69, 1.5), (71, .5), (72, 1), (76, 1), (74, 1.5), (72, .5), (69, 2),
        (71, 1), (74, .5), (72, .5), (71, 1), (67, 1), (72, 2), (67, 1), (None, 1),
        (69, 1), (72, 1), (77, 1), (76, 1), (74, 1.5), (77, .5), (74, 1), (69, 1),
        (71, .5), (74, .5), (71, 1), (68, 1), (64, 1), (69, 3), (None, 1)]),
}


def forros():
    for nome, (levada, bpm, acordes, frases) in FORROS.items():
        conferir(nome, acordes, frases)
        guardar(nome, forro(levada, acordes, bpm, frases), 0.6)
    toada = ["Dm", "C", "Bb", "A7", "Dm", "Gm", "A7", "Dm"]
    aboio = [(69, 3), (67, .5), (65, .5), (64, 3), (None, 1), (62, 2), (65, 2), (64, 3), (None, 1),
             (74, 3), (72, .5), (69, .5), (70, 3), (None, 1), (67, 1), (64, 1), (61, 2), (62, 3), (None, 1)]
    conferir("musica_tensao", toada, aboio)
    guardar("musica_tensao", forro("toada", toada, 60, aboio), 0.5)


def tempestade():
    chuva = filtro(ruido(14), 900, 7000) * 0.6 + filtro(ruido(14), 100, 500) * 0.5
    for _ in range(260):  # gotas grossas na telha
        somar(chuva, cair(filtro(ruido(0.04), 1200, 5000), 0.005), acaso.uniform(0, 13.9), acaso.uniform(0.3, 1.2))
    guardar("ambiente_chuva", emendar(chuva, 2), 0.5)
    trovao = filtro(ruido(5), 25, 160) * np.minimum(1, tempo(5) * 12) * (0.6 + 0.4 * filtro(ruido(5), 0, 3) * 20)
    guardar("trovao", cair(trovao, 0.9) + 0.4 * np.pad(cair(filtro(ruido(1), 200, 2500), 0.06), (0, 4 * TAXA)), 0.9)
    estouro = cair(filtro(ruido(0.9), 60, 6000), 0.03) + 0.5 * cair(filtro(ruido(0.9), 60, 700), 0.16)
    guardar("tiro", estouro, 0.9)
    berro = garganta(330 + 26 * np.sign(onda(19, 0.8)), [(700, 250, 1), (1500, 400, 0.6), (2600, 600, 0.35)], 0.8, 0.3)
    guardar("bode", berro * np.hanning(len(berro)) ** 0.4, 0.7)


if __name__ == "__main__":
    for fabrica in [passos, portas, objetos, bichos, falas, ambientes, musicas, forros, tempestade]:
        fabrica()
