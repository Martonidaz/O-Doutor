"""Grava as falas do jogo, cada personagem com a sua voz, sem gravar ninguém.

    pip install kokoro-onnx==0.6.1
    python ferramentas/gerar_vozes.py            # grava só o que falta
    python ferramentas/gerar_vozes.py --conferir # só diz o que falta
    python ferramentas/gerar_vozes.py --refazer "Seu Juca" "Narrador"

Precisa também do ffmpeg. Na primeira vez, baixa o modelo Kokoro (350 MB, licença
Apache 2.0) para ~/.cache/kokoro. O jogo leva só os .ogg prontos, não o modelo.

Cada arquivo se chama md5("quem|texto"). O jogo faz a mesma conta em som/som.gd e
acha o arquivo sem tabela nenhuma. Se uma fala muda, o nome muda, e a antiga é apagada.
"""
import hashlib
import json
import re
import subprocess
import sys
import urllib.request
from fractions import Fraction
from multiprocessing import Pool
from os import cpu_count
from pathlib import Path

RAIZ = Path(__file__).parent.parent
JOGO = next((RAIZ / "jogo").glob("jogo-do-m*"))
FALAS = JOGO / "som" / "falas"
FICHAS = json.loads((RAIZ / "ferramentas" / "vozes.json").read_text("utf-8"))
MODELO = Path.home() / ".cache" / "kokoro"
ENDERECO = "https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/"
VOLUME = 0.1  # o mesmo para todos: 0,1 do máximo são -20 decibéis
kokoro = None  # cada processo carrega o seu


# --- O que se fala no jogo ---------------------------------------------------

def ler(nome):
    return json.loads((JOGO / "textos" / f"{nome}.json").read_text("utf-8"))


def voz_de(nome, escala=1.0):
    """O nome da ficha em vozes.json, ou None se ninguém escolheu a voz ainda."""
    vozes, iguais = FICHAS["vozes"], FICHAS["mesma_voz"]
    sem_oficio = nome.split(",")[0]  # "Luzia, a professora" é Luzia
    tentativas = [nome, sem_oficio]
    if escala < 0.9:  # boneco pequeno é criança
        tentativas = [sem_oficio + ", menino", sem_oficio + ", menina"] + tentativas
    for tentativa in tentativas:
        tentativa = iguais.get(tentativa, tentativa)
        if tentativa in vozes:
            return tentativa
    return None


def em_cena(texto, voz):
    """A pessoa fala. O que está entre parênteses é o narrador."""
    return [("Narrador" if parte.startswith("(") else voz, parte.strip("()"))
            for parte in re.findall(r"\([^)]*\)|[^(]+", texto)]


# Entre aspas fala a pessoa da cena. Estas frases são de outra.
DE_OUTRA_PESSOA = {
    '"Ele não dorme, doutor."': "Dona Iria",  # nas falas de Iria, quem responde é o marido
    '"Muito engraçado, doutor."': "Coronel Honório",
    '"Ela está morta."': "Bento",
    '"Podia."': "Bento",
    # Dona Genoveva, a sogra de Seu João, de trás da cortina.
    '"João! É você ou é gente?"': "Uma velha",
    '"Então sente, que genro eu não recebo a esta hora."': "Uma velha",
    '"Mentira! O João bate o pé antes de mentir!"': "Uma velha",
    '"Frouxo"': "Uma velha",
    '"Não é maldição, Cícero. É doença, e tem nome."': "Bento",
}


def contado(texto, voz):
    """O narrador conta. O que está entre aspas é a pessoa."""
    return [(DE_OUTRA_PESSOA.get(parte, voz) if parte.startswith('"') else "Narrador", parte)
            for parte in re.findall(r'"[^"]*"|[^"]+', texto)]


# O mesmo, só para conversas.json, onde as aspas de Bento e de quem passa são muitas.
DE_OUTRO = {f'"{frase}"': voz for voz, frases in FICHAS["aspas_de_outro"].items() for frase in frases}


def conversado(texto, voz):
    return [(DE_OUTRO.get(parte, dono), parte) for dono, parte in contado(texto, voz)]


def pedacos(texto, nome):
    """A mesma conta de Som.pedacos: o nome é gravado à parte e entra no meio na hora."""
    partes = (parte.strip().lstrip("., ") for parte in texto.replace("{nome}", f"|{nome}|").split("|"))
    return [parte for parte in partes if parte]


def fins(respostas):
    """O que se ouve depois de cada escolha, dê certo ou não."""
    return [fim["fim"] for resposta in respostas for fim in (resposta, resposta.get("falha")) if fim]


def todos_os_fins(respostas):
    """O mesmo, entrando nas rodadas que uma resposta puxa."""
    ditos = fins(respostas)
    for resposta in respostas:
        for fim in (resposta, resposta.get("falha", {})):
            ditos += todos_os_fins(fim.get("respostas", []))
    return ditos


def de_noite(frase):
    """A mesma troca de Tempo.saudar, em regras/tempo.gd."""
    frase = re.sub("^Dia, ", "Noite, ", frase)
    return frase.replace("Bom dia", "Boa noite").replace("Boa tarde", "Boa noite")


def falas_da_briga(por, briga):
    """Cada humor tem uma voz só, a mesma de VOZES em vila/briga.gd."""
    vozes = {"bebado": "passante homem 1", "bravo": "passante homem 2", "medroso": "passante homem 3", "frio": "capanga"}
    for humor, voz in vozes.items():
        for texto in briga["gritos"][humor] + briga["falas"][humor] + [briga["gritos"]["fugiu"]]:
            por(voz, texto, em_cena)
        for resposta in briga["respostas"]:
            if resposta["jeito"] not in briga["fechado"][humor] or humor == "bravo":  # o bravo abre depois de apanhar
                for fim in fins([resposta]):
                    por(voz, fim, contado)
    # Quem revida é qualquer um que passava.
    for voz in FICHAS["vozes"]:
        if voz.startswith("passante"):
            for texto in briga["revidou"]:
                por(voz, texto, em_cena)


def no_feminino(texto):
    """A mesma troca de regras/briga.gd."""
    dela = {"ele": "ela", "Ele": "Ela", "dele": "dela", "nele": "nela", "parado": "parada", "atacado": "atacada"}
    return re.sub(r"[^\W\d_]+", lambda achada: dela.get(achada[0], achada[0]), texto)


def conta_do_texto(texto):
    """String.hash() do Godot: é ela que sorteia as frases de quem não tem ficha em textos/rixas.json."""
    conta = 5381
    for letra in texto:
        conta = (conta * 33 + ord(letra)) % 2**32
    return conta


def falas_das_rixas(por, rixas, nomes):
    """Os moradores que brigam na rua, os valentes de cada cidade e quem puxa briga por um encontrão."""
    vestidos = ler("aparencias")["pessoas"]
    pacientes = {paciente["id"]: paciente["nome"] for paciente in ler("consulta")["pacientes"]}
    gente = {id: ficha.get("nome") or nomes.get(id) or pacientes[id] for id, ficha in ler("moradas")["moradores"].items()}
    gente |= {id: ficha["nome"] for id, ficha in ler("vida")["vindos"].items()} | nomes
    gente |= {nome: nome for nome in ("Seu Libório", "Gonçalo", "um feirante", "o guarda")}
    for id, nome in gente.items():
        ficha = rixas["gente"].get(id)
        if ficha is None:
            veste = vestidos.get(nome.split(",")[0], {})
            dela = veste.get("usa_saia") and "batina" not in veste.get("pecas", [])
            frases = rixas["todos"]["mulher" if dela else "homem"]
            ficha = {qual: lista[conta_do_texto(id) % len(lista)] for qual, lista in frases.items()}
        for qual in ("bate", "aceita", "cai", "vem"):
            por(nome, ficha[qual], em_cena)
        if "acode" in ficha:
            por({"bravo": "passante homem 2", "medroso": "passante homem 3", "frio": "capanga"}[ficha["acode"]["humor"]], ficha["acode"]["fala"], em_cena)
    for sexo, frases in rixas["todos"].items():
        for numero in (1, 2, 3):
            for texto in sum(frases.values(), []) + rixas["encontrao"][sexo]:
                por(f"passante {sexo} {numero}", texto, em_cena)
    for ficha in rixas["valentes"]["lista"]:
        for qual in ("chama", "ola", "aceita", "cai", "depois"):
            por(ficha["voz"], ficha[qual], em_cena)
    # O que uma mulher responde no meio da briga: vila/briga.gd usa uma voz só para isso.
    for fim in fins(ler("perigo")["briga"]["respostas"]):
        por("passante mulher 1", no_feminino(fim), contado)


def falas_dos_acasos(por, acasos):
    """Os bêbados do boteco, o ladrão, o assaltante e quem arma a emboscada."""
    for ficha in acasos["bebados"].values():
        for texto in ficha["frases"] + [ficha["defende"], ficha["ataca"], ficha["agradece"]] + acasos["briga"]["comeca"]:
            por(ficha["voz"], texto, em_cena)
        for fim in ("conselho_sim", "conselho_nao"):
            por(ficha["voz"], acasos["bebado"][fim], contado)
    for texto in acasos["briga"]["comeca"]:
        por("passante homem 2", texto, em_cena)
    por(acasos["roubo"]["voz"], acasos["roubo"]["pego"], contado)
    por("capanga", acasos["assalto"]["fala"], em_cena)
    por("capanga", acasos["assalto"]["entregou"], contado)
    por("capanga", acasos["emboscada"]["fala"], em_cena)


def falas_da_capoeira(por, capoeira):
    """Tudo o que Mestre Aniceto diz, na conversa e no meio da roda."""
    listas = ["ola", "historias", "pegou", "demorou", "certo", "aprendeu"]
    for texto in sum((capoeira[lista] for lista in listas), []) + list(capoeira["recusa"].values()) + [capoeira["amanha"], capoeira["jogou"]]:
        por(capoeira["nome"], texto, em_cena)


def falas_da_sina(por, sina):
    """O narrador conta a conversa com quem jurou, e o matador diz a que veio."""
    for texto in list(sina["falas"].values()) + list(sina["fins"].values()):
        por("Narrador", texto, contado)
    for motivo in sina["falas"]:
        por("capanga", sina["matador"][motivo], em_cena)


def falas_da_borboleta(por, donos):
    """As obras, os boatos, quem sai na porta depois da pedra e quem chega num acaso."""
    borboleta = ler("borboleta")
    for jeito in ("animou", "nao_animou", "doou", "martelou"):
        por("Narrador", borboleta["obras"][jeito], em_cena)
    for resposta in borboleta["pedrada"].values():
        for quem in donos if "fala" in resposta else ():
            por(quem, resposta["fala"], em_cena)
    for boato in borboleta["boatos"].values():
        for dita in {boato, de_noite(boato)}:
            for voz in FICHAS["vozes"]:
                if voz.startswith("passante"):
                    por(voz, dita, em_cena)
    for frase in borboleta["rua"]["zenobia"]:
        for dita in {frase, de_noite(frase)}:
            por("Zenóbia", dita, em_cena)
    for acaso in borboleta["acasos"]:
        if "texto" in acaso:
            # A mesma conta de voz_do, em vila/borboleta.gd.
            primeiro = acaso["gente"][0] if "gente" in acaso else {"nome": "Narrador"}
            for texto in [acaso["texto"], *fins(acaso["respostas"])]:
                por(primeiro.get("voz", primeiro["nome"]), texto, contado)


def falas_do_incendio(por, nomes):
    """O que cada um grita, pede e conta em vila/socorro.gd. Cada pessoa só diz as frases do seu jeito."""
    textos, casas, vida = ler("incendio"), ler("moradas"), ler("vida")
    pacientes = {paciente["id"]: paciente["nome"] for paciente in ler("consulta")["pacientes"]}
    gente = {}  # o id, a voz, o que há na casa e se bebe
    for id, ficha in casas["moradores"].items():
        gente[id] = (ficha.get("nome") or nomes.get(id) or pacientes[id], ficha.get("enfeites", []), ficha.get("cachaca", False))
    gente["Inacia"] = (nomes["Inacia"], ["sela", "livros"], False)  # mora com Tonho
    gente["vizinho_30"] = (casas["vizinhos"][0]["voz"], casas["vizinhos"][0]["enfeites"], False)
    for id, ficha in vida["vindos"].items():
        gente[id] = (ficha["nome"], ficha.get("enfeites", []), False)
    for id, loja in textos["lojas"].items():
        for quem in (loja["dono"], loja["herdeiro"]):
            gente[f"loja:{id}", quem] = (quem, loja["enfeites"], False)

    def costume(id, lista):
        """A mesma conta de regras/sentimentos.gd."""
        return lista[sum(id.encode()) % len(lista)]

    for chave, (quem, enfeites, bebe) in gente.items():
        id = chave if isinstance(chave, str) else chave[0]
        jeito = textos["lojas"][id[5:]]["jeito"] if id.startswith("loja:") else textos["quem"].get(id, costume(id, list(textos["jeitos"])))
        # As mesmas condições de pesos(), em regras/fogo.gd.
        causas = ["candeeiro", "fogao", "gato", "palha", "posto", "viram"]
        causas += ["vela"] * ("santo" in enfeites) + ["forja"] * ("ferro" in enfeites) + ["cachimbo"] * (bebe or "garrafas" in enfeites)
        dele = textos["jeitos"][jeito]
        for texto in [*(costume(id, textos["causas"][causa]["falas"]) for causa in causas), dele["grito"],
                      *(costume(id, dele[fase]) for fase in ("logo", "obra", "erguida", "luto")),
                      costume(id, textos["socorro"]), costume(id, textos["salvo"])]:
            por(quem, texto, em_cena)
    for loja_id, loja in textos["lojas"].items():  # quem herda o balcão atende com as frases da casa
        antiga = ler("comercio")["lojas"][loja_id]
        for texto in [*antiga["falas"], *antiga["levou"], antiga["sim"], antiga["nao"]]:
            por(loja["herdeiro"], texto, em_cena)
    for texto in [*textos["bento"]["queima"], *textos["bento"]["apagou"], textos["bento"]["fumaca"], textos["bento"]["carrega"]]:
        por("Bento", texto, em_cena)
    por("Narrador", textos["conversa"]["confessou"], em_cena)
    for texto in textos["conversa"]["consolou"].values():
        por("Narrador", texto, em_cena)


def falas_do_jogo():
    """Devolve {(quem, texto): [(voz, trecho), ...]} com tudo o que o jogo pode dizer."""
    todas = {}

    def por(quem, texto, modo, escala=1.0):
        if re.search(r"\w", texto):  # "..." não tem o que dizer
            todas[quem, texto] = modo(texto, voz_de(quem, escala))

    abertura = ler("abertura")
    for cena in ("estrada", "fogueira", "cova", "vila"):
        for texto in abertura[cena]:
            # Quem grita que o doutor chegou é Inácia.
            todas["Narrador", texto] = contado(texto, "Inácia")

    for texto in ler("guia")["passeio"]:
        por("Narrador", texto, em_cena)

    historia = ler("historia")

    def passos(no, elenco):
        if isinstance(no, list):
            for item in no:
                passos(item, elenco)
        elif isinstance(no, dict):
            if "fala" in no:
                ficha = elenco.get(no["quem"], no if "nome" in no else {"nome": "Bento"})
                for frase in anotadas if no.get("caderno") is True else [""]:
                    por(ficha["nome"], no["fala"].replace("{caderno}", frase), em_cena, ficha.get("escala", 1.0))
            for item in no.values():
                passos(item, elenco)

    def narrar(texto):
        por("Narrador", texto, em_cena)

    # A frase do caderno, no epílogo, tem um arquivo para cada resposta das conversas de fim de tarde.
    anotadas = [escolha["caderno"] for tarde in historia["tardes"] for escolha in tarde["escolhas"]]
    for cena in historia["cenas"] + historia["tardes"]:
        # A mesma pessoa pode ter duas fichas, para dois caminhos da história.
        passos(cena, {ficha["id"]: ficha for ficha in reversed(cena["elenco"])})
        for escolha in cena["escolhas"]:
            for texto in escolha.get("epilogo", {}).values() if "final" in escolha else []:
                narrar(texto)
            if "romance" in escolha:
                narrar(escolha["romance"])
    for final in historia["casa"].values():
        narrar(final["texto"])
    for texto in [*historia["epilogos"].values(), historia["fim"]]:
        narrar(texto)

    vila = ler("vila")
    # O filme do tiroteio, como ele acaba e o que Bento pensa quando fica parado.
    for fala in vila["tiroteio"]["filme"]:
        por(fala["quem"], fala["fala"], em_cena)
    for texto in vila["tiroteio"]["fim"]:
        narrar(texto)
    for ideia in ler("ocio")["pensamentos"]:
        for texto in ideia["falas"]:
            por("Bento", texto, em_cena)
    for quem, conversas in ler("conversas").items():
        nome = vila["nomes"].get(quem, quem)
        for conversa in conversas:
            for comeco in [conversa, *conversa.get("lembra", [])]:
                por(nome, comeco["fala"], em_cena)
            for fim in todos_os_fins(conversa["respostas"]):
                por(nome, fim, conversado)
    for achado in ler("sertao")["achados"].values():
        # A mesma regra de quem_fala, em vila/sertao.gd: planta não fala, quem conta é o narrador.
        quem = achado["nome"] if "veste" in achado else "Narrador"
        for texto in (achado["texto"], achado.get("duvida", "")):
            por(quem, texto, contado)
        # O fim é sempre do narrador. Entre aspas fala a pessoa e, na trombeta, Dona Zefa.
        voz = voz_de(achado["nome"] if "veste" in achado else "Dona Zefa")
        for resposta in achado["respostas"]:
            todas["Narrador", resposta["fim"]] = contado(resposta["fim"], voz)
    # Sem a maleta, quem pergunta é alguém da família.
    todas["Narrador", ler("maleta")["consulta"]] = contado(ler("maleta")["consulta"], "uma moça")
    for quem, trato in vila["tratos"].items():
        for texto in [*trato["falas"].values(), trato["selado"]]:
            por(vila["nomes"][quem], texto, em_cena)
    por("Faísca", ler("cultura")["faisca"], em_cena)
    for comentarios in ler("guarda_roupa")["comentarios"].values():
        for quem, texto in comentarios.items():
            por(vila["nomes"][quem], texto, em_cena)

    falas_da_vida(por, vila["nomes"])
    falas_das_casas(todas, por, vila["nomes"])
    falas_da_borboleta(por, falas_das_prosas(por, vila["nomes"]))
    falas_do_incendio(por, vila["nomes"])
    falas_das_relacoes(por, vila["nomes"])
    falas_das_missoes(todas, vila["nomes"])

    # Na rua. O que está entre parênteses ali é gesto, e gesto não tem voz.
    for quem, frases in vila["moradores"].items():
        for frase in frases.values():
            for dita in {frase, de_noite(frase)} if not frase.startswith("(") else ():
                por(vila["nomes"][quem], dita, em_cena)
    for frases in vila["passantes"].values():
        for frase in frases:
            for dita in {frase, de_noite(frase)}:
                for voz in FICHAS["vozes"]:
                    if voz.startswith("passante"):
                        por(voz, dita, em_cena)
    convites = vila["chamar_para_dancar"].items()
    conversas = [*vila["prosa"].items(), *((quem, convite[resposta]) for quem, convite in convites
                                           for resposta in ("aceita", "recusa", "bebado"))]
    for quem, frases in conversas:
        for frase in frases:
            for dita in {frase, de_noite(frase)}:
                por(vila["nomes"].get(quem, quem), dita, em_cena)
    for papel, grito in vila["gritos"].items():
        por(papel, grito, em_cena)

    falas_do_comercio(por)
    falas_do_campo(por)
    falas_do_contador(por, vila["nomes"]["Joao"])
    falas_da_politica(todas, por, vila["nomes"])
    falas_dos_caminhos(por, vila["nomes"])

    # As lendas: o morador conta, e no encontro só o que está entre aspas é o ser.
    lendas = ler("folclore")
    for ser in lendas["seres"].values():
        nome = {**vila["nomes"], **lendas["nomes"]}[ser["conta"]]
        for texto in [ser["causo"]["fala"], *(r["fim"] for r in ser["causo"]["respostas"]), *ser["conto"].values()]:
            por(nome, texto, em_cena)
        for texto in [ser["encontro"], *(r["fim"] for resposta in ser["respostas"] for r in (resposta, resposta.get("falha")) if r)]:
            por(ser["voz"], texto, contado)
        for voz in FICHAS["vozes"]:
            if voz.startswith("passante"):
                por(voz, ser["boato"], em_cena)
    por("um menino", lendas["papa_figo"], em_cena)
    for quem, frases in lendas["contadores"].items():
        for frase in frases:
            por(lendas["nomes"][quem], frase, em_cena)

    # As assombrações: o narrador conta, e entre aspas fala quem apareceu.
    for assombro in ler("assombros")["assombros"].values():
        for texto in (assombro["encontro"], assombro["viveu"]["fim"], assombro["explicou"]["fim"]):
            por(assombro["voz"], texto, contado)
    por("Narrador", ler("assombros")["foi"], contado)
    for nome in ("crente", "cetico", "meio"):
        por("Narrador", ler("assombros")["fechos"][nome], contado)

    # A viagem até a capital: o narrador conta, e entre aspas fala quem está na missão.
    jornada = ler("jornada")
    for missao in jornada["missoes"]:
        for etapa in missao["etapas"]:
            for texto in [etapa["texto"], *fins(etapa["respostas"])]:
                por(etapa["quem"], texto, contado)
        for frase in missao.get("volta", []):
            for dita in {frase, de_noite(frase)}:
                por(missao["etapas"][0]["quem"], dita, em_cena)
    for final in jornada["finais"].values():
        narrar(final["texto"])

    # As missas, os cultos e os rituais: entre aspas fala quem conduz.
    for rito in ler("ritos")["ritos"].values():
        for chave in ("texto", "bem", "vexame", "batida"):
            por(rito["quem"], rito.get(chave, ""), contado)
        narrar(rito["olhou"])
    trem = ler("trem")
    for chave in ("fala", "sem_destino"):
        por("Chefe da estação", trem[chave], contado)

    consulta = ler("consulta")
    pacientes = consulta["pacientes"]
    for papel, encontro in ler("perigo")["encontros"].items():
        for paciente in pacientes:
            por(papel, encontro["fala"].replace("{nome}", paciente["nome"]), em_cena)
        for texto in encontro.get("acusa", {}).values():  # o soldado tem uma fala para cada crime
            por(papel, texto, em_cena)
        for resposta in encontro["respostas"]:
            for fim in (resposta, resposta.get("falha", {})):
                por(papel, fim.get("fim", ""), contado)
    falas_da_briga(por, ler("perigo")["briga"])
    falas_dos_acasos(por, ler("acasos"))
    falas_das_rixas(por, ler("rixas"), vila["nomes"])
    falas_da_capoeira(por, ler("capoeira"))
    falas_da_sina(por, ler("sina"))

    for paciente in pacientes:
        nome = paciente["nome"]
        # Os mesmos dois textos que abrem a consulta: a chegada e a pergunta do parente.
        pergunta = consulta["pergunta"].replace("{Parente}", paciente["Parente"])
        for chegada in {paciente["chegada"], paciente.get("chegada_casada", paciente["chegada"])}:
            abre = chegada + "\n\n" + pergunta
            todas["Narrador", abre] = contado(abre, voz_de("parente de " + nome))
        for sinal in consulta["sinais"].values():
            for texto in (sinal["sim"], sinal["nao"]):
                # Entre aspas, o paciente responde. Sem aspas, é o que o exame mostra.
                por(nome if '"' in texto else "Narrador", texto, contado)

    casos = ler("atendimentos")
    falas_dos_atendimentos(por, casos, [paciente["nome"] for paciente in pacientes])
    remedios = [remedio["fala"] for remedio in [*consulta["remedios"].values(), *casos["remedios"].values()]]
    for falas in (fila for fila in ler("cenas").values() if isinstance(fila, list)):
        for dono, texto in (fala.split(": ", 1) for fala in falas):
            if dono == "Você":
                for remedio in remedios if texto == "{fala}" else [texto]:
                    por("Bento", remedio, em_cena)
                continue
            for paciente in pacientes:
                nome = paciente["nome"]
                por(nome if dono == "{nome}" else "parente de " + nome, texto, em_cena)
    return todas


def repartir(texto, partes, novo):
    """As mesmas vozes de antes, na mesma ordem, para a frase reescrita."""
    for corte in (r"\([^)]*\)|[^(]+", r'"[^"]*"|[^"]+'):
        if [p.strip("()") for p in re.findall(corte, texto)] == [p.strip("()") for _voz, p in partes]:
            pedacos_novos = re.findall(corte, novo)
            if len(pedacos_novos) == len(partes):
                return [(voz, p.strip("()")) for (voz, _), p in zip(partes, pedacos_novos)]
    # A frase mudou de forma: entre aspas fica a pessoa, e o resto é de quem conta.
    pessoa = next((voz for voz, _ in partes if voz != "Narrador"), "Narrador")
    return contado(novo, pessoa)


def falas_dos_dois(todas):
    """O que muda quando joga Teresa, ou quando o nome é inventado. A mesma conta de Som.gravacao_de."""
    dupla = ler("dupla")
    dela = json.loads((JOGO / "idiomas" / "ela" / "falas.json").read_text("utf-8"))
    novas = {}
    for (quem, texto), partes in todas.items():
        sem_nome = dupla["sem_nome"].get(texto)
        if sem_nome:
            novas[quem, sem_nome] = repartir(texto, partes, sem_nome)
        for dito in filter(None, (texto, sem_nome)):
            certo = dela.get(dito, dito).replace("Bento", "Teresa")
            vozes = [("Teresa" if voz == "Bento" or quem == "Bento" else voz, p) for voz, p in repartir(texto, partes, certo)]
            chave = ("Teresa" if quem == "Bento" else quem, certo)
            if chave not in todas:
                novas[chave] = vozes
            elif any(voz == "Bento" for voz, _ in partes):  # as palavras são as mesmas, mas quem responde é ela
                novas[quem + " e Teresa", certo] = vozes
    # A abertura é a história dela, então ela mesma conta. Só o grito da vila é de Inácia.
    abertura = ler("abertura")
    for texto in [t for cena in ("estrada", "fogueira", "cova", "vila") for t in abertura[cena]] + [dupla["abertura_dela"]]:
        for dito in filter(None, (texto, dupla["sem_nome"].get(texto))):
            certo = dela.get(dito, dito).replace("Bento", "Teresa")
            novas["Teresa", certo] = [("Teresa" if voz == "Narrador" else voz, p) for voz, p in contado(certo, "Inácia")]
    novas["Narrador", dupla["abertura_dele"]] = [("Narrador", dupla["abertura_dele"])]
    for quem, prosa in (("Irmã", "prosa_dela"), ("Irmão", "prosa_dele")):
        for texto in dupla[prosa]:
            novas[quem, texto] = em_cena(texto, voz_de(quem))
    return novas


def falas_do_contador(por, joao):
    """O que Seu João diz fora das conversas marcadas, em vila/joao.gd."""
    textos = ler("contador")
    chamadas = [conversa["gancho"] for conversa in ler("conversas")["Joao"]]
    for frase in [*chamadas, *textos["magoado"], *textos["chegou"].values(), *textos["cronicas"].values()]:
        for dita in {frase, de_noite(frase)}:
            por(joao, dita, em_cena)
    por(joao, textos["curou"], em_cena)
    for frase in textos["tamborete"]:
        por("Narrador", frase, em_cena)


def falas_da_politica(todas, por, nomes):
    """A eleição, os coronéis, o complô e o júri, em vila/politica.gd."""
    politica = ler("politica")

    def narrar(texto, voz="passante homem 1"):
        """Quem grita na praça, o mesário e o jurado são homens da vila."""
        todas["Narrador", texto] = contado(texto, voz)

    camara, temas, complo, juri = politica["camara"], politica["palanque"]["temas"], politica["complo"], politica["juri"]
    for chave in ("calada", "votacao", "lista_antes", "lista_depois", "riscou", "alistou", "gravidou"):
        narrar(camara[chave])
    for chave in ("nome_falso", "nome_certo", "votou", "nao_votou"):
        narrar(politica["voto"][chave], "passante homem 3")
    for texto in [politica["palanque"]["texto"], politica["apuracao"]["anulada"], politica["apuracao"]["empate"], politica["noticias"]["juri"],
                  juri["abre"], juri["votam"], *(complo[chave] for chave in ("ouviu", "latiu", "ja_foi", "leu")),
                  *(governo["conta"] for governo in politica["governos"].values()),
                  *(tema[fim] for tema in temas.values() for fim in ("sim", "nao")),
                  *(argumento[fim] for argumento in juri["argumentos"].values() for fim in ("bom", "ruim"))]:
        narrar(texto)
    for texto in [parte["fala"] for parte in [*temas.values(), *juri["argumentos"].values()]]:
        por("Bento", texto, em_cena)
    for gente in (politica["pedir"]["gente"], politica["coronel"]["gente"]):
        for quem, falas in gente.items():
            for fala in falas.values():
                for texto in fala.values() if isinstance(fala, dict) else [fala]:
                    por(nomes[quem], texto, em_cena)
    tiburcio = politica["tiburcio"]
    for texto in [*tiburcio["abre"], *(tiburcio[chave] for chave in ("parado", "bode_sim", "apoiou_bode", "explicou"))]:
        por(nomes["Tiburcio"], texto, em_cena)
    # O que cada governo põe na boca do povo.
    passantes = [voz for voz in FICHAS["vozes"] if voz.startswith("passante")]
    for vidas in politica["vidas"].values():
        for quem, vida in vidas.items():
            frases = vida if quem == "passantes" else [vida["rua"], vida["prosa"]]
            for frase in frases:
                for dita in {frase, de_noite(frase)}:
                    for voz in passantes if quem == "passantes" else [nomes[quem]]:
                        por(voz, dita, em_cena)


def falas_dos_caminhos(por, nomes):
    """Os mestres da encruzilhada, os trabalhos e o namoro, em vila/caminhos.gd."""
    tudo, casas = ler("caminhos"), ler("moradas")["moradores"]
    pacientes = {paciente["id"]: paciente["nome"] for paciente in ler("consulta")["pacientes"]}
    por("Narrador", tudo["placa"]["voltou"], em_cena)
    for id, vida in tudo["caminhos"].items():
        if id == "doutor":  # a história principal não tem mestre
            continue
        abre = [vida["abre"]] + ([tudo["painel"]["alianca_sim"]] if id == "comerciante" else [])
        for texto in [vida["entrou"], *abre, *(f"{a} {b}" for a in abre for b in (vida["convite"], vida["falta"]))]:
            por(vida["mestre"], texto, em_cena)
        for trabalho in vida["trabalhos"].values():
            for fim in ("sim", "nao"):
                por("Narrador", trabalho[fim], em_cena)
    amor = tudo["namoro"]
    for chave in ("zefa_fala", "zefa_sim", "zefa_nao"):
        por(nomes["Zefa"], amor[chave], em_cena)
    # Quem pode casar com o doutor: os da vila que casam, e quem chega de fora.
    vida = ler("vida")
    noivos = {id: nomes.get(id) or casas.get(id, {}).get("nome") or pacientes[id]
              for id, ficha in vida["gente"].items() if ficha.get("casa_se")}
    noivos |= {id: ficha["nome"] for id, ficha in vida["vindos"].items() if ficha["vida"].get("casa_se")}
    for quem in noivos.values():
        for texto in [*(amor[chave] for chave in ("a_dois_fala", "aceitou", "nao_gostou", "aprova", "desaprova", "pedido_nao",
                                                  "terminar_fala", "terminou")),
                      amor["pedido_sim"].replace("{n}", "3"), *amor["gostou"].values(), *amor["em_casa"]]:
            por(quem, texto, em_cena)
        por("Padre Elias", amor["padre"].replace("{nome}", quem.split(",")[0]), em_cena)


def falas_do_comercio(por):
    """Quem vende, quem joga e quem faz a festa junina."""
    for loja in ler("comercio")["lojas"].values():
        for texto in [*loja["falas"], *loja["levou"], loja["sim"], loja["nao"]]:
            por(loja["dono"], texto, em_cena)
    for loja in ("marcenaria", "coletoria"):
        for texto in ler("propriedade")[loja]["falas"].values():
            por(ler("comercio")["lojas"][loja]["dono"], texto, em_cena)
    for mesa in ler("jogos")["mesas"].values():
        for texto in [*mesa["falas"], mesa["ganhou"], mesa["perdeu"], mesa["empatou"], *mesa["conversa"]]:
            por(mesa["rival"], texto, em_cena)
    festa = ler("festa")
    beijo, pescaria, elenco = festa["beijo"], festa["pescaria"], festa["elenco"]
    for texto in (beijo["convite"], beijo["bebado"], beijo["render"]):
        por(beijo["voz"], texto, em_cena)
    for pessoa in beijo["gente"].values():
        por(pessoa["nome"], pessoa["fim"], em_cena)
    for texto in (pescaria["convite"], pescaria["chega"], *(prenda["fim"] for prenda in pescaria["prendas"])):
        por(pescaria["voz"], texto, em_cena)
    for casamento in festa["casamentos"]:
        for passo in casamento["passos"]:
            por(elenco[passo["quem"]]["nome"], passo["fala"], em_cena)
            for resposta in passo["respostas"]:
                for fim in (resposta, resposta.get("falha")):
                    if fim:
                        por(elenco[fim.get("quem", passo["quem"])]["nome"], fim["fim"], em_cena)
    for grito in festa["quadrilha"]:
        por(festa["marcador"], grito, em_cena)


def falas_do_campo(por):
    """O pescador que vende a vara, os vaqueiros e quem responde a eles na passagem da boiada."""
    campo = ler("campo")
    for chave in ("vara_fala", "vara_paga", "vara_tratou"):
        por("Seu Libório", campo["pesca"][chave], em_cena)
    gado = campo["gado"]
    for assunto, chaves in {"deve": ["fala", "recebeu", "perdoou"], "bezerro": ["fala", "nao", "achou"],
                            "vaca": ["fala", "fez_erva", "fez_tonico", "fez_nao_sei"], "leite": ["sim", "nao"]}.items():
        for chave in chaves:
            por("Gonçalo", gado[assunto][chave], em_cena)
    for onde in gado["onde"]:
        for chave in ("sim", "ainda"):
            por("Gonçalo", gado["bezerro"][chave].replace("{onde}", onde), em_cena)
    for grito in gado["aboio"]:
        for quem in ("Gonçalo", "Dimas"):
            por(quem, grito, em_cena)
    for encontro in gado["encontros"]:
        for troca in encontro["trocas"]:
            por(troca["quem"], troca["fala"], em_cena)
            por(encontro["com"], troca["resposta"], em_cena)


# Os de DO_DOUTOR, em regras/afetos.gd.
PUXA_SACOS = re.findall(r'"(\w+)"', re.search(r"DO_DOUTOR.*", (JOGO / "regras" / "afetos.gd").read_text("utf-8"))[0])


def falas_das_relacoes(por, nomes):
    """A piada, a recusa, a desculpa e quem gosta de quem: vila/preconceito.gd, telas/desconfianca.gd e vila/afetos.gd."""
    t, afetos = ler("preconceito"), ler("afetos")
    pacientes = {paciente["id"]: paciente["nome"] for paciente in ler("consulta")["pacientes"]}
    donos = {id: nomes.get(id) or ficha.get("nome") or pacientes[id] for id, ficha in ler("moradas")["moradores"].items()} | nomes
    tabela = re.search(r"const GENTE := \{(.*?)\n\}", (JOGO / "regras" / "preconceito.gd").read_text("utf-8"), re.S)[1]
    abertos = {}  # quem diz na cara, por motivo: [onde começa, até onde desce]
    for motivo, lista in re.findall(r'"(\w+)": \{(.*?)\}', tabela, re.S):
        abertos[motivo] = {id: (int(de), int(ate)) for id, de, ate in re.findall(r'"(\w+)": \[(\d+), (\d+)\]', lista) if int(de) >= 50}

    def contar(modelo, id):
        """O narrador conta, e o nome entra no meio. Se a frase é só dessa pessoa, entre aspas fala ela."""
        quem = donos[id].split(",")[0]
        for parte in pedacos(modelo, quem):
            por("Narrador", parte, em_cena if "{nome}" in modelo else lambda texto, _voz, dela=voz_de(donos[id]): contado(texto, dela))

    for motivo, gente in abertos.items():
        for id, (_de, ate) in gente.items():
            quem = donos[id]
            for texto in [*t["rua"]["fala"][motivo].get(id, t["rua"]["fala"][motivo]["qualquer"]), t["rua"]["segue"]]:
                por(quem, texto, em_cena)
            for texto in [t["rua"]["fins"]["firme"]["nao"], t["rua"]["fins"]["firme"][motivo]["sim"], t["rua"]["fins"]["ignorar"]["sim"],
                          *t["rua"]["fins"]["respeito"].values()]:
                for parte in pedacos(texto, quem.split(",")[0]):
                    por("Narrador", parte, em_cena)
            if ate < 20:  # os outros só se calam
                falas = t["desculpa"]["fala"][motivo]
                por(quem, falas.get(id, falas["qualquer"]), em_cena)
                for fim in t["desculpa"]["fins"].values():
                    for texto in fim.values():
                        por(quem, texto, em_cena)
            if id in pacientes:
                chega = t["consulta"]["chega"][motivo]
                for modelo in [*chega.get(id, chega["qualquer"]), t["consulta"]["volta"][motivo],
                               *(fim for fins_de in t["consulta"]["fins"].values() for fim in fins_de.values())]:
                    contar(modelo, id)
    for id, texto in t["rua"]["fins"]["defensor"].items():
        contar(texto, id)
    for afeto in afetos["afetos"]:
        quem = donos[afeto["quem"]]
        prosa = afetos["prosa"]
        do_tipo = {"ama": ("levar_sim", "levar_nao"), "preconceito": ("discordar_sim", "discordar_nao")}.get(afeto["tipo"], ())
        for texto in [afeto["fala"], afetos["nao_conta"], *(prosa[qual] for qual in do_tipo)]:
            por(quem, texto, em_cena)


def falas_das_prosas(por, nomes):
    """O que cada um responde em vila/prosa.gd. Quem não tem frases suas usa as de "qualquer"."""
    prosas, casas = ler("prosas"), ler("moradas")
    pacientes = {paciente["id"]: paciente["nome"] for paciente in ler("consulta")["pacientes"]}
    donos = {id: nomes.get(id) or ficha.get("nome") or pacientes[id] for id, ficha in casas["moradores"].items()}
    donos["Inacia"] = nomes["Inacia"]  # mora com o pai, e por isso não está na lista das casas
    donos |= {id: nomes[id] for id in ("Teodorico", "Hermengarda", "Florencio", "Tiburcio")}
    donos |= {vizinho["voz"]: vizinho["voz"] for vizinho in casas["vizinhos"]}
    for id, quem in donos.items():
        dela = prosas["gente"].get(id, prosas["gente"]["qualquer"])
        for texto in [dela["ignorar"], dela["deixado"], *prosas["textos"]["perdao"].values(),
                      *(frase for jeito in ("convencer", "mentir", "intimidar") for frase in dela[jeito].values()),
                      *(pedido["fim"] for pedido in dela["pedidos"].values())]:
            por(quem, texto, em_cena)
    # Quem passa ou trabalha na rua também repara no silêncio e na pressa.
    for quem in ler("conversas").keys() - donos.keys():
        for jeito in ("ignorar", "deixado"):
            por(quem, prosas["gente"]["qualquer"][jeito], em_cena)
    # Na loja, Nicolau conversa com as frases que diz em casa.
    # De cada sentimento, cada pessoa só tem um costume: a mesma conta de regras/sentimentos.gd.
    for id, quem in donos.items():
        if not id.startswith("vizinho") and id not in {v["voz"] for v in casas["vizinhos"]}:
            proprios = ler("sentimentos")["proprios"].get(id, {})
            for sente, atos in ler("sentimentos")["atos"].items():
                if sente == "bajula" and id not in PUXA_SACOS:
                    continue
                por(quem, proprios.get(sente, atos[sum(id.encode()) % len(atos)])["fala"], em_cena)
    return set(donos.values())


def falas_dos_atendimentos(por, casos, nomes):
    """Quem conta é sempre o narrador. O nome do paciente é gravado à parte, como nas casas."""
    modelos = [*casos["lembra"].values(), *casos["chegada_ferida"].values(), *(pedido["fala"] for pedido in casos["pedidos"])]
    for lista in casos["chegada"].values():
        modelos += lista
    for modelo in modelos:
        for nome in nomes:
            for parte in pedacos(modelo, nome):
                por("Narrador", parte, em_cena)
    for sinal in casos["sinais"].values():
        por("Narrador", sinal["sim"], em_cena)
        por("Narrador", sinal["nao"], em_cena)
    for passo in casos["ferida"]["passos"].values():
        por("Narrador", passo["feito"], em_cena)
    for pedido in casos["pedidos"]:
        for fim in fins(pedido["respostas"]):
            por("Narrador", fim, em_cena)


def falas_da_vida(por, nomes):
    """Quem são, o que dói e o que os moradores dizem uns aos outros em vila/vida.gd."""
    vida, casas, prosas = ler("vida"), ler("moradas"), ler("prosas")
    pacientes = {paciente["id"]: paciente["nome"] for paciente in ler("consulta")["pacientes"]}
    nome = {id: nomes.get(id) or ficha.get("nome") or pacientes[id] for id, ficha in casas["moradores"].items()}
    nome |= {id: ficha["nome"] for id, ficha in vida["vindos"].items()}
    fichas = {id: ficha for id, ficha in vida["gente"].items() if id in nome}
    fichas |= {id: ficha["vida"] for id, ficha in vida["vindos"].items()}

    def costume(id, lista):
        """A mesma conta de regras/sentimentos.gd: cada pessoa tem sempre o mesmo costume."""
        return lista[sum(id.encode()) % len(lista)]

    for id, ficha in fichas.items():
        quem, livre = nome[id], not ficha.get("fica", False)
        por(quem, ficha["dor"], em_cena)
        for tema, quanto in zip(vida["opinioes"], ficha["opina"]):
            if quanto:
                por(quem, costume(id, vida["opinioes"][tema]["a" if quanto > 0 else "contra"]), em_cena)
        for frases in vida["replicas"].values():
            por(quem, costume(id, frases), em_cena)
        dela = ["luto", "brigado"]
        dela += ["casado"] if ficha.get("casa_se") or id == "Filo" else []
        dela += ["gravida"] if ficha["ela"] and ficha["nasceu"] > 1838 and ficha["estado"] != "freira" else []
        dela += ["partida", "fica", "adeus"] if livre else []
        for estado in dela:
            por(quem, costume(id, vida["estados"][estado]), em_cena)
    for dupla in vida["duplas"]:
        for i, texto in enumerate(dupla["falas"]):
            por(nome[dupla["quem"][i % 2]], texto, em_cena)
    for evento in ("casamento", "velorio"):
        por(nomes["Elias"], vida["textos"][evento]["padre"], em_cena)
    # Quem chega de fora fala tudo o que um morador antigo fala na porta, no café e na conversa.
    for id, ficha in vida["vindos"].items():
        quem, textos, dele = ficha["nome"], casas["textos"], prosas["gente"]["qualquer"]
        for texto in [*ficha["falas"].values(), *ficha["cafe"], ficha["chega"], ficha["grato"], *textos["favor"]["nada"],
                      textos["favor"]["ocupado"].split(".")[0] + ".", dele["ignorar"], dele["deixado"],
                      *prosas["textos"]["perdao"].values(), *(pedido["fim"] for pedido in dele["pedidos"].values()),
                      *(frase for jeito in ("convencer", "mentir", "intimidar") for frase in dele[jeito].values())]:
            por(quem, texto, em_cena)
        for texto in [textos["bebado"], textos["desculpou"], *textos["pediu"].values(), textos["engrossou"]["nao"],
                      *textos["errou"].values(), *(f'"{texto}"' for texto in textos["saude"])]:
            por(quem, texto, contado)
        for sente, atos in ler("sentimentos")["atos"].items():
            if sente != "bajula":  # os puxa-sacos já gravaram as deles em falas_das_prosas
                por(quem, costume(id, atos)["fala"], em_cena)


def falas_das_casas(todas, por, nomes):
    """O que se ouve em vila/moradas.gd: na porta, no café, nas cenas e nos favores."""
    casas = ler("moradas")
    textos = casas["textos"]
    pacientes = {paciente["id"]: paciente["nome"] for paciente in ler("consulta")["pacientes"]}
    donos = {id: ficha.get("nome") or nomes.get(id) or pacientes[id] for id, ficha in casas["moradores"].items()}
    apelidos = [dono.split(",")[0] for dono in donos.values()]
    apelidos += [nome for vizinho in casas["vizinhos"] for nome in vizinho["nomes"]]
    apelidos += [ficha["nome"] for ficha in ler("vida")["vindos"].values()]

    def de(id, texto, quem=None):
        """Aspas de quem mora em "id", resto do narrador."""
        voz = voz_de("parente de Dona Iria" if id == "Iria" else donos[id])
        todas[quem or donos[id], texto] = contado(texto, voz)

    def de_todos(texto):
        """O que acontece em qualquer casa é o narrador quem conta, até o que está entre aspas."""
        for nome in apelidos:
            for parte in pedacos(texto, nome):
                por("Narrador", parte, em_cena)

    fichas = [(donos[id], ficha) for id, ficha in casas["moradores"].items()]
    fichas += [(vizinho["voz"], vizinho) for vizinho in casas["vizinhos"]]
    for quem, ficha in fichas:
        for texto in [*ficha["falas"].values(), *ficha["cafe"], *textos["favor"]["nada"],
                      textos["favor"]["ocupado"].split(".")[0] + "."]:
            por(quem, texto, em_cena)
        for texto in [textos["bebado"], textos["desculpou"], *textos["pediu"].values(), textos["engrossou"]["nao"], *textos["errou"].values(),
                      *(f'"{texto}"' for texto in textos["saude"])]:
            por(quem, texto, contado)

    flagra, briga = textos["flagra"], textos["briga"]
    for texto in [textos["recado"], textos["engrossou"]["sim"], textos["vassoura"], flagra["amigo"], flagra["outro"], briga["venceu"],
                  *fins(flagra["respostas"]), *fins(briga["respostas"])]:
        de_todos(texto)
    for cena in casas["cenas"] + casas["objetos"]:
        if "quem" in cena:
            de(cena["quem"], cena["fala"], "Narrador")
            for fim in fins(cena["respostas"]):
                de(cena["quem"], fim)
        else:
            for texto in [cena["fala"], *fins(cena["respostas"])]:
                de_todos(texto)

    for favor in casas["favores"]:
        dono, destino = favor["quem"], favor["leva_a"]
        por(donos[dono], favor["pede"], em_cena)
        de(dono, favor["recusar"]["fim"])
        if destino:
            leva = textos["favor"]["leva"].replace("{nome}", donos[destino].split(",")[0])
            de(dono, favor["aceitar"]["fim"] + "\n\n" + leva)
            de(destino, favor["chega"])
        for fim in fins(favor["respostas"]):
            de(destino or dono, fim)


def falas_das_missoes(todas, nomes):
    """O que se ouve em vila/missoes.gd. A carta não tem voz: quem lê é o jogador."""
    missoes = ler("missoes")
    casas = ler("moradas")["moradores"]
    pacientes = {paciente["id"]: paciente["nome"] for paciente in ler("consulta")["pacientes"]}

    def quem_fala(passo):
        """A mesma conta de voz(), em vila/missoes.gd."""
        id = "" if passo["tipo"] in ("procurar", "seguir") else passo.get("chega", passo.get("com", ""))
        if id == "":
            return "Narrador"
        if id in casas:
            return casas[id].get("nome") or nomes.get(id) or pacientes[id]
        return passo.get("gente", missoes["gente"].get(id))["nome"]

    for missao in missoes["missoes"]:
        for passo in missao["passos"].values():
            if "fala" not in passo:
                continue
            quem = quem_fala(passo)
            voz = voz_de(quem)
            # Quem espia não conversa com ninguém: a cena inteira é contada.
            todas[quem, passo["fala"]] = (conversado if quem == "Narrador" else em_cena)(passo["fala"], voz)
            for rodada in passo.get("rodadas", []):
                todas[quem, rodada["pede"]] = em_cena(rodada["pede"], voz)
            for fim in fins(passo.get("respostas", []) + passo.get("resultados", [])):
                todas[quem, fim] = conversado(fim, voz)


# --- Gravar ------------------------------------------------------------------

def arquivo(quem, texto):
    return FALAS / (hashlib.md5(f"{quem}|{texto}".encode()).hexdigest() + ".ogg")


def baixar_modelo():
    MODELO.mkdir(parents=True, exist_ok=True)
    for nome in ("kokoro-v1.0.onnx", "voices-v1.0.bin"):
        if not (MODELO / nome).exists():
            print("baixando", nome)
            urllib.request.urlretrieve(ENDERECO + nome, MODELO / "parcial")
            (MODELO / "parcial").rename(MODELO / nome)


def acordar():
    global kokoro
    import onnxruntime
    from kokoro_onnx import Kokoro
    opcoes = onnxruntime.SessionOptions()
    opcoes.intra_op_num_threads = 1  # um núcleo por processo
    sessao = onnxruntime.InferenceSession(str(MODELO / "kokoro-v1.0.onnx"), opcoes)
    kokoro = Kokoro.from_session(sessao, str(MODELO / "voices-v1.0.bin"))


def trecho(voz, texto):
    """Um pedaço de fala numa voz só, como lista de números entre -1 e 1."""
    import numpy as np
    from scipy.signal import resample_poly
    ficha = FICHAS["vozes"][voz]
    for escrito, dito in FICHAS["pronuncia"].items():
        texto = re.sub(rf"\b{escrito}\b", dito, texto)
    texto = " ".join(texto.replace('"', "").split()).strip(" ,")
    sons = kokoro.tokenizer.phonemize(texto, "pt-br")
    # No sertão, "leite quente" se diz com t de "tatu", e "sede" com d de "dado". Quem vem de fora troca
    # outros sons: cada sotaque de vozes.json é uma lista de "este som vira aquele", na ordem.
    for de, para in FICHAS["sotaques"][ficha.get("sotaque", "sertao")]:
        sons = re.sub(de, para, sons)
    # A voz é uma lista de números. A média de duas listas é uma voz no meio do caminho.
    estilo = sum(kokoro.get_voice_style(nome) * peso for nome, peso in ficha["mistura"].items())
    # Esticar o som o deixa mais grave e mais lento. O ritmo compensa a lentidão antes.
    som, taxa = kokoro.create(sons, voice=estilo, speed=ficha["ritmo"] / ficha["tom"], is_phonemes=True)
    razao = Fraction(1 / ficha["tom"]).limit_denominator(100)
    som = resample_poly(som, razao.numerator, razao.denominator)
    # Todos no mesmo volume: mede a média de energia só onde há voz.
    alto = np.abs(som) > 0.05 * np.abs(som).max()
    som = som * VOLUME / np.sqrt(np.mean(som[alto] ** 2))
    return np.tanh(som), taxa  # tanh amacia os picos em vez de cortar


def gravar(tarefa):
    import numpy as np
    (quem, texto), partes = tarefa
    sons = []
    for voz, pedaco in partes:
        if re.search(r"\w", pedaco):
            som, taxa = trecho(voz, pedaco)
            sons += [som, np.zeros(int(0.25 * taxa))]  # um respiro entre as vozes
    if texto[-1] not in '.!?"':
        sons.pop()  # a frase continua no próximo pedaço, sem respiro no meio
    subprocess.run(
        ["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(taxa), "-ac", "1", "-i", "-",
         "-c:a", "libvorbis", "-q:a", "1", str(arquivo(quem, texto))],
        input=np.concatenate(sons).astype("<f4").tobytes(), check=True)
    return quem


def main():
    pedido = sys.argv[1:]
    todas = falas_do_jogo()
    todas.update(falas_dos_dois(todas))
    sem_voz = sorted({quem for (quem, _), partes in todas.items() if any(voz is None for voz, _ in partes)})
    if sem_voz:
        sys.exit("Escolha uma voz em ferramentas/vozes.json para: " + ", ".join(sem_voz))
    refazer = pedido[1:] if pedido[:1] == ["--refazer"] else []
    faltam = [(chave, partes) for chave, partes in todas.items()
              if not arquivo(*chave).exists() or any(voz in refazer for voz, _ in partes)]
    certos = {arquivo(*chave).name for chave in todas}
    sobram = [velho for velho in FALAS.glob("*.ogg") if velho.name not in certos]
    print(f"{len(todas)} falas, {len(faltam)} para gravar, {len(sobram)} sem uso")
    if pedido == ["--conferir"]:
        sys.exit(1 if faltam or sobram else 0)
    for velho in sobram:
        velho.unlink()
        Path(f"{velho}.import").unlink(missing_ok=True)
    if not faltam:
        return
    baixar_modelo()
    FALAS.mkdir(parents=True, exist_ok=True)
    with Pool(cpu_count(), acordar) as equipe:
        for numero, quem in enumerate(equipe.imap_unordered(gravar, faltam), 1):
            print(f"{numero}/{len(faltam)} {quem}", flush=True)


if __name__ == "__main__":
    main()
