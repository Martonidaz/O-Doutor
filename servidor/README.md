# O servidor das salas

Liga os aparelhos de quem joga junto em casas diferentes. Ele só repassa recados: não guarda nada e não sabe as regras do jogo.

## Publicar, uma vez só

1. Crie uma conta grátis em <https://dash.cloudflare.com/sign-up>.
2. Toque no botão:

   [![Publicar na Cloudflare](https://deploy.workers.cloudflare.com/button)](https://deploy.workers.cloudflare.com/?url=https://github.com/Martonidaz/o-doutor/tree/main/servidor)

3. A Cloudflare pede acesso ao seu GitHub, para guardar uma cópia desta pasta, e publica. Deixe os nomes como estão.
4. No fim aparece um endereço, como `https://o-doutor-salas.SUA-CONTA.workers.dev`. Aberto no navegador, ele responde "O Doutor: servidor das salas."
5. Esse endereço entra em `SERVIDOR`, em `regras/rede.gd`, trocando `https` por `wss`:

   ```gdscript
   const SERVIDOR := "wss://o-doutor-salas.SUA-CONTA.workers.dev"
   ```

Enquanto `SERVIDOR` está vazio, o jogo não mostra a opção da internet.

O endereço fica público, no repositório e dentro do jogo. A Cloudflare costuma criar `SUA-CONTA` a partir do e-mail: troque antes em **Workers & Pages**, **Your subdomain**. Depois da troca, o endereço novo leva alguns minutos para funcionar. Trocar com o jogo já publicado desliga a internet nas versões antigas.

Quem prefere o terminal: `npm install`, `npx wrangler login` e `npm run deploy`, nesta pasta.

## Os arquivos

| Arquivo | O que faz |
|---|---|
| `index.js` | Recebe a ligação, confere o código e junta as pessoas na mesma sala. |
| `carteiro.js` | Lê o envelope de cada recado e diz a quem entregar. |
| `wrangler.jsonc` | Diz à Cloudflare o nome e o que criar. |

### `index.js`, linha a linha

| Código | O que faz |
|---|---|
| `const CODIGO = /^...{6}$/` | Só aceita seis letras do alfabeto do jogo. O resto nem chega a uma sala. |
| `idFromName(codigo)` | O mesmo código leva sempre à mesma sala, de qualquer lugar do mundo. |
| `class Sala extends DurableObject` | Um programinha por sala, que existe enquanto há gente nela. |
| `new WebSocketPair()` | As duas pontas de um fio: uma fica aqui, e a outra vai para o aparelho. |
| `gente.has(1) ? OCUPADA : 0` | O número 1 é o dono. Dois donos com o mesmo código, não. |
| `acceptWebSocket(meu)` | A sala pode cochilar sem derrubar ninguém, e cochilando não gasta. |
| `serializeAttachment(numero)` | Cola no fio o número da pessoa. Ele continua lá depois do cochilo. |
| `quantos > POR_SEGUNDO` | Quem manda recados demais é desligado. |

## Testar

```
npm test            # o carteiro
npx wrangler dev    # o servidor inteiro, neste computador
```
