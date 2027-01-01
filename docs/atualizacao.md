# Atualizar sem reinstalar, linha a linha

O `.apk` tem uns 400 MB, quase tudo voz. De uma versão para outra muda pouco. Então o jogo instalado baixa só
**o que mudou**, guarda num pacote e o põe por cima do que já tem.

## O que o jogador vê

1. Ao abrir, o jogo pergunta ao GitHub qual é a versão mais recente. Sem internet, nada acontece.
2. Se houver uma nova, o menu mostra **Baixar a versão 0.25 (13 MB)**. Nada é baixado sem esse toque.
3. Durante a descida aparece a porcentagem, e um toque cancela. Dá para jogar enquanto isso.
4. No fim, **Versão 0.25 pronta. Feche e abra o jogo**. Na próxima abertura, ela já vale. A partida continua.

A procura pode ser desligada em **Opções > Sobre**.

## Onde isso funciona

| De onde veio o jogo | Quem atualiza |
|---|---|
| `.apk` avulso | O próprio jogo, com este mecanismo |
| Play Store | A loja. As regras proíbem o app de se atualizar por outro caminho |
| App Store | A loja. A regra 2.5.2 proíbe baixar código que mude o app |

Quem separa os casos é a marca `atualiza_sozinho`, em `custom_features`, no `export_presets.cfg`. Só a receita
"Android" a tem. **Não a ponha nas receitas das lojas.**

Regras: [Google](https://support.google.com/googleplay/android-developer/answer/16559646?hl=en) e
[Apple](https://developer.apple.com/app-store/review/guidelines/).

## Os números de versão

| Onde | O que é | Quando muda |
|---|---|---|
| `versao.txt` | a versão do jogo | em toda versão |
| `version/name`, em `export_presets.cfg` | a versão do último `.apk`, chamada aqui de **base** | só quando se gera um `.apk` |

Se os dois são iguais, é uma versão de `.apk`. Se `versao.txt` está na frente, é uma versão que chega por pacote.

O pacote é sempre a diferença até a **base**, e não até a versão anterior. Quem pulou três versões baixa um
pacote só. É como o backup **diferencial** de um banco: restaura-se o completo mais a última diferença, sem
precisar de cada passo do meio. O preço é que o pacote cresce até sair um `.apk` novo.

## Publicar uma versão

**Por pacote, o caso comum:** aumente o número em `versao.txt` e faça o merge na `main`. O GitHub Actions
(`.github/workflows/publicar-atualizacao.yml`) monta o pacote, abre o jogo com ele até a vila e publica.
Ou seja: **fazer esse merge é publicar para todo mundo.**

**Com `.apk` novo:**

1. Ponha o mesmo número em `versao.txt` e em `version/name`, e aumente `version/code`. Faça o merge.
2. Gere o `.apk` a partir da `main`, como em [celular.md](celular.md).
3. No GitHub, crie uma Release com a etiqueta `v` mais o número (`v0.24`), anexe o `.apk` e publique.

O Actions põe nessa página o aviso, e os jogos antigos passam a mostrar **Instalar a versão 0.24 pelo site**.

**Quando o `.apk` novo é obrigatório:** se mudou o `project.godot` (botões, autoloads, configurações), o
`atualizacao/atualizador.gd`, as permissões, o ícone ou a versão do Godot. Tudo isso é lido antes de o pacote
entrar. Nos dois primeiros casos o Actions percebe e para com um erro, sem publicar nada. Os outros são com você.

## O código, linha a linha

### Pôr o pacote por cima

O Godot lê os arquivos do jogo pelo caminho, como `res://regras/partida.gd`. Um pacote carregado depois
responde primeiro por esses caminhos:

```gdscript
	anotar("tentativas", tentativas + 1)
	if ProjectSettings.load_resource_pack(PACOTE):
		versao = ler_versao()
	else:
		largar()
```

- **Linha 1:** anota no disco que vai tentar, **antes** de tentar. Se o jogo cair, a anotação fica.
- **Linha 2:** põe o pacote por cima. O que ele não tem continua vindo do `.apk`.
- **Linha 3:** lê `versao.txt` de novo. Agora quem responde é o pacote, e o número é o novo.
- **Linhas 4 e 5:** se o pacote não abre, apaga.

Isso roda no `_init` do primeiro autoload da lista, antes de os outros serem carregados. É por isso que até
`partida.gd` e `som.gd` podem ser trocados.

Em SQL, seria `COALESCE(pacote.arquivo, apk.arquivo)`: o novo, se existir; senão, o original.

### Comparar versões

```gdscript
static func mais_nova(uma: String, outra: String) -> bool:
	return numeros(uma) > numeros(outra)
```

- **`numeros`** corta no ponto e converte: `"0.10"` vira `[0, 10]`.
- **`>`** entre listas compara a primeira posição e só passa à seguinte se der empate, como
  `ORDER BY parte1, parte2`.

Como texto daria errado: `"0.10" < "0.9"`, porque o caractere `1` vem antes do `9`.

### Conferir o que chegou

```gdscript
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200 or FileAccess.get_sha256(PARTE) != nova.sha256:
		DirAccess.remove_absolute(PARTE)
		passar_a(FALHOU)
		return
```

- **Linha 1:** três perguntas. A conexão terminou? O site respondeu 200, que é "deu certo"? A impressão digital bate?
- **Linhas 2 a 4:** se uma falhar, apaga e oferece tentar de novo. O jogo instalado não foi tocado.

**SHA-256** é uma função que resume um arquivo de qualquer tamanho em 256 bits. Um byte diferente muda o
resumo inteiro. Há 2²⁵⁶ resumos possíveis, cerca de 10⁷⁷, então dois arquivos diferentes com o mesmo resumo por
acaso é algo que não se espera ver. É a mesma ideia de um `checksum` entre a origem e o destino num pipeline.

O resumo protege contra arquivo estragado. Contra alguém mal-intencionado, o que protege é o endereço `https`,
fixo no código, e a sua conta do GitHub: **quem conseguir publicar no repositório consegue mudar o jogo de todo
mundo.** Deixe a verificação em duas etapas ligada.

### Voltar atrás sozinho

Um pacote com defeito poderia fechar o jogo ao abrir, e aí nem uma correção chegaria. Por isso existe a conta de tentativas:

- cada abertura com o pacote soma 1;
- ficar 10 segundos aberto, ou sair por vontade própria, zera;
- com 2 na conta, o pacote é apagado, o jogo volta à versão do `.apk` e aquela versão não é mais oferecida.

Isso só pega defeito **na abertura**. Um erro mais adiante na história se corrige publicando a versão seguinte.

### A troca do arquivo

O pacote desce como `atualizacao.parte`. Só depois de conferido vira `nova.pck`, e só na próxima abertura vira
`atualizacao.pck`. Trocar o nome é instantâneo: ou aconteceu, ou não. Nunca há um arquivo pela metade em uso.
É o mesmo cuidado de gravar numa tabela temporária e trocar no fim.

## Testar

```bash
GODOT=/caminho/do/godot ferramentas/testar_atualizacao.sh
```

Ele exporta o jogo, inventa uma versão 99.0, sobe um site de mentira no próprio computador e passa por tudo:
pacote estragado, pacote bom, código novo rodando, duas quedas seguidas e `.apk` novo por cima. Leva uns
dois minutos. No Windows, rode pelo Git Bash ou WSL.
