// Escrito por ferramentas/gd_para_cpp.py a partir de regras/xadrez.gd. Não edite aqui: mude lá e rode o programa de novo.
#include "Jogo/Xadrez.h"


namespace doutor {

// As regras do xadrez e um adversário que calcula. Só números: quem desenha é telas/xadrez.gd.
// 
// O tabuleiro é uma lista de 64 casas. A casa 0 é a8, no alto à esquerda, e a 63 é h1.
// Cada peça é um número: 1 peão, 2 cavalo, 3 bispo, 4 torre, 5 dama, 6 rei.
// As brancas são positivas e as pretas são negativas: -5 é a dama preta. Vazio é 0.

Var Xadrez::PEAO;
Var Xadrez::CAVALO;
Var Xadrez::BISPO;
Var Xadrez::TORRE;
Var Xadrez::DAMA;
Var Xadrez::REI;
Var Xadrez::FUNDO;
// Quanto vale cada peça, em centésimos de peão. O rei não tem preço: perdê-lo é perder.
Var Xadrez::VALOR;
Var Xadrez::MATE;
Var Xadrez::RETAS;
Var Xadrez::DIAGONAIS;
Var Xadrez::EM_L;
Var Xadrez::CALMA_DEMAIS;

// Dá o valor de cada tabela. Uma tabela pode usar a de outro arquivo, então ele se prepara antes.
void Xadrez::preparar() {
	static bool pronto = false;
	if (pronto) {
		return;
	}
	pronto = true;
	PEAO = 1;
	CAVALO = 2;
	BISPO = 3;
	TORRE = 4;
	DAMA = 5;
	REI = 6;
	FUNDO = Var::lista({TORRE, CAVALO, BISPO, DAMA, REI, BISPO, CAVALO, TORRE});
	VALOR = Var::lista({0, 100, 320, 330, 500, 900, 0});
	MATE = 100000;
	RETAS = Var::lista({Var::vector2i(1, 0), Var::vector2i(-1, 0), Var::vector2i(0, 1), Var::vector2i(0, -1)});
	DIAGONAIS = Var::lista({Var::vector2i(1, 1), Var::vector2i(1, -1), Var::vector2i(-1, 1), Var::vector2i(-1, -1)});
	EM_L = Var::lista({
		Var::vector2i(1, 2),
		Var::vector2i(2, 1),
		Var::vector2i(-1, 2),
		Var::vector2i(-2, 1),
		Var::vector2i(1, -2),
		Var::vector2i(2, -1),
		Var::vector2i(-1, -2),
		Var::vector2i(-2, -1)
	});
	CALMA_DEMAIS = 100;
}

// 50 lances de cada um sem captura nem peão dão empate
// 1 são as brancas, -1 as pretas
// quatro interruptores: 1 e 2 das brancas (lado do rei, da dama), 4 e 8 das pretas
// a casa que um peão acabou de pular, onde ele pode ser tomado
// meio-lances sem captura nem peão
// quantas vezes cada posição já apareceu
Var Xadrez::nova() {
	Var jogo = novo<Xadrez>();
	jogo.at("casas").resize(64);
	for (Var x : cada(8)) {
		jogo.at("casas")[x] = -FUNDO.at(x);
		jogo.at("casas")[8 + x] = -PEAO;
		jogo.at("casas")[48 + x] = PEAO;
		jogo.at("casas")[56 + x] = FUNDO.at(x);
	}
	jogo.at("vistas")[jogo.chama("assinatura", {})] = 1;
	return jogo;
}

// Lê a notação FEN, a mesma dos livros e dos programas de xadrez. Serve aos testes.
Var Xadrez::de_texto(Tex fen) {
	Var jogo = novo<Xadrez>();
	jogo.at("casas").resize(64);
	Fixo partes = fen.split(" "_t);
	Fixo casa = 0;
	for (Var letra : cada(partes.at(0))) {
		if (letra == "/"_t) {
			continue;
		}
		if (letra.is_valid_int()) {
			casa += Int(letra);
			continue;
		}
		Fixo peca = " pnbrqk"_t.find(letra.to_lower());
		jogo.at("casas")[casa] = (letra == letra.to_upper() ? Var(peca) : Var(-peca));
		casa += 1;
	}
	jogo["vez"] = (partes.at(1) == "w"_t ? Var(1) : Var(-1));
	jogo["roques"] = 0;
	for (Var i : cada(4)) {
		if (partes.at(2).contem("KQkq"_t.at(i))) {
			jogo["roques"] |= 1 << i;
		}
	}
	if (partes.at(3) != "-"_t) {
		jogo["passagem"] = "abcdefgh"_t.find(partes.at(3).at(0)) + 8 * (8 - Int(partes.at(3).at(1)));
	}
	jogo.at("vistas")[jogo.chama("assinatura", {})] = 1;
	return jogo;
}

Var Xadrez::copia() {
	Var outra = novo<Xadrez>();
	outra["casas"] = casas.duplicate();
	outra["vez"] = vez;
	outra["roques"] = roques;
	outra["passagem"] = passagem;
	outra["calma"] = calma;
	return outra;
}

// Duas posições são a mesma quando as peças, a vez e os direitos são os mesmos.
Int Xadrez::assinatura() {
	return hash_(Var::lista({casas, vez, roques, passagem}));
}

// --- Os lances ---------------------------------------------------------------
// Um lance é [de, para, promove]. "promove" é a peça em que o peão se transforma, ou 0.
// Primeiro vêm todos os movimentos; depois saem os que deixam o próprio rei em xeque.
Var Xadrez::lances() {
	return movimentos().filter(funcao([=, this](Var lance) -> Var {
		Fixo depois = copia();
		depois.chama("mover", {lance});
		return !depois.chama("atacada", {depois.chama("onde_esta_o_rei", {vez}), -vez});
	}));
}

Var Xadrez::lances_de(Int casa) {
	return lances().filter(funcao([=](Var lance) -> Var { return lance.at(0) == casa; }));
}

Var Xadrez::movimentos(Bol so_capturas) {
	Fixo lista = Var::lista({});
	for (Var casa : cada(64)) {
		Fixo peca = casas.at(casa) * vez;
		if (peca <= 0) {
			continue;
		}
		if (const Var caso_ = peca; true) {
			if (caso_ == PEAO) {
				do_peao(casa, lista, so_capturas);
			} else if (caso_ == CAVALO) {
				andar(casa, EM_L, 1, lista, so_capturas);
			} else if (caso_ == BISPO) {
				andar(casa, DIAGONAIS, 7, lista, so_capturas);
			} else if (caso_ == TORRE) {
				andar(casa, RETAS, 7, lista, so_capturas);
			} else if (caso_ == DAMA) {
				andar(casa, RETAS, 7, lista, so_capturas);
				andar(casa, DIAGONAIS, 7, lista, so_capturas);
			} else if (caso_ == REI) {
				andar(casa, RETAS, 1, lista, so_capturas);
				andar(casa, DIAGONAIS, 1, lista, so_capturas);
				if (!so_capturas) {
					rocar(casa, lista);
				}
			}
		}
	}
	return lista;
}

// Anda em cada direção até bater em algo: na borda, numa peça sua ou numa do outro, que é tomada.
void Xadrez::andar(Int casa, Var direcoes, Int alcance, Var lista, Bol so_capturas) {
	for (Var direcao : cada(direcoes)) {
		Fixo x = casa % 8;
		Fixo y = casa / 8;
		for (Var passo : cada(alcance)) {
			x += direcao.at("x");
			y += direcao.at("y");
			if (x < 0 || x > 7 || y < 0 || y > 7) {
				break;
			}
			Fixo alvo = casas.at(y * 8 + x) * vez;
			if (alvo > 0) {
				break;
			}
			if (alvo < 0 || !so_capturas) {
				lista.append(Var::lista({casa, y * 8 + x, 0}));
			}
			if (alvo < 0) {
				break;
			}
		}
	}
}

void Xadrez::do_peao(Int casa, Var lista, Bol so_capturas) {
	Fixo frente = casa - 8 * vez;  // as brancas sobem no tabuleiro, e subir é diminuir o número
	Fixo x = casa % 8;
	if (casas.at(frente) == 0 && (!so_capturas || Var::lista({0, 7}).contem(frente / 8))) {
		avancar(casa, frente, lista);
		Fixo saida = (vez == 1 ? Var(6) : Var(1));
		if ((casa / 8) == saida && casas.at(frente - 8 * vez) == 0 && !so_capturas) {
			lista.append(Var::lista({casa, frente - 8 * vez, 0}));
		}
	}
	for (Int lado : cada(Var::lista({-1, 1}))) {
		if (Var(x + lado) < 0 || Var(x + lado) > 7) {
			continue;
		}
		Fixo alvo = frente + lado;
		if (Var(casas.at(alvo) * vez) < 0 || alvo == passagem) {
			avancar(casa, alvo, lista);
		}
	}
}

// Na última fileira o peão vira outra peça, e cada escolha é um lance.
void Xadrez::avancar(Int de, Int para, Var lista) {
	if (Var::lista({0, 7}).contem(para / 8)) {
		for (Int peca : cada(Var::lista({DAMA, TORRE, BISPO, CAVALO}))) {
			lista.append(Var::lista({de, para, peca}));
		}
	} else {
		lista.append(Var::lista({de, para, 0}));
	}
}

// O rei anda duas casas e a torre pula por cima. Ele não pode sair de um xeque nem passar por um.
void Xadrez::rocar(Int casa, Var lista) {
	Fixo direitos = (vez == 1 ? Var(roques) : Var(roques >> 2));
	if (Var(direitos & 3) == 0 || casa != (vez == 1 ? Var(60) : Var(4)) || atacada(casa, -vez)) {
		return;
	}
	if ((direitos & 1) && casas.at(casa + 1) == 0 && casas.at(casa + 2) == 0 && !atacada(casa + 1, -vez)) {
		lista.append(Var::lista({casa, casa + 2, 0}));
	}
	if ((direitos & 2) && casas.at(casa - 1) == 0 && casas.at(casa - 2) == 0 && casas.at(casa - 3) == 0 && !atacada(casa - 1, -vez)) {
		lista.append(Var::lista({casa, casa - 2, 0}));
	}
}

// Alguma peça da cor "quem" pode chegar a esta casa? A conta sai da casa para fora, como se
// ela atirasse em todas as direções: se um cavalo dali alcança um cavalo de lá, ele a ataca.
Bol Xadrez::atacada(Int casa, Int quem) {
	Fixo x = casa % 8;
	Fixo y = casa / 8;
	for (Var salto : cada(EM_L)) {
		if (em(x + salto.at("x"), y + salto.at("y")) == (CAVALO * quem)) {
			return true;
		}
	}
	for (Int lado : cada(Var::lista({-1, 1}))) {
		if (em(x + lado, y + quem) == (PEAO * quem)) {
			return true;
		}
	}
	for (Bol reto : cada(Var::lista({true, false}))) {
		for (Var direcao : cada((reto ? Var(RETAS) : Var(DIAGONAIS)))) {
			for (Var passo : cada(range_(1, 8))) {
				Fixo achou = em(x + direcao.at("x") * passo, y + direcao.at("y") * passo) * quem;
				if (achou == 0) {
					continue;
				}
				if (achou == DAMA || achou == (reto ? Var(TORRE) : Var(BISPO)) || (achou == REI && passo == 1)) {
					return true;
				}
				break;
			}
		}
	}
	return false;
}

// Fora do tabuleiro devolve 99, que não é peça de ninguém e faz a busca parar.
Int Xadrez::em(Int x, Int y) {
	return (x >= 0 && x < 8 && y >= 0 && y < 8 ? Var(casas.at(y * 8 + x)) : Var(99));
}

Int Xadrez::onde_esta_o_rei(Int cor) {
	return casas.find(REI * cor);
}

Bol Xadrez::em_xeque() {
	return atacada(onde_esta_o_rei(vez), -vez);
}

// Muda as peças de lugar, sem perguntar se pode.
void Xadrez::mover(Var lance) {
	Int de = lance.at(0);
	Int para = lance.at(1);
	Fixo peca = casas.at(de);
	Fixo tipo = absi_(peca);
	calma = (tipo == PEAO || casas.at(para) != 0 ? Var(0) : Var(calma + 1));
	if (tipo == PEAO && para == passagem) {
		casas[para + 8 * vez] = 0;  // o peão tomado de passagem está ao lado, e não na casa de chegada
	}
	passagem = (tipo == PEAO && absi_(de - para) == 16 ? Var(Var(de + para) / 2) : Var(-1));
	if (tipo == REI && absi_(de - para) == 2) {
		Fixo canto = (para > de ? Var(para + 1) : Var(para - 2));
		casas[Var(de + para) / 2] = casas.at(canto);
		casas[canto] = 0;
	}
	casas[para] = (lance.at(2) ? Var(Int(lance.at(2)) * vez) : Var(peca));
	casas[de] = 0;
	// Quem mexe o rei ou a torre, ou perde a torre, perde o direito de rocar daquele lado.
	for (Var canto : cada(Var::lista({Var::lista({63, 1}), Var::lista({56, 2}), Var::lista({7, 4}), Var::lista({0, 8}), Var::lista({60, 3}), Var::lista({4, 12})}))) {
		if (de == canto.at(0) || para == canto.at(0)) {
			roques &= ~Int(canto.at(1));
		}
	}
	vez = -vez;
}

// O lance de verdade: move e anota a posição, para contar as repetições.
void Xadrez::jogar(Var lance) {
	mover(lance);
	Fixo aqui = assinatura();
	vistas[aqui] = vistas.get(aqui, 0) + 1;
}

// "" enquanto há jogo. Depois "mate" (perde quem está na vez) ou "empate".
Tex Xadrez::fim() {
	if (lances().is_empty()) {
		return (em_xeque() ? Var("mate"_t) : Var("empate"_t));
	}
	if (calma >= CALMA_DEMAIS || vistas.get(assinatura(), 0) >= 3 || faltam_pecas()) {
		return "empate"_t;
	}
	return ""_t;
}

// Só com os reis, ou com um cavalo ou bispo a mais, ninguém consegue dar mate.
Bol Xadrez::faltam_pecas() {
	Fixo miudas = 0;
	for (Var peca : cada(casas)) {
		if (const Var caso_ = absi_(peca); true) {
			if (caso_ == PEAO || caso_ == TORRE || caso_ == DAMA) {
				return false;
			} else if (caso_ == CAVALO || caso_ == BISPO) {
				miudas += 1;
			}
		}
	}
	return miudas <= 1;
}

// --- O adversário ------------------------------------------------------------
// Quanto a posição vale para quem está na vez: as peças, mais um pouco por estar no meio.
Int Xadrez::avaliar() {
	Fixo soma = 0;
	for (Var casa : cada(64)) {
		Fixo peca = casas.at(casa);
		if (peca == 0) {
			continue;
		}
		Fixo tipo = absi_(peca);
		Fixo cor = signi_(peca);
		Fixo x = casa % 8;
		Fixo y = casa / 8;
		Fixo subiu = (cor == 1 ? Var(6 - y) : Var(y - 1));  // quantas fileiras o peão já andou
		Fixo centro = 6 - absi_(Var(2 * x) - 7) / 2 - absi_(Var(2 * y) - 7) / 2;  // de 0, no canto, a 6, no meio
		Fixo lugar = 0;
		if (const Var caso_ = tipo; true) {
			if (caso_ == PEAO) {
				lugar = Var(subiu * subiu) * 2 + (Var::lista({3, 4}).contem(x) && subiu >= 2 ? Var(12) : Var(0));
			} else if (caso_ == CAVALO) {
				lugar = Var(centro * 8) - 24;
			} else if (caso_ == BISPO) {
				lugar = Var(centro * 4) - 8;
			} else if (caso_ == DAMA) {
				lugar = centro;
			} else if (caso_ == REI) {
				lugar = Var(-centro) * 8;  // no começo e no meio do jogo, o rei se esconde
			}
		}
		soma += cor * (VALOR.at(tipo) + lugar);
	}
	return soma * vez;
}

// Escolhe um lance. "fundo" é quantos meio-lances ele olha adiante. "descuido" é a chance, de 0 a 1,
// de jogar sem pensar. "prazo" é em milésimos de segundo: quando acaba, vale o melhor até ali.
Var Xadrez::pensar(Int fundo, Flu descuido, Var dado, Int prazo) {
	Fixo opcoes = lances();
	if (opcoes.is_empty()) {
		return Var::lista({});
	}
	if (dado.chama("randf", {}) < descuido) {
		return opcoes.at(EmOrdem{[&](const Var& o1, const Var& o2) { return o1 % o2; }, dado.chama("randi", {}), opcoes.size()}.valor());
	}
	limite = Time::get_ticks_msec() + prazo;
	Var melhor = opcoes.at(0);
	// Olha 1 lance adiante, depois 2, depois 3. Assim sempre há uma resposta pronta se o tempo acabar.
	for (Var nivel : cada(range_(1, fundo + 1))) {
		ordenar(opcoes);
		opcoes.erase(melhor);
		opcoes.push_front(melhor);
		Fixo maior = Var(-MATE) * 2;
		Fixo candidato = melhor;
		for (Var lance : cada(opcoes)) {
			Fixo depois = copia();
			depois["limite"] = limite;
			depois.chama("mover", {lance});
			// A posição repetida vale zero: quem está ganhando foge dela, e quem perde a procura.
			Int nota = (vistas.get(depois.chama("assinatura", {}), 0) >= 2 ? Var(0) : Var(-depois.chama("procurar", {nivel - 1, Var(-MATE) * 2, -maior})));
			if (Time::get_ticks_msec() > limite) {
				return melhor;
			}
			if (nota > maior) {
				maior = nota;
				candidato = lance;
			}
		}
		melhor = candidato;
	}
	return melhor;
}

// Negamax com poda alfa-beta. O que é bom para mim é ruim para você, então basta trocar o sinal.
// Se um lance já é pior para o outro do que algo que ele pode evitar, o resto nem é olhado.
Int Xadrez::procurar(Int fundo, Int alfa, Int beta) {
	if (Time::get_ticks_msec() > limite) {
		return 0;
	}
	Fixo rei = onde_esta_o_rei(vez);
	if (fundo <= 0) {
		if (!atacada(rei, -vez)) {
			return acalmar(alfa, beta, 4);
		}
		fundo = 1;  // em xeque a conta não para: pode ser mate
	}
	Fixo opcoes = movimentos();
	ordenar(opcoes);
	Fixo algum = false;
	for (Var lance : cada(opcoes)) {
		Fixo depois = copia();
		depois["limite"] = limite;
		depois.chama("mover", {lance});
		if (depois.chama("atacada", {depois.chama("onde_esta_o_rei", {vez}), -vez})) {
			continue;
		}
		algum = true;
		Int nota = -depois.chama("procurar", {fundo - 1, -beta, -alfa});
		if (nota >= beta) {
			return beta;
		}
		alfa = maxi_(alfa, nota);
	}
	if (!algum) {
		return (atacada(rei, -vez) ? Var(-MATE - fundo) : Var(0));  // o mate mais próximo vale mais
	}
	return alfa;
}

// No fim da conta, segue só as capturas. Sem isto, ele tomaria um peão com a dama sem ver a resposta.
Int Xadrez::acalmar(Int alfa, Int beta, Int fundo) {
	Fixo parado = avaliar();
	if (parado >= beta || fundo == 0) {
		return (parado >= beta ? Var(mini_(parado, beta)) : Var(maxi_(alfa, parado)));
	}
	alfa = maxi_(alfa, parado);
	Fixo capturas = movimentos(true);
	ordenar(capturas);
	for (Var lance : cada(capturas)) {
		if (absi_(casas.at(lance.at(1))) == REI) {
			return beta;  // o lance anterior deixou o rei exposto: não valia
		}
		Fixo depois = copia();
		depois.chama("mover", {lance});
		Int nota = -depois.chama("acalmar", {-beta, -alfa, fundo - 1});
		if (nota >= beta) {
			return beta;
		}
		alfa = maxi_(alfa, nota);
	}
	return alfa;
}

// Primeiro as capturas de peça cara por peça barata. Quanto melhor a ordem, mais a poda corta.
void Xadrez::ordenar(Var lista) {
	Fixo notas = Var::dicio({});
	for (Var lance : cada(lista)) {
		Fixo tomada = VALOR.at(absi_(casas.at(lance.at(1))));
		notas[lance] = (tomada ? Var(Var(10 * tomada - VALOR.at(absi_(casas.at(lance.at(0))))) + 1000) : Var(0)) + VALOR.at(lance.at(2));
	}
	lista.sort_custom(funcao([=](Var a, Var b) -> Var { return notas.at(a) > notas.at(b); }));
}

// --- Palavras ----------------------------------------------------------------
Tex Xadrez::nome_da_casa(Int casa) {
	return "abcdefgh"_t.at(casa % 8) + str_(8 - casa / 8);
}

static const Classe::Registro registro_Xadrez("xadrez", {
	{"nova", [](const Args& a) -> Var { return Var(Xadrez::nova()); }},
	{"de_texto", [](const Args& a) -> Var { return Var(Xadrez::de_texto(a[0])); }},
	{"nome_da_casa", [](const Args& a) -> Var { return Var(Xadrez::nome_da_casa(a[0])); }},
	{"new", [](const Args&) -> Var { return novo<Xadrez>(); }},
}, &Xadrez::preparar);

Xadrez::Xadrez() {
	preparar();
}

static const Campos<Xadrez>& campos_Xadrez() {
	static const Campos<Xadrez> tabela = {
		{"casas", campo<&Xadrez::casas>()},
		{"vez", campo<&Xadrez::vez>()},
		{"roques", campo<&Xadrez::roques>()},
		{"passagem", campo<&Xadrez::passagem>()},
		{"calma", campo<&Xadrez::calma>()},
		{"vistas", campo<&Xadrez::vistas>()},
		{"limite", campo<&Xadrez::limite>()},
		{"PEAO", {[](const Xadrez&) -> Var { return Xadrez::PEAO; }, nullptr}},
		{"CAVALO", {[](const Xadrez&) -> Var { return Xadrez::CAVALO; }, nullptr}},
		{"BISPO", {[](const Xadrez&) -> Var { return Xadrez::BISPO; }, nullptr}},
		{"TORRE", {[](const Xadrez&) -> Var { return Xadrez::TORRE; }, nullptr}},
		{"DAMA", {[](const Xadrez&) -> Var { return Xadrez::DAMA; }, nullptr}},
		{"REI", {[](const Xadrez&) -> Var { return Xadrez::REI; }, nullptr}},
		{"FUNDO", {[](const Xadrez&) -> Var { return Xadrez::FUNDO; }, nullptr}},
		{"VALOR", {[](const Xadrez&) -> Var { return Xadrez::VALOR; }, nullptr}},
		{"MATE", {[](const Xadrez&) -> Var { return Xadrez::MATE; }, nullptr}},
		{"RETAS", {[](const Xadrez&) -> Var { return Xadrez::RETAS; }, nullptr}},
		{"DIAGONAIS", {[](const Xadrez&) -> Var { return Xadrez::DIAGONAIS; }, nullptr}},
		{"EM_L", {[](const Xadrez&) -> Var { return Xadrez::EM_L; }, nullptr}},
		{"CALMA_DEMAIS", {[](const Xadrez&) -> Var { return Xadrez::CALMA_DEMAIS; }, nullptr}},
	};
	return tabela;
}

static const Metodos<Xadrez>& metodos_Xadrez() {
	static const Metodos<Xadrez> tabela = {
		{"nova", [](Xadrez& e, const Args& a) -> Var { return Var(e.nova()); }},
		{"de_texto", [](Xadrez& e, const Args& a) -> Var { return Var(e.de_texto(a[0])); }},
		{"copia", [](Xadrez& e, const Args& a) -> Var { return Var(e.copia()); }},
		{"assinatura", [](Xadrez& e, const Args& a) -> Var { return Var(e.assinatura()); }},
		{"lances", [](Xadrez& e, const Args& a) -> Var { return Var(e.lances()); }},
		{"lances_de", [](Xadrez& e, const Args& a) -> Var { return Var(e.lances_de(a[0])); }},
		{"movimentos", [](Xadrez& e, const Args& a) -> Var { return a.size() <= 0 ? Var(e.movimentos()) : Var(e.movimentos(a[0])); }},
		{"andar", [](Xadrez& e, const Args& a) -> Var { return (e.andar(a[0], a[1], a[2], a[3], a[4]), Var()); }},
		{"do_peao", [](Xadrez& e, const Args& a) -> Var { return (e.do_peao(a[0], a[1], a[2]), Var()); }},
		{"avancar", [](Xadrez& e, const Args& a) -> Var { return (e.avancar(a[0], a[1], a[2]), Var()); }},
		{"rocar", [](Xadrez& e, const Args& a) -> Var { return (e.rocar(a[0], a[1]), Var()); }},
		{"atacada", [](Xadrez& e, const Args& a) -> Var { return Var(e.atacada(a[0], a[1])); }},
		{"em", [](Xadrez& e, const Args& a) -> Var { return Var(e.em(a[0], a[1])); }},
		{"onde_esta_o_rei", [](Xadrez& e, const Args& a) -> Var { return Var(e.onde_esta_o_rei(a[0])); }},
		{"em_xeque", [](Xadrez& e, const Args& a) -> Var { return Var(e.em_xeque()); }},
		{"mover", [](Xadrez& e, const Args& a) -> Var { return (e.mover(a[0]), Var()); }},
		{"jogar", [](Xadrez& e, const Args& a) -> Var { return (e.jogar(a[0]), Var()); }},
		{"fim", [](Xadrez& e, const Args& a) -> Var { return Var(e.fim()); }},
		{"faltam_pecas", [](Xadrez& e, const Args& a) -> Var { return Var(e.faltam_pecas()); }},
		{"avaliar", [](Xadrez& e, const Args& a) -> Var { return Var(e.avaliar()); }},
		{"pensar", [](Xadrez& e, const Args& a) -> Var { return a.size() <= 3 ? Var(e.pensar(a[0], a[1], a[2])) : Var(e.pensar(a[0], a[1], a[2], a[3])); }},
		{"procurar", [](Xadrez& e, const Args& a) -> Var { return Var(e.procurar(a[0], a[1], a[2])); }},
		{"acalmar", [](Xadrez& e, const Args& a) -> Var { return Var(e.acalmar(a[0], a[1], a[2])); }},
		{"ordenar", [](Xadrez& e, const Args& a) -> Var { return (e.ordenar(a[0]), Var()); }},
		{"nome_da_casa", [](Xadrez& e, const Args& a) -> Var { return Var(e.nome_da_casa(a[0])); }},
	};
	return tabela;
}

Var Xadrez::le(const Var& nome) const { return ler_campo(campos_Xadrez(), *this, nome); }
void Xadrez::por(const Var& nome, const Var& valor) { por_campo(campos_Xadrez(), *this, nome, valor); }
Var Xadrez::chama(const std::string& nome, const Args& a) { return chamar_metodo(metodos_Xadrez(), *this, nome, a); }
bool Xadrez::tem(const std::string& nome) const { return campos_Xadrez().count(nome) > 0; }
bool Xadrez::tem_metodo(const std::string& nome) const { return metodos_Xadrez().count(nome) > 0; }

}  // namespace doutor
