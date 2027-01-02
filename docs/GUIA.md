# Guia de O Doutor

Os detalhes que não cabem no [README](../README.md): controles, matemática, dados, código e testes.

## Controles

| Ação | Teclado e mouse | Controle (nomes do Xbox) | Toque |
|---|---|---|---|
| Andar | W A S D ou setas | Alavanca esquerda | Arrastar na metade esquerda |
| Correr | Shift | LB | Arrastar até a borda do círculo |
| Girar a câmera | Mouse, ou Q e R | Alavanca direita | Arrastar na metade direita |
| Falar e usar | E | A | Botão grande com o nome da ação |
| Bater ou lançar | F | X | Botão **Soco** ou **Lançar** |
| Defender | C | LT | Botão na tela, durante a briga |
| Esquivar | Espaço | B | Botão na tela, durante a briga |
| Trocar de protagonista | T | RB | Botão com o nome do irmão |
| Soltar ou pegar a maleta | G | Apertar a alavanca direita | Botão **Maleta** |
| Tirar ou pôr o chapéu | H | Segurar a alavanca direita | Botão **Chapéu** |
| Dormir | N | Direcional para baixo | Botão **Dormir** |
| Mapa | Tab | View | Tocar no mapa pequeno |
| Menu | M | Menu | Botão de três riscos |

## No celular

![A mesma vila no formato do celular, com o direcional e o botão de ação na tela](imagens/celular.jpg)

O projeto é um só. Mudam os comandos, que viram botões na tela, e alguns ajustes de desenho para o jogo pesar menos. Os detalhes estão em [O jogo no celular](celular.md) e em [O jogo liso no celular](desempenho.md).

## A matemática por trás

O jogo usa contas de verdade com números de mentira. Três exemplos:

### A consulta é o teorema de Bayes

Antes de qualquer pergunta, a maleita (nome antigo da malária) tem 25% de chance e o resfriado forte tem 35%. O paciente diz que tem calafrio. No jogo, 90% de quem tem maleita sente calafrio, contra 20% de quem está resfriado.

Para cada doença, multiplique a chance de antes pela chance do sinal:

| Doença | Antes | Calafrio, se tiver a doença | Antes × sinal | Depois |
|---|---:|---:|---:|---:|
| Maleita | 0,25 | 0,90 | 0,2250 | **61%** |
| Resfriado forte | 0,35 | 0,20 | 0,0700 | 19% |
| Pneumonia | 0,12 | 0,35 | 0,0420 | 11% |
| Disenteria | 0,18 | 0,15 | 0,0270 | 7% |
| Escorbuto | 0,10 | 0,05 | 0,0050 | 1% |
| **Soma** | 1,00 | | **0,3690** | |

A coluna "Depois" é cada produto dividido pela soma: 0,2250 ÷ 0,3690 ≈ 0,61. A divisão faz as chances voltarem a somar 100%, a menos do arredondamento. São os números que aparecem na foto da consulta. O código está em `regras/doencas.gd`, na função `chances`.

### A fuga do incêndio é uma curva exponencial

Quanto tempo alguém leva para perceber o fogo e sair? O jogo sorteia um número `u` entre 0 e 1 e calcula `tempo = -média × ln(1 - u)`. De dia, a média é de 12 segundos. A chance de alguém ainda estar lá dentro depois de 20 segundos é `e^(-20/12)`, perto de 19%. A explicação completa está no [passo 26](passo-26-o-incendio-com-gente-dentro.md).

### Uma voz nova é uma média ponderada

No programa que gera as falas, cada voz é uma lista de 256 números. Misturar 60% de uma com 40% de outra, posição por posição, cria uma pessoa que não existia. A conta está em [As vozes](passo-10-as-vozes.md).

## Os dados: da consulta à tabela

Quando o jogo roda de dentro do repositório, a decisão de cada atendimento vira uma linha em `dados/bronze/consultas.jsonl`. Um projeto [dbt](https://www.getdbt.com) com [DuckDB](https://duckdb.org) transforma essas linhas em três camadas:

```mermaid
flowchart LR
    A[Consulta no jogo] -->|uma linha JSON| B[(Bronze<br>o dado como chegou)]
    B -->|tira repetidos<br>e ajusta os tipos| C[(Silver<br>uma linha por consulta)]
    C -->|soma por ação| D[(Gold<br>resumo das escolhas)]
```

| Camada | Modelo | O que faz |
|---|---|---|
| Bronze | `bronze_consultas` | Lê o arquivo sem mudar nada |
| Silver | `silver_consultas` | Remove linhas repetidas, converte os tipos e descarta evento sem identificador |
| Gold | `gold_resumo_acoes` | Conta as consultas e soma o dinheiro e a honra de cada ação |

Três testes conferem a camada silver: o identificador não se repete, não é vazio, e a ação é uma das quatro que o jogo grava: tratar, admitir, vender o tônico ou responder a um pedido.

Para rodar, na raiz do repositório (no Windows, troque a segunda linha por `.venv\Scripts\activate`):

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cd transformacao
dbt build
dbt show --select gold_resumo_acoes
```

O `dbt build` deve terminar com `PASS=6`: três modelos e três testes. No `.apk`, sem o repositório por perto, as decisões ficam só no aparelho do jogador.

O mesmo `dbt build` roda em todo pull request. As regras da `main` ficam em Terraform, na pasta `infra/`: [veja linha a linha](terraform.md).

## Como o código é organizado

```
dados/          as decisões das consultas, em JSONL
docs/           um texto linha a linha para cada parte do jogo
ferramentas/    programas em Python que geram vozes, músicas, sons e gravuras
infra/          as configurações do repositório, em Terraform
jogo/           o projeto do Godot
transformacao/  o projeto dbt
```

Dentro do projeto do Godot:

| Pasta | O que guarda |
|---|---|
| `regras/` | As contas e as consequências. Não sabe que existe uma tela, e por isso é fácil de testar. |
| `vila/` | O mundo em 3D: moradores, bichos, casas, céu e festas |
| `telas/` | A consulta e os jogos de mesa |
| `textos/` | As falas, em JSON. Dá para mudar a história sem mexer no código. |
| `idiomas/` | A tradução para o inglês, ainda parcial |
| `menu/`, `abertura/`, `varal/` | Os menus, a cena de abertura e o painel de folhetos no alto da tela |
| `toque/`, `controle/` | Os comandos do celular e do controle de videogame |
| `rede/` | O modo de jogar junto |
| `servidor/`, na raiz | O servidor que liga quem joga pela internet |
| `registro/` | A gravação de cada decisão |
| `som/` | As falas gravadas, as músicas e os efeitos |
| `testes/` | Os testes que jogam sozinhos |

Em números, na versão 0.24: cerca de 45 mil linhas de GDScript no jogo, 16 mil nos testes e 12,5 mil falas gravadas.

As músicas, os efeitos e as gravuras saem de contas feitas pelos programas em `ferramentas/`. As falas são sintéticas.

## Testes

Os testes rodam sem abrir janela, na pasta do `project.godot`. Troque `godot` pelo caminho do seu executável, se ele não estiver no PATH.

```bash
# As regras: contas, consequências e textos
godot --headless --path . --script res://testes/testar.gd

# Uma partida de verdade: anda, atende, compra e conversa
godot --headless --path . --fixed-fps 60 --script res://testes/jogar.gd
```

O teste passou quando a saída diz `Falhas: 0` e não mostra nenhum `SCRIPT ERROR`. O `--fixed-fps 60` faz cada quadro valer o mesmo tempo, para o resultado não depender da velocidade do computador. Cada parte do jogo tem o seu arquivo em `testes/`, como `jogar_capoeira.gd` e `jogar_incendio.gd`.

Para rodar todos de uma vez, use `ferramentas/rodar_testes.sh`. O GitHub faz o mesmo em cada pull request que mexe no jogo. O que fazer para um erro não voltar está em [Testes contra erros repetidos](testes-contra-erros-repetidos.md).

## Documentação linha a linha

A pasta [`docs/`](.) explica o código para quem está aprendendo, com a matemática feita do zero. Boas portas de entrada:

| Se você quer entender... | Leia |
|---|---|
| A consulta e o teorema de Bayes | [Passo 1: a primeira consulta](passo-1-consulta.md) |
| O mundo em 3D | [Passo 2: andar pela vila](passo-2-vila.md) |
| A história e os finais (conta partes do enredo) | [Passo 9: a história](passo-9-a-historia.md) |
| As vozes | [Passo 10: as vozes](passo-10-as-vozes.md) |
| As músicas feitas por cálculo | [Passo 13: a trilha](passo-13-a-trilha.md) |
| Como uma escolha volta dias depois | [Passo 22: o efeito borboleta](passo-22-o-efeito-borboleta.md) |
| A rede entre aparelhos | [Passo 23: jogar junto](passo-23-jogar-junto.md) |
| A vila em comum e o jogo pela internet | [Passo 29: a mesma vila](passo-29-a-mesma-vila.md) |
| Trocar, interceder e decidir a história em grupo | [Passo 30: cada um com a sua vida](passo-30-cada-um-com-a-sua-vida.md) |
| Dois jogadores num computador e o doutor só de jogar junto | [Passo 31: dois no mesmo computador](passo-31-dois-no-mesmo-computador.md) |
| A caça, o couro e a selaria | [Passo 30: peles, escamas e o banco de couro](passo-30-peles-e-escamas.md) |
| Como cada pessoa e cada bicho luta, resiste e deixa coisas | [Passo 32: cada um com a sua dificuldade](passo-32-cada-um-com-a-sua-dificuldade.md) |
| As eleições | [Eleições, coronéis e o complô](passo-25-eleicoes-e-coroneis.md) |
| Crimes, acusações e suborno | [Passo 27: crimes e suborno](passo-27-crimes-e-suborno.md) |
| O relógio, as letras e o que fazer agora | [Passo 27: o relógio e as letras](passo-27-o-relogio-e-as-letras.md) |
| Virar cangaceiro, coronel ou santo, namorar e casar | [Passo 27: os caminhos de vida](passo-27-os-caminhos-de-vida.md) |
| Brigas, bichos do mato e coisas que quebram | [Passo 28: brigar com todos](passo-28-brigar-com-todos-feras-e-coisas-que-quebram.md) |
| Bento e Teresa, e como trocar entre eles | [Passo 28: dois protagonistas](passo-28-dois-protagonistas.md) |
| O desempenho no celular | [O jogo liso no celular](desempenho.md) |
| O jogo no navegador e no Xbox | [O jogo no navegador](navegador.md) |

## Como foi feito

As ideias, as decisões e os testes no celular são de [Marton](https://github.com/Martonidaz). O código, os textos e os sons foram produzidos com o [Claude Code](https://claude.com/claude-code), uma ferramenta de programação com inteligência artificial, a partir dos pedidos dele. O histórico de commits e de pull requests mostra cada etapa.
