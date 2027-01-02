#!/usr/bin/env python3
"""Traduz as regras do jogo, de GDScript para C++, para a versão no Unreal.

    python ferramentas/gd_para_cpp.py            escreve os arquivos em unreal/ODoutor/Source/Regras
    python ferramentas/gd_para_cpp.py --confere  só diz se os arquivos de lá estão em dia
    python ferramentas/gd_para_cpp.py --testes PASTA arquivo.gd ...  traduz também testes, para essa pasta

As regras continuam a ser escritas uma vez só, em jogo/*/regras. Quando elas mudam, este programa roda de novo.
O que ele escreve não se edita à mão: a próxima tradução apagaria a mudança.

Ele trabalha em três passos, como qualquer tradutor de linguagens:
  1. ler: o texto vira uma lista de palavras (números, nomes, sinais);
  2. entender: a lista vira uma árvore ("some isto com aquilo", "se isto, então aquilo");
  3. escrever: a árvore vira texto em C++.
Os comentários vão junto, cada um no seu lugar.
"""

import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
REGRAS = next(RAIZ.glob("jogo/*/regras"))
SAIDA = RAIZ / "unreal/ODoutor/Source/Regras"
# idioma usa expressões regulares do Godot; rede e vila_junta falam com a rede do Godot; tratamento põe as falas no feminino.
# No Unreal, a versão deles é escrita à mão ou ainda não veio.
FORA = {"idioma", "rede", "tratamento", "vila_junta"}
# Só existem para a árvore de cenas do Godot.
FUNCOES_FORA = {("tracos", "em_fila"), ("partida", "_ready"), ("aparencia", "vestir"), ("aparencia", "por"), ("aparencia", "copiar"), ("briga", "no_feminino"),
    ("corpo", "tinta"), ("corpo", "ficha"), ("corpo", "montar"), ("corpo", "buscar"),
    ("jeitos", "e_meu"), ("jeitos", "viver"), ("jeitos", "cacoete"), ("jeitos", "soar"), ("jeitos", "falar")}
# Uma forma, aqui, não vira malha do Godot: quem a transforma em triângulos do Unreal é Motor/Mundo.cpp.
CORPOS_TROCADOS = {("malha", "fechar"): "\treturn null if pontos.is_empty() else self\n"}
# De fora da pasta regras/, mas também só de contas: o sorteio de como cada um se parece e o diário das consultas.
DE_OUTRAS_PASTAS = ["vila/tracos.gd", "vila/aparencia.gd", "registro/diario.gd",
    "vila/malha.gd", "vila/rosto.gd", "vila/corpo.gd", "vila/jeitos.gd"]  # o corpo esculpido, para quem adoece no meio do jogo
# As telas e as conversas, que no Godot são cenas. Em C++ elas andam sobre Motor/Tela.h, e o Unreal só as desenha.
# O nome novo é preciso quando já há um arquivo de regras com o mesmo.
TELAS = {"telas/consulta.gd": "consulta", "vila/prosa.gd": "conversa", "vila/caderno.gd": "caderno"}
ALDEIA = Path(__file__).resolve().parent.parent / "unreal/aldeia"  # o que existe só na versão do Unreal
# Os que o Godot cria sozinho ao abrir o jogo, e que se chamam pelo nome em qualquer arquivo.
DO_JOGO = {"Partida", "Som", "Preferencias", "Toque", "Controle", "root"}
NUMEROS_DO_GODOT = {"ERR_FILE_NOT_FOUND": 7, "CONNECT_ONE_SHOT": 4, "SIZE_EXPAND_FILL": 3, "AUTOWRAP_WORD_SMART": 3}
SO_APARENCIA = {"custom_minimum_size", "unique_name_in_owner", "autowrap_mode", "size_flags_horizontal"}

PALAVRAS_DO_CPP = set("""alignas alignof and asm auto bool break case catch char class const continue default delete do double
else enum explicit export extern false float for friend goto if inline int long mutable namespace new not operator or private
protected public register return short signed sizeof static struct switch template this throw true try typedef typename union
unsigned using virtual void volatile while xor check verify TEXT novo""".split())


class Erro(Exception):
    pass


# --- 1. Ler ------------------------------------------------------------------

class Palavra:
    __slots__ = ("tipo", "texto", "linha", "recuo", "primeira")

    def __init__(self, tipo, texto, linha, recuo, primeira):
        self.tipo, self.texto, self.linha, self.recuo, self.primeira = tipo, texto, linha, recuo, primeira

    def __repr__(self):
        return f"{self.texto!r} (linha {self.linha})"


MOLDE = re.compile(r"""
    (?P<comentario>\#[^\n]*)
  | (?P<texto>&?"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')
  | (?P<numero>0x[0-9a-fA-F_]+|(?:\d[\d_]*)?\.\d+(?:e[+-]?\d+)?|\d[\d_]*\.(?!\.)(?:\d+)?(?:e[+-]?\d+)?|\d[\d_]*(?:e[+-]?\d+)?)
  | (?P<nome>[A-Za-z_À-ÿ][\wÀ-ÿ]*)
  | (?P<sinal>->|:=|==|!=|<=|>=|\+=|-=|\*=|/=|%=|\|=|&=|<<|>>|&&|\|\||\*\*|[-+*/%<>=!&|^~.,:;()\[\]{}@$])
""", re.X)


def ler(fonte):
    """Devolve as palavras e os comentários: {linha: (texto, sozinho_na_linha)}."""
    palavras, comentarios = [], {}
    i, linha, inicio, recuo, primeira = 0, 1, True, 0, True
    while i < len(fonte):
        letra = fonte[i]
        if letra == "\n":
            linha += 1
            i += 1
            inicio, recuo, primeira = True, 0, True
            continue
        if letra == "\\" and fonte[i + 1] == "\n":  # a linha continua na de baixo
            linha += 1
            i += 2
            while fonte[i] in " \t":
                i += 1
            continue
        if letra in " \t\r":
            if inicio and letra == "\t":
                recuo += 1
            i += 1
            continue
        achado = MOLDE.match(fonte, i)
        if not achado:
            raise Erro(f"linha {linha}: não entendi {fonte[i:i + 20]!r}")
        tipo, texto = achado.lastgroup, achado.group()
        if tipo == "comentario":
            comentarios[linha] = (texto[1:].strip(), inicio)
        else:
            if tipo == "texto" and texto[0] == "&":  # &"Peito" é só um jeito mais rápido de o Godot comparar textos
                texto = texto[1:]
            palavras.append(Palavra(tipo, texto, linha, recuo, primeira))
            primeira = False
        inicio = False
        i = achado.end()
    return palavras, comentarios


# --- 2. Entender -------------------------------------------------------------
# Cada nó da árvore é uma tupla: o primeiro item diz o que ele é.

FIM = Palavra("fim", "", 10 ** 9, 0, True)


class Leitor:
    def __init__(self, palavras):
        self.p, self.i = palavras, 0
        self.fundo = 0  # dentro de quantos parênteses estamos: lá dentro, a linha nova não acaba a frase

    def ver(self, n=0):
        return self.p[self.i + n] if self.i + n < len(self.p) else FIM

    def acabou(self):
        return self.fundo == 0 and self.ver().primeira or self.ver() is FIM

    def e(self, *textos):
        return not self.acabou() and self.ver().tipo != "texto" and self.ver().texto in textos

    def tirar(self):
        self.i += 1
        return self.p[self.i - 1]

    def aceitar(self, *textos):
        return self.tirar() if self.e(*textos) else None

    def exigir(self, *textos):
        if not self.e(*textos):
            raise Erro(f"esperava {textos} e veio {self.ver()}")
        return self.tirar()

    # --- contas, da que se faz por último à que se faz primeiro
    def expressao(self):
        valor = self.ou()
        if self.aceitar("if"):
            condicao = self.ou()
            self.exigir("else")
            return ("escolha", condicao, valor, self.expressao())
        return valor

    def _dois(self, abaixo, sinais, nomes=None):
        a = abaixo()
        while self.e(*sinais):
            sinal = self.tirar().texto
            a = ("conta", (nomes or {}).get(sinal, sinal), a, abaixo())
        return a

    def ou(self):
        return self._dois(self.e_, ("or", "||"), {"or": "||"})

    def e_(self):
        return self._dois(self.nao, ("and", "&&"), {"and": "&&"})

    def nao(self):
        if self.aceitar("not", "!"):
            return ("nao", self.nao())
        return self.dentro()

    def dentro(self):
        a = self.comparar()
        while self.e("in") or (self.e("not") and self.ver(1).texto == "in"):
            nega = self.tirar().texto == "not"
            if nega:
                self.exigir("in")
            no = ("em", a, self.comparar())
            a = ("nao", no) if nega else no
        return a

    def comparar(self):
        return self._dois(self.bit_ou, ("==", "!=", "<", ">", "<=", ">="))

    def bit_ou(self):
        return self._dois(self.bit_xor, ("|",))

    def bit_xor(self):
        return self._dois(self.bit_e, ("^",))

    def bit_e(self):
        return self._dois(self.desloca, ("&",))

    def desloca(self):
        return self._dois(self.soma, ("<<", ">>"))

    def soma(self):
        return self._dois(self.vezes, ("+", "-"))

    def vezes(self):
        return self._dois(self.sinal, ("*", "/", "%"))

    def sinal(self):
        if self.e("-", "+", "~"):
            return ("sinal", self.tirar().texto, self.sinal())
        return self.tipo_de()

    def tipo_de(self):
        a = self.ponto()
        while self.e("is", "as"):
            como = self.tirar().texto
            nega = como == "is" and bool(self.aceitar("not"))
            tipo = self.tipo()
            if como == "is":
                a = ("e_do_tipo", a, tipo)
                a = ("nao", a) if nega else a
            # "as" não muda o valor: aqui todo valor já sabe o que é
        return a

    def lista(self, fecha):
        self.fundo += 1
        itens = []
        while not self.e(fecha):
            itens.append(self.expressao())
            if not self.aceitar(","):
                break
        self.exigir(fecha)
        self.fundo -= 1
        return itens

    def ponto(self):
        a = self.atomo()
        while True:
            if self.e("."):
                self.tirar()
                nome = self.tirar().texto
                if self.e("("):
                    self.tirar()
                    a = ("metodo", a, nome, self.lista(")"))
                else:
                    a = ("campo", a, nome)
            elif self.e("["):
                self.tirar()
                self.fundo += 1
                chave = self.expressao()
                self.exigir("]")
                self.fundo -= 1
                a = ("item", a, chave)
            else:
                return a

    def atomo(self):
        if self.acabou():
            raise Erro(f"faltou um valor antes de {self.ver()}")
        palavra = self.tirar()
        if palavra.tipo == "texto":
            return ("texto", palavra.texto.lstrip("&"))
        if palavra.tipo == "numero":
            return ("numero", palavra.texto.replace("_", ""))
        t = palavra.texto
        if t == "(":
            self.fundo += 1
            a = self.expressao()
            self.exigir(")")
            self.fundo -= 1
            return a
        if t == "[":
            return ("array", self.lista("]"))
        if t == "{":
            self.fundo += 1
            pares = []
            while not self.e("}"):
                chave = self.expressao()
                if self.aceitar("="):
                    chave = ("texto", '"%s"' % chave[1])
                else:
                    self.exigir(":")
                pares.append((chave, self.expressao()))
                if not self.aceitar(","):
                    break
            self.exigir("}")
            self.fundo -= 1
            return ("dicionario", pares)
        if t == "func":
            return self.lambda_(palavra)
        if t in ("%", "$"):  # um nó da cena: %Titulo ou $Margem/Coluna
            nome = self.tirar().texto
            while t == "$" and self.aceitar("/"):
                nome += "/" + self.tirar().texto
            return ("metodo", ("nome", "self"), "get_node", [("texto", f'"{nome}"')])
        if t == "await":  # aqui nada demora: quem espera é o motor
            return self.ponto()
        if palavra.tipo == "nome":
            if self.e("("):
                self.tirar()
                return ("chamada", t, self.lista(")"))
            return ("nome", t)
        raise Erro(f"não esperava {palavra}")

    def lambda_(self, palavra):
        self.exigir("(")
        parametros = self.parametros()
        tipo = self.tipo() if self.aceitar("->") else None
        self.exigir(":")
        guardado, self.fundo = self.fundo, 0
        if self.ver().primeira and self.ver() is not FIM:
            corpo = self.bloco(palavra.recuo)
        else:
            corpo = [self.frase()]
        self.fundo = guardado
        return ("lambda", parametros, tipo, corpo)

    def parametros(self):
        self.fundo += 1
        lista = []
        while not self.e(")"):
            nome = self.tirar().texto
            tipo, padrao = None, None
            if self.aceitar(":"):
                tipo = self.tipo()
            if self.aceitar(":=", "="):
                padrao = self.expressao()
                tipo = tipo or "infere"
            lista.append((nome, tipo, padrao))
            if not self.aceitar(","):
                break
        self.exigir(")")
        self.fundo -= 1
        return lista

    def tipo(self):
        nome = self.tirar().texto
        while self.aceitar("."):
            nome += "." + self.tirar().texto
        if self.aceitar("["):
            dentro = self.tipo()
            while self.aceitar(","):
                dentro += ", " + self.tipo()
            self.exigir("]")
            nome += f"[{dentro}]"
        return nome

    # --- frases
    def bloco(self, recuo):
        """As frases com recuo maior que "recuo"."""
        frases = []
        while self.ver() is not FIM and self.ver().primeira and self.ver().recuo > recuo:
            frases.append(self.frase())
            while self.aceitar(";"):
                frases.append(self.frase())
        return frases

    def corpo(self, recuo):
        self.exigir(":")
        if self.ver().primeira:
            return self.bloco(recuo)
        frases = [self.frase()]
        while self.aceitar(";"):
            frases.append(self.frase())
        return frases

    def frase(self):
        palavra = self.ver()
        palavra_era_primeira, palavra.primeira = palavra.primeira, False
        linha, recuo = palavra.linha, palavra.recuo
        t = palavra.texto if palavra.tipo == "nome" else ""
        try:
            if t == "var":
                self.tirar()
                return ("var", linha) + self.declarar()
            if t == "const":
                self.tirar()
                return ("var", linha) + self.declarar()
            if t == "pass":
                self.tirar()
                return ("nada", linha)
            if t in ("break", "continue"):
                self.tirar()
                return (t, linha)
            if t == "return":
                self.tirar()
                vazio = self.acabou() or self.e(")", ",", ";")
                return ("return", linha, None if vazio else self.expressao())
            if t == "if":
                ramos = []
                self.tirar()
                condicao = self.expressao()
                ramos.append((condicao, self.corpo(recuo), linha))
                while self.ver().primeira and self.ver().recuo == recuo and self.ver().texto in ("elif", "else"):
                    outro = self.ver()
                    outro.primeira = False
                    self.tirar()
                    condicao = self.expressao() if outro.texto == "elif" else None
                    ramos.append((condicao, self.corpo(recuo), outro.linha))
                return ("if", linha, ramos)
            if t == "while":
                self.tirar()
                condicao = self.expressao()
                return ("while", linha, condicao, self.corpo(recuo))
            if t == "for":
                self.tirar()
                nome = self.tirar().texto
                tipo = self.tipo() if self.aceitar(":") else None
                self.exigir("in")
                onde = self.expressao()
                return ("for", linha, nome, tipo, onde, self.corpo(recuo))
            if t == "match":
                self.tirar()
                valor = self.expressao()
                self.exigir(":")
                casos = []
                while self.ver() is not FIM and self.ver().primeira and self.ver().recuo > recuo:
                    cabeca = self.ver()
                    cabeca.primeira = False
                    moldes = [self.expressao()]
                    while self.aceitar(","):
                        moldes.append(self.expressao())
                    casos.append((moldes, self.corpo(cabeca.recuo), cabeca.linha))
                return ("match", linha, valor, casos)
            a = self.expressao()
            if self.e("=", "+=", "-=", "*=", "/=", "%=", "|=", "&="):
                sinal = self.tirar().texto
                return ("muda", linha, sinal, a, self.expressao())
            return ("faz", linha, a)
        finally:
            palavra.primeira = palavra_era_primeira

    def declarar(self):
        nome, tipo, valor = self.tirar().texto, None, None
        if self.aceitar(":="):
            return nome, "infere", self.expressao()
        if self.aceitar(":"):
            if self.acabou():
                return nome, None, None
            tipo = self.tipo()
        if self.aceitar("="):
            valor = self.expressao()
        return nome, tipo, valor


def nome_da_classe(caminho):
    """O nome, aqui, da classe de um arquivo: res://vila/prosa.gd é "conversa"."""
    limpo_ = caminho.removeprefix("res://").replace(".tscn", ".gd")
    return TELAS.get(limpo_, Path(caminho).stem)


def com_recortes(fonte):
    """Troca cada linha "# recorta vila/vila.gd: contar faixa" pelas funções e tabelas com esses nomes, copiadas do jogo."""
    for pedido in re.findall(r"^# recorta (\S+): (.+)$", fonte, re.M):
        linhas = (REGRAS.parent / pedido[0]).read_text(encoding="utf-8").split("\n")
        for nome in pedido[1].split():
            inicio = next((i for i, l in enumerate(linhas) if re.match(rf"((static )?func {nome}\(|const {nome}\b)", l)), None)
            if inicio is None:
                raise Erro(f"{pedido[0]} não tem mais {nome}")
            fim = inicio + 1
            if linhas[inicio].startswith("const"):  # uma tabela vai até fechar a última chave
                while linhas[inicio:fim] and sum(l.count("{") + l.count("[") - l.count("}") - l.count("]") for l in linhas[inicio:fim]) > 0:
                    fim += 1
            else:
                while fim < len(linhas) and (linhas[fim] == "" or linhas[fim].startswith("\t")):
                    fim += 1
            while inicio and linhas[inicio - 1].startswith("# ") and not linhas[inicio - 1].startswith("# ---"):
                inicio -= 1
            fonte += "\n\n" + "\n".join(linhas[inicio:fim]).rstrip() + "\n"
    return fonte


class Classe:
    def __init__(self, caminho, arquivo=None):
        self.arquivo = arquivo or caminho.stem
        self.origem = f"{caminho.parent.name}/{caminho.name}"
        fonte = caminho.read_text(encoding="utf-8")
        self.e_no = arquivo is not None or caminho.parent == ALDEIA
        if caminho.parent == ALDEIA:
            fonte = com_recortes(fonte)
        self.nome = "".join(parte.capitalize() for parte in self.arquivo.split("_"))
        self.apelidos = {}  # "Casos" -> "casos": de onde vem cada preload
        self.consts, self.estaticas, self.campos, self.funcoes, self.sinais = [], [], [], [], []
        self.setters = {}
        self.prontos = []  # os "@onready": ganham valor quando a tela entra em cena
        palavras, self.comentarios = ler(fonte)
        self.entender(Leitor(palavras))
        self.estatica = {f["nome"]: f["estatica"] for f in self.funcoes}
        self.nomes_de_campos = {c[0] for c in self.campos}
        self.nomes_de_consts = {c[0] for c in self.consts + self.estaticas}
        self.instancia = bool(self.campos) or self.e_no

    def entender(self, l):
        while l.ver() is not FIM:
            palavra = l.ver()
            palavra.primeira = False
            linha, t = palavra.linha, palavra.texto
            if t in ("extends", "class_name"):
                l.tirar(), l.tirar()
                continue
            pronto = bool(l.aceitar("@"))
            if pronto:
                l.exigir("onready")
            estatica = bool(l.aceitar("static"))
            t = l.ver().texto
            if t == "signal":
                l.tirar()
                self.sinais.append((l.tirar().texto, linha))
                if l.aceitar("("):
                    l.parametros()
            elif t == "const":
                l.tirar()
                nome, tipo, valor = l.declarar()
                if valor[0] == "chamada" and valor[1] == "preload":
                    self.apelidos[nome] = nome_da_classe(valor[2][0][1].strip('"'))
                else:
                    self.consts.append((nome, tipo, valor, linha))
            elif t == "var":
                l.tirar()
                nome, tipo, valor = l.declarar()
                # "var x: int:" e, embaixo, "set(novo):" com o que fazer a cada mudança
                if l.aceitar(":") or (l.ver().recuo == 1 and l.ver().texto == "set"):
                    l.ver().primeira = False
                    l.exigir("set")
                    l.exigir("(")
                    parametro = l.tirar().texto
                    l.exigir(")")
                    self.setters[nome] = (parametro, l.corpo(1))
                if pronto:
                    self.prontos.append(("muda", linha, "=", ("nome", nome), valor))
                    valor = None
                (self.estaticas if estatica else self.campos).append((nome, tipo, valor, linha))
            elif t == "func":
                l.tirar()
                nome = l.tirar().texto
                l.exigir("(")
                parametros = l.parametros()
                volta = l.tipo() if l.aceitar("->") else None
                antes = l.i
                corpo = l.corpo(0)
                if (self.arquivo, nome) in CORPOS_TROCADOS:
                    corpo = Leitor(ler("x:\n" + CORPOS_TROCADOS[self.arquivo, nome])[0][1:]).corpo(0)
                if (self.arquivo, nome) in FUNCOES_FORA:
                    self.esquecer(linha, l.p[max(antes, l.i - 1)].linha)
                if nome == "_ready":
                    corpo = self.prontos + corpo
                if (self.arquivo, nome) not in FUNCOES_FORA:
                    self.funcoes.append({"nome": nome, "parametros": parametros, "volta": volta, "corpo": corpo,
                        "linha": linha, "estatica": estatica})
            else:
                raise Erro(f"não esperava {palavra} fora de uma função")

    def esquecer(self, de, ate):
        """Os comentários de uma função que não vem vão embora com ela: os de dentro e os que estão colados em cima."""
        while de - 1 in self.comentarios and self.comentarios[de - 1][1]:
            de -= 1
        for l in range(de, ate + 1):
            self.comentarios.pop(l, None)


# --- 3. Escrever -------------------------------------------------------------

TIPOS = {"int": "Int", "float": "Flu", "bool": "Bol", "String": "Tex", "infere": "Fixo"}
# As funções que todo valor tem, em Motor/Var.h. As outras são procuradas pelo nome, na hora.
DE_TODO_VALOR = set("""get append has size filter is_empty erase keys duplicate values all format begins_with ends_with any merge
distance_to length length_squared find slice count sort_custom append_array reduce get_slice split merged assign push_front pop_back
get_or_add clear resize replace remove_at pop_front normalized map is_zero_approx has_method has_all is_equal_approx bind dot lerp has_point get_base_dir back
trim_prefix to_utf8_buffer to_upper to_lower strip_edges rotated sort path_join max min left right is_valid_int to_int get_slice_count
front trim_suffix repeat md5_text hex_encode lightened darkened to_html pick_random find_key clamp call contains reverse insert shuffle unicode_at rfind hash join substr capitalize is_valid_float to_float
is_valid unbind capitalize find_custom cross cubic_interpolate orthogonal get_luminance move_toward limit_length""".split())
DO_MOTOR = {"FileAccess", "DirAccess", "JSON", "Time", "ResourceLoader", "ProjectSettings", "Crypto", "Basis", "Color", "Vector2"}
FUNCOES_DO_MOTOR = set("""absf absi abs atan2 ceili cos clampf clampi error_string exp floori fposmod hash lerpf log maxf maxi max min
minf mini posmod pow push_error push_warning rand_from_seed randi randf seed range roundi signi sign sin smoothstep snappedf sqrt str typeof
fmod floor ceil round is_instance_valid deg_to_rad rad_to_deg floorf ceilf roundf is_equal_approx is_zero_approx print printerr
acos signf cubic_interpolate move_toward lerp_angle""".split())
DO_NO = set("""add_child get_child get_children get_child_count get_node get_node_or_null remove_child queue_free show hide grab_focus
visible anchor_left set_meta get_meta name""".split())
FORCA = {"||": 1, "&&": 2, "|": 3, "^": 4, "&": 5, "==": 6, "!=": 6, "<": 7, ">": 7, "<=": 7, ">=": 7, "<<": 8, ">>": 8,
    "+": 9, "-": 9, "*": 10, "/": 10, "%": 10}
AVISO = "// Escrito por ferramentas/gd_para_cpp.py a partir de %s. Não edite aqui: mude lá e rode o programa de novo.\n"


def limpo(nome):
    return nome + "_" if nome in PALAVRAS_DO_CPP else nome


class Escritor:
    def __init__(self, classe, todas):
        self.c, self.todas = classe, todas
        self.linhas, self.recuo = [], 0
        self.locais = [set()]
        self.estatica = True
        self.comentadas = 0
        self.no_setter = None
        self.usadas = set()
        self.tolerante = False  # nos testes, a frase que usa o que só existe no Godot é pulada
        self.puladas = []

    # --- nomes
    def local(self, nome):
        return any(nome in nivel for nivel in self.locais)

    def nome_local(self, nome):
        # Em C++, um nome novo esconde a função de mesmo nome já na própria linha que o cria.
        if nome in self.c.estatica or nome in FUNCOES_DO_MOTOR or nome in self.c.apelidos:
            return nome + "_"
        return limpo(nome)

    def classe_de(self, no):
        """A classe por trás de um preload, se o nó for o nome de um: Casos, ou Partida.Casos."""
        de = self.c
        if no[0] == "campo":
            de, no = self.classe_de(no[1]), ("nome", no[2])
        if no[0] != "nome" or not de or de is self.c and self.local(no[1]) or no[1] not in de.apelidos:
            return None
        arquivo = de.apelidos[no[1]]
        if arquivo not in self.todas:
            raise Erro(f"{self.c.arquivo} usa {arquivo}, que não foi traduzido")
        self.usadas.add(arquivo)
        return self.todas[arquivo]

    # --- contas
    def x(self, no, forca=0):
        texto, minha = self.conta(no)
        return f"({texto})" if minha < forca else texto

    def conta(self, no):
        ordenada = self.em_ordem(no)
        return (ordenada, 20) if ordenada else self.conta_solta(no)

    def em_ordem(self, no):
        """O GDScript faz as contas da esquerda para a direita. Em f(a(), b()), o C++ deixa cada compilador escolher.
        Quando a ordem muda o resultado (um sorteio, por exemplo), as partes vão entre chaves, e aí ele a respeita."""
        if no[0] == "chamada" and no[1] not in ("preload", "load"):
            partes, montar = no[2], lambda p: ("chamada", no[1], p)
        elif no[0] == "metodo":
            partes, montar = no[3], lambda p: ("metodo", no[1], no[2], p)
        elif no[0] in ("conta", "em") and no[1] not in ("&&", "||"):
            primeira = 2 if no[0] == "conta" else 1
            partes, montar = list(no[primeira:]), lambda p: (*no[:primeira], *p)
        else:
            return None
        pesa = [i for i, p in enumerate(partes) if not self.parada(p)]
        if len(pesa) < 2 or not any(mexe(partes[i]) for i in pesa):
            return None
        novas = [("pronto", f"o{i + 1}") if i in pesa else p for i, p in enumerate(partes)]
        nomes = ", ".join(f"const Var& o{i + 1}" for i in pesa)
        return f"EmOrdem{{[&]({nomes}) {{ return {self.x(montar(novas))}; }}, {', '.join(self.x(partes[i]) for i in pesa)}}}.valor()"

    def parada(self, no):
        """Só números, textos, tabelas e variáveis da própria função: dá o mesmo a qualquer hora."""
        if no[0] in ("numero", "texto", "lambda", "pronto"):
            return True
        if no[0] == "nome":
            return self.local(no[1]) or no[1].isupper() or no[1] in ("true", "false", "null", "self")
        return no[0] in ("conta", "sinal", "nao", "escolha", "item") and all(self.parada(p) for p in no[1:] if isinstance(p, tuple))

    def conta_solta(self, no):
        """O texto em C++ e a força dele: quem é mais fraco ganha parênteses."""
        tipo, TOPO = no[0], 20
        if tipo == "pronto":
            return no[1], TOPO
        if tipo == "numero":
            n = no[1]
            if n.endswith("."):
                n += "0"
            if n.startswith("."):
                n = "0" + n
            return (n + "LL" if n.isdigit() and int(n) > 2 ** 31 - 1 else n), TOPO
        if tipo == "texto":
            t = no[1]
            if t[0] == "'":
                t = '"' + t[1:-1].replace('"', '\\"') + '"'
            return t + "_t", TOPO
        if tipo == "nome":
            return self.nome(no[1]), TOPO
        if tipo == "array":
            return "Var::lista({" + ", ".join(self.x(i) for i in no[1]) + "})", TOPO
        if tipo == "dicionario":
            return "Var::dicio({" + ", ".join("{%s, %s}" % (self.chave(k), self.x(v)) for k, v in no[1]) + "})", TOPO
        if tipo == "escolha":
            return f"({self.x(no[1], 1)} ? Var({self.x(no[2])}) : Var({self.x(no[3])}))", TOPO
        if tipo == "nao":
            return "!" + self.x(no[1], 15), 15
        if tipo == "sinal":
            return no[1] + self.x(no[2], 16), 15
        if tipo == "em":
            return f"{self.x(no[2], TOPO)}.contem({self.x(no[1])})", TOPO
        if tipo == "conta":
            sinal, f = no[1], FORCA[no[1]]
            # Dois sinais diferentes lado a lado ganham parênteses, menos os da escola: + - * /.
            def lado(filho, direita):
                if filho[0] == "conta":
                    g = FORCA[filho[1]]
                    junta = (g > f and f in (1, 9) and g >= 9) or (g == f and not direita and f in (1, 2, 9, 10)) or (f <= 2 and g >= 6)
                    if f == 1 and g == 2:
                        junta = False
                    return self.x(filho) if junta else f"({self.x(filho)})"
                return self.x(filho, 15)
            a, b = lado(no[2], False), lado(no[3], True)
            # Um número solto com outro número solto faria a conta nas regras do C++: um deles vira Var.
            if no[2][0] in ("numero", "sinal", "nao", "conta") and no[3][0] in ("numero", "sinal") and f not in (1, 2):
                a = f"Var({self.x(no[2])})"
            elif no[2][0] == "nao" and f not in (1, 2):
                a = f"Var({a})"
            return f"{a} {sinal} {b}", f
        if tipo == "e_do_tipo":
            return f'{self.x(no[1], TOPO)}.e_do_tipo("{no[2]}")', TOPO
        if tipo == "campo":
            return self.campo(no), TOPO
        if tipo == "item":
            return f"{self.x(no[1], TOPO)}.at({self.chave(no[2])})", TOPO
        if tipo == "chamada":
            return self.chamada(no[1], no[2]), TOPO
        if tipo == "metodo":
            return self.metodo(no), TOPO
        if tipo == "lambda":
            return self.lambda_(no), TOPO
        raise Erro(f"não sei escrever {tipo}")

    def chave(self, no):
        return no[1] if no[0] == "texto" and no[1][0] == '"' else self.x(no)

    def nome(self, nome):
        if self.local(nome):
            return self.nome_local(nome)
        if nome in ("true", "false"):
            return nome
        if nome == "null":
            return "Var()"
        if nome == "self":
            return "eu()"
        if nome == "OK":
            return "0"
        if nome in ("PI", "TAU", "INF"):
            return nome + "_"
        if nome in self.c.nomes_de_campos or nome in self.c.nomes_de_consts:
            return limpo(nome)
        if nome in self.c.estatica:
            return self.funcao_solta(self.c, nome)
        if nome in DO_JOGO:
            return f'do_jogo("{nome}")'
        if nome in NUMEROS_DO_GODOT:
            return str(NUMEROS_DO_GODOT[nome])
        if self.c.e_no and nome in DO_NO:
            return f'le("{nome}")'
        raise Erro(f"{self.c.arquivo}: não conheço o nome {nome}")

    def sinais(self):
        return [s[0] for s in self.c.sinais]

    def funcao_solta(self, classe, nome):
        """Uma função usada como valor, sem os parênteses: lista.filter(serve)."""
        f = next(f for f in classe.funcoes if f["nome"] == nome)
        n = len(f["parametros"])
        args = ", ".join(f"a{i}" for i in range(n))
        quem = f"{classe.nome}::" if classe is not self.c else ""
        pega = "[this]" if not f["estatica"] and classe.instancia else "[]"
        if any(p[2] is not None for p in f["parametros"]):
            return f"Var::de_funcao({pega}(const Args& a) -> Var {{ return {self.entrada(f, quem)}; }})"
        faz = f"{quem}{limpo(nome)}({args});"
        return f"funcao({pega}({', '.join(f'Var a{i}' for i in range(n))}) {'{ ' if f['volta'] == 'void' else '-> Var { return '}{faz} }})"

    def campo(self, no):
        _, base, nome = no
        outra = self.classe_de(base)
        if base[0] == "nome" or outra:
            if outra and nome in outra.estatica:
                return self.funcao_solta(outra, nome)
            if outra:
                return f"{outra.nome}::{limpo(nome)}"
            if base[1] in ("Vector2", "Vector3", "Vector2i", "FileAccess", "Basis", "Color"):
                return f"{base[1]}::{nome}_"
            if base[1] == "self":
                return limpo(nome)
            if base[1] == "TextServer":
                return str(NUMEROS_DO_GODOT[nome])
            if base[1] in self.sinais() and nome == "emit":
                return f"{base[1]}.valor().at(\"emit\")"
        return f'{self.x(base, 20)}.at("{nome}")'

    def argumentos(self, lista):
        return ", ".join(self.x(a) for a in lista)

    def chamada(self, nome, args):
        if nome in ("preload", "load"):
            if args[0][0] == "texto":
                return f'Classe::de("{nome_da_classe(args[0][1].strip(chr(34)))}")'
            return f"Classe::de({self.argumentos(args)})"
        if nome == "new":
            return f"novo<{self.c.nome}>({self.argumentos(args)})"
        if nome in ("int", "float", "bool", "String"):
            return f"{TIPOS[nome]}({self.argumentos(args)})"
        if nome == "PackedByteArray":
            return "Var::bytes()"
        if nome in ("PackedVector2Array", "PackedVector3Array", "PackedColorArray"):
            return "Var::lista({})"
        if nome == "Basis":
            return f"novo<Basis>({self.argumentos(args)})"
        if nome in ("Array", "PackedInt32Array") and not args:
            return "Var::lista({})" if nome == "Array" else "Var::lista_de(0)"
        if nome in ("Array", "PackedInt32Array"):
            return f"copia_de({self.argumentos(args[:1])})"
        if nome in ("Vector2", "Vector3", "Vector2i", "Color", "Rect2"):
            return f"Var::{nome.lower()}({self.argumentos(args)})"
        if nome in ("get", "set", "has_method") and self.c.instancia and not self.estatica:
            return f"{ {'get': 'le', 'set': 'por', 'has_method': 'tem_metodo'}[nome] }({self.argumentos(args)})"
        if nome == "is_inside_tree" and not self.c.e_no:
            return "Var(false)"  # a rede do Godot não existe aqui, e é só ela que as regras procuram na árvore
        if nome == "get_node" and not self.c.e_no:
            return "Var()"  # só aparece depois de is_inside_tree(), que aqui é sempre falso
        if nome == "tr":
            return self.argumentos(args)  # o jogo no Unreal fala só português
        if nome in self.c.estatica:
            return f"{limpo(nome)}({self.argumentos(args)})"
        if nome in FUNCOES_DO_MOTOR:
            return f"{nome}_({self.argumentos(args)})"
        if self.c.e_no and nome in DO_NO:
            return f'chama("{nome}", {{{self.argumentos(args)}}})'
        raise Erro(f"{self.c.arquivo}: não conheço a função {nome}")

    def metodo(self, no):
        _, base, nome, args = no
        if nome == "new" and base == ("chamada", "get_script", []):
            return f"novo<{self.c.nome}>({self.argumentos(args)})"
        outra = self.classe_de(base)
        if base[0] == "nome" or outra:
            if outra:
                if nome == "new":
                    return f"novo<{outra.nome}>({self.argumentos(args)})"
                return f"{outra.nome}::{limpo(nome)}({self.argumentos(args)})"
            if base[1] == "RandomNumberGenerator":
                return "novo<Dado>()"
            if base[1] == "ProjectSettings" and nome != "globalize_path":
                raise Erro(f"{self.c.arquivo}: não há ProjectSettings.{nome} fora do Godot")
            if base[1] in DO_MOTOR:
                return f"{base[1]}::{limpo(nome)}({self.argumentos(args)})"
            if base[1] in ("Node3D", "Callable") and nome == "new":
                return "novo<No>()"
            if base[1] in self.sinais() and not self.local(base[1]) and nome == "emit":
                return f"{base[1]}.emit({{{self.argumentos(args)}}})"
            if base[1] == "self":
                return self.chamada(nome, args)
        if nome in DE_TODO_VALOR:
            return f"{self.x(base, 20)}.{limpo(nome)}({self.argumentos(args)})"
        return f'{self.x(base, 20)}.chama("{nome}", {{{self.argumentos(args)}}})'

    def padrao_de_dentro(self, padrao, lista):
        """"id := dentro": o padrão usa um campo ou outro parâmetro. O C++ não aceita, e ele vai para a primeira linha."""
        nomes = self.c.nomes_de_campos | {p[0] for p in lista}
        def usa(no):
            return isinstance(no, (tuple, list)) and (len(no) == 2 and no[0] == "nome" and no[1] in nomes or any(usa(n) for n in no))
        return usa(padrao)

    def parametros(self, lista, padroes=True):
        partes = []
        for nome, tipo, padrao in lista:
            if self.padrao_de_dentro(padrao, lista):
                partes.append(f"Var {self.nome_local(nome)}" + (" = Var()" if padroes else ""))
                continue
            if tipo == "infere":
                tipo = {"numero": "float" if "." in str(padrao[1]) else "int", "texto": "String"}.get(padrao[0], tipo)
                if padrao[0] == "nome" and padrao[1] in ("true", "false"):
                    tipo = "bool"
            texto = f"{TIPOS.get(tipo, 'Var') if tipo != 'infere' else 'Var'} {self.nome_local(nome)}"
            if padrao is not None and padroes:
                texto += " = " + self.x(padrao)
            partes.append(texto)
        return ", ".join(partes)

    def lambda_(self, no):
        _, parametros, tipo, corpo = no
        cabeca = self.parametros(parametros, False)
        guardadas, self.linhas = self.linhas, []
        self.locais.append({p[0] for p in parametros})
        self.recuo += 1
        # Pular uma frase de dentro deixaria a função sem resposta: nesse caso cai a frase de fora, inteira.
        tolerante, self.tolerante = self.tolerante, False
        try:
            self.frases(corpo)
        finally:
            self.tolerante = tolerante
            self.recuo -= 1
            self.locais.pop()
            dentro, self.linhas = self.linhas, guardadas
        de_dentro = self.c.nomes_de_campos | {f for f, estatica in self.c.estatica.items() if not estatica} | {"eu", "le"}
        usa = set(re.findall(r"\w+", "\n".join(dentro))) & de_dentro
        pega = "[=, this]" if usa and not self.estatica else "[=]"
        volta = "" if tipo == "void" else " -> Var"
        if len(dentro) == 1 and len(dentro[0]) < 170 and "// " not in dentro[0]:
            return f"funcao({pega}({cabeca}){volta} {{ {dentro[0].strip()} }})"
        return f"funcao({pega}({cabeca}){volta} {{\n" + "\n".join(dentro) + "\n" + "\t" * self.recuo + "})"

    # --- frases
    def por(self, texto, linha=None):
        """Escreve uma linha. Os comentários que vinham antes dela, no original, vão antes também."""
        if linha is not None:
            self.comentar_ate(linha)
            fim = self.c.comentarios.get(linha)
            if fim and not fim[1] and "\n" not in texto:
                texto += "  // " + fim[0]
                self.c.comentarios.pop(linha)
        self.linhas.append("\t" * self.recuo + texto)

    def comentar_ate(self, linha):
        for l in sorted(l for l in self.c.comentarios if self.comentadas < l < linha):
            self.linhas.append("\t" * self.recuo + "// " + self.c.comentarios.pop(l)[0])
        self.comentadas = max(self.comentadas, linha - 1)

    def frases(self, lista):
        for frase in lista:
            if not self.tolerante:
                self.frase(frase)
                continue
            antes, recuo, locais = list(self.linhas), self.recuo, [set(n) for n in self.locais]
            try:
                self.frase(frase)
            except Erro as erro:
                self.linhas, self.recuo, self.locais = antes, recuo, locais
                self.puladas.append((frase[1], str(erro)))

    def dentro(self, lista, novos=()):
        self.locais.append(set(novos))
        self.recuo += 1
        self.frases(lista)
        self.recuo -= 1
        self.locais.pop()

    def frase(self, no):
        tipo, linha = no[0], no[1]
        if tipo == "nada":
            return
        if tipo in ("break", "continue"):
            self.por(tipo + ";", linha)
        elif tipo == "return":
            self.por("return;" if no[2] is None else f"return {self.x(no[2])};", linha)
        elif tipo == "faz":
            self.por(self.x(no[2]) + ";", linha)
        elif tipo == "var":
            _, _, nome, tipo_, valor = no
            if valor and valor[0] == "chamada" and valor[1] == "preload":
                self.c.apelidos[nome] = nome_da_classe(valor[2][0][1].strip('"'))
                return
            texto = self.x(valor) if valor is not None else None  # antes de o nome existir
            self.locais[-1].add(nome)
            cpp = TIPOS.get(tipo_, "Var")
            if texto is None:
                texto = {"Array": "Var::lista({})", "PackedInt32Array": "Var::lista_de(0)", "Dictionary": "Var::dicio({})"}.get((tipo_ or "").split("[")[0])
            self.por(f"{cpp} {self.nome_local(nome)}" + (f" = {texto};" if texto else ";"), linha)
        elif tipo == "muda":
            self.muda(no)
        elif tipo == "if":
            for i, (condicao, corpo, l) in enumerate(no[2]):
                cabeca = "if" if i == 0 else "} else if"
                self.por(f"{cabeca} ({self.x(condicao)}) {{" if condicao is not None else "} else {", l)
                self.dentro(corpo)
            self.por("}")
        elif tipo == "while":
            self.por(f"while ({self.x(no[2])}) {{", linha)
            self.dentro(no[3])
            self.por("}")
        elif tipo == "for":
            _, _, nome, tipo_, onde, corpo = no
            self.por(f"for ({TIPOS.get(tipo_, 'Var')} {self.nome_local(nome)} : cada({self.x(onde)})) {{", linha)
            self.dentro(corpo, [nome])
            self.por("}")
        elif tipo == "match":
            _, _, valor, casos = no
            self.comentar_ate(linha)
            self.por(f"if (const Var caso_ = {self.x(valor)}; true) {{", linha)
            self.recuo += 1
            for i, (moldes, corpo, l) in enumerate(casos):
                if moldes == [("nome", "_")]:
                    cabeca = "{" if i == 0 else "} else {"
                else:
                    testes = " || ".join(f"caso_ == {self.x(m, 7)}" for m in moldes)
                    cabeca = f"{'if' if i == 0 else '} else if'} ({testes}) {{"
                self.por(cabeca, l)
                self.dentro(corpo)
            self.por("}")
            self.recuo -= 1
            self.por("}")
        else:
            raise Erro(f"não sei escrever a frase {tipo}")

    def muda(self, no):
        _, linha, sinal, alvo, valor = no
        v = self.x(valor)
        if alvo[0] == "nome":
            nome = alvo[1]
            if self.c.e_no and nome in DO_NO and not self.local(nome):
                self.por(f'por("{nome}", {v});', linha)
            elif not self.local(nome) and nome in self.c.setters and self.no_setter != nome:
                v = v if sinal == "=" else f"{nome} {sinal[0]} {self.x(valor, 11)}"
                self.por(f"por_{nome}({v});", linha)
            else:
                self.por(f"{self.nome(nome)} {sinal} {v};", linha)
        elif alvo[0] == "campo" and (alvo[2] in SO_APARENCIA or alvo[1][0] == "campo" and alvo[1][2] in SO_APARENCIA):
            return  # o tamanho e a forma dos botões são do motor
        elif alvo[0] == "campo":
            base = alvo[1]
            outra = self.classe_de(base)
            if outra:
                self.por(f"{outra.nome}::{alvo[2]} {sinal} {v};", linha)
            else:
                self.por(f'{self.x(base, 20)}["{alvo[2]}"] {sinal} {v};', linha)
        elif alvo[0] == "item":
            self.por(f"{self.x(alvo[1], 20)}[{self.chave(alvo[2])}] {sinal} {v};", linha)
        else:
            raise Erro(f"linha {linha}: não sei mudar {alvo[0]}")

    # --- arquivos
    def volta(self, funcao):
        v = funcao["volta"]
        return "void" if v == "void" or (v is None and not devolve(funcao["corpo"])) else TIPOS.get(v, "Var")

    def arquivos(self):
        c = self.c
        # O corpo primeiro: é ele que mostra que outras classes são usadas.
        membros = [("const", *k) for k in c.consts] + [("static", *k) for k in c.estaticas] + [("campo", *k) for k in c.campos]
        corpo = []
        inicio = []
        topo = []
        for l in sorted(c.comentarios):  # o que o original diz de si mesmo, antes da primeira linha vazia
            if l != len(topo) + 2:
                break
            topo.append("// " + c.comentarios.pop(l)[0])
        topo += [""] if topo else []
        for especie, nome, tipo, valor, linha in sorted(membros, key=lambda m: m[4]):
            if especie == "campo":
                continue
            self.linhas = []
            self.recuo = 0
            self.comentar_ate(linha)
            self.linhas.append(f"{self.tipo_do_membro(tipo, valor)} {c.nome}::{limpo(nome)};")
            corpo += self.linhas
            self.linhas = []
            self.recuo = 1
            if valor is not None:
                inicio.append(f"\t{limpo(nome)} = {self.valor_grande(valor, linha)};")
            elif (tipo or "").startswith(("Array", "Dictionary")):
                inicio.append(f"\t{limpo(nome)} = {'Var::lista({})' if tipo.startswith('Array') else 'Var::dicio({})'};")
        do_inicio = set(self.usadas)
        funcoes = []
        for f in c.funcoes:
            self.linhas, self.recuo = [], 0
            self.estatica = f["estatica"] or not c.instancia
            self.comentar_ate(f["linha"])
            nomes = {p[0] for p in f["parametros"]}
            self.locais = [nomes]
            cabeca = self.parametros(f["parametros"], False)
            self.por(f"{self.volta(f)} {c.nome}::{limpo(f['nome'])}({cabeca}) {{")
            self.recuo = 1
            for nome, _, padrao in f["parametros"]:
                if self.padrao_de_dentro(padrao, f["parametros"]):
                    self.por(f"if ({self.nome_local(nome)}.nulo()) {{")
                    self.linhas.append(f"\t\t{self.nome_local(nome)} = {self.x(padrao)};")
                    self.por("}")
            self.frases(f["corpo"])
            self.recuo = 0
            self.por("}")
            self.locais = [set()]
            funcoes += [""] + self.linhas
        for nome, (parametro, frases) in c.setters.items():
            self.linhas, self.recuo, self.estatica, self.no_setter = [], 0, False, nome
            self.locais = [{parametro}]
            self.por(f"void {c.nome}::por_{nome}(Int {self.nome_local(parametro)}) {{")
            self.recuo = 1
            self.frases(frases)
            self.recuo = 0
            self.por("}")
            self.no_setter = None
            self.locais = [set()]
            funcoes += [""] + self.linhas
        cpp = [AVISO % c.origem + f'#include "Jogo/{c.nome}.h"', ""]
        cpp += [f'#include "Jogo/{self.todas[u].nome}.h"' for u in sorted(self.usadas - {c.arquivo})]
        cpp += ["", "namespace doutor {", ""] + topo + corpo
        cpp += ["", "// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.",
            f"void {c.nome}::preparar() {{", "\tstatic bool pronto = false;", "\tif (pronto) {", "\t\treturn;", "\t}", "\tpronto = true;"]
        cpp += [f"\t{self.todas[u].nome}::preparar();" for u in sorted(do_inicio - {c.arquivo})]
        cpp += inicio + ["}"] + funcoes + [""] + self.tabelas() + ["", "}  // namespace doutor", ""]
        if not c.e_no and any("do_jogo(" in parte for parte in cpp):
            cpp.insert(1, '#include "Motor/Tela.h"')
        return self.cabecalho(), "\n".join(cpp)

    def tipo_do_membro(self, tipo, valor):
        if tipo == "infere":
            return "Var"
        return TIPOS.get(tipo, "Var")

    def valor_grande(self, no, linha):
        """Uma tabela vai com uma linha para cada item, como no original."""
        if no[0] == "dicionario" and len(no[1]) > 1 and len(self.x(no)) > 110:
            self.recuo += 1
            itens = ",\n".join("\t" * self.recuo + "{%s, %s}" % (self.chave(k), self.valor_grande(v, linha)) for k, v in no[1])
            self.recuo -= 1
            return "Var::dicio({\n" + itens + "\n" + "\t" * self.recuo + "})"
        if no[0] == "array" and len(no[1]) > 1 and len(self.x(no)) > 130:
            self.recuo += 1
            itens = ",\n".join("\t" * self.recuo + self.valor_grande(v, linha) for v in no[1])
            self.recuo -= 1
            return "Var::lista({\n" + itens + "\n" + "\t" * self.recuo + "})"
        return self.x(no)

    def cabecalho(self):
        c = self.c
        h = [AVISO % c.origem + "#pragma once", "", f'#include "Motor/{"Tela" if c.e_no else "Var"}.h"', "", "namespace doutor {", ""]
        h += [f"struct REGRAS_API {c.nome}" + (f" : {'No' if c.e_no else 'Objeto'} {{" if c.instancia else " {")]
        for nome, _ in c.sinais:
            h.append(f"\tSinal {nome};")
        for nome, tipo, valor, _ in c.consts + c.estaticas:
            h.append(f"\tstatic {self.tipo_do_membro(tipo, valor)} {limpo(nome)};")
        if c.instancia:
            self.estatica = False
            for nome, tipo, valor, _ in c.campos:
                texto = self.x(valor) if valor is not None else {"Array": "Var::lista({})", "PackedInt32Array": "Var::lista_de(0)", "Dictionary": "Var::dicio({})",
                    "PackedByteArray": "Var::bytes()"}.get((tipo or "").split("[")[0])
                cpp = TIPOS.get(tipo, "Var")
                h.append(f"\t{cpp} {limpo(nome)}" + (f" = {texto};" if texto else ";"))
            iniciar = next((f for f in c.funcoes if f["nome"] == "_init"), None)
            h += ["", f"\t{c.nome}({self.parametros(iniciar['parametros']) if iniciar else ''});",
                "\tVar le(const Var& nome) const override;", "\tvoid por(const Var& nome, const Var& valor) override;",
                "\tVar chama(const std::string& nome, const Args& a) override;", "\tbool tem(const std::string& nome) const override;",
                "\tbool tem_metodo(const std::string& nome) const override;"]
            h += [f"\tvoid por_{nome}(Int valor);" for nome in c.setters]
        h += ["", "\tstatic void preparar();"]
        for f in c.funcoes:
            estatica = "static " if f["estatica"] or not c.instancia else ""
            self.estatica = bool(estatica)
            h.append(f"\t{estatica}{self.volta(f)} {limpo(f['nome'])}({self.parametros(f['parametros'])});")
        for u in sorted(u for u in self.usadas if re.search(rf"\b{self.todas[u].nome}(::|>)", "\n".join(h))):
            h.insert(4, f'#include "Jogo/{self.todas[u].nome}.h"')
        return "\n".join(h + ["};", "", "}  // namespace doutor", ""])

    def entrada(self, f, quem):
        """A chamada de uma função com os valores que vieram em "a". Os que faltam ficam com o padrão dela."""
        n = len(f["parametros"])
        minimo = sum(1 for p in f["parametros"] if p[2] is None)
        chamadas = []
        for k in range(minimo, n + 1):
            args = ", ".join(f"a[{i}]" for i in range(k))
            texto = f"{quem}{limpo(f['nome'])}({args})"
            chamadas.append(f"({texto}, Var())" if self.volta(f) == "void" else f"Var({texto})")
        texto = chamadas[-1]
        for k in range(len(chamadas) - 2, -1, -1):
            texto = f"a.size() <= {minimo + k} ? {chamadas[k]} : {texto}"
        return texto

    def tabelas(self):
        """O que deixa chamar e ler pelo nome: p.chama("vivo", ...) e p.at("dia")."""
        c = self.c
        linhas = []
        estaticas = [f for f in c.funcoes if f["estatica"] or not c.instancia]
        linhas += [f"static const Classe::Registro registro_{c.nome}(\"{c.arquivo}\", {{"]
        linhas += [f'\t{{"{f["nome"]}", [](const Args& a) -> Var {{ return {self.entrada(f, c.nome + "::")}; }}}},' for f in estaticas]
        iniciar = next((f for f in c.funcoes if f["nome"] == "_init"), None)
        if c.instancia and not (iniciar and iniciar["parametros"]):
            linhas.append(f'\t{{"new", [](const Args&) -> Var {{ return novo<{c.nome}>(); }}}},')
        linhas += [f"}}, &{c.nome}::preparar);"]
        if not c.instancia:
            return linhas
        if iniciar:
            args = ", ".join(self.nome_local(p[0]) for p in iniciar["parametros"])
            linhas += ["", f"{c.nome}::{c.nome}({self.parametros(iniciar['parametros'], False)}) {{", "\tpreparar();", f"\t_init({args});", "}"]
        else:
            linhas += ["", f"{c.nome}::{c.nome}() {{", "\tpreparar();", "}"]
        linhas += ["", f"static const Campos<{c.nome}>& campos_{c.nome}() {{", f"\tstatic const Campos<{c.nome}> tabela = {{"]
        for nome, *_ in c.campos:
            if nome in c.setters:
                linhas.append(f'\t\t{{"{nome}", {{[](const {c.nome}& e) -> Var {{ return e.{nome}; }}, []({c.nome}& e, const Var& v) {{ e.por_{nome}(v); }}}}}},')
            else:
                linhas.append(f'\t\t{{"{nome}", campo<&{c.nome}::{limpo(nome)}>()}},')
        for nome, _ in c.sinais:
            linhas.append(f'\t\t{{"{nome}", {{[](const {c.nome}& e) -> Var {{ return const_cast<{c.nome}&>(e).{nome}.valor(); }}, nullptr}}}},')
        for nome, *_ in c.consts:
            linhas.append(f'\t\t{{"{nome}", {{[](const {c.nome}&) -> Var {{ return {c.nome}::{nome}; }}, nullptr}}}},')
        for nome, arquivo in c.apelidos.items():  # de fora: partida.Oficio.por(...)
            if arquivo in self.todas:
                linhas.append(f'\t\t{{"{nome}", {{[](const {c.nome}&) -> Var {{ return Classe::de("{arquivo}"); }}, nullptr}}}},')
        linhas += ["\t};", "\treturn tabela;", "}"]
        linhas += ["", f"static const Metodos<{c.nome}>& metodos_{c.nome}() {{", f"\tstatic const Metodos<{c.nome}> tabela = {{"]
        linhas += [f'\t\t{{"{f["nome"]}", []({c.nome}& e, const Args& a) -> Var {{ return {self.entrada(f, "e.")}; }}}},' for f in c.funcoes]
        linhas += ["\t};", "\treturn tabela;", "}", ""]
        # Nas telas, o que não é da própria classe é do nó: text, show(), get_node()...
        do_no = (lambda faz: f"if (!campos_{c.nome}().count(nome.s())) {{ {faz} }} ") if c.e_no else lambda faz: ""
        linhas += [f"Var {c.nome}::le(const Var& nome) const {{ {do_no('if (!tem_metodo(nome.s())) { return No::le(nome); }')}return ler_campo(campos_{c.nome}(), *this, nome); }}",
            f"void {c.nome}::por(const Var& nome, const Var& valor) {{ {do_no('return No::por(nome, valor);')}por_campo(campos_{c.nome}(), *this, nome, valor); }}",
            f"Var {c.nome}::chama(const std::string& nome, const Args& a) {{ " + (f"if (!tem_metodo(nome)) {{ return No::chama(nome, a); }} " if c.e_no else "")
                + f"return chamar_metodo(metodos_{c.nome}(), *this, nome, a); }}",
            f"bool {c.nome}::tem(const std::string& nome) const {{ return campos_{c.nome}().count(nome) > 0{' || No::tem(nome)' if c.e_no else ''}; }}",
            f"bool {c.nome}::tem_metodo(const std::string& nome) const {{ return metodos_{c.nome}().count(nome) > 0; }}"]
        return linhas


QUE_MEXEM = set("""randi randf randi_range randf_range randfn randomize append append_array erase clear merge assign resize push_front
pop_back pop_front remove_at insert sort sort_custom reverse shuffle pick_random get_or_add call emit store_var store_string get_var""".split())


def mexe(no):
    """Esta conta muda alguma coisa, ou gasta um número do dado?"""
    if not isinstance(no, (tuple, list)) or not no or no[0] == "lambda":
        return False
    if no[0] in ("chamada", "metodo") and no[1 if no[0] == "chamada" else 2] in QUE_MEXEM:
        return True
    return any(mexe(parte) for parte in no)


def achar_quem_mexe(todas):
    """Uma função mexe se muda o que não é dela, ou se chama outra que mexe. Repete até não achar mais nenhuma."""
    def muda_fora(no):
        if not isinstance(no, (tuple, list)):
            return False
        if no and no[0] == "muda":
            return True
        return any(muda_fora(parte) for parte in no)
    funcoes = [f for c in todas.values() for f in c.funcoes]
    QUE_MEXEM.update(f["nome"] for f in funcoes if muda_fora([n for n in f["corpo"]]))
    while novas := {f["nome"] for f in funcoes if f["nome"] not in QUE_MEXEM and mexe(f["corpo"])}:
        QUE_MEXEM.update(novas)


def devolve(corpo):
    """Há um "return valor" em algum lugar?"""
    for no in corpo:
        if no[0] == "return" and no[2] is not None:
            return True
        if no[0] == "if" and any(devolve(r[1]) for r in no[2]) or no[0] == "match" and any(devolve(c[1]) for c in no[3]):
            return True
        if no[0] == "for" and devolve(no[5]) or no[0] == "while" and devolve(no[3]):
            return True
    return False


def traduzir(arquivos):
    """Cada item é um arquivo, ou um arquivo e o nome que ele tem aqui."""
    todas = {}
    for caminho in arquivos:
        caminho, nome = caminho if isinstance(caminho, tuple) else (caminho, None)
        try:
            classe = Classe(caminho, nome)
            todas[classe.arquivo] = classe
        except Erro as erro:
            sys.exit(f"{caminho.name}: {erro}")
    achar_quem_mexe(todas)
    return todas


def escrever(classe, todas):
    try:
        return Escritor(classe, todas).arquivos()
    except Erro as erro:
        sys.exit(f"{classe.arquivo}: {erro}")


def traduzir_testes(pasta, arquivos, todas):
    pasta.mkdir(parents=True, exist_ok=True)
    chamadas = []
    for caminho in arquivos:
        classe = Classe(caminho)
        for funcao in classe.funcoes:
            # Nos testes, _init só chama os outros, e quem chama aqui é o main.
            if funcao["nome"] in ("_init", "_initialize", "_ready"):
                classe.funcoes.remove(funcao)
                classe.estatica.pop(funcao["nome"])
                break
        todas[classe.arquivo] = classe
        escritor = Escritor(classe, todas)
        escritor.tolerante = True
        h, cpp = escritor.arquivos()
        (pasta / f"{classe.nome}.h").write_text(h.replace("REGRAS_API ", ""), encoding="utf-8")
        (pasta / f"{classe.nome}.cpp").write_text(cpp.replace(f'"Jogo/{classe.nome}.h"', f'"{classe.nome}.h"'), encoding="utf-8")
        chamadas.append(classe)
        for linha, motivo in escritor.puladas:
            print(f"{caminho.name}:{linha}: pulada ({motivo})")
        print(f"{caminho.name}: {len(escritor.puladas)} frases puladas")
    main = ['#include <cstdio>', '#include <string>', '#include "Motor/Var.h"'] + [f'#include "{c.nome}.h"' for c in chamadas]
    main += ["", "int main(int n, char** v) {", "\tusing namespace doutor;", "\tPastas::do_jogo = n > 1 ? v[1] : \".\";",
        "\tPastas::do_jogador = n > 2 ? v[2] : \".\";", "\tcomecar_regras();", "\tint64_t falhas = 0;"]
    for c in chamadas:
        main += [f'\tif (n < 4 || std::string(v[3]) == "{c.nome}") {{', f"\t\t{c.nome} t;"]
        main += [f"\t\tt.{f['nome']}();" for f in c.funcoes if f["nome"].startswith("testar") and not f["parametros"]]
        main += ["\t\tfalhas += t.falhas.i();", "\t}"]
    main += ['\tstd::printf("Falhas: %lld, erros: %d\\n", static_cast<long long>(falhas), erros());', "\treturn falhas || erros() ? 1 : 0;", "}", ""]
    (pasta / "main.cpp").write_text("\n".join(main), encoding="utf-8")


def main():
    if "--recortes" in sys.argv:  # para o Godot rodar os arquivos de unreal/aldeia, que precisam das funções copiadas
        pasta = Path(sys.argv[sys.argv.index("--recortes") + 1])
        pasta.mkdir(parents=True, exist_ok=True)
        for caminho in ALDEIA.glob("*.gd"):
            (pasta / caminho.name).write_text(com_recortes(caminho.read_text(encoding="utf-8")), encoding="utf-8")
        return
    todas = traduzir(sorted(a for a in REGRAS.glob("*.gd") if a.stem not in FORA) + [REGRAS.parent / a for a in DE_OUTRAS_PASTAS]
        + [(REGRAS.parent / a, nome) for a, nome in TELAS.items()] + sorted(ALDEIA.glob("*.gd")))
    saidas = {}
    for classe in todas.values():
        h, cpp = escrever(classe, todas)
        saidas[SAIDA / "Public/Jogo" / f"{classe.nome}.h"] = h
        saidas[SAIDA / "Private/Jogo" / f"{classe.nome}.cpp"] = cpp
    if "--testes" in sys.argv:
        i = sys.argv.index("--testes")
        traduzir_testes(Path(sys.argv[i + 1]), [Path(a) for a in sys.argv[i + 2:]], todas)
        return
    velhos = [a for p in ("Public/Jogo", "Private/Jogo") for a in (SAIDA / p).glob("*.*") if a not in saidas]
    mudaram = [a for a, texto in saidas.items() if not a.exists() or a.read_text(encoding="utf-8") != texto]
    if "--confere" in sys.argv:
        for arquivo in mudaram + velhos:
            print("fora de dia:", arquivo.relative_to(RAIZ))
        sys.exit(1 if mudaram or velhos else 0)
    for arquivo in velhos:
        arquivo.unlink()
    for arquivo in mudaram:
        arquivo.parent.mkdir(parents=True, exist_ok=True)
        arquivo.write_text(saidas[arquivo], encoding="utf-8")
    print(f"{len(todas)} arquivos de regras, {len(mudaram)} arquivos escritos.")


if __name__ == "__main__":
    main()
