// O carteiro: lê para quem é cada carta de um pacote e diz o que entregar a cada um.
// Não depende da Cloudflare, e por isso dá para testar sozinho.
//
// Um pacote é uma fila de cartas. Cada carta tem 9 bytes de envelope e depois o conteúdo:
//   4 bytes  para quem é (na ida) ou de quem é (na volta). 0 é "para todos", e -7 é "para todos menos o 7"
//   1 byte   como o jogo quer que ela viaje. O carteiro não olha
//   4 bytes  o tamanho do conteúdo

export const ENVELOPE = 9;

// Devolve um Map: número de quem recebe → lista de pedaços. Devolve null se o pacote está torto.
export function separar(pacote, de, todos) {
  const bytes = new Uint8Array(pacote);
  const vista = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  const entregas = new Map();
  let onde = 0;
  while (onde < bytes.length) {
    if (onde + ENVELOPE > bytes.length) return null;
    const para = vista.getInt32(onde, true);
    const fim = onde + ENVELOPE + vista.getUint32(onde + 5, true);
    if (fim > bytes.length) return null;
    vista.setInt32(onde, de, true); // quem recebe precisa saber de quem veio, e não para quem ia
    const carta = bytes.subarray(onde, fim);
    for (const quem of todos) {
      if (quem === de) continue;
      if (para === quem || para === 0 || (para < 0 && quem !== -para)) {
        if (!entregas.has(quem)) entregas.set(quem, []);
        entregas.get(quem).push(carta);
      }
    }
    onde = fim;
  }
  return entregas;
}

export function colar(pedacos) {
  const inteiro = new Uint8Array(pedacos.reduce((soma, pedaco) => soma + pedaco.length, 0));
  let onde = 0;
  for (const pedaco of pedacos) {
    inteiro.set(pedaco, onde);
    onde += pedaco.length;
  }
  return inteiro;
}
