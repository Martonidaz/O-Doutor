import test from "node:test";
import assert from "node:assert/strict";
import { separar, colar, ENVELOPE } from "./carteiro.js";

function carta(para, texto) {
  const dentro = new TextEncoder().encode(texto);
  const bytes = new Uint8Array(ENVELOPE + dentro.length);
  const vista = new DataView(bytes.buffer);
  vista.setInt32(0, para, true);
  vista.setUint32(5, dentro.length, true);
  bytes.set(dentro, ENVELOPE);
  return bytes;
}

function ler(pedacos) {
  return pedacos.map((p) => [new DataView(p.buffer, p.byteOffset).getInt32(0, true), new TextDecoder().decode(p.subarray(ENVELOPE))]);
}

test("cada carta vai para quem ela diz, com o número de quem mandou", () => {
  const pacote = colar([carta(0, "todos"), carta(7, "só o 7"), carta(-7, "menos o 7")]);
  const entregas = separar(pacote, 1, [1, 7, 9]);
  assert.deepEqual(ler(entregas.get(7)), [[1, "todos"], [1, "só o 7"]]);
  assert.deepEqual(ler(entregas.get(9)), [[1, "todos"], [1, "menos o 7"]]);
  assert.equal(entregas.has(1), false);
});

test("pacote torto é recusado", () => {
  assert.equal(separar(new Uint8Array(4), 1, [7]), null);
  assert.equal(separar(carta(7, "cortada").subarray(0, 12).slice(), 1, [7]), null);
});
