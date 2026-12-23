# Passo 3: a escolha volta dias depois, linha a linha

> **Atualização:** desde o [passo 6](passo-6-casa-e-doencas.md), os dias não acabam mais e convencer por sorteio já existe. As consequências continuam chegando de um a três dias depois, como explicado aqui.

A semana tem cinco dias e dois pacientes por dia. Você decide na hora, mas só descobre o que aconteceu de um a três dias depois.
Os números foram inventados para o jogo e não servem como informação médica.

## Como jogar

1. Aperte **F5**, vá até o alpendre e fale com o paciente (**E**).
2. Escolha. A tela mostra só o que se vê na hora: a reação da pessoa e as moedas.
3. Aperte **N** para dormir. De manhã, as notícias aparecem no alto da tela.
4. Passe perto dos moradores. **Seu Juca** reage à sua fama, e **Dona Zefa** reage à sua honra.
5. Aperte **M** para ver habilidades e reputação. O jogo para enquanto o menu está aberto.

Fechar o jogo apaga a semana, porque ainda não há salvamento. As decisões continuam gravadas em `consultas.jsonl`.

## O que ainda não existe

- Convencer por sorteio, com a oratória, ainda não existe. Ela só reduz o risco de a mentira ser descoberta.
- Os níveis de medicina e plantas, as visitas e a colheita estão no [passo 5](passo-5-niveis.md).
- A dívida do coronel e a história do Damião ficam para depois.

## Onde fica cada coisa

| Arquivo | Responsabilidade |
|---|---|
| `regras/partida.gd` | A memória da semana e todas as contas deste passo. |
| `vila/morador.gd` | Um morador que se vira para você ou lhe dá as costas. |
| `menu/menu.gd` e `.tscn` | O menu da tecla M. |
| `textos/consulta.json` | Os cinco pacientes, a reação na hora e as notícias. |
| `textos/vila.json` | As falas dos moradores. |

## A matemática, do zero

### Dividir a consequência em duas partes

| Escolha | Na hora | Depois, se era maleita | Depois, se não era |
|---|---|---|---|
| Tratar | −4 moedas | +10 moedas, +10 honra, +5 fama | −5 honra, −3 fama |
| Admitir | +3 honra, −2 fama | nada | nada |
| Tônico | +12 moedas, −10 honra, +3 fama | −10 honra | +5 fama |

Some as partes e você encontra os números do passo 1. Tratar quem tem maleita dá −4 + 10 = **6 moedas**.
O tônico para um doente dá −10 − 10 = **−20 de honra**. Um teste confere as seis combinações, para as duas tabelas nunca discordarem.

### A chance de ser descoberto

Cada tônico tem 20% de risco com oratória 1. A chance de **escapar** de um é 1 − 0,20 = 0,80.
Escapar de cinco é escapar do primeiro **e** do segundo **e** dos outros, e "e" vira multiplicação quando os sorteios são independentes:

```
0,80 × 0,80 × 0,80 × 0,80 × 0,80 = 0,33
1 − 0,33 = 0,67
```

Vender cinco tônicos sem evoluir a oratória dá **67%** de chance de ser descoberto ao menos uma vez.
O teste `testar_descoberta` simula 5.000 semanas e encontra o mesmo valor.

### Perder metade

Quando descobrem, a fama é dividida por 2. Quem tem 80 perde 40, e quem tem 20 perde 10.
`floori(81 / 2.0)` faz 81 ÷ 2 = 40,5 e arredonda **para baixo**: 40.

### Níveis

O total de pontos para o nível `n` é `5 × n × (n − 1)`:

| Nível | Conta | Total |
|---:|---|---:|
| 1 | 5 × 1 × 0 | 0 |
| 2 | 5 × 2 × 1 | 10 |
| 3 | 5 × 3 × 2 | 30 |
| 4 | 5 × 4 × 3 | 60 |
| 5 | 5 × 5 × 4 | 100 |

## `regras/partida.gd`

| Código | O que faz |
|---|---|
| `extends Node` | Precisa ser um nó para o Godot criá-lo sozinho no início do jogo. |
| `[autoload] Partida="*res://regras/partida.gd"` (em `project.godot`) | Cria um objeto único chamado `Partida`, que não some quando a cena recomeça. O `*` permite usá-lo pelo nome em qualquer script. |
| `const EFEITOS := {...}` | A tabela acima, em forma de dicionário dentro de dicionário. |
| `func _init()` | Roda quando o objeto nasce. Chama `nova_semana` para pôr os valores iniciais. |

### `atender`

| Código | O que faz |
|---|---|
| `var efeito: Dictionary = EFEITOS[acao]` | Pega a linha da tabela que corresponde à escolha. |
| `var risco := ... if acao == "tonico" else 0.0` | Só a mentira pode ser descoberta. O risco é calculado antes de somar os pontos, com a oratória que você tinha ao mentir. |
| `aplicar(efeito_agora(acao))` | Muda dinheiro, honra e fama na hora. O dinheiro depende do nível de plantas. |
| `pontos[efeito.habilidade] += PONTOS_POR_USO` | A prática ensina: mais 2 pontos. |
| `pendentes.append({...})` | Guarda o caso no fim da lista do que ainda vai acontecer. |
| `"dia": dia + dado.randi_range(1, 3)` | Sorteia 1, 2 ou 3 e soma ao dia de hoje: é quando a notícia chega. |
| `"descoberto": dado.randf() < risco` | `randf()` sorteia de 0 a 1. Cai abaixo de 0,20 em 20% das vezes. |

### `dormir`

| Código | O que faz |
|---|---|
| `dia += 1` | Passa para o dia seguinte. |
| `pendentes.filter(func(caso) -> bool: return caso.dia <= dia)` | Fica só com os casos que já venceram. É o `WHERE dia <= hoje` do SQL. |
| `pendentes = pendentes.filter(... caso.dia > dia)` | O contrário: o que ainda não venceu continua esperando. |
| `for caso in noticias:` | Para cada caso que venceu, aplica a segunda parte do efeito. |
| `fama = floori(fama / 2.0)` | Se descobriram, corta a fama pela metade. |

### O resto

| Código | O que faz |
|---|---|
| `clampi(valor, 0, 100)` | Segura o número entre os limites: 105 vira 100, e −3 vira 0. |
| `while n < 5 and total >= total_para(n + 1): n += 1` | Sobe um nível por vez enquanto os pontos alcançarem o próximo. |
| `RISCO_BASE - RISCO_POR_NIVEL * (oratoria - 1)` | 20% menos 3 pontos por nível acima do primeiro. No nível 5: 20 − 3 × 4 = 8%. |

## `vila/vila.gd`

| Código | O que faz |
|---|---|
| `Partida.noticias.map(contar)` | Passa cada caso pela função `contar` e recebe uma lista de frases. |
| `"\n".join(...)` | Junta as frases, uma por linha. |
| `Partida.numero_do_paciente() % fichas.size()` | O primeiro paciente da semana pega o item 0, o segundo pega o 1. O `%` é o resto da divisão e volta ao começo se os atendimentos passarem do número de fichas. |
| `textos.objetivo.format({...})` | Troca `{nome}` e `{dia}` dentro da frase pelos valores. |
| `faixa(Partida.fama, 40, 60)` | Transforma o número em "baixa", "media" ou "alta". O jogador vê a pessoa, não o número. |

## `vila/morador.gd`

| Código | O que faz |
|---|---|
| `extends "res://vila/pessoa.gd"` | Herda tudo do boneco e acrescenta a reação. |
| `super(delta)` | Roda primeiro o `_process` do boneco, que o faz respirar. |
| `medico.global_position - global_position` | A seta que vai do morador até você. |
| `ate_ele.length() < PERTO` | O tamanho da seta é a distância. A menos de 5 metros, ele reage. |
| `var direcao := -ate_ele if evita else ate_ele` | O sinal de menos inverte a seta. É assim que ele dá as costas. |
| `lerp_angle(...)` | Gira aos poucos, em vez de virar de uma vez. |

## `menu/menu.gd`

| Código | O que faz |
|---|---|
| `visible = not visible` | Se está aberto, fecha. Se está fechado, abre. |
| `get_tree().paused = visible` | Para o jogo enquanto o menu está aberto. |
| `process_mode = 3` (em `menu.tscn`) | "Sempre": o menu continua ouvindo o teclado com o jogo parado. Sem isso, ele não fecharia. |
| `set_input_as_handled()` | Avisa que a tecla já foi usada, para nada mais reagir a ela. |
| `%Honra.text = "Honra: %d ..." % Partida.honra` | `%Honra` é o nó da tela. `%d` é o lugar do número inteiro. |

## Para experimentar

1. No papel: qual é a chance de ser descoberto em três tônicos com oratória 1? Faça a conta e confira no documento de desenho.
2. Mude `RISCO_BASE` para `0.05` e jogue como charlatão. A tentação ficou grande demais? Um teste vai falhar, porque ele guarda o valor atual.
3. Escreva uma fala nova para Dona Zefa em `textos/vila.json`.
