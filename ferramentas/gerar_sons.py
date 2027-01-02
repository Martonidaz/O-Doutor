"""Fabrica os sons do jogo com contas, sem gravação de ninguém. As músicas ficam em gerar_musicas.py.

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
    if volume is not None:  # None: quem chamou já acertou o volume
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


# --- Tempo ruim ---------------------------------------------------------------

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


def lendas():
    """O assobio da Comadre, o uivo do lobisomem, o canto da mãe-d'água e o da mãe-da-lua."""
    t = np.linspace(0, 1, int(0.9 * TAXA))
    nota = np.where(t < 0.45, 1500 + 900 * t, 2300 - 700 * t)  # sobe, quebra e desce
    guardar("assobio", (onda(nota, 0.9)[: len(t)] + 0.12 * filtro(ruido(0.9), 1500, 4000)[: len(t)]) * np.sin(np.pi * t) ** 0.6, 0.6)
    t = np.linspace(0, 1, int(3 * TAXA))
    nota = 190 + 210 * np.minimum(1, t * 3.5) - 130 * np.maximum(0, t - 0.6) + 5 * np.sin(2 * np.pi * 5 * 3 * t)
    guardar("uivo", garganta(nota, [(420, 180, 1), (850, 250, 0.5)], 3, 0.05), 0.7)
    canto = np.zeros(int(6.5 * TAXA))
    for i, (nota, dura) in enumerate([(69, 1.4), (72, 1.0), (71, 1.0), (67, 1.6), (64, 2.0)]):
        t = tempo(dura)
        hertz = 440 * 2 ** ((nota - 69) / 12) * (1 + 0.008 * np.sin(2 * np.pi * 5.2 * t))  # a voz treme de leve
        somar(canto, garganta(hertz, [(500, 200, 1), (1000, 250, 0.4)], dura), [0, 1.2, 2.0, 2.8, 4.2][i])
    eco = canto.copy()
    somar(eco, canto, 0.28, 0.35)  # a água devolve a voz
    guardar("canto_dagua", eco, 0.6)
    lamento = np.zeros(int(5.2 * TAXA))
    for i, nota in enumerate([76, 73, 71, 68, 64]):  # cinco notas, cada uma mais grave e mais fraca
        t = tempo(1.1)
        hertz = 440 * 2 ** ((nota - 69) / 12) * (1 - 0.05 * t)  # cada nota também escorrega para baixo
        somar(lamento, garganta(hertz, [(700, 200, 1), (1400, 300, 0.3)], 1.1), 0.8 * i, 1 - 0.13 * i)
    guardar("canto_da_lua", lamento, 0.6)


def assombros():
    """A reza da procissão e a gota no poço."""
    reza = np.zeros(int(7 * TAXA))
    for voz, (nota, atraso) in enumerate([(50, 0), (50.15, 0.09), (57, 0.05), (45, 0.14)]):
        for silaba in range(14):  # muitas bocas quase juntas: as palavras se perdem, sobra o murmúrio
            hertz = 440 * 2 ** ((nota - (2 if silaba % 7 == 6 else 0) - 69) / 12)
            boca = [(420, 160, 1), (900, 220, 0.4)] if silaba % 2 else [(330, 140, 1), (1500, 300, 0.25)]
            trecho = garganta(hertz, boca, 0.52, 0.08)
            somar(reza, trecho * np.sin(np.pi * np.linspace(0, 1, len(trecho))), 0.46 * silaba + atraso, 0.5)
    guardar("reza", reza, 0.5)
    poco = np.zeros(int(3.2 * TAXA))
    t = tempo(0.25)
    gota = cair(onda(700 + 900 * t / 0.25, 0.25), 0.04)
    for volta in range(7):  # cada volta entre as paredes chega mais fraca
        somar(poco, gota, 0.05 + 0.31 * volta, 0.55 ** volta)
    guardar("gota", poco, 0.6)


def estrada():
    """A onça, o chocalho da cascavel, o eixo do carro de boi, o trem e o atabaque."""
    global acaso
    acaso = np.random.default_rng(1880)  # dado próprio: gerar só estes não muda os outros
    n = int(1.3 * TAXA)
    rosnado = garganta(np.linspace(85, 62, n), [(300, 160, 1), (650, 250, 0.7), (1500, 500, 0.25)], 1.3, 0.8)
    guardar("onca", rosnado * (0.7 + 0.3 * onda(23, 1.3)), 0.7)
    # O chocalho são batidinhas secas, umas 45 por segundo.
    guardar("chocalho", filtro(ruido(1.6), 3500, 9000) * np.clip(onda(45, 1.6), 0, 1) ** 2 * np.minimum(1, np.linspace(0, 8, int(1.6 * TAXA))), 0.4)
    t = tempo(2.2)
    gemido = 240 + 45 * np.sin(2 * np.pi * 0.45 * t) + 9 * np.sin(2 * np.pi * 6 * t)
    fase = np.cumsum(gemido) / TAXA
    guardar("carro_de_boi", filtro((fase % 1) ** 3 - 0.25, 250, 2600) * np.sin(np.pi * t / 2.2) ** 0.7, 0.35)
    # O apito do vapor é um acorde: vários tubos soando juntos, com sopro por cima.
    t = tempo(2.4)
    sopro = np.minimum(1, t * 9) * np.minimum(1, (2.4 - t) * 3)
    acorde = sum(onda(f * (1 + 0.004 * np.sin(2 * np.pi * 5 * t)), 2.4) for f in (311, 370, 466, 554))
    guardar("trem_apito", (acorde + 0.5 * filtro(ruido(2.4), 800, 4000)) * sopro, 0.5)
    anda = np.zeros(int(4 * TAXA))
    for i in range(16):  # quatro bufadas por volta da roda, e a primeira é a mais forte
        somar(anda, cair(filtro(ruido(0.24), 120, 1700), 0.06), 0.25 * i, 1.0 if i % 4 == 0 else 0.6)
    guardar("trem_anda", anda, 0.5)
    couro = cair(onda(np.linspace(150, 92, int(0.5 * TAXA)), 0.5), 0.07)
    somar(couro, cair(filtro(ruido(0.1), 300, 2600), 0.01), 0, 0.5)
    batida = np.zeros(int(2.4 * TAXA))
    for quando, forca in [(0, 1), (0.45, 0.6), (0.75, 0.8), (1.2, 1), (1.5, 0.5), (1.8, 0.8), (2.1, 0.6)]:
        somar(batida, couro, quando, forca)
    guardar("atabaque", batida, 0.7)
    # O grunhido serve ao caititu, ao teiú e ao jacaré: curto, grave e mais áspero que o rosnado.
    n = int(0.6 * TAXA)
    grunhido = garganta(np.linspace(120, 70, n), [(420, 200, 1), (900, 300, 0.6), (2200, 700, 0.3)], 0.6, 1.1)
    guardar("grunhido", grunhido * (0.6 + 0.4 * onda(34, 0.6)), 0.6)


def campo():
    """O mugido: começa fechado, com a boca quase sem abrir, sobe meia oitava e cai devagar."""
    t = np.linspace(0, 1, int(1.7 * TAXA))
    nota = 82 + 46 * np.minimum(1, t * 4) - 34 * np.maximum(0, t - 0.45)
    fechado = garganta(nota, [(260, 120, 1)], 1.7, 0.12)
    aberto = garganta(nota, [(420, 200, 1), (820, 260, 0.45), (2100, 500, 0.12)], 1.7, 0.18)
    boca = np.clip((t - 0.12) * 5, 0, 1)
    guardar("mugido", (1 - boca) * fechado + boca * aberto, 0.7)


def doentes():
    """Os barulhos do corpo: tosse, espirro, soluço de choro, gemido e soluço de bêbado. Ninguém foi gravado."""
    global acaso
    acaso = np.random.default_rng(1881)
    # A tosse é o ar preso que escapa: um estalo, um sopro áspero e um resto de voz. Três, cada uma mais fraca.
    n = int(0.3 * TAXA)
    uma = cair(filtro(ruido(0.3), 350, 3200), 0.045) + 0.9 * cair(garganta(np.linspace(190, 95, n), [(620, 260, 1), (1250, 400, 0.6)], 0.3, 1.2), 0.07)
    tosse = np.zeros(int(1.5 * TAXA))
    for quando, forca in [(0, 1), (0.36, 0.8), (0.78, 0.6)]:
        somar(tosse, uma, quando, forca)
    guardar("tosse", tosse, 0.55)
    # O espirro: o ar entra chiando e subindo, para um instante e sai todo.
    entra = filtro(ruido(0.75), 900, 3000) * np.linspace(0, 1, int(0.75 * TAXA)) ** 2 * 0.35
    sai = cair(filtro(ruido(0.5), 1200, 7000), 0.07) + 0.7 * cair(garganta(np.linspace(330, 150, int(0.5 * TAXA)), [(500, 220, 1), (1900, 500, 0.6)], 0.5, 0.5), 0.08)
    espirro = np.zeros(int(1.5 * TAXA))
    somar(espirro, entra, 0)
    somar(espirro, sai, 0.86)
    guardar("espirro", espirro, 0.5)
    soluco = np.zeros(int(1.8 * TAXA))
    for quando, forca in [(0, 0.7), (0.34, 0.9), (0.62, 1), (1.15, 0.6)]:
        n = int(0.22 * TAXA)
        somar(soluco, garganta(np.linspace(250, 205, n), [(480, 200, 1), (1100, 350, 0.4)], 0.22, 0.4) + 0.3 * filtro(ruido(0.22), 800, 3000) * np.linspace(1, 0, n), quando, forca)
    guardar("soluco", soluco, 0.35)
    n = int(1.1 * TAXA)
    t = np.linspace(0, 1, n)
    guardar("gemido", garganta(150 + 26 * np.sin(np.pi * t) - 30 * t, [(430, 180, 1), (900, 300, 0.35), (2300, 600, 0.1)], 1.1, 0.35), 0.35)
    n = int(0.14 * TAXA)
    guardar("solucinho", np.concatenate([garganta(np.linspace(210, 420, n), [(600, 250, 1), (1400, 400, 0.5)], 0.14), np.zeros(n)]), 0.35)


if __name__ == "__main__":
    for fabrica in [passos, portas, objetos, bichos, falas, ambientes, tempestade, lendas, assombros, estrada, campo, doentes]:
        fabrica()
