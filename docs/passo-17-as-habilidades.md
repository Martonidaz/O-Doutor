# Passo 17: as habilidades e os seus ramos, linha a linha

Eram quatro habilidades soltas. Agora são três troncos com onze ramos, e o corpo do doutor sente fome, sede, cansaço e doença.
Os números foram inventados para o jogo e não servem como informação médica.

## Como ver no jogo

Aperte **M** e escolha **Ver as habilidades**. Cada ramo mostra o que faz, o que o seu nível dá, o que vem no próximo e como praticar.

| Tronco | Ramo | O que muda | Como cresce |
|---|---|---|---|
| Comunicação | Persuasão | chance de convencer | admitir, vender tônico, tentar convencer |
| | Intimidação | chance de alguém recuar por medo | engrossar a voz na porta, cobrar caro |
| | Carisma | amizade mais rápida e mais chance de convencer | agradar em visita, dançar, receitar de graça |
| Medicina | Examinar | mais perguntas, e sinais vistos sem perguntar | tratar, examinar, voltar para ver |
| | Prescrever | os quatro jeitos de receitar | dar remédio |
| | Farmácia: ervas | quinino mais barato, tônico mais caro | colher, estudar plantas |
| | Farmácia: preparo | mais garrafas por preparo, e veneno no nível 2 | usar a bancada |
| Corpo | Saúde | menos risco de adoecer, doença mais curta | dormir sem fome nem sede, sarar |
| | Vigor | mais fôlego, golpes que doem menos | correr até cansar |
| | Montaria | o que muda está na parte dos animais | andar montado |
| | Lidar com animais | bicho foge menos, aceita mais carinho e avança menos | fazer carinho, uma vez por dia em cada bicho |

Ninguém começa pior do que antes: **no nível 1 nenhum ramo muda conta nenhuma.** O que pesa desde o primeiro dia é o corpo, na seção seguinte.

### O corpo

- **Fome e sede** vão de 0 a 100 e aparecem no varal. Cada doente atendido e cada noite somam um pouco. A partir de **70** atrapalham: menos fôlego, a noite cura metade e o risco de adoecer sobe.
- **Em casa** há um fogão (1 moeda, tira 60 de fome) e um pote de água (de graça). O café na casa dos outros também ajuda. A água do açude mata a sede, mas pode dar disenteria.
- **Fôlego:** correr gasta a barra amarela embaixo da tela. Quando ela acaba, ele só anda até recuperar um terço.
- **Doença:** quem atende pode pegar resfriado, pneumonia ou disenteria do doente. Na chuva, o mosquito traz a maleita. Doente, você faz uma pergunta a menos e acorda com no máximo 60 de vida. O remédio está na bancada, e o resfriado só passa com repouso.

### Os jeitos de receitar

Na lista de remédios há um botão que troca o jeito.

| Jeito | Nível | Na hora | Se curar | Se errar |
|---|---:|---|---|---|
| Simples | 1 | nada | paga o normal | perde o normal |
| De graça | 1 | +4 honra, +2 fama | não paga | perde o normal |
| Explicando | 2 | +2 honra, +1 fama | paga o normal | perde a metade |
| Cobrando caro | 3 | −4 honra, −2 fama | paga o dobro | perde o dobro |

### Remédio ou veneno

A mesma erva faz os dois. Com preparo no nível 2, a bancada faz veneno. Nicolau paga 8 moedas por vidro, "para os ratos". Em 1 de cada 4 vezes o vidro vai parar num prato de gente, e a polícia pergunta de quem era.

### O nome que você faz

- **No comércio:** com fama a partir de 70, tudo sai 5% mais barato. Com honra de −30 para baixo, 15% mais caro. A conta está em `Partida.preco_para`, e quem usa são as lojas novas.
- **Na porta do consultório:** fama a partir de 70 traz um doente a mais por dia. De 25 para baixo, leva um embora.
- **Na conversa:** a honra soma de −5 a 5 pontos na chance de convencer, também nas cenas da história.
- **No mapa:** dá para tentar o guarda da porteira antes de ter a fama, uma vez por dia. Cada ponto de fama que falta tira 2 da chance.
- **No fim da história:** quem acertou 3 de cada 4 tratamentos, ou errou a maioria, ouve uma linha sobre isso. Só conta a partir de 5 tratamentos.
- **No menu:** aparece o que a vila acha de você e quantos dos seus tratamentos curaram.

### O ritmo da consulta

Cada pergunta leva 10 minutos, e cada exame, 15. São minutos do jogo: ler devagar não custa nada.

| Ritmo | Minutos | Se curar | Se errar |
|---|---|---|---|
| Depressa | até 10 | +3 fama | −3 honra, −3 fama |
| Normal | de 11 a 44 | nada | nada |
| Devagar | 45 ou mais | +2 honra, −1 fama | +2 honra, −1 fama |

### Lidar com animais

Cada bicho tem três números de 0 a 100: **arisco** (quanto ele evita gente), **bravo** (quanto ele avança) e **amizade** (o que você já conquistou dele).

```
chance de aceitar carinho = 100 − arisco + 15 × (nível − 1) + amizade ÷ 2
chance de avançar         = bravo − 10 × (nível − 1) − amizade ÷ 2
```

Um cachorro com arisco 70, sem amizade, aceita um doutor de nível 1 em `100 − 70 = 30%` das vezes. No nível 3 e com 40 de amizade: `100 − 70 + 15 × 2 + 20 = 80%`. O resultado fica sempre entre 0 e 100: `clampi(valor, 0, 100)` corta o que passar.

Hoje já valem no jogo a prática e a distância da fuga, que encolhe 15% por nível. As chances de carinho e de ataque e `aceita_sela` são regras prontas, que entram com os bichos ariscos, bravos e de montar da parte do mapa.

## A matemática, do zero

### 1. Porcentagem que diminui um risco

Cada doente com resfriado tem 12% de chance de passar a doença para você: `0,12`. Cada nível de saúde acima do primeiro tira 15% **desse risco**, e não 15 pontos:

```
nível 1:  0,12 × (1 − 0,15 × 0) = 0,12 × 1,00 = 0,120     12,0%
nível 3:  0,12 × (1 − 0,15 × 2) = 0,12 × 0,70 = 0,084      8,4%
nível 5:  0,12 × (1 − 0,15 × 4) = 0,12 × 0,40 = 0,048      4,8%
```

Se fossem 15 pontos, `12 − 15` daria −3%, e não existe chance negativa. Por isso a conta **multiplica**.

### 2. Um risco pequeno, muitas vezes

12% parece pouco. Qual é a chance de atender 10 resfriados e **não** pegar nenhum? Escapar uma vez tem chance `1 − 0,12 = 0,88`. Escapar das duas primeiras é escapar da primeira **e** da segunda, e "e" vira multiplicação:

```
2 vezes:    0,88 × 0,88 = 0,77
10 vezes:   0,88¹⁰      = 0,28
```

Só 28% escapam das dez. A chance de adoecer pelo menos uma vez é o que falta para 1: `1 − 0,28 = 0,72`, ou **72%**. No nível 5 de saúde: `1 − 0,952¹⁰ = 0,39`, ou **39%**.

A regra vale para qualquer risco repetido: `1 − (1 − p)ⁿ`, em que `p` é a chance de uma vez e `n` é o número de vezes. É a mesma conta que diz por que um processo que falha 1% dos dias falha quase com certeza em um ano: `1 − 0,99³⁶⁵ = 97%`.

### 3. Vale a pena vender veneno?

O **valor esperado** é a média do que acontece se você repetir muitas vezes: cada resultado multiplicado pela sua chance.

```
moedas:     8, sempre                        =  8 por vidro
suspeita:   0,25 × 40  +  0,75 × 0           = 10 por vidro
```

A polícia só manda o primeiro soldado com 25 de suspeita, e cada noite tira 10. Um vidro por dia custa, na média, o que a noite apaga. Mas a média esconde o susto: ninguém recebe 10. Ou vem 0, ou vêm 40 de uma vez, e 40 já passa de 25.

### 4. Uma barra que esvazia no mesmo tempo em qualquer computador

O jogo roda muitas vezes por segundo, e cada volta dura `delta` segundos. Com 14 segundos de fôlego, cada volta gasta `delta ÷ 14` da barra:

```
60 voltas por segundo:   60 × 14 = 840 voltas,  cada uma gasta (1/60) ÷ 14
30 voltas por segundo:   30 × 14 = 420 voltas,  cada uma gasta (1/30) ÷ 14
```

Nos dois casos a soma é 1. Sem o `delta`, o computador rápido cansaria antes.

### 5. Quando vale a pena ter pressa

Atender depressa e acertar dá 3 de fama. Errar tira 3 de fama e 3 de honra. Chame de `p` a chance de acertar. Na média, a fama muda assim:

```
p × 3  +  (1 − p) × (−3)  =  3p − 3 + 3p  =  6p − 3
```

A conta dá zero quando `6p = 3`, ou `p = 0,5`. Com mais de 50% no caderno, a pressa rende fama. Mas a honra só perde: `(1 − p) × (−3)` é negativo para qualquer `p` menor que 1. É por isso que o charlatão atende depressa, e o bom médico, não.

## O código, linha a linha

### `regras/habilidades.gd`

Só contas. Não guarda nada, e por isso dá para testar sem abrir o jogo.

```gdscript
const ARVORE := {
	"comunicacao": ["oratoria", "intimidacao", "carisma"],
	...
}
const TAMBEM := {"persuasao": "oratoria", "examinar": "medicina", ...}

static func chave(nome: String) -> String:
	return TAMBEM.get(nome, nome)
```

1. `ARVORE` é um dicionário: cada tronco aponta para a lista dos seus ramos. A tela de habilidades lê esta lista, então um ramo novo aparece lá sozinho.
2. A persuasão continua guardada como `oratoria`, que é o nome das partidas antigas. Trocar o nome apagaria a prática de quem já joga.
3. `TAMBEM` é uma lista de apelidos. `get(nome, nome)` procura o apelido e, se não achar, devolve o próprio nome.

```gdscript
static func chance_de_adoecer(base: float, saude: int, fraco: bool) -> float:
	return base * (1.0 - 0.15 * (saude - 1)) * (1.5 if fraco else 1.0)
```

1. `base` é o risco da doença, `saude` é o nível e `fraco` diz se há fome, sede ou doença.
2. O primeiro parêntese é a conta da seção 1. No nível 1 ele vale 1, e multiplicar por 1 não muda nada.
3. O segundo aumenta o risco uma vez e meia para quem está fraco.

`efeito_da_receita` recebe o efeito normal de um tratamento e devolve uma **cópia** mudada. O `duplicate()` é o que impede a tabela original de mudar junto.

### `regras/partida.gd`

| Código | O que faz |
|---|---|
| `nivel("persuasao")` | Diz o nível de um ramo, de 1 a 5. Qualquer parte do jogo usa esta função. |
| `praticar("vigor", 1)` | Soma pontos ao ramo. Os níveis pedem 0, 10, 30, 60 e 100. |
| `alimentar(60, 20)` | Tira 60 de fome e 20 de sede. Número negativo faz o contrário. |
| `fraco()` | Verdade com fome ou sede a partir de 70, ou com doença. |
| `arriscar(doenca, base)` | Sorteia se o doutor adoece. Quem já está doente não pega outra. |
| `passar_a_noite()` | A doença anda um dia, a fome e a sede sobem, e os avisos da manhã são escritos. |
| `correr(delta)` | Gasta o fôlego. Devolve falso quando ele acaba. |
| `intimidar()` | Sorteia, ensina e custa 3 de honra. Se falhar, soma 5 de suspeita. |

```gdscript
var corpo := RandomNumberGenerator.new()
```

O corpo tem um dado só dele. Um dado de computador é uma sequência fixa que sai de uma semente. Se a doença usasse o mesmo dado dos pacientes, cada sorteio novo empurraria todos os outros, e os testes que dependem da ordem deixariam de valer.

No jogo, `randomize()` escolhe uma semente nova a cada vez. Nos testes a semente fica fixa em 1878, para um teste não falhar só porque o doutor pegou um resfriado.

```gdscript
		if campo in ["pontos", "mala"]:
			get(campo).merge(tudo[campo], true)
```

Uma partida antiga não tem os ramos novos nem o veneno. Trocar o dicionário inteiro pelo antigo deixaria buracos, e o jogo pararia ao procurar `vigor`. O `merge` escreve o antigo **por cima** do novo: o que existe nos dois fica com o valor guardado, e o que só existe no novo fica no começo. O `true` é que manda escrever por cima.

### Os outros arquivos

| Arquivo | O que mudou |
|---|---|
| `regras/reputacao.gd` | O nome na vila, o preço, a fila e o ritmo da consulta. Também só contas. |
| `menu/habilidades.gd` | A tela da árvore. Todos os textos vêm de `textos/habilidades.json`. |
| `vila/sustento.gd` | O fogão, o pote, a água do açude e a barra de fôlego. |
| `vila/jogador.gd` | `correndo` decide a velocidade e quando ele se cansa. |
| `telas/consulta.gd` | O botão do jeito de receitar e os sinais vistos sem perguntar. |
| `vila/moradas.gd` | "Engrossar a voz" na porta. |
| `varal/varal.gd` | Os folhetos da fome e da sede. Neles, descer é que é bom, e por isso `melhorou` inverte a cor. |
| `ferramentas/gerar_xilogravuras.py` | Nove gravuras novas, depois das antigas, para nenhuma mudar de lugar. |

## Conferir você mesmo

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_habilidades.gd
```

## Para experimentar

1. No papel: com 8% de chance por doente, qual é a chance de adoecer pelo menos uma vez em 5 consultas? Use `1 − (1 − p)ⁿ`. Deve dar 34%.
2. Mude `VENENO_DE_RATO` para 20. O valor esperado das moedas muda, e o da suspeita não. Você passaria a vender?
3. Troque o `merge` por `set(campo, tudo[campo])` e rode os testes. Qual deles reclama, e por quê?
