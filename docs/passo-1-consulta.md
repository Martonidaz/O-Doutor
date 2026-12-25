# Passo 1: a primeira consulta, linha a linha

> **Atualização:** desde o [passo 6](passo-6-casa-e-doencas.md), `regras/consulta.gd` virou `regras/doencas.gd`, com cinco doenças. A conta explicada aqui é a mesma, com duas doenças em vez de cinco.

Um paciente (Tonho), uma doença (maleita, o nome antigo da malária) e três escolhas.
Os números foram inventados para o jogo e não servem como informação médica.

## Como rodar

1. No Godot 4.8, abra o projeto que está em `jogo/`.
2. Abra `telas/consulta.tscn` e aperte **F6** (o F5 agora abre a [vila em 3D](passo-2-vila.md)). Dá para jogar com o mouse ou com as setas e Enter.
3. Cada escolha acrescenta uma linha em `dados/bronze/consultas.jsonl`, na raiz do repositório.

Para rodar os testes sem abrir janela, use o terminal na pasta onde está o `project.godot`
(troque `godot` pelo caminho do seu executável, se ele não estiver no PATH):

```
godot --headless --path . --script res://testes/testar.gd
```

## Onde fica cada coisa

| Arquivo | Responsabilidade |
|---|---|
| `textos/consulta.json` | Todas as falas, o lugar e a época. Para mudar a ambientação, mude só aqui. |
| `regras/consulta.gd` | A matemática e as consequências. Não sabe que existe uma tela. |
| `registro/diario.gd` | Grava as decisões no arquivo de dados. |
| `telas/consulta.tscn` | O desenho da tela: textos e botões. |
| `telas/consulta.gd` | Liga os botões às regras e ao diário. |
| `testes/testar.gd` | Confere regras e gravação. |

É a mesma ideia de um pipeline: cada parte faz uma coisa, e dá para testar a regra sem abrir o jogo.

## A matemática, do zero

### Probabilidade é contar

"30% dos febris têm maleita" quer dizer: **em 100 pessoas com febre, 30 têm maleita e 70 têm outra febre**.
O computador guarda 30% como `0.30`, porque 30 ÷ 100 = 0,30.

### A pista

O calafrio dia sim, dia não é uma pista, mas não é uma prova:

- de cada 100 pessoas **com** maleita, 90 têm esse calafrio (0,90);
- de cada 100 pessoas **sem** maleita, 20 também têm (0,20).

### Bayes: olhar só para quem tem a mesma pista

Volte às 100 pessoas com febre:

| | Com calafrio | Sem calafrio | Total |
|---|---:|---:|---:|
| Com maleita | 30 × 0,90 = **27** | 30 × 0,10 = **3** | 30 |
| Outra febre | 70 × 0,20 = **14** | 70 × 0,80 = **56** | 70 |
| Total | **41** | **59** | 100 |

Tonho tem o calafrio. Então ele é uma das 41 pessoas da primeira coluna, e 27 delas têm maleita:

> 27 ÷ 41 = 0,6585..., ou **66%**

Se ele não tivesse o calafrio, estaria entre as 59 da segunda coluna:

> 3 ÷ 59 = 0,0508..., ou **5%**

Isso é o teorema de Bayes. A fórmula dos livros diz o mesmo:

```
P(maleita | calafrio) =          P(maleita) × P(calafrio | maleita)
                        ---------------------------------------------------------
                        P(maleita) × P(calafrio | maleita) + P(outra) × P(calafrio | outra)

                      = (0,30 × 0,90) / (0,30 × 0,90 + 0,70 × 0,20)
                      = 0,27 / 0,41
                      = 0,6585...
```

`P(A | B)` se lê "a probabilidade de A, sabendo que B aconteceu".

**O erro mais comum** é achar que a chance é 90%. Os 90% respondem "se tem maleita, tem calafrio?".
O médico precisa do contrário: "se tem calafrio, tem maleita?". São perguntas diferentes, com respostas diferentes.

### Valor esperado: vale a pena arriscar?

Valor esperado é a média do que você ganharia se repetisse a mesma decisão muitas vezes.
Multiplique cada resultado pela chance dele e some. Para tratar com 66% de chance:

- dinheiro: 0,66 × 6 + 0,34 × (−4) = **+2,6**
- honra: 0,66 × 10 + 0,34 × (−5) = **+4,9**

| Escolha | Dinheiro (com calafrio) | Honra (com calafrio) | Dinheiro (sem calafrio) | Honra (sem calafrio) |
|---|---:|---:|---:|---:|
| Tratar | +2,6 | +4,9 | −3,5 | −4,2 |
| Admitir | 0 | +3 | 0 | +3 |
| Tônico | +12 | −16,6 | +12 | −10,5 |

O dilema está nesta tabela: **o tônico sempre paga mais e sempre custa honra**. Entre as duas escolhas
honestas, a melhor depende da pista.

A partir de que chance `p` tratar rende mais honra do que admitir?

```
10p − 5(1 − p) > 3      honra média de tratar maior que a de admitir
10p − 5 + 5p   > 3      abrindo os parênteses
15p            > 8      somando 5 dos dois lados
p              > 0,533  dividindo por 15
```

Acima de 53%, trate. Com calafrio (66%) compensa; sem calafrio (5%), não.

## `regras/consulta.gd`

| Código | O que faz |
|---|---|
| `extends RefCounted` | O script é um objeto simples, sem lugar na tela. O Godot o apaga da memória quando ninguém mais o usa. |
| `const CHANCE_INICIAL := 0.30` | `const` é um valor que nunca muda. `:=` cria e deixa o Godot deduzir o tipo (aqui, `float`, número com casas decimais). |

### `chance_de_maleita`

| Código | O que faz |
|---|---|
| `static func chance_de_maleita(tem_calafrio: bool) -> float:` | `static`: pode ser chamada sem criar um objeto. Recebe verdadeiro ou falso e devolve um número decimal. |
| `var sinal_se_doente := CALAFRIO_SE_DOENTE if tem_calafrio else 1.0 - CALAFRIO_SE_DOENTE` | Com calafrio usa 0,90. Sem calafrio usa o que falta para 1, que é 0,10. |
| `var sinal_se_outra := ...` | O mesmo para quem tem outra febre: 0,20 ou 0,80. |
| `var doentes_com_sinal := CHANCE_INICIAL * sinal_se_doente` | 0,30 × 0,90 = 0,27: as 27 pessoas da tabela. |
| `var outros_com_sinal := (1.0 - CHANCE_INICIAL) * sinal_se_outra` | 0,70 × 0,20 = 0,14: as 14 pessoas. |
| `return doentes_com_sinal / (doentes_com_sinal + outros_com_sinal)` | 0,27 ÷ 0,41 = 0,6585. |

### `sortear_paciente`

| Código | O que faz |
|---|---|
| `var doente := dado.randf() < CHANCE_INICIAL` | `randf()` sorteia um número entre 0 e 1. Ele cai abaixo de 0,30 em 30% das vezes. |
| `var chance_do_calafrio := ...` | A chance da pista depende da verdade que acabou de ser sorteada. |
| `return {"doente": ..., "calafrio": ...}` | Devolve um dicionário, pares de nome e valor, como o `dict` do Python. |

A ordem importa: primeiro a verdade, depois a pista. O jogador vê na ordem contrária e precisa voltar da pista para a verdade. Bayes é esse caminho de volta.

### `resolver`

| Código | O que faz |
|---|---|
| `match acao:` | Compara `acao` com cada opção abaixo, como o `match` do Python. |
| `if doente: return {"acertou": true, "dinheiro": 6, "honra": 10}` | O paciente paga 10 e o quinino custou 4: 10 − 4 = 6. |
| `return {"acertou": false, "dinheiro": -4, "honra": -5}` | Só chega aqui se não era maleita. Ninguém paga, e o quinino foi gasto. |
| `"acertou": null` | Em "admitir" nenhum remédio foi dado. `null` significa "não se aplica", que é diferente de "errou". |
| `-20 if doente else -10` | O tônico tira 10 de honra, ou 20 se a pessoa estava mesmo com maleita. |
| `push_error(...)` | Se chegar uma ação que não existe, mostra um erro no painel do Godot. |

## `registro/diario.gd`

### `criar_evento`

| Código | O que faz |
|---|---|
| `Crypto.new().generate_random_bytes(16).hex_encode()` | Sorteia 16 bytes e os escreve como 32 letras e números. São 2¹²⁸ combinações, então repetir é praticamente impossível. |
| `"dia": dia, ...` | Os outros campos. `dinheiro` e `honra` são **a mudança causada pela decisão**, não o saldo, e por isso o dbt pode somá-los. |

### `gravar`

| Código | O que faz |
|---|---|
| `DirAccess.make_dir_recursive_absolute(...)` | Cria `dados/bronze` se ela ainda não existir. |
| `if erro != OK: return erro` | Se não deu, para aqui e avisa quem chamou. |
| `FileAccess.READ_WRITE if existe else FileAccess.WRITE` | `WRITE` apaga o conteúdo do arquivo. Por isso só é usado quando o arquivo ainda não existe. |
| `if arquivo == null:` | `open` devolve `null` quando falha, por exemplo sem permissão. |
| `arquivo.seek(tamanho - 1)` | Vai até o último byte. |
| `arquivo.get_8() != 10` | Lê esse byte. 10 é o código da quebra de linha; se for outro, falta a quebra. |
| `arquivo.seek_end()` | Vai para o fim, para acrescentar em vez de sobrescrever. |
| `JSON.stringify(evento, "", false) + "\n"` | Transforma o dicionário em texto de uma linha só, na ordem combinada, e pula a linha. |
| `arquivo.flush()` | Manda gravar no disco agora. |

JSONL é isso: um JSON por linha. Acrescentar uma linha não exige reler o arquivo, e é por isso que o formato aparece tanto na camada bronze.

### `caminho_padrao` e `caminho_a_partir_de`

| Código | O que faz |
|---|---|
| `ProjectSettings.globalize_path("res://")` | `res://` é o apelido da pasta do projeto. Aqui vira o caminho real no Windows. |
| `while pasta != "" and pasta != pasta.get_base_dir():` | Repete até acabar o caminho. `get_base_dir()` é "a pasta de cima", e a pasta de cima de `C:/` é ela mesma. |
| `if ...exists(git):` | A pasta que contém `.git` é a raiz do repositório. |
| `pasta = pasta.get_base_dir()` | Não achou? Sobe um nível e tenta de novo. |
| `return DIARIO_DO_JOGADOR` | Acabaram as pastas e não havia repositório: é o caso de um amigo com o jogo exportado. Grava em `user://consultas.jsonl`. |

`user://` é o apelido da pasta de dados que o Godot reserva para cada jogo. No Windows, ela fica em `%APPDATA%\Godot\app_userdata\O Doutor da Vila`. O jogo hoje se chama O Doutor, mas a pasta guarda o nome antigo de propósito: `config/custom_user_dir_name`, em `project.godot`, prende o caminho para ninguém perder a partida. O arquivo fica só no computador de quem jogou: nada é enviado.

A busca ficou separada em `caminho_a_partir_de(inicio)` para o teste poder passar uma pasta sem repositório.

**Para juntar as decisões de um amigo às suas:** peça o `consultas.jsonl` dele, copie as linhas para o fim de `dados/bronze/consultas.jsonl` e rode `dbt build`. O `id_evento` é sorteado, então as linhas dele não se confundem com as suas, e a camada prata descarta uma linha copiada duas vezes.

## `telas/consulta.gd`

| Código | O que faz |
|---|---|
| `extends Control` | `Control` é a base de tudo que é interface no Godot. |
| `const Consulta = preload("res://regras/consulta.gd")` | Carrega o outro script, como um `import`. |
| `var dado := RandomNumberGenerator.new()` | O "dado" do jogo. O Godot já o inicia com uma semente diferente a cada partida. |
| `@onready var historia: Label = %Historia` | `%Historia` busca o nó com esse nome na cena. `@onready` espera a cena estar montada. |

| Função | O que faz, na ordem das linhas |
|---|---|
| `_ready` | O Godot a chama uma vez, quando a tela abre. Lê o JSON de textos, preenche os títulos e botões e liga cada botão à sua função. `escolher.bind("tratar")` quer dizer "quando clicar, chame `escolher` com a palavra tratar". No fim, chama `comecar`. |
| `comecar` | Sorteia um paciente, escolhe a fala que combina com a pista, junta os três textos com uma linha em branco, mostra os botões e esconde o resultado. `grab_focus` põe a seleção no primeiro botão, para o teclado funcionar. |
| `escolher` | Pede o efeito às regras, avisa a `Partida` ([passo 3](passo-3-consequencias.md)) e mostra só o que acontece na hora. `%+d` escreve o número com sinal. Troca os botões pelo resultado e manda gravar. |
| `registrar` | Grava no arquivo de `caminho_do_diario`. Se algo falhar, mostra um aviso na tela, para nenhum dado sumir em silêncio. |
| `texto_do_caderno` | Refaz a tabela das 100 pessoas com as constantes das regras. `roundi` arredonda para inteiro, e `%%` escreve um `%` de verdade. |

## `testes/testar.gd`

`conferir(nome, obtido, esperado)` compara dois valores e conta as falhas.
O teste mais interessante sorteia 20.000 pacientes e, entre os que têm calafrio, conta quantos têm maleita.
O resultado fica perto de 66%, ou seja, a simulação concorda com a fórmula.
Quando você duvidar de uma conta de probabilidade, simular é um ótimo jeito de conferir.

## Para experimentar

1. Mude `CHANCE_INICIAL` para `0.01`, como se a maleita fosse rara. O calafrio ainda convence?
   Faça a tabela no papel antes de rodar. Alguns testes vão falhar, porque eles guardam os números atuais.
2. Mude o dinheiro do tônico. A partir de que valor você, jogando, para de sentir a tentação?
