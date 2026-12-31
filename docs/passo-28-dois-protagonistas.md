# Passo 28: dois protagonistas, linha a linha

Antes, a história era sempre de Bento. Agora há dois irmãos, ele e ela. O jogador escolhe com quem começa, dá nome aos dois e troca de um para o outro quando quer.

## O que há de novo e onde achar

| O quê | Como é no jogo |
|---|---|
| Escolher | **Novo jogo** pergunta "Quem chega à vila?": homem ou mulher, e o nome de cada um |
| Trocar | **T** no teclado, **RB** no controle, ou o botão com o nome do irmão na tela do celular |
| Conversar | Chegue perto do irmão e aperte **E** |
| O que é dos dois | Moedas, fama, honra, habilidades, bolsa, casa, missões e história |
| O que é de cada um | Vida, fome, sede, doença, banho, roupa, cabelo e a arma na mão |
| Quem fica em casa | Come, dorme e sara enquanto você joga com o outro |
| Quando não dá para trocar | Em briga, conversa, visita, montaria, nado, prisão ou com alguém para levar |

Partida guardada antes desta versão abre com Bento, e Teresa passa a esperar perto de casa. Se quem está na sua mão morre, o jogo acaba como antes.

## 1. Um corpo, duas pessoas

A primeira ideia seria ter duas partidas inteiras, uma para cada irmão. Daria trabalho dobrado: cada moeda ganha teria de ser copiada de uma para a outra. O caminho escolhido é separar o que é do corpo e trocar só isso.

```gdscript
const DO_CORPO: Array[String] = ["vida", "fome", "sede", "folego", "embriaguez", "ressaca", "doente", "cama",
	"asseio", "de_pijama", "aparencia", "arma"]

static func trocar(partida: Object) -> void:
	var sai := corpo_de_agora(partida)
	var entra: Dictionary = partida.dupla.outro
	for campo in DO_CORPO:
		partida.set(campo, entra[campo])
	partida.dupla.outro = sai
	partida.dupla.agora = 1 - partida.dupla.agora
```

- `DO_CORPO` é uma lista de **nomes** de variáveis. O programa não guarda os valores ali, só diz quais são.
- `corpo_de_agora(partida)` copia os valores de quem estava jogando para um dicionário. Copiar **antes** é essencial: se a troca começasse sem cópia, o valor antigo seria perdido na primeira linha do laço.
- `partida.set("fome", 20)` faz o mesmo que `partida.fome = 20`, mas com o nome da variável dentro de um texto. É o que deixa um laço cuidar de doze variáveis.
- `partida.dupla.outro = sai` guarda o corpo que saiu.
- `1 - agora` alterna entre 0 e 1: `1 - 0 = 1` e `1 - 1 = 0`. Não precisa de `if`.

O resto do jogo não mudou. Quem lê `Partida.fome` continua lendo `Partida.fome`, sem saber que há duas fomes.

Em banco de dados, isso é separar uma tabela em duas: uma com o que pertence à família, outra com uma linha por pessoa. O nome é **normalização**. A pergunta que resolve é sempre a mesma: *este dado descreve quem?*

## 2. A mesma frase para os dois

O jogo tem milhares de frases, todas escritas para um homem chamado Bento. Escrever cada uma duas vezes traria um erro certo: alguém corrige uma versão e esquece a outra. Por isso existe um original, e a outra versão é **calculada**.

```
texto original  →  idioma  →  feminino  →  comandos  →  nome  →  tela
```

Isso é uma composição de funções. Se cada etapa é uma função, a tela recebe `nome(comandos(feminino(idioma(texto))))`. A ordem importa: a tabela do inglês procura pela frase original, então o idioma vem primeiro. O nome vem por último, porque as tabelas conhecem "Bento", e não o nome que você inventou.

O arquivo é `regras/tratamento.gd`:

```gdscript
func _get_message(original: StringName, _contexto: StringName) -> StringName:
	if not memoria.has(original):
		if memoria.size() >= LEMBRA:
			memoria.clear()
		var pronto := acertar(String(original))
		memoria[original] = &"" if pronto == String(original) else StringName(pronto)
	return memoria[original]
```

- O Godot chama `_get_message` toda vez que vai mostrar um texto.
- `memoria` guarda o que já foi calculado. A segunda vez custa só uma consulta ao dicionário. O nome disso é **memoização**.
- `LEMBRA` é 2.000. Sem limite, textos com números dentro ("faltam 13 moedas") encheriam a memória aos poucos.
- Devolver vazio quer dizer "não tenho nada a mudar", e o Godot mostra o original.

### Como nasce o feminino

`ferramentas/gerar_feminino.py` lê todos os textos e aplica regras de troca:

```python
texto = re.sub(rf"\b([Dd]outor)\b{OUTROS}", r"\1a", texto)
```

- `re.sub(procura, troca, texto)` acha um padrão e substitui.
- `\b` é a fronteira de uma palavra. Sem ele, "doutores" também seria pego.
- `([Dd]outor)` aceita as duas letras iniciais, e os parênteses guardam o que foi achado.
- `{OUTROS}` diz "desde que depois não venha Anselmo, Praxedes, Amâncio...". Esses são outros doutores, e continuam homens.
- `\1a` escreve o que foi guardado e acrescenta um `a`.

Regra nenhuma acerta tudo. "O senhor" dito **pelo** protagonista a outra pessoa não muda. As exceções foram lidas uma a uma e estão em `ferramentas/feminino.json`. O resultado são 1.919 frases em `idiomas/ela/falas.json`.

Dois tipos de erro convivem aqui. **Falso positivo** é trocar o que não devia. **Falso negativo** é deixar passar o que devia. Apertar a regra diminui um e aumenta o outro, e por isso sobra uma lista feita à mão.

### O irmão que se chama Bento

Quando você joga com Teresa, todo "Bento" vira "Teresa". Mas o irmão dela se chama Bento de verdade. A saída é escrever o nome dele com uma letra que não se vê no meio:

```gdscript
return nome.replace("Bento", "B" + MARCA + "ento")
```

`MARCA` é o caractere U+200B, um espaço de largura zero. Para os seus olhos é "Bento". Para a troca, são duas palavras diferentes. A última etapa apaga a marca.

## 3. As vozes

Cada gravação se chama `md5("quem|texto")`. O jogo faz a conta com a frase que vai dizer e acha o arquivo sem tabela nenhuma. Mudou uma letra, muda o nome do arquivo inteiro.

`Som.gravacao_de` procura nesta ordem:

1. a frase no feminino, na voz de Teresa quando é ela quem fala;
2. a mesma frase de sempre, se a primeira não existir.

É melhor ouvir "doutor" do que não ouvir nada.

**E o nome inventado?** Ninguém pode gravar todos os nomes do mundo. A legenda mostra o nome que você escreveu, e a voz diz a frase sem ele: "Eu me chamo Bento. Carregava a mala..." vira "Eu carregava a mala...". São as frases de `sem_nome`, em `textos/dupla.json`.

### Quanto isso pesa

A conta foi feita antes de gravar. As gravações antigas têm 185 MB para cerca de 563 mil letras:

```
185.000.000 / 563.000 ≈ 329 bytes por letra
```

As falas novas somam cerca de 295 mil letras. Multiplicando, `295.000 × 329 ≈ 97 MB`. É uma **estimativa por razão**: mede-se a taxa numa amostra e aplica-se ao resto. Serve aqui porque o tempo de fala cresce em linha reta com o número de letras.

O tamanho medido no fim foi de @@MB@@ MB, em @@N@@ gravações.

## 4. A câmera que sobe

```gdscript
func voar(braco: SpringArm3D, longe: float, altura: float, segundos: float, jeito: Tween.EaseType) -> void:
	var voo := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(jeito).set_parallel()
	voo.tween_property(braco, "spring_length", longe, segundos)
	voo.tween_property(braco, "rotation:x", altura, segundos)
	await voo.finished
```

- `braco` é a haste que segura a câmera atrás do personagem. `spring_length` é o comprimento dela, em metros.
- Um `Tween` leva um número de um valor a outro ao longo do tempo.
- `set_parallel()` faz as duas mudanças juntas: a haste cresce até 24 metros enquanto se inclina.
- `altura` é um ângulo em radianos. Uma volta inteira são `2π`. Olhar a prumo para baixo é `−π/2 ≈ −1,57`, e o jogo para em −1,35, uns 77 graus.
- `await` espera o voo acabar sem travar o jogo.

`TRANS_CUBIC` é a forma da curva. Com `t` indo de 0 a 1, a subida usa `t³`:

| `t` | Reta | `t³` |
|---:|---:|---:|
| 0,25 | 25% | 2% |
| 0,50 | 50% | 13% |
| 0,75 | 75% | 42% |
| 1,00 | 100% | 100% |

A câmera arranca devagar e dispara no fim. Na descida é o contrário, `1 − (1 − t)³`: chega rápido e pousa macio. Na subida a tela escurece, e é no escuro que os dois trocam de lugar, de corpo e de roupa.

## 5. Onde o irmão espera

```gdscript
for volta in 5:
	for i in maxi(1, volta * 6):
		var ponto := perto_de + Vector3(volta * 0.9, 0, 0).rotated(Vector3.UP, TAU * i / maxi(1, volta * 6))
```

- A primeira tentativa (`volta` 0) é o próprio ponto escolhido.
- Depois vêm círculos de raio 0,9, 1,8, 2,7 e 3,6 metros.
- `TAU` é `2π`, uma volta inteira. `TAU * i / n` divide a volta em `n` partes iguais.
- O círculo de número `volta` tem `volta * 6` pontos. O comprimento do círculo é `2π × raio`, então raio dobrado pede o dobro de pontos para manter a mesma distância entre eles: `2π × 0,9 / 6 ≈ 0,94` metro, em todos os círculos.

Em cada ponto, o jogo põe uma bola imaginária de 0,7 metro e pergunta à física se ela encosta em parede, gente ou bicho. O primeiro ponto livre serve.

## 6. O nome que o jogador escreve

Texto que vem de fora merece desconfiança. `limpar_nome` tira quebras de linha e os sinais `{ } |`, que os textos do jogo usam para marcar lacunas, e corta em 16 letras. Nome vazio volta a ser Bento ou Teresa.

O arquivo da partida também vem de fora. `Dupla.conferir` começa com uma dupla nova em folha e só aceita da partida guardada os campos do tipo certo. Arquivo antigo, ou com um pedaço estragado, não derruba o jogo.

## Onde está cada coisa

| Arquivo | O que faz |
|---|---|
| `regras/dupla.gd` | Só contas: nomes, corpos, troca, descanso e conferência |
| `regras/tratamento.gd` | Acerta a frase na hora de mostrar |
| `menu/quem.gd` | A tela da escolha |
| `vila/dupla.gd` | O irmão na rua, a conversa e o voo da câmera |
| `vila/figurino.gd` | O corpo dela, o vestido e os penteados |
| `textos/dupla.json` | As falas dos irmãos e as frases sem o nome |
| `ferramentas/gerar_feminino.py` | Escreve a tabela do feminino |

## Escreveu uma frase nova?

```
python ferramentas/gerar_feminino.py
python ferramentas/gerar_feminino.py --ver "um pedaço da frase"
python ferramentas/gerar_vozes.py
```

O primeiro atualiza o feminino, o segundo mostra como ficou, e o terceiro grava o que falta para os dois.

## O que ficou de fora

- Os dois não andam juntos: um joga e o outro espera onde foi deixado.
- Em inglês, "sir" vira "ma'am" e o nome muda. O resto do inglês não foi revisto frase a frase.
- Romances e finais são os mesmos para os dois.

## Conferir

```
godot --headless --fixed-fps 60 --path . -s testes/jogar_dupla.gd
```

## Para treinar

1. Se cada irmão tivesse a própria fama, o que mudaria em `DO_CORPO`? E o que ficaria estranho na história?
2. Em que ponto está a câmera na metade da descida? Use `1 − (1 − 0,5)³`.
3. Quantos pontos `lugar_livre` testa no pior caso? Some `1 + 6 + 12 + 18 + 24`.
4. Escreva em `dupla.json` uma frase nova para Teresa, grave a voz e ache o arquivo pelo `md5`.
