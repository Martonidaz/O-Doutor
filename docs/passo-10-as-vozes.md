# Passo 10: as vozes, linha a linha

O narrador, cada personagem da história, cada paciente e cada parente têm voz própria. Antes, o jogo pedia ao aparelho que lesse o texto, e no celular quem lia era a voz do Google.

Agora as falas já vêm gravadas dentro do jogo. Funcionam sem internet e soam iguais no computador e no celular.

## Quem fala

As vozes saem do [Kokoro](https://github.com/hexgrad/kokoro), um programa de código aberto que transforma texto em fala, com licença Apache 2.0. Ele roda no computador de quem faz o jogo. O jogador recebe só os arquivos `.ogg`.

- **Narrador:** é Bento mais velho, contando a própria história. Fala devagar e mais grave. Lê a abertura, os finais, o que está entre parênteses nas cenas e o que está fora das aspas nas conversas.
- **Na consulta:** o narrador conta a chegada, o parente pergunta, e cada paciente responde às suas perguntas com a própria voz. O que o exame mostra é o narrador quem conta.
- **Na rua:** os moradores cumprimentam com a própria voz, e quem passa usa uma entre seis. O som vem de onde a pessoa está. O texto fica na tela só enquanto ela fala.
- **No sertão:** as plantas não falam, então o narrador conta. Mestre Quirino, Tia Bernarda e Seu Anselmo têm cada um a sua voz. O que acontece depois da sua escolha é do narrador, e o que está entre aspas volta para a pessoa.
- **Nas casas:** cada pessoa fala com a sua voz na porta, no café e nos favores. O que pode acontecer em qualquer casa é o narrador quem conta.
- **Bento em cena:** tem outra voz, mais nova e mais animada: 60% da voz antiga dele e 40% de outra mais alegre, com `tom` 1,12 e `ritmo` 1,06.
  Em 24 falas medidas, ela vibra perto de 160 vezes por segundo. A antiga vibrava 139, muito perto das 126 do narrador.
  O ouvido compara por divisão, não por subtração. Cada semitom (uma tecla do piano) multiplica por 2^(1/12) ≈ 1,0595,
  então a distância é 12 × log₂(160 ÷ 126) ≈ **4,1 semitons**. Antes era 12 × log₂(139 ÷ 126) ≈ 1,7.
- **Sotaque:** quem é do sertão diz "leite quente" com o t de "tatu". Clara, Anselmo e o tenente, que vêm da capital, dizem "leitchi quentchi".
- **Mesma pessoa, outra idade:** Ismael e Das Dores têm voz de criança e voz de adulto.

## A matemática, do zero

### Misturar duas vozes é tirar uma média

Para o Kokoro, uma voz é uma lista de números, um **vetor**. Suponha listas de só três números:

- Voz A: (2, 8, 4)
- Voz B: (6, 0, 4)

Para uma mistura com 60% de A e 40% de B, faça a conta posição por posição:

- 0,6 × 2 + 0,4 × 6 = 3,6
- 0,6 × 8 + 0,4 × 0 = 4,8
- 0,6 × 4 + 0,4 × 4 = 4,0

A voz nova é (3,6; 4,8; 4,0). Ela não existia em lugar nenhum. O nome disso é **média ponderada**, e os pesos somam 1. A lista de verdade tem 256 números, mas a conta é a mesma.

### Como saber se duas vozes são diferentes

Outro programa ouve um áudio e devolve um vetor que descreve quem fala. Para comparar dois, mede-se o ângulo entre eles. É a **semelhança de cosseno**:

> semelhança = (a₁ × b₁ + a₂ × b₂ + ...) ÷ (tamanho de a × tamanho de b)

Com a = (3, 4) e b = (4, 3): em cima, 3 × 4 + 4 × 3 = 24. O tamanho vem de Pitágoras: √(9 + 16) = 5 para os dois. Então 24 ÷ 25 = 0,96. São quase iguais. Quando o resultado é 0, os vetores formam um ângulo reto e nada têm em comum.

Medi as 80 vozes gravadas:

| Comparação | Semelhança |
|---|---:|
| Duas falas da mesma pessoa (mediana) | 0,90 |
| As duas pessoas mais parecidas do jogo, entre 3.160 pares | 0,60 |
| Duas pessoas quaisquer (mediana) | 0,12 |

De onde vem 3.160? Cada uma das 80 vozes pode ser comparada com outras 79: 80 × 79 = 6.320. Mas "Juca com Zefa" e "Zefa com Juca" são a mesma comparação, então divide-se por 2.

As vozes foram escolhidas uma por vez. A cada passo entrava, entre 296 misturas, a que tinha a **menor semelhança com a mais parecida** das já escolhidas. É como sentar num ônibus o mais longe possível de quem está mais perto.

### Mais grave e mais lento andam juntos

Som é vibração. Tocar a gravação em 0,88 da velocidade faz cada vibração demorar mais, e a voz fica mais grave: 142 vibrações por segundo viram 142 × 0,88 ≈ 125. Mas a fala também demora mais: 10 segundos viram 10 ÷ 0,88 ≈ 11,4.

O narrador deve falar em 0,85 do ritmo normal. Como a esticada já deixa a fala em 0,88, o gerador pede ao Kokoro 0,85 ÷ 0,88 ≈ 0,97. Depois da esticada, 0,97 × 0,88 volta a 0,85.

## `ferramentas/vozes.json`

| Campo | O que é |
|---|---|
| `mistura` | Quais vozes do Kokoro entram, e quanto de cada. |
| `tom` | Menor que 1 é mais grave. Maior é mais agudo. |
| `ritmo` | Menor que 1 é mais devagar. |
| `sotaque` | O nome de uma lista em `sotaques`: `capital`, `minas`, `bahia`, `italia`, `marrocos`, `gales`, `gaucho` ou `portugal`. Sem este campo, a pessoa é do sertão. |
| `sotaques` | Para cada sotaque, que símbolo de som troca por qual, na ordem. O da `capital` é vazio: mantém o "tchi" e o "dji". |
| `mesma_voz` | Nomes diferentes da mesma pessoa. "Um tropeiro" é Damião antes de dizer o nome. |
| `pronuncia` | Palavras que o programa lê errado, escritas do jeito que se fala. |

## `ferramentas/gerar_vozes.py`

| Código | O que faz |
|---|---|
| `hashlib.md5(f"{quem}\|{texto}".encode())` | Transforma quem fala e o texto num código de 32 letras e números, sempre o mesmo para a mesma entrada. É o nome do arquivo. |
| `def em_cena(texto, voz)` | Corta o texto nos parênteses. O que está dentro vai para o narrador. |
| `def contado(texto, voz)` | Corta nas aspas. O que está dentro vai para a pessoa. |
| `falas_do_jogo()` | Lê todos os textos do jogo e monta a lista do que alguém pode dizer. |
| `re.sub(de, para, sons)` | O texto vira símbolos de som antes de virar voz. Trocar o símbolo troca o sotaque. |
| `sum(... * peso ...)` | A média ponderada das vozes. |
| `resample_poly(som, ...)` | Estica ou encolhe a gravação, como na conta de cima. |
| `np.sqrt(np.mean(som[alto] ** 2))` | O volume médio: eleva ao quadrado, tira a média e a raiz. Dividir por ele deixa todos com o mesmo volume. |
| `np.tanh(som)` | Curva que nunca passa de 1. Amacia os picos em vez de cortar, porque corte vira estalo. |
| `Pool(cpu_count(), acordar)` | Um trabalhador por núcleo do processador, cada um gravando uma fala. |

## `som/som.gd`

| Código | O que faz |
|---|---|
| `func falar(quem, texto) -> float` | Toca a fala e devolve quantos segundos ela dura. |
| `(quem + "\|" + texto).md5_text()` | A mesma conta do gerador. Por isso o jogo acha o arquivo sem tabela nenhuma. |
| `ResourceLoader.exists(arquivo)` | Confere se a gravação existe antes de abrir. |
| `falar_em_fila(quem, textos)` | Vários textos seguidos, como os do final. |
| `falar_na_rua(lugar, quem, texto)` | Usa `AudioStreamPlayer3D`, que enfraquece com a distância. Fala uma pessoa por vez. |
| `boca.finished.connect(falar_o_proximo)` | Quando uma gravação acaba, começa a próxima da fila. |
| `balbuciar(quem, texto)` | Fala sem gravação: sílabas sem sentido. |
| `quem.hash() % 70` | Um número entre 0 e 69 que depende só do nome. Dá a cada pessoa um tom fixo de balbucio. |

## O nome que entra no meio da frase

Nas casas há frases como "{nome} aprende depressa." A vila tem 50 moradores. São 31 frases assim, e gravar cada uma com cada nome daria:

`31 frases × 50 nomes = 1.550 gravações`

O jogo corta a frase no nome e grava cada parte uma vez só. A conta deixa de ser uma multiplicação e vira uma soma:

`50 nomes + 45 pedaços = 95 gravações`

| Código em `Som.pedacos` | O que faz |
|---|---|
| `texto.replace("{nome}", "\|" + nome + "\|")` | Troca a marca pelo nome, com uma barra de cada lado. |
| `.split("\|")` | Corta nas barras. "{nome} aprende depressa." vira três partes: nada, "Filó" e " aprende depressa." |
| `parte.strip_edges().lstrip("., ")` | Tira os espaços das pontas e a pontuação do começo. |
| `if parte != "":` | Joga fora a parte vazia. |

Depois `falar_em_fila` toca uma parte atrás da outra. O preço é uma pequena quebra no ritmo em volta do nome.

## Quando você mudar uma fala

O nome do arquivo depende do texto. Se o texto muda, o jogo não acha a gravação e toca sílabas até você gravar de novo, na raiz do repositório:

```
pip install kokoro-onnx==0.6.1
python ferramentas/gerar_vozes.py
```

Ele grava só o que falta e apaga o que sobrou. Precisa do ffmpeg e, na primeira vez, baixa 350 MB. Para ver o que falta sem gravar, use `--conferir`. Para mudar a voz de alguém, edite `vozes.json` e use `--refazer "Seu Juca"`.

### Quando você criar um arquivo de textos novo

O gerador só grava o que `falas_do_jogo()` lê. Um arquivo novo em `textos/` precisa de um trecho lá. O de `sertao.json` é assim:

| Código | O que faz |
|---|---|
| `for achado in ler("sertao")["achados"].values():` | Abre o arquivo e passa por cada planta e cada pessoa. |
| `quem = achado["nome"] if "veste" in achado else "Narrador"` | Só gente tem roupa. Se há `veste`, fala a pessoa. Se não há, é planta, e fala o narrador. |
| `por(quem, texto, contado)` | Põe a fala na lista, cortada nas aspas. |
| `voz = voz_de(...)` | Escolhe quem diz o trecho entre aspas do fim. Na trombeta é Dona Zefa. |
| `todas["Narrador", resposta["fim"]] = contado(resposta["fim"], voz)` | O arquivo leva o nome do narrador, porque é ele que o jogo chama. Dentro, as aspas têm a voz da pessoa. |

O `quem` precisa ser igual ao que o jogo passa para `Som.falar`. Uma letra diferente muda o nome do arquivo, e o jogo não acha a gravação. O teste `jogar_sertao.gd` confere isso.

## Para experimentar

1. No papel: misture as vozes A e B meio a meio. Que lista dá?
2. Calcule a semelhança entre (1, 0) e (0, 1). E entre (2, 2) e (5, 5)?
3. Mude o `tom` do Capitão Sereno para 0,9 e grave de novo. Antes, responda com a conta de cima: a fala vai durar mais?
