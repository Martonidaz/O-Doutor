"""Faz uma voz falada cantar. Usado por gerar_musicas.py nos forrós.

    pip install kokoro-onnx==0.6.1 onnx pyworld "setuptools<81"

O Kokoro fala o verso (as vozes estão em vozes.json) e diz quanto dura cada som. O WORLD separa
a fala em três partes: a altura, o formato da boca e o sopro. A altura é trocada pela melodia,
as vogais são esticadas até o tempo certo, e as três partes são juntadas de novo.
"""
import re

import numpy as np
import onnx
import onnxruntime
import pyworld
from kokoro_onnx import Kokoro
from scipy.signal import resample_poly

import gerar_vozes as vozes

ANTES = 0.3  # segundos de folga antes da primeira batida, onde cabe a primeira consoante
QUADRO = 5.0  # o WORLD descreve a voz a cada 5 milésimos de segundo
POR_SOM = 600  # o Kokoro mede a duração em blocos de 600 amostras
VOGAIS = "aeiouɐɛɔæɪʊy"  # sem o ə, que o programa põe entre o r e outra consoante: "cerca" tem duas sílabas
PRONUNCIA = {"Ê": "Eh"}  # o que só aparece cantado; o resto está em vozes.json
SURDAS = "ptkfsʃʂxhχ"  # sons sem altura: neles as cordas vocais não vibram
kokoro = None


def acordar():
    """O modelo calcula a duração de cada som, mas não a mostra. Aqui ela vira uma saída."""
    global kokoro
    vozes.baixar_modelo()
    modelo = onnx.load(str(vozes.MODELO / "kokoro-v1.0.onnx"))
    modelo.graph.output.append(onnx.helper.make_tensor_value_info("/encoder/Round_output_0", onnx.TensorProto.FLOAT, None))
    opcoes = onnxruntime.SessionOptions()
    opcoes.intra_op_num_threads = 1
    sessao = onnxruntime.InferenceSession(modelo.SerializeToString(), opcoes)
    sessao._model_path = str(vozes.MODELO / "kokoro-v1.0.onnx")
    kokoro = Kokoro.from_session(sessao, str(vozes.MODELO / "voices-v1.0.bin"))


def falar(mistura, texto):
    """Devolve o som da fala e, para cada símbolo, onde ele começa e acaba, em segundos."""
    for escrito, dito in {**vozes.FICHAS["pronuncia"], **PRONUNCIA}.items():
        texto = re.sub(rf"\b{escrito}\b", dito, texto)
    simbolos = kokoro.tokenizer.phonemize(texto, "pt-br").replace("tʃ", "t").replace("dʒ", "d")
    simbolos = "".join(s for s in simbolos if s in kokoro.tokenizer.vocab)
    fichas = kokoro.tokenizer.tokenize(simbolos)
    assert len(fichas) == len(simbolos), simbolos
    estilo = sum(kokoro.get_voice_style(nome) * peso for nome, peso in mistura.items())
    som, duracao = kokoro.sess.run(None, {"tokens": [[0, *fichas, 0]], "style": estilo[len(fichas) - 1],
                                          "speed": np.array([0.8], dtype=np.float32)})
    som, duracao = som.ravel(), duracao.ravel()
    assert duracao.sum() * POR_SOM == len(som)
    bordas = np.concatenate([[0], np.cumsum(duracao)]) * POR_SOM / 24000
    return som.astype(float), [(s, bordas[i + 1], bordas[i + 2]) for i, s in enumerate(simbolos)]


def silabas(sons):
    """Cada vogal, ou ditongo, é o centro de uma sílaba: (começo, fim, é forte?)."""
    achadas, forte, dentro, nasal = [], False, False, False
    for simbolo, comeco, fim in sons:
        if simbolo in "ˈˌ":
            forte = simbolo == "ˈ"
            dentro = False
        elif simbolo in VOGAIS or (dentro and simbolo in "\u0303wj"):
            # Duas vogais seguidas só ficam juntas quando a segunda é fraca, como em "pau".
            if dentro and (simbolo in "ɪʊwj\u0303" or nasal):
                achadas[-1][1] = fim
            else:
                achadas.append([comeco, fim, forte])
                forte = False
            dentro, nasal = True, simbolo == "\u0303"
        elif simbolo not in "ː":
            dentro = False
    return achadas


def encaixar(fortes, batidas):
    """Em que quarto de batida começa cada sílaba. Testa todos os jeitos e fica com o melhor.

    As sílabas fortes procuram as batidas, e as durações iguais valem mais que as tortas.
    """
    fim = int(batidas * 4) - 4  # a última sílaba ganha pelo menos uma batida
    gosto = {1: -2.5, 2: 0.0, 3: -1.2, 4: -0.3, 6: -1.2, 8: -2.0}
    def nota(i, lugar):
        if lugar % 4 == 0:
            return 1.0 if fortes[i] else -0.2
        return -0.3 if fortes[i] else 0.0
    melhor = [{lugar: (nota(0, lugar) - 0.2 * lugar, None) for lugar in (0, 2, 4)}]
    for i in range(1, len(fortes)):
        agora = {}
        for antes, (pontos, _) in melhor[-1].items():
            for passo, valor in gosto.items():
                lugar = antes + passo
                total = pontos + valor + nota(i, lugar)
                if lugar <= fim and total > agora.get(lugar, (-1e9,))[0]:
                    agora[lugar] = (total, antes)
        melhor.append(agora)
    # Terminar cedo deixa um buraco antes do próximo verso.
    lugar = max(melhor[-1], key=lambda l: melhor[-1][l][0] - 0.25 * (fim - l))
    caminho = []
    for tabela in reversed(melhor):
        caminho.append(lugar)
        lugar = tabela[lugar][1]
    return [lugar / 4 for lugar in reversed(caminho)]


def cantar(quem, texto, notas, comeco, batidas, bpm, taxa):
    """Um verso cantado. "notas" é a melodia inteira; o verso começa na batida "comeco"."""
    if kokoro is None:
        acordar()
    som, sons = falar(quem["mistura"], texto)
    centros = silabas(sons)
    batida = 60 / bpm
    entradas = [ANTES + lugar * batida for lugar in encaixar([forte for *_, forte in centros], batidas)]
    fim_do_verso = ANTES + (batidas - 0.35) * batida

    # Pares (tempo no verso cantado, tempo na fala). Consoante mantém a duração; vogal estica.
    aqui, la = [], []
    for i, (inicio, fim, _) in enumerate(centros):
        antes = centros[i - 1][1] if i else sons[0][1]
        espaco = entradas[i] - (entradas[i - 1] if i else 0)
        consoante = min(inicio - antes, 0.55 * espaco)
        aqui += [entradas[i] - consoante, entradas[i]]
        la += [antes, inicio]
    sobra = min(sons[-1][2] - centros[-1][1], 0.2)
    aqui += [fim_do_verso - sobra, fim_do_verso]
    la += [centros[-1][1], centros[-1][1] + sobra]
    quando = np.arange(0, fim_do_verso + 0.1, QUADRO / 1000)
    origem = np.interp(quando, aqui, la)

    altura, t = pyworld.harvest(som, 24000, frame_period=QUADRO)
    boca = pyworld.cheaptrick(som, altura, t, 24000)
    sopro = pyworld.d4c(som, altura, t, 24000)
    quadro = np.clip(np.round(origem / (QUADRO / 1000)).astype(int), 0, len(altura) - 1)
    boca, sopro = boca[quadro], sopro[quadro].copy()

    # A melodia nos mesmos instantes. No silêncio dela, a voz segura a última nota.
    entradas_das_notas = np.array([(q - comeco) * batida + ANTES for q, *_ in notas])
    alturas = np.array([nota for _, nota, *_ in notas], dtype=float) + quem["oitava"] * 12
    qual = np.clip(np.searchsorted(entradas_das_notas, quando + 1e-6, side="right") - 1, 0, None)
    linha = alturas[qual]
    janela = np.hanning(13)
    linha = np.convolve(np.pad(linha, 6, mode="edge"), janela / janela.sum(), "valid")  # a voz desliza de uma nota à outra
    # O vibrato só aparece quando a sílaba já soou um pouco.
    ultima = np.array(entradas)[np.clip(np.searchsorted(entradas, quando, side="right") - 1, 0, None)]
    tremor = 0.25 * np.clip((quando - ultima - 0.25) / 0.2, 0, 1) * np.sin(2 * np.pi * 5.4 * quando)
    canto = 440 * 2 ** ((linha + tremor - 69) / 12)
    simbolo = np.searchsorted([c for _, c, _ in sons], origem, side="right") - 1
    calada = np.array([sons[max(i, 0)][0] in SURDAS for i in simbolo])
    calada |= (quando < aqui[0]) | (quando > fim_do_verso)
    canto[calada] = 0

    # Fala murcha no fim da frase; canto não. Iguala a força das sílabas.
    forca = np.sqrt(np.mean(boca, axis=1))
    lenta = np.convolve(np.pad(forca, 30, mode="edge"), np.ones(61) / 61, "valid")
    ganho = np.clip(np.median(lenta[~calada]) / np.maximum(lenta, 1e-9), 0.4, 3.0)
    ganho *= np.clip((quando - aqui[0] + 0.02) / 0.02, 0, 1) * np.clip((fim_do_verso - quando) / 0.12, 0, 1)
    ganho = np.maximum(ganho, 0.001)  # o WORLD tira o logaritmo, e o de zero não existe
    pronto = pyworld.synthesize(canto, np.ascontiguousarray(boca * ganho[:, None] ** 2), np.ascontiguousarray(sopro), 24000, QUADRO)
    pronto = resample_poly(pronto, taxa, 24000)
    return np.tanh(pronto / np.abs(pronto).max() * 1.5)
