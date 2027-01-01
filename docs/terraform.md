# O Terraform do repositório, linha a linha

O Terraform compara o que está escrito em `infra/` com o que existe no GitHub e propõe as mudanças. O jogo não precisa dele para rodar. Ele está aqui para treinar o ciclo usado no trabalho, **sem nuvem e sem custo**: só administra configurações deste repositório.

## Como ele se liga ao pipeline

O dbt e o DuckDB rodam em arquivos, sem servidor, então não há banco para o Terraform criar. A ligação é outra:

```mermaid
flowchart LR
    A[Pull request] --> B[GitHub Actions<br>roda o dbt build]
    B -->|passou ou falhou| C{Regra da main<br>criada pelo Terraform}
    C -->|passou| D[Merge liberado]
    C -->|falhou| E[Merge bloqueado]
```

- `.github/workflows/dados.yml` roda o `dbt build` em todo pull request.
- `infra/protecao.tf` pode exigir que ele passe. Essa exigência começa desligada.

## Os arquivos

### `versoes.tf`: ferramentas e conexão

- `required_version = "~> 1.17"`: aceita o Terraform 1.17 ou mais novo, mas não o 2.0.
- `required_providers`: o provider é o plugin que fala com um serviço, aqui o GitHub. `~> 6.13` segue a mesma lógica.
- `provider "github"`: `owner` é o dono do repositório. Não há chave no arquivo, porque o provider usa o login do `gh`.

### `variaveis.tf`: o que pode mudar sem editar o resto

- `repositorio`: o nome no GitHub. `default` é o valor usado quando você não informa outro.
- `exigir_pipeline`: `bool` só aceita `true` ou `false`. Começa em `false`.

### `repositorio.tf`: o repositório

- `import`: adota o repositório que já existe. `to` é o nome dele no código, e `id` é o nome no GitHub.
- `resource "github_repository" "jogo"`: o primeiro texto é o tipo, e o segundo é o apelido usado no código.
- `name`, `description`, `visibility` e `has_*`: copiam o estado atual. **`visibility = "public"` importa**: trocar por `"private"` tiraria o jogo do ar.
- `archive_on_destroy`: se alguém mandar destruir, o repositório é arquivado, e não apagado.
- `prevent_destroy`: o Terraform se recusa a executar um plano que destrua este recurso.

### `protecao.tf`: as regras da `main`

- `repository = github_repository.jogo.name`: aponta para o outro recurso. É assim que o Terraform descobre a ordem, como o `ref()` do dbt.
- `enforcement = "active"`: a regra vale de verdade.
- `conditions`: `~DEFAULT_BRANCH` é o ramo principal, qualquer que seja o nome.
- `bypass_actors`: o papel 5 é o de administrador. Você continua podendo enviar direto para a `main`, e as regras abaixo não o bloqueiam.
- `deletion` e `non_fast_forward`: impedem apagar a `main` e reescrever o histórico dela.
- `dynamic`: repete um bloco para cada item de uma lista. `var.exigir_pipeline ? [1] : []` dá uma lista com um item (o bloco aparece uma vez) ou vazia (não aparece).
- `context = "dbt build"`: o nome da verificação, igual ao `name` do job em `dados.yml`.
- `integration_id = 15368`: só aceita esse resultado se vier do GitHub Actions.

### `saidas.tf`: o que aparece no fim

- `output "endereco"`: mostra o endereço do repositório depois do `apply`.

## Rodar no Windows

Na primeira vez, instale e reabra o PowerShell:

```powershell
winget install -e --id Hashicorp.Terraform
gh auth status
```

Depois, a partir da raiz do repositório:

```powershell
git switch main
git pull
cd infra
terraform init
terraform plan
```

- `gh auth status`: confirma o login que o Terraform vai usar.
- `terraform init`: baixa o provider e confere a versão com `.terraform.lock.hcl`.
- `terraform plan`: mostra o que mudaria, **sem mudar nada**.

O esperado é `Plan: 1 to import, 1 to add, 1 to change, 0 to destroy`:

- **1 to import:** o repositório passa a ser administrado.
- **1 to add:** a regra `proteger-main`.
- **1 to change:** duas opções que só existem no Terraform (`archive_on_destroy` e `ignore_vulnerability_alerts_during_read`). Nada muda no GitHub.
- **0 to destroy:** se não for zero, pare.

Se estiver igual, aplique:

```powershell
terraform apply
terraform plan
cd ..
```

- `terraform apply`: mostra o plano de novo e só age depois que você digita `yes`.
- O segundo `plan` deve dizer `No changes`: código e realidade estão iguais.

## Exigir o pipeline

Quando quiser, troque `default = false` por `default = true` em `variaveis.tf` e rode `plan` e `apply`. Pull requests abertos antes do `dados.yml` precisam de um novo envio para a verificação rodar.

Como administrador, você ainda consegue passar por cima.

## O que não vai para o Git

`terraform.tfstate` é a memória do Terraform sobre o que ele administra, e fica só no seu computador. Se ele se perder, apague antes a regra `proteger-main` em **Settings > Rules** e rode o `apply` outra vez: o `import` recupera o repositório, mas não a regra.

Já `.terraform.lock.hcl` vai para o Git, porque fixa a versão do provider.

## O que foi conferido

`terraform validate` passou, com Terraform 1.17.3 e provider 6.13.0. O plano acima saiu de uma cópia dos dados públicos do repositório, servida por um GitHub simulado. O `plan` e o `apply` contra o GitHub de verdade ainda não foram feitos.
