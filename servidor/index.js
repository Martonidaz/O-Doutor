// O servidor das salas: liga os aparelhos de quem joga junto em casas diferentes.
// Ele só repassa. Não guarda nada, não lê o que passa e não sabe as regras do jogo.

import { DurableObject } from "cloudflare:workers";
import { separar, colar } from "./carteiro.js";

const GENTE = 4; // quantos cabem numa sala, como em regras/rede.gd
const MAIOR = 512 * 1024; // bytes num pacote
const POR_SEGUNDO = 60; // pacotes de cada um. O jogo manda no máximo 20
const CODIGO = /^\/sala\/([A-HJ-NP-Z2-9]{6})$/; // sem I, O, 0 e 1, que se confundem ao ditar

// Por que a ligação acabou. O jogo traduz em rede/sala.gd.
const DONO_SAIU = 4001;
const OCUPADA = 4002;
const CHEIA = 4003;
const NAO_EXISTE = 4004;
const ABUSO = 4005;
const TIRADO = 4006;

export default {
  async fetch(pedido, ambiente) {
    const endereco = new URL(pedido.url);
    const achou = endereco.pathname.match(CODIGO);
    if (!achou) return new Response("O Doutor: servidor das salas.\n", { status: endereco.pathname === "/" ? 200 : 404 });
    if (pedido.headers.get("Upgrade") !== "websocket") return new Response("Só para o jogo.\n", { status: 426 });
    // O mesmo código leva sempre à mesma sala, venha o pedido de onde vier.
    return ambiente.SALAS.get(ambiente.SALAS.idFromName(achou[1])).fetch(pedido);
  },
};

export class Sala extends DurableObject {
  ritmo = new Map(); // de cada ligação: o segundo atual e quantos pacotes já vieram nele

  // Quem está na sala. Cada ligação leva o próprio número colado nela, e ele sobrevive se a sala cochilar.
  gente() {
    const mapa = new Map();
    for (const fio of this.ctx.getWebSockets()) {
      const numero = fio.deserializeAttachment();
      if (numero && fio.readyState === WebSocket.OPEN) mapa.set(numero, fio);
    }
    return mapa;
  }

  async fetch(pedido) {
    const [deles, meu] = Object.values(new WebSocketPair());
    const gente = this.gente();
    const dono = new URL(pedido.url).searchParams.get("papel") === "dono";
    const recusa = dono ? (gente.has(1) ? OCUPADA : 0) : !gente.has(1) ? NAO_EXISTE : gente.size >= GENTE ? CHEIA : 0;
    if (recusa) {
      meu.accept();
      meu.close(recusa);
      return new Response(null, { status: 101, webSocket: deles });
    }
    // acceptWebSocket, e não accept: assim a sala pode cochilar sem derrubar ninguém.
    this.ctx.acceptWebSocket(meu);
    let numero = 1; // no Godot, 1 é sempre o dono
    while (!dono && (numero === 1 || gente.has(numero))) numero = 2 + (crypto.getRandomValues(new Uint32Array(1))[0] % 0x7ffffff0);
    meu.serializeAttachment(numero);
    meu.send(JSON.stringify({ eu: numero, outros: [...gente.keys()] }));
    for (const fio of gente.values()) fio.send(JSON.stringify({ chegou: numero }));
    return new Response(null, { status: 101, webSocket: deles });
  }

  webSocketMessage(fio, pacote) {
    const de = fio.deserializeAttachment();
    const segundo = Math.floor(Date.now() / 1000);
    const conta = this.ritmo.get(fio);
    if (conta?.segundo === segundo) conta.quantos++;
    else this.ritmo.set(fio, { segundo, quantos: 1 });
    const tamanho = typeof pacote === "string" ? pacote.length : pacote.byteLength;
    if (this.ritmo.get(fio).quantos > POR_SEGUNDO || tamanho > MAIOR) return fio.close(ABUSO);
    const gente = this.gente();
    if (typeof pacote === "string") {
      // A única ordem por escrito é a do dono, para tirar alguém.
      const quem = de === 1 ? Number(pacote.match(/^tire (\d{1,10})$/)?.[1]) : NaN;
      if (quem !== 1) gente.get(quem)?.close(TIRADO);
      return;
    }
    const entregas = separar(pacote, de, [...gente.keys()]);
    if (entregas === null) return fio.close(ABUSO);
    for (const [quem, cartas] of entregas) gente.get(quem).send(colar(cartas));
  }

  webSocketClose(fio) {
    this.saiu(fio);
  }

  webSocketError(fio) {
    this.saiu(fio);
  }

  saiu(fio) {
    const numero = fio.deserializeAttachment();
    if (!numero) return;
    fio.serializeAttachment(0); // fechar e dar erro podem vir os dois: a despedida é uma só
    this.ritmo.delete(fio);
    for (const outro of this.gente().values()) {
      if (numero === 1) outro.close(DONO_SAIU);
      else outro.send(JSON.stringify({ partiu: numero }));
    }
  }
}
