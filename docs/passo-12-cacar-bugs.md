# Passo 12: caçar bugs

Os testes de antes conferem o que alguém lembrou de testar. Este passo juntou um robô que joga ao acaso
e aperta coisas em ordens em que ninguém pensou.

## O que foi corrigido

| O que acontecia | Por quê | Onde |
|---|---|---|
| Não dava mais para dormir, com "Ainda há gente esperando" e ninguém no alpendre | a fama abria uma cidade à noite, e a conta de doentes subia na hora | `regras/partida.gd` |
| A partida guardada podia estragar se o jogo fechasse no meio da gravação | o arquivo antigo era apagado antes de o novo ficar pronto | `regras/partida.gd` |
| O dia novo começava parado | o relógio de "VOCÊ CAIU" andava com o menu aberto | `vila/perigo.gd` |
| O capanga batia durante a consulta e a loja | o golpe não olhava se o médico estava preso numa tela | `vila/perigo.gd` |
| Moedas sem fim com o devoto | a oferenda podia ser pedida quantas vezes se quisesse | `vila/perigo.gd` |
| Uma pedra valia por duas ou três | cada arremesso errado deixava uma ligação esperando | `vila/objeto_solto.gd` |

## A conta dos doentes, linha a linha

```gdscript
func doentes_por_dia() -> int:
	return PACIENTES_POR_DIA + cidades_abertas - 1


func tem_paciente() -> bool:
	return atendidos_hoje < vagas
```

- **`doentes_por_dia`** faz a conta: 2 por dia, mais 1 para cada cidade além da primeira. Com 2 cidades, 2 + 2 - 1 = 3.
- **`vagas`** guarda o resultado dessa conta, feita uma vez só, em `dormir()`.
- **`tem_paciente`** compara com o número guardado. Antes, refazia a conta na hora: às 19h, uma dança dava
  1 de fama, a cidade abria, 2 < 2 (falso) virava 2 < 3 (verdadeiro), e o jogo esperava um doente que já não existia.

Em engenharia de dados isto se chama **tirar uma foto** (*snapshot*): quem usa um número o dia inteiro
guarda o valor da manhã, em vez de ler uma fonte que muda no meio do caminho.

## Guardar sem risco, linha a linha

```gdscript
	var novo := arquivo + ".novo"
	var saida := FileAccess.open(novo, FileAccess.WRITE)
	saida.store_var(tudo)
	var erro := saida.get_error()
	saida.close()
	if erro == OK:
		erro = DirAccess.rename_absolute(novo, arquivo)
```

- **Linhas 1 e 2:** abre um arquivo ao lado, e não o de verdade.
- **Linhas 3 e 4:** escreve tudo e pergunta se deu erro, como disco cheio.
- **Linha 5:** fecha, para o que está na memória ir para o disco.
- **Linhas 6 e 7:** só agora troca o nome. Se o jogo morrer antes disto, a partida antiga continua inteira.

É a **escrita atômica**: ou acontece inteira, ou não acontece. Bancos de dados e lakehouses usam a mesma ideia.

## O robô

```powershell
godot --headless --path . --fixed-fps 60 --script res://testes/robo.gd -- 3
```

O `3` é a **semente** do sorteio. Ele vai até um alvo sorteado, aperta um botão qualquer e anota as últimas doze ações.
Reclama se o controle não volta em 40 segundos de jogo, se o dinheiro fica negativo ou se o médico cai do mundo.
Todo `SCRIPT ERROR` que o Godot escreve também conta como falha.

## Por que o doutor subia no telhado

A forma que bate nas coisas, em volta do doutor, é uma **cápsula**: um cilindro com meia bola em cada ponta.
Quando ela encosta em algo, a física calcula a **normal**, uma seta de tamanho 1 que aponta para fora da superfície.
O `move_and_slide` tira da velocidade a parte que entra na superfície:

> v nova = v − (v · n) × n

O `·` é o **produto escalar**: multiplique posição por posição e some. Veja com a normal inclinada de uma superfície redonda:

- v = (6, 0): correndo a 6 m/s para a frente, sem subir.
- n = (−0,8; 0,6): aponta para trás e um pouco para cima.
- v · n = 6 × (−0,8) + 0 × 0,6 = −4,8
- v nova = (6, 0) + 4,8 × (−0,8; 0,6) = (2,16; **2,88**)

Ele passou a subir 2,88 metros por segundo. Quanto mais rápido, mais sobe: a conta é proporcional a v.
No teste, correndo contra os objetos da rua, ele chegou a 4,42 metros, a altura do telhado.

O conserto está em `vila/jogador.gd`:

```gdscript
func _ready() -> void:
	axis_lock_linear_y = true
...
	global_position.y = 0.0
	velocity = no_chao
	move_and_slide()
```

- **`axis_lock_linear_y = true`:** trava o eixo vertical. A subida de 2,88 é jogada fora.
- **`global_position.y = 0.0`:** o chão do jogo inteiro é plano, na altura zero, então a altura certa é sempre essa.
- **`velocity = no_chao`:** a gravidade saiu, porque ninguém mais sai do chão.

Se um dia o mapa tiver morro ou escada de verdade, esta regra precisa mudar.
