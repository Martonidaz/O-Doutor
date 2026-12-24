# Passo 15: entrar na casa dos moradores, linha a linha

Cinquenta casas agora têm dono, e toda porta chama alguém. Quem abre, como abre e o que acontece lá dentro depende da pessoa, da hora, da intimidade, da fama e da honra.

## O que dá para fazer

| Onde | O quê |
|---|---|
| Na porta | Chamar, perguntar pela saúde, pedir para entrar, deixar recado, entrar sem licença ou forçar a porta |
| Lá dentro, como convidado | Tomar café, conversar, oferecer ajuda |
| Lá dentro, sem convite | Dar de cara com uma cena que não era para você ver |
| Numa casa vazia | Mexer no que é dos outros e, com azar, ser visto pelo dono |
| Se der errado | Brigar, pedir calma ou sair correndo. Quem não briga usa a vassoura. |

São 29 moradores com falas próprias, 21 vizinhos, 21 cenas e 15 favores. Uma cena vivida não se repete. Cada favor também só acontece uma vez.

**Os favores são neutros de propósito.** O pedido é sempre só uma tarefa: levar uma faca, uma carta, um doce. O jogo não diz se é bom ou ruim. Quem decide a finalidade é você, na hora de entregar, e a honra muda pela escolha, não pelo objeto.

Se você está com um favor, o minimapa mostra aonde levar.

## A matemática, do zero

### 1. A soma da porta

Quando você chama, o jogo soma seis coisas e chama o total de **acolhida**:

```
acolhida = intimidade + jeito + (fama − 50) ÷ 2,5 + honra ÷ 10 + hora − bebida
```

| Parte | De quanto a quanto | O que é |
|---|---|---|
| intimidade | −100 a 100 | O que aquela pessoa já viveu com você |
| jeito | um número fixo | Belmira tem 36: abre para quase todos |
| (fama − 50) ÷ 2,5 | −20 a 20 | O que se ouve falar |
| honra ÷ 10 | −10 a 10 | A sua retidão, vista de longe |
| hora | 0, −10 ou −45 | De dia, de noite e de madrugada |
| bebida | 0 ou 20 | Só depois de beber bastante |

O total cai em uma de três faixas:

| Acolhida | O que acontece |
|---|---|
| 30 ou mais | Convida para entrar |
| de 0 a 29 | Conversa na porta. Dá para pedir para entrar. |
| menos de 0 | Recebe mal. Só entra quem força. |

**Um exemplo.** Intimidade 20, jeito 10, fama 70, honra 30, à tarde:

```
20 + 10 + (70 − 50) ÷ 2,5 + 30 ÷ 10 + 0
20 + 10 +      8          +    3    + 0  =  41      convida
```

A mesma visita de madrugada: `41 − 45 = −4`. A pessoa que convidaria agora recebe mal. Nada mudou entre vocês, só o relógio.

### 2. Por que dividir a fama por 2,5

A fama vai de 0 a 100. Eu queria que ela contasse, mas menos que a intimidade.

- `fama − 50` põe o zero no meio: a fama comum não ajuda nem atrapalha. Isso se chama **centralizar**.
- Dividir por 2,5 encolhe a faixa: de "−50 a 50" para "−20 a 20". Isso se chama **mudar a escala**.

Assim cada parte da soma tem um **peso**. Você vai ver a mesma ideia num modelo de crédito: cada informação do cliente é centralizada, multiplicada por um peso e somada. O total passa por um corte, e o corte decide. É uma **regra de pontuação**, a parte de dentro de uma regressão logística. A diferença é que lá os pesos são calculados dos dados. Aqui eu escolhi, e são números inventados para o jogo.

### 3. Uma sorte que não muda

Às vezes a pessoa está em casa e não ouve. Acontece em 22 de cada 100 vezes. Se o jogo sorteasse a cada batida, bastaria insistir até dar certo. A solução é tirar o número de uma conta, e não de um sorteio:

```gdscript
static func ocupado(id: String, dia: int, quando: String) -> bool:
	return absi(hash("%s %d %s" % [id, dia, quando])) % 100 < 22
```

1. `"%s %d %s" % [...]` monta um texto, como `Juca 4 tarde`.
2. `hash(...)` transforma o texto num número enorme que parece ao acaso. O mesmo texto dá **sempre** o mesmo número.
3. `absi` tira o sinal de menos, se houver.
4. `% 100` é o **resto** da divisão por 100. O resto vai de 0 a 99.
5. `< 22` é verdade para 0, 1, 2 ... 21. São 22 números em 100.

O teste repete isso em 2 mil dias e espera perto de 440. Não dá 440 exato, e o quanto pode fugir também tem conta: o desvio padrão é `√(n × p × (1 − p)) = √(2000 × 0,22 × 0,78) ≈ 18,5`. O teste aceita até 75 de diferença, que são uns 4 desvios.

Você usa isto no trabalho: separar linhas de uma tabela por `hash(chave) % n` é como o Spark divide os dados entre as máquinas. A mesma chave cai sempre no mesmo lugar.

### 4. A noite tem hora para acabar

De dia, a hora anda com os doentes. Depois do último, ela anda com as visitas: 48 minutos, ou 0,8 hora, por casa.

```
hora = 19,2 + 0,8 × casas visitadas        no máximo 23,6
```

| Casas já visitadas | Conta | Hora | Período |
|---|---|---|---|
| 0 | 19,2 | 19h12 | noite |
| 1 | 20,0 | 20h00 | noite |
| 2 | 20,8 | 20h48 | noite |
| 3 | 21,6 | 21h36 | madrugada |

Então cada noite tem três visitas em hora decente. A quarta já acorda alguém, e a rua comenta. Escolher a quem visitar passa a ter um custo. Isso se chama **custo de oportunidade**.

## De onde vem a intimidade

| O que você faz | Quanto muda |
|---|---|
| Acertar o tratamento | +18 |
| Errar, e o doente sarar por milagre | +12 |
| Errar o tratamento | −12 |
| Ser descoberto numa mentira | −30 |
| Tomar café | +9 |
| Perguntar pela saúde | +5 |
| Prosear ou deixar recado | +3 |
| Forçar a porta | −20 |

Café, prosa e saúde valem uma vez por dia em cada casa. Abaixo de −15 a pessoa é inimiga, até 14 mal conhece você, até 44 é conhecida, e de 45 em diante é amiga.

## `regras/convivio.gd`

Só contas, sem nada de tela. Por isso dá para testar em um segundo.

| Código | O que faz |
|---|---|
| `const PESO_DA_HORA := {...}` | A tabela com 0, 0, −10 e −45. |
| `static func periodo(hora)` | Troca um número como 20,8 por uma palavra: manhã, tarde, noite ou madrugada. |
| `static func acolhida(...)` | A soma da porta. |
| `roundi((fama - 50) / 2.5)` | Arredonda para o inteiro mais próximo. |
| `static func reacao(soma)` | Os dois cortes, em 30 e em 0. |
| `static func cenas_para(...)` | Filtra as cenas que servem para esta casa, esta hora e este jeito de entrar. Se a pessoa tem uma cena só dela, essa ganha. |
| `return servem if proprias.is_empty() else proprias` | "Devolva as gerais se não há própria. Senão, a própria." |
| `static func favor_de(...)` | O primeiro favor daquela pessoa que ainda não foi feito. Só aparece com intimidade 8 ou mais. |

## `regras/partida.gd`

| Código | O que faz |
|---|---|
| `"intimidade", "vividas", "favor", "favores"` | Quatro campos novos no arquivo da partida. Uma partida antiga abre sem eles e começa do zero. |
| `clampi(valor, -100, 100)` | Prende o número entre −100 e 100. |
| `func pode_viver(resposta)` | Uma escolha que você não pode pagar aparece apagada. Se ela pode falhar, a falha também entra na conta. |
| `func conviver(quem, efeito)` | O único lugar que aplica o que uma escolha muda. |
| `clampi(vida + ..., mini(vida, 10), 100)` | Uma visita machuca, mas não passa de 10 de vida. Se você já tem 5, fica com 5: apanhar não cura. |

## `vila/interior.gd`

A sala é montada quando você entra e apagada quando você sai. Cinquenta salas prontas pesariam no celular, e só uma aparece por vez. Na programação isso se chama **criar sob demanda**.

| Código | O que faz |
|---|---|
| `const LADO := 4.1` | Do meio da sala até cada parede. |
| `var entrada := marco("Entrada", ...)` | Um ponto invisível. O código lê o lugar dele em vez de repetir números. |
| `montar(..., parede, detalhe, enfeites, hora)` | A parede tem a cor da casa por fora, e a porta, a cor dela. |
| `janela(Tempo.ceu(hora).horizonte)` | A janela é um quadrado pintado com a cor do céu daquela hora. |
| `1.25 if noite else 1.8` | De noite só o lampião ilumina. |

## `vila/moradas.gd`

| Código | O que faz |
|---|---|
| `const LONGE := Vector3(80, 0.04, -45)` | A sala fica fora do mapa, um dedo acima da areia. Duas superfícies na mesma altura piscam, porque a placa de vídeo não sabe qual vem na frente. |
| `func em_casa(id)` | Diz se a pessoa está. Quem é o próximo doente está no consultório, e nas noites de forró quase todos estão na praça. |
| `func recolher()` | Quem está em casa some da rua. Ninguém pode estar em dois lugares. |
| `func chamar(id)` | Anda até a porta, bate três vezes e espera. |
| `func receber(id)` | Pega a soma, escolhe a fala e monta os botões. |
| `func perguntar(..., depois)` | Mostra um texto e as respostas. `depois` é uma função guardada numa variável: ela diz o que fazer quando o jogador escolher. |
| `func trazer(id, lugar)` | Os oito moradores da rua são levados para a sala, com tudo o que já sabem conversar. A marca `rua` guarda de onde vieram. |
| `func comecar_visita(como)` | Roda ainda com a tela escura, já do lado de dentro. |
| `func flagrar()` | O dono volta. Depois de mexer nas coisas, a chance é de 45 em 100. |
| `func levar_golpe(dano)` | Com 30 de vida ou menos, a briga acaba e você vai para a rua. |
| `func destino()` | Se a pessoa do favor está na rua, é ela. Se não, é a porta dela. |

### Um erro que o robô achou

O robô que joga ao acaso saiu de uma casa no meio do clarear da tela. O jogo já tinha devolvido o controle, mas ainda ia começar uma cena, e a cena procurou uma pessoa que não existia mais.

A correção foi fazer a troca toda **no escuro**: chegar, montar a sala e abrir a cena, sem nenhum quadro livre no meio. Esse tipo de erro se chama **condição de corrida**. Dois acontecimentos disputam quem chega primeiro, e quase sempre ganha o certo. É por isso que quase nunca aparece num teste feito à mão. Num pipeline é igual: uma tarefa que lê a tabela antes de a outra terminar de escrever.

## Criar uma cena sem mexer em código

Abra `textos/moradas.json` e acrescente em `cenas`:

```json
{"id": "gato_no_pote", "como": "vazia", "fala": "Um gato olha para você de dentro do pote.",
 "respostas": [
  {"texto": "Tirar o gato", "fim": "Ele agradece com um arranhão.", "honra": 2, "vida": -3},
  {"texto": "Tampar o pote", "fim": "O pote mia a tarde inteira.", "honra": -4}]}
```

| Campo | O que é |
|---|---|
| `como` | `convidado`, `invadiu` (entrou sem licença, com gente em casa) ou `vazia` |
| `quem` | Opcional: a cena é só daquela pessoa |
| `quando` | Opcional: a lista de períodos, como `["noite"]` |
| `honra`, `fama`, `intimidade`, `dinheiro`, `vida`, `suspeita`, `ervas` | Quanto cada um muda. O que você não escrever não muda. |
| `convencer` e `falha` | A escolha pode não dar certo. `falha` diz o que acontece então. |
| `depois` | `sai` põe você na rua. `briga` começa a briga. |

Depois rode os testes. Eles conferem se cada nome existe e se cada resposta está completa.

## Testar

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_moradas.gd
```

O segundo chama nas portas, toma café, é flagrado, ganha e perde uma briga, leva dois favores e entra e sai das 50 casas.

## Para experimentar

1. No papel: intimidade 5, jeito 0, fama 40, honra −20, de noite. Qual é a acolhida, e em que faixa ela cai?
2. Quanta intimidade falta para essa pessoa convidar você na mesma noite?
3. Em `convivio.gd`, troque o 22 por 50 e rode os testes. Qual falha, e por quê?
