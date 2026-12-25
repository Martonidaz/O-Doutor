# Passo 21: gente que existiu

Este passo põe no jogo quatro pessoas reais do Ceará, cita outras duas, e dá nome e vontade a quem era escravizado. São seis conversas novas de fim de tarde e três conversas novas com Zefa, Padre Elias e o coronel. Tudo tem voz.

O jogo começa em 1878. A escravidão só acabou no Ceará em 25 de março de 1884, e no Brasil em 13 de maio de 1888.

## As seis conversas

| Conversa | Quem | Quando abre | Quando fecha |
|---|---|---|---|
| O preço de Rufina | Rufina, lavadeira (inventada) | depois dos retirantes | na noite da dose |
| O homem que contava | Rodolfo Teófilo (real) | depois da peste, em 1879 | em 1885 |
| O livro da matrícula | Sabino (inventado) e Luzia | depois de Dona Iria, em 1880 | em 1885 |
| Quem rema | José Napoleão e Tia Simoa (reais) | depois da irmã de Anselmo, no fim de 1880 | em 1885 |
| Jangada em lugar seco | Chico da Matilde, o Dragão do Mar (real) | depois da capela, em 1885 | na última consulta |
| O padre que ficou | Padre Elias, sobre o Padre Cícero (real, só citado) | depois da capela, em 1885 | na última consulta |

Dona Maria Tomásia também é real, e só é citada.

## O que é fato e o que é invenção

**As visitas a Olho d'Água e todas as falas são inventadas.** Ninguém dessa lista esteve na vila, porque a vila não existe. O que cada um conta de si vem destas fontes:

- **Comprar a própria liberdade.** A Lei 2.040, de 1871, deixava a pessoa escravizada juntar um pecúlio. Quem tinha o valor tinha direito à alforria, e o preço ia para arbitramento quando não havia acordo (art. 4º). [Texto da lei](https://www.legjur.com/legislacao/htm/lei_00020401871). Os preços de Rufina são inventados.
- **Quem ficou fora do livro.** O Decreto 4.835, de 1871, diz no art. 19 que os escravizados não matriculados até 30 de setembro de 1873 "serão por este facto considerados libertos". O dono ainda podia ir ao juiz e provar que não teve culpa. [Texto do decreto](https://planalto.gov.br/ccivil_03/decreto/Historicos/DIM/DIM4835.htm).
- **Mil e quatro mortes num dia.** Foi em Fortaleza, em 10 de dezembro de 1878. [O POVO](https://mais.opovo.com.br/jornal/cienciaesaude/2020/04/12/mil-mortos-em-24-horas.html). Rodolfo Teófilo era farmacêutico e escreveu sobre a seca e a varíola. [Diário do Nordeste](https://diariodonordeste.verdesmares.com.br/verso/rodolfo-teofilo-ja-combateu-epidemia-em-fortaleza-relembre-trajetoria-do-farmaceutico-e-escritor-1.2228807).
- **José Napoleão e Tia Simoa.** Ele nasceu no Icó, foi escravizado, conquistou a liberdade e trabalhou para libertar as irmãs. Era chefe de carregadores na praia. Os dois aparecem à frente da greve de janeiro de 1881. [O POVO](https://mais.opovo.com.br/reportagens-especiais/dragoes-do-ceara/2021/01/27/napoleao--o-outro-dragao-da-liberdade.html).
- **Chico da Matilde.** Liderou a segunda greve, em 30 de agosto de 1881, e foi ao Rio com a jangada em 1884. A jangada foi doada ao Museu Nacional em 13 de abril, e depois sumiu. [O POVO](https://mais.opovo.com.br/reportagens-especiais/dragoes-do-ceara/2021/08/28/140-anos-da-greve-contra-a-escravidao-a-jangada-perdida-do-dragao-do-mar.html).
- **Maria Tomásia** presidiu a sociedade de mulheres que comprava cartas de alforria. [Diário do Nordeste](https://diariodonordeste.verdesmares.com.br/opiniao/colunistas/pa-damasceno/tia-simoa-e-maria-tomasia-a-memoria-das-abolicionistas-cearenses-no-marco-de-2024-1.3494481).
- **Padre Cícero** ficou no Juazeiro em 1872. O sonho é o que se conta, por isso o Padre Elias diz "contam". O milagre da hóstia é de 1889, depois do fim do jogo. [O POVO](https://mais.opovo.com.br/jornal/reportagem/2026/07/20/linha-do-tempo.html).

**O que ainda se discute:** quem liderou o quê em 1881. Há historiadores que põem Napoleão e Simoa à frente, e outros que dão o maior peso aos abolicionistas brancos da cidade. As datas de janeiro também variam (27, 29 e 30, ou 27, 30 e 31). O jogo não resolve: Chico divide o mérito e pergunta o que se faz com uma história que só guarda um nome.

## A conta de Sabino

O prazo acabou em setembro de 1873, e a conversa é em março de 1880. São 6 anos e 6 meses, ou seja, 6,5 anos.

```
semanas = 6,5 × 52 = 338
dívida  = 338 × 2 mil-réis = 676 mil-réis
```

A diária é inventada, mas a conta está certa, e o teste a refaz.

## O código, linha a linha

Não há regra nova. Cada conversa é um bloco na lista `tardes`, em `textos/historia.json`:

```json
"id": "tarde_livro",
"depois_de": "cena_iria",
"ate": "cena_capela",
"onde": [-3.0, -5.0],
```

1. `id` é o nome da conversa. Quando ela acaba, a partida guarda a marca `cena_tarde_livro`, e ela não se repete.
2. `depois_de` é a cena que precisa ter acontecido antes.
3. `ate` é o prazo. A cena da capela é de 1885, e no Ceará já não há escravidão. Sem essa linha, quem joga devagar veria Sabino cativo um ano depois da abolição.
4. `onde` é o lugar da praça em que a pessoa espera, em metros: o primeiro número é para os lados, o segundo é para a frente e para trás.

`Historia.tarde` percorre a lista na ordem e devolve a primeira conversa aberta. Por isso as que têm prazo vêm antes das que podem esperar.

Cada resposta deixa uma marca, como `sabino_soube`. No epílogo, o jogo procura essa marca em `epilogos` e lê o que foi feito daquela pessoa.

## Conferir você mesmo

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_historia.gd
```

O primeiro confere se cada conversa abre e fecha na hora certa. O segundo joga a história inteira duas vezes e conta as doze conversas de fim de tarde.

## Para experimentar

1. Tire a linha `ate` de `tarde_livro` e rode o primeiro teste. Qual linha falha, e por quê?
2. Se Sabino ganhasse 3 mil-réis por semana, quanto o coronel deveria? E se a conversa fosse um ano depois?
