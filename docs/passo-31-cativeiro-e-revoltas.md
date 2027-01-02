# Passo 31: quem é cativo, quem é livre, e as revoltas

O jogo se passa no Ceará a partir de 1878, e a escravidão no Brasil só acabou em 1888. Este passo põe na rua cinco pessoas escravizadas, os quatro senhores que dizem ser donos delas e três revoltas de verdade. O doutor pode ajudar alguém a ser livre, pode impedir um castigo e pode participar das revoltas.

Três regras valem no código inteiro:

- **Gente não é mercadoria do jogador.** Nenhuma função compra uma pessoa. O que se paga é a liberdade, e ela vai para quem a pediu.
- **Cada pessoa tem vontade.** Ela pode recusar um caminho, e o jogo diz por quê.
- **A violência não vira espetáculo.** O castigo nunca aparece na tela. Ou ele é impedido antes do primeiro golpe, ou é contado depois, em uma frase.

| Arquivo | O que faz |
|---|---|
| `regras/cativeiro.gd` | as contas: preço, juiz, ação, fuga, castigo e greve |
| `vila/cativeiro.gd` | as pessoas na rua, as conversas, o terreiro e a fuga |
| `vila/revoltas.gd` | Custódio, Joaquina, a praia e como tocar uma lembrança |
| `vila/memoria.gd` | o cenário: o forte, os sobrados, a feira e a praia com o navio |
| `textos/cativeiro.json`, `textos/revoltas.json` | tudo o que se lê e se ouve |
| `testes/testar_cativeiro.gd` | confere as contas |
| `testes/jogar_cativeiro.gd` | joga tudo pelos botões, com a vila aberta |

## 1. Quem são

| Pessoa | Cidade | Quem diz ser dono | O que aceita |
|---|---|---|---|
| Isidora, costureira | Olho d'Água | Coronel Honório | completar o preço, juiz, pedir a carta |
| Filomena e Evaristo, cozinheira e vaqueiro | Pedra Branca | Coronel Teodorico | tudo, mas só os dois juntos |
| Malaquias, mineiro | Serra Dourada | Dona Hermengarda | só a ação de liberdade |
| Jerônimo, tipógrafo | Barra das Almas | Coronel Florêncio | tudo |

Isidora não foge porque a filha dorme na casa do coronel. Malaquias não quer alforria, porque alforria é favor e ele já é livre pela lei de 1831. Quem não recebe ajuda junta o próprio dinheiro toda noite e acaba se libertando sozinho.

## 2. O preço e a mediana

O senhor pede metade a mais do que vale. Quem acha caro pode ir ao juiz, que nomeia três avaliadores:

```gdscript
static func laudos(valor: int, sorte: float) -> Array[int]:
	return [ceili(valor * PEDE_A_MAIS), roundi(valor * lerpf(0.9, 1.1, sorte)), roundi(valor * 0.7)]
```

Linha a linha:

- **`sorte`** é um número entre 0 e 1.
- **`ceili(valor * PEDE_A_MAIS)`** é o laudo do senhor: 1,5 vez o valor, arredondado para cima.
- **`lerpf(0.9, 1.1, sorte)`** anda de 0,9 até 1,1 conforme a sorte. Com sorte 0,5, dá 1,0. É o laudo do cartório.
- **`valor * 0.7`** é o laudo de quem quer ser livre, puxado para baixo.

Vale o do meio, que a estatística chama de **mediana**:

```gdscript
static func mediana(numeros: Array[int]) -> int:
	var em_ordem := numeros.duplicate()
	em_ordem.sort()
	return em_ordem[em_ordem.size() / 2]
```

- **`duplicate()`** copia a lista, para não bagunçar a de quem chamou.
- **`sort()`** põe em ordem crescente.
- **`size() / 2`** é 3 / 2, e divisão de inteiros joga fora a parte quebrada: dá 1. Como a lista começa em 0, a posição 1 é a do meio.

**Por que não a média?** Suponha laudos de 900, 600 e 420. A média é (900 + 600 + 420) / 3 = 640, e a mediana é 600. Se o senhor exagera e pede 3.000, a média sobe para 1.340, e a mediana continua 600. Uma medida que não se deixa puxar por um valor exagerado se chama **robusta**. Em dados de mercado, com um preço digitado errado no meio, a mediana protege do mesmo jeito.

Os preços do jogo foram inventados para caber na economia dele. Não são uma média histórica.

## 3. A ação de Malaquias

A lei de 7 de novembro de 1831 declarou livres todos os escravos que entrassem no Brasil vindos de fora. Malaquias chegou em 1839. O anúncio de jornal de 1841 diz que ele tinha doze anos, e a prova é uma subtração:

```
1841 - 12 = 1829   o ano em que nasceu
1831 - 1829 = 2    a idade dele quando a lei passou a valer
```

Como ele nasceu na África e veio aos dez anos, entrou depois da lei.

A chance de uma sentença boa começa em 25% e ganha 20 por prova. São três provas: o nome do navio, o livro de batismos e o anúncio. E há uma segunda chance, porque a lei de 1871 manda o juiz recorrer sozinho quando decide **contra** a liberdade:

```gdscript
static func chance_com_recurso(provas: int) -> int:
	var perde := 1.0 - chance_da_acao(provas) / 100.0
	return roundi((1.0 - perde * perde) * 100)
```

- **`perde`** é a chance de dar errado uma vez. Com 25% de chance de ganhar, é 1 − 0,25 = 0,75.
- **`perde * perde`** é a chance de dar errado duas vezes. Dois sorteios que não dependem um do outro se multiplicam: 0,75 × 0,75 = 0,5625.
- **`1.0 - ...`** é tudo o que não é "perder as duas": 0,4375, ou 44%.

| Provas | Uma sentença | Com o recurso |
|---|---|---|
| 0 | 25% | 44% |
| 1 | 45% | 70% |
| 2 | 65% | 88% |
| 3 | 85% | 98% |

O teste confere isso de outro jeito: abre mil ações sem prova nenhuma e conta quantas dão certo. Têm de ser perto de 437. Isso se chama **simulação de Monte Carlo**. Ela não prova a fórmula, mas denuncia um erro grande.

## 4. A fuga

Só de noite. Quem foge anda atrás do doutor, a pé ou na garupa, até a casa de Custódio, em Olho d'Água. Se você se afasta mais de 26 metros por quatro segundos, a pessoa volta antes que deem pela falta. No caminho pode aparecer um capanga. A fuga dá 10 de honra e 12 de suspeita.

## 5. Impedir o castigo

De manhã, a notícia diz quem vai ser castigado e em que cidade. Há tempo até escurecer. O sorteio do dia usa a semente da partida:

```gdscript
	var sorte := absi(hash([p.semente, "feitor", p.dia]))
	if sorte % 100 >= 50:
		return
```

- **`hash([...])`** transforma a lista em um número que parece sorteado, mas é sempre o mesmo para a mesma lista. Carregar a partida de novo não troca o dia.
- **`absi`** tira o sinal de menos.
- **`% 100`** é o resto da divisão por 100: um número de 0 a 99. Metade deles passa.

No terreiro você escolhe com o tempo correndo: entrar na frente, falar como médico, chamar o povo, meter medo, tomar o chicote ou ir embora. Entrar na frente sempre funciona e custa 15 de vida. Os outros jeitos têm a chance escrita, e um que falha deixa tentar outro.

Chamar o povo funciona melhor com fama, com castigos já impedidos e com revoltas conhecidas: metade da fama, mais 10 por castigo impedido, mais 10 por revolta.

Se ninguém impede, dá para cuidar dos ferimentos depois, anotar e levar a queixa ao juiz, e o feitor fica dez dias sem serviço. Depois de três castigos impedidos, quem trabalha para de trabalhar, todos no mesmo dia, e o feitor vai embora de vez. A decisão é deles.

## 6. As três revoltas

A Sabinada foi em Salvador, de novembro de 1837 a março de 1838. O jogo começa em 1878, no Ceará. Por isso ela entra como **lembrança jogável**: Custódio, alfaiate velho, esteve lá aos dezenove anos, e quem joga decide por ele.

| Revolta | Como se joga | Onde começa |
|---|---|---|
| Sabinada, Salvador, 1837 e 1838 | três cenas na pele de Custódio | Custódio, em Olho d'Água |
| Quebra-Quilos, Paraíba, 1874 | duas cenas na pele de Joaquina | Joaquina, em Pedra Branca |
| Greve dos jangadeiros, Fortaleza, janeiro de 1881 | no presente do jogo, com o doutor | na praia, depois da eleição de 1880 |

Na greve, primeiro é preciso convencer três jangadeiros. Cada um tem um motivo próprio para ter medo.

Uma lembrança usa o mesmo palco da história principal. O cuidado está em devolver tudo ao lugar:

```gdscript
	var da_vez: Dictionary = palco.cena
	palco.cena = cenas[qual]
	await palco.tocar()
	palco.cena = da_vez
```

- **`da_vez`** guarda a cena da história que estava esperando.
- **`palco.cena = cenas[qual]`** põe a lembrança no lugar dela.
- **`await palco.tocar()`** espera a cena acabar, com falas e escolha. O resto do jogo continua funcionando enquanto isso.
- A última linha devolve a cena guardada. Sem ela, a história principal pularia um capítulo.

## 7. O que é fato e o que é invenção

**Fato, com fonte:**

- A Sabinada começou na noite de 6 de novembro de 1837, no Forte de São Pedro, e caiu em março de 1838. O batalhão Libertos da Pátria é de 3 de janeiro de 1838. A oferta de 19 de fevereiro valia só para escravizados nascidos no Brasil que se alistassem, com indenização aos senhores. Os africanos ficaram de fora. Um decreto de janeiro proibia os escravizados de sair da cidade. [Wikipédia, em inglês](https://en.wikipedia.org/wiki/Sabinada), [Encyclopedia.com](https://encyclopedia.com/humanities/encyclopedias-almanacs-transcripts-and-maps/sabinada-revolt), [revista Sankofa, USP](https://revistas.usp.br/sankofa/article/download/88779/91656/126222), [Tribunal de Justiça da Bahia](https://www.tjba.jus.br/portal/o-tribunal-da-relacao-da-bahia-e-a-sabinada-teixeira-de-freitas-e-nomeado-juiz-na-republica-bahiense/).
- O Quebra-Quilos começou na feira de Fagundes em 31 de outubro de 1874. Em 4 de dezembro, um grupo de escravizados armados, com Firmino e Manoel do Carmo à frente, entrou em Campina Grande e exigiu o livro da liberdade. [Redalyc](https://www.redalyc.org/pdf/770/77003105.pdf), [Revista de História, USP](https://revistas.usp.br/revhistoria/article/download/78552/82607), [revista Raízes, UFCG](https://raizes.revistas.ufcg.edu.br/index.php/raizes/article/download/560/534/1050).
- Em janeiro de 1881, os jangadeiros de Fortaleza se recusaram a embarcar escravizados. [O Povo](https://mais.opovo.com.br/reportagens-especiais/dragoes-do-ceara/2021/01/27/napoleao--tia-simoa-e-outros-dragoes-do-mar.html), [Brasil de Fato](https://www.brasildefato.com.br/2021/09/08/artigo-140-anos-do-movimento-dos-jangadeiros-em-fortaleza/), [Mundos do Trabalho, UFSC](https://periodicos.ufsc.br/index.php/mundosdotrabalho/article/download/91860/52162/346505).
- As leis: [7 de novembro de 1831](https://www.planalto.gov.br/ccivil_03/leis/lim/lim-7-11-1831.htm) e [2.040, de 1871](https://www.planalto.gov.br/ccivil_03/leis/lim/lim2040.htm), que trata do pecúlio, da avaliação, do recurso e de não separar marido e mulher.

**Onde as fontes discordam:**

- O número de mortos da Sabinada vai de cerca de mil a 1.258 entre os rebeldes. O jogo diz "mais de mil".
- Cada lado acusou o outro pelos incêndios, e Custódio conta assim.
- O Povo dá a José Napoleão e Tia Simoa a frente da greve, e outras fontes dão a Francisco José do Nascimento. O jogo já tem os três.
- O tamanho do grupo de Campina Grande vai de 30 a 400 pessoas, conforme quem conta.
- O fim do Major Santa Eufrásia é disputado, e o jogo não o conta.

**Invenção do jogo:** Isidora, Filomena, Evaristo, Malaquias, Jerônimo, Faustino, Custódio, Iyá, Joaquina e os três jangadeiros. Também são inventadas as falas de quem existiu, o navio Feliz Aurora, as respostas do juiz e as escolhas. Não sabemos o que aconteceu com o livro de Campina Grande.

## 8. Testar

```
godot --headless --path . --script res://testes/testar_cativeiro.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_cativeiro.gd
```

Para testar uma parte só, ponha o nome no fim: `-- castigo`, `-- fuga`, `-- lembrancas` ou `-- greve`.
