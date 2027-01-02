"""Passa para o feminino o que o jogo diz à protagonista, quando ela é mulher.

    python ferramentas/gerar_feminino.py             # escreve idiomas/ela/falas.json
    python ferramentas/gerar_feminino.py --conferir  # só diz se o arquivo está em dia
    python ferramentas/gerar_feminino.py --ver doutor  # mostra as frases que têm a palavra

Os textos do jogo continuam escritos no masculino, em textos/*.json. Este programa lê todos,
troca "o senhor" por "a senhora" e "doutor" por "doutora", e guarda só as frases que mudaram.
O jogo consulta essa tabela na hora de mostrar e de falar, como faz com o inglês.

Regra nenhuma acerta tudo. O que ela erra está em ferramentas/feminino.json:
  "igual"    pedaços de frases que não são sobre a protagonista e ficam como estão;
  "ajustes"  o que ainda falta trocar depois das regras;
  "a_mais"   palavras soltas e frases com lacuna, prontas.
Escreveu uma frase nova? Rode com --ver e leia como ela ficou.
"""
import json
import re
import sys
from pathlib import Path

from gerar_vozes import JOGO, de_noite, falas_do_jogo

TABELA = JOGO / "idiomas" / "ela" / "falas.json"
AJUDA = json.loads((Path(__file__).parent / "feminino.json").read_text("utf-8"))
SEM_NOME = json.loads((JOGO / "textos" / "dupla.json").read_text("utf-8"))["sem_nome"]

# Estes doutores são outras pessoas.
OUTROS = r"(?! (?:Anselmo|Praxedes|Amâncio|Valadão|Vidal|Wucherer|Chernoviz|Girard|Allbutt|Robert))"
# Em "texto" quase sempre está a resposta do jogador, que diz "o senhor" para os outros.
# Nestes arquivos é o contrário: quem lê é a protagonista.
TEXTO_E_PARA_ELA = {"asseio", "borboleta", "guarda_roupa", "jornada", "politica", "ritos", "sertao", "vila"}
NAO_SE_LE = {"_leia", "quem", "voz", "veste", "id"}
ANTES = {"o": "a", "ao": "à", "do": "da", "no": "na", "pelo": "pela", "um": "uma", "este": "esta", "esse": "essa",
         "aquele": "aquela", "deste": "desta", "desse": "dessa", "daquele": "daquela", "outro": "outra", "novo": "nova",
         "falso": "falsa", "bom": "boa", "nosso": "nossa", "meu": "minha", "seu": "dona", "pro": "pra", "num": "numa",
         "dum": "duma", "próprio": "própria", "único": "única", "primeiro": "primeira", "mesmo": "mesma", "todo": "toda",
         "nenhum": "nenhuma", "algum": "alguma"}
# "o senhor está cansado": a palavra que descreve quem ouve também muda.
DEPOIS = {palavra: palavra[:-1] + "a" for palavra in (
    "mesmo sozinho cansado novo calado certo bonito morto preso quieto sério vivo magro molhado parado sentado perdido "
    "vestido educado acordado bêbado convidado encantado curioso obrigado primeiro único teimoso honesto mentiroso esperto "
    "amarelo corajoso procurado atrasado ocupado formado famoso sabido limpo sujo doido engraçado falso").split()} | {"bom": "boa"}


def como(antiga, nova):
    """A maiúscula fica onde estava."""
    return nova[0].upper() + nova[1:] if antiga[0].isupper() else nova


def pelas_regras(texto):
    palavras = "|".join(sorted(ANTES, key=len, reverse=True))
    texto = re.sub(rf"\b((?:(?:{palavras}) )+)(?=doutor\b{OUTROS}|senhor\b)",
                   lambda m: " ".join(como(p, ANTES[p.lower()]) for p in m[1].split()) + " ", texto, flags=re.I)
    texto = re.sub(rf"\b([Dd]outor)\b{OUTROS}", r"\1a", texto)
    texto = re.sub(r"\bsenhor\b", "senhora", texto)
    texto = re.sub(r"\b([Mm])eu fi\b", r"\1inha fia", texto)
    texto = re.sub(r"\b([Mm])eu filho\b(?=[,.!?]|$)", r"\1inha filha", texto)
    adjetivos = "|".join(DEPOIS)
    verbo = r"(?: (?:é|está|era|parece|ficou|anda|foi|estava|veio|vai|fica|chegou|volta))?"
    miudas = r"(?: (?:também|já|ainda|não|nunca|só|me|se))*"
    texto = re.sub(rf"(a senhora{miudas}{verbo}(?: (?:o|um|tão|muito|mais|bem|ficar))?) ({adjetivos})\b",
                   lambda m: re.sub(r" (o|um)$", lambda k: {"o": " a", "um": " uma"}[k[1]], m[1]) + " " + DEPOIS[m[2]], texto, flags=re.I)
    return re.sub(rf"(doutora) ({adjetivos})\b", lambda m: m[1] + " " + DEPOIS[m[2]], texto)


usados = set()


def ajustar(texto):
    for errado, certo in AJUDA["ajustes"].items():
        if errado in texto:
            usados.add(errado)
            texto = texto.replace(errado, certo)
    return texto


def feminino(texto):
    for trecho in AJUDA["igual"]:
        if trecho in texto:
            usados.add(trecho)
            return texto
    return ajustar(pelas_regras(texto))


def escritos():
    """Cada texto que aparece na tela, e se é uma resposta do jogador."""
    def abrir(no, chave, arquivo):
        if isinstance(no, str):
            if chave not in NAO_SE_LE and " " in no.strip():
                yield no, chave == "texto" and arquivo not in TEXTO_E_PARA_ELA
        elif isinstance(no, list):
            for item in no:
                yield from abrir(item, chave, arquivo)
        elif isinstance(no, dict):
            for nome, item in no.items():
                yield from abrir(item, nome, arquivo)
    for caminho in sorted((JOGO / "textos").glob("*.json")):
        if caminho.stem == "dupla":  # ali cada um já fala do seu jeito
            continue
        yield from abrir(json.loads(caminho.read_text("utf-8")), "", caminho.stem)


def tabela():
    frases = {}

    def por(texto, resposta=False):
        nova = ajustar(texto) if resposta else feminino(texto)
        if nova != texto:
            frases[texto] = nova

    for texto, resposta in escritos():
        por(texto, resposta)
        if not resposta:
            por(de_noite(texto))
    # O que se fala às vezes é a soma de dois textos, ou um texto com o nome de alguém no meio.
    for _quem, texto in falas_do_jogo():
        por(texto)
    for texto in SEM_NOME.values():
        por(texto)
    return dict(sorted({**frases, **AJUDA["a_mais"]}.items()))


def main():
    frases = tabela()
    if "--ver" in sys.argv:
        for antes, depois in frases.items():
            if sys.argv[-1] in antes:
                print(antes, "\n   ", depois)
        return
    sobrando = {*AJUDA["igual"], *AJUDA["ajustes"]} - usados
    if sobrando:
        sys.exit("Estes trechos de feminino.json não existem mais em texto nenhum:\n  " + "\n  ".join(sorted(sobrando)))
    pronto = json.dumps(frases, ensure_ascii=False, indent=0) + "\n"
    if "--conferir" in sys.argv:
        if not TABELA.exists() or TABELA.read_text("utf-8") != pronto:
            sys.exit("idiomas/ela/falas.json está atrasado. Rode: python ferramentas/gerar_feminino.py")
        print(len(frases), "frases, tudo em dia.")
        return
    TABELA.parent.mkdir(parents=True, exist_ok=True)
    TABELA.write_text(pronto, "utf-8")
    print(len(frases), "frases no feminino.")


if __name__ == "__main__":
    main()
