# Passo 31: dois no mesmo computador, e um doutor para cada mundo

Duas pessoas jogam no mesmo notebook, com a tela dividida, e os amigos entram na mesma vila de outros aparelhos. Cada pessoa
escolhe com qual doutor joga: o do próprio mundo ou um separado, que só existe para jogar junto.

## Como jogar

1. Ligue os controles no computador. Com dois, cada pessoa fica com um. Com um só, ele vai para a segunda pessoa, e a primeira
   fica no teclado e no mouse.
2. No menu, abra **Jogar junto** e escolha **Dois jogadores neste computador**.
3. A tela se divide. Cada lado escolhe o nome e aperta **Escolher o meu doutor**.
4. Para os amigos entrarem, a vila já está aberta no Wi-Fi. Para quem está longe, comece por **Abrir a vila pela internet**,
   mande o código e depois aperte **Chamar quem está ao meu lado**.

Cabem quatro pessoas ao todo. Trocou o controle sem querer? Troque de mão, ou use **Usar outro controle** na folha "Jogar junto".

Quem roda o projeto pelo Godot precisa desligar **Embed Game on Next Play**, na aba **Game**, antes do F5. Dentro do editor, a janela
não pode ir para a metade da tela.

## Com qual doutor

| Doutor | Onde aparece | O que acontece com ele |
|---|---|---|
| Uma das três partidas | Sozinho e com a vila aberta | O que você ganha com os amigos volta para o seu mundo |
| "Só para jogar junto" | Só com a vila aberta | Tem vida e mundo próprios. As três partidas não mudam |

**Onde fica guardado.** O mundo fica no aparelho de quem abre a vila. A vida de cada doutor fica no aparelho de quem joga com ele.
Para continuar, a mesma pessoa abre a vila, e cada um escolhe o mesmo doutor. Não há conta nem senha. A segunda pessoa
do notebook tem as suas partidas e opções numa pasta só dela, e elas continuam lá na próxima vez.

## Por que são duas cópias do jogo

O jogo foi escrito para um doutor: existe uma `Partida` só, com um dinheiro, uma fama e uma casa. Dividir a tela dentro de uma cópia
pediria duas de tudo, em cada arquivo. Mas a rede já sabe juntar dois jogos. Então a segunda pessoa ganha **outra cópia do jogo**,
que entra na vila como qualquer visita. O endereço é `127.0.0.1`, o número com que todo computador chama a si mesmo.

O preço: duas cópias gastam quase o dobro de memória e de processador. Se ficar lento, baixe a qualidade e desligue as sombras nas
opções de cada lado.

## O código, linha a linha

### O recado para a segunda cópia (`regras/segundo.gd`)

```gdscript
static func recado(endereco: String, controle: int, vizinho: String) -> String:
	return MARCA + ",".join([endereco, str(controle), vizinho])
```

- `static func` é uma função que não precisa de um objeto: basta o arquivo.
- `endereco` diz em que vila entrar. `controle` é o lugar na fila dos controles, contando do 0. `vizinho` é quem está ao lado.
- `str(controle)` transforma o número em texto, porque `join` só junta textos.
- `",".join([...])` põe uma vírgula entre os pedaços. O resultado é `ao-lado=127.0.0.1,0,ab12`.

A primeira cópia abre a segunda com esse texto na linha de comando, como quem entrega um bilhete. A segunda lê o bilhete e sabe o
que fazer. Sem bilhete, ela é um jogo comum.

### A metade da tela

```gdscript
var largura := tela.size.x / 2
if qual == 0:
	return Rect2i(tela.position, Vector2i(largura, tela.size.y))
return Rect2i(tela.position + Vector2i(largura, 0), Vector2i(tela.size.x - largura, tela.size.y))
```

- `Rect2i` é um retângulo com números inteiros: o canto de cima à esquerda e o tamanho.
- `/ 2` entre inteiros joga fora a metade que sobra. Numa tela de 1.367 pontos, `1367 / 2` dá 683, e não 683,5.
- O lado esquerdo começa no canto da tela e tem 683 de largura.
- O lado direito começa 683 pontos depois. A largura dele não é 683, e sim `1367 − 683 = 684`.

Por que subtrair, em vez de usar 683 duas vezes? Porque `683 + 683 = 1366`, e sobraria uma coluna vazia na borda. Com a subtração,
a soma é sempre exata: `largura + (total − largura) = total`, qualquer que seja o total. O teste confere isso com uma tela par e uma ímpar.

### Um controle para cada um (`controle/controle.gd`)

```gdscript
func acertar_as_acoes() -> void:
	for acao in InputMap.get_actions():
		for evento in InputMap.action_get_events(acao):
			if evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
				evento.device = meu
```

- O jogo não pergunta "apertaram o botão A?". Ele pergunta por uma **ação**, como "bater". O `InputMap` é a lista que liga as duas coisas.
- O primeiro `for` passa por todas as ações. O segundo, pelos botões e teclas de cada uma.
- O `if` deixa as teclas de fora e só mexe nos botões e nas alavancas do controle.
- `evento.device` é o número do controle que vale. `-1` quer dizer "qualquer um", e é assim quando se joga sozinho.

Com quatro linhas, o resto do jogo passa a ouvir um controle só, sem nenhuma outra mudança. Se o controle cair e voltar, ele é achado de novo.

### O resto

- **Som.** As duas cópias usam as mesmas caixas. A segunda não toca música, e fica sem voz quando os dois estão na mesma cena. A legenda continua.
- **Mouse.** Só a janela da frente pode prender a seta.
- **Fim.** Quando a segunda cópia fecha, a primeira volta ao tamanho de antes e a ouvir todos os controles.

## Limites

- Só em computador. No celular e no navegador, o jogo não pode abrir outra cópia, e a opção não aparece.
- Ainda não foi jogado com dois controles de verdade. Os testes usam botões simulados.

Para conferir: `ferramentas/rodar_testes.sh testar_ao_lado`.
