extends SceneTree
# A música que o jogador traz: a letra, as batidas, a resposta de quem toca e os arquivos.
#   godot --headless --path . --script res://testes/testar_minhas.gd

const Regras = preload("res://regras/minhas.gd")
const Trilha = preload("res://regras/trilha.gd")
const Som = preload("res://som/minhas.gd")

var falhas := 0


func _init() -> void:
	testar_letra()
	testar_batidas()
	testar_trilha()
	testar_resposta()
	testar_arquivos()
	conferir_gravacoes()


func conferir(nome: String, deu: Variant, devia: Variant = true) -> void:
	var passou: bool = deu == devia
	print("ok     " if passou else "FALHOU ", nome, "" if passou else "   deu %s, devia %s" % [deu, devia])
	if not passou:
		falhas += 1


func testar_letra() -> void:
	var lida := Regras.ler_letra("[ar:Alguém]\r\n[00:10.50]Um\r\n[01:02.3]<01:02.3>Três <01:03.0>juntos\n[00:20.00][00:40.00] Refrão \n[00:50]\n")
	conferir("os versos saem na ordem da hora, e o refrão duas vezes", lida.letra, ["Um", "Refrão", "Refrão", "", "Três juntos"])
	conferir("com a hora em segundos", Array(lida.tempos).map(func(t: float) -> int: return roundi(t * 10.0)), [105, 200, 400, 500, 623])
	conferir("o acerto do arquivo adianta tudo", snappedf(Regras.ler_letra("[offset:+500]\n[00:10.00]Um").tempos[0], 0.01), 9.5)
	var solta := Regras.ler_letra("[Refrão]\nUm verso\n\nOutro verso\n")
	conferir("texto comum dá só os versos", solta.letra, ["Um verso", "Outro verso"])
	conferir("sem hora nenhuma", solta.tempos.size(), 0)
	var tempos := Regras.espalhar(solta.letra, 100.0)
	conferir("espalhados, cabem na música e vão em ordem", tempos[0] > 0.0 and tempos[0] < tempos[1] and tempos[1] < 100.0)
	var volta := Regras.ler_letra(Regras.escrever_lrc(["A", "B"], PackedFloat32Array([59.999, 61.25])))
	conferir("o .lrc escrito é o que se lê", [volta.letra, snappedf(volta.tempos[0], 0.01), snappedf(volta.tempos[1], 0.01)], [["A", "B"], 60.0, 61.25])
	conferir("arquivo vazio não quebra", Regras.ler_letra("").letra, [])


# Saltos de zabumba com um ruído no meio. "anda" muda o andamento aos poucos.
func ataques(bpm: float, anda := 0.0) -> Array:
	seed(7)
	var lista := PackedFloat32Array()
	lista.resize(60 * Regras.POR_SEGUNDO)
	for i in lista.size():
		lista[i] = randf() * 0.3
	var certas := PackedFloat32Array()
	var agora := 1.0
	while agora < 59.0:
		certas.append(agora)
		lista[roundi(agora * Regras.POR_SEGUNDO)] += 2.0
		agora += 60.0 / (bpm + anda * agora)
	return [lista, certas]


# Que parte das batidas certas tem uma achada a menos de 50 milésimos.
func acertos(achadas: PackedFloat32Array, certas: PackedFloat32Array) -> float:
	var bons := 0
	for certa in certas:
		for achada in achadas:
			if absf(achada - certa) < 0.05:
				bons += 1
				break
	return float(bons) / certas.size()


func testar_batidas() -> void:
	for bpm: float in [82.0, 100.0, 120.0]:
		var caso := ataques(bpm)
		var achadas := Regras.achar_batidas(caso[0])
		conferir("a %d por minuto, acha a batida (%.1f)" % [bpm, Regras.andamento(achadas)], acertos(achadas, caso[1]) > 0.95 and absf(Regras.andamento(achadas) - bpm) < 2.0)
	var anda := ataques(100.0, 0.25)  # começa a 100 e acaba a 115
	conferir("segue quem acelera", acertos(Regras.achar_batidas(anda[0]), anda[1]) > 0.9)
	var silencio := PackedFloat32Array()
	silencio.resize(3000)
	conferir("silêncio não tem batida", Regras.achar_batidas(silencio).size(), 0)
	conferir("nem um som curtinho", Regras.achar_batidas(PackedFloat32Array([1.0, 0.0])).size(), 0)


func testar_trilha() -> void:
	var minha := {"bpm": 100.0, "pulsos": PackedFloat32Array([1.0, 2.0, 2.5]), "letra": ["Um", "", "Dois"], "tempos": PackedFloat32Array([1.0, 3.0, 5.0]),
		"forca": PackedByteArray([0, 255])}
	conferir("entre duas batidas, a metade do caminho é meia", [Trilha.batida(minha, 1.5), Trilha.batida(minha, 2.25)], [0.5, 1.5])
	conferir("antes da primeira e depois da última, segue no passo", [Trilha.batida(minha, 0.0), Trilha.batida(minha, 3.0)], [-1.0, 3.0])
	conferir("o verso é o da hora", [0.5, 1.0, 3.5, 99.0].map(func(t: float) -> int: return Trilha.verso(minha, t)), [-1, 0, 1, 2])
	conferir("no verso vazio ninguém canta", [0.5, 1.5, 3.5, 5.5].map(func(t: float) -> bool: return Trilha.canta(minha, t)), [false, true, false, true])
	var do_jogo := {"bpm": 60.0, "entrada": 4, "batidas_por_verso": 2, "letra": ["Um", "Dois"]}
	conferir("as do jogo continuam como eram", [3.0, 4.5, 6.5, 9.0].map(func(t: float) -> Array: return [Trilha.verso(do_jogo, t), Trilha.canta(do_jogo, t)]),
		[[-1, false], [0, true], [1, true], [1, false]])
	minha.letra = []
	minha.erase("tempos")
	conferir("sem letra, a boca segue o som", [Trilha.boca(minha, 0.0), Trilha.boca(minha, 0.5)], [0.0, 1.0])


func testar_resposta() -> void:
	var como := func(afinidade: int, fama: int, honra: int) -> String: return Regras.resposta(Regras.acolhida(afinidade, fama, honra, 0))
	conferir("o amigo toca com gosto", como.call(45, 50, 0), "gosta")
	conferir("quem tem muita fama também consegue", como.call(0, 95, 10), "gosta")
	conferir("com alguma fama, tocam por tocar", como.call(0, 60, 0), "tanto_faz")
	conferir("sem fama, cobram", como.call(0, 40, 0), "cobra")
	conferir("com má fama e pouca honra, recusam", como.call(0, 10, -80), "recusa")
	conferir("quem é inimigo recusa sempre", Regras.resposta(100, true), "recusa")
	conferir("o preço vai de 2 a 6", [Regras.preco(1), Regras.preco(-25), Regras.preco(-200)], [2, 6, 6])
	conferir("o humor não muda no mesmo dia", Regras.sorte("forro", 3), Regras.sorte("forro", 3))
	var humores := range(200).map(func(dia: int) -> int: return Regras.sorte("forro", dia))
	conferir("e fica entre -10 e 10", [humores.min(), humores.max()], [-10, 10])


func testar_arquivos() -> void:
	conferir("letra em Latin-1", Som.decifrar(PackedByteArray([0x43, 0xE9, 0x75])), "Céu")
	conferir("letra em UTF-8", Som.decifrar("Céu".to_utf8_buffer()), "Céu")
	conferir("com a marca do Bloco de Notas", Som.decifrar(PackedByteArray([0xEF, 0xBB, 0xBF]) + "Céu".to_utf8_buffer()), "Céu")
	conferir("o endereço do Android que traz o nome", Som.nome_no_endereco("content://com.android.externalstorage.documents/document/primary%3AMusic%2FXote%20da%20alegria.mp3"), "Xote da alegria.mp3")
	conferir("e o que só traz um número", Som.nome_no_endereco("content://com.android.providers.media.documents/document/audio%3A1234"), "")
	conferir("texto não é música", Som.abrir("isto é só um texto comprido".to_utf8_buffer()), null)
	conferir("nem um .mp3 estragado", Som.abrir("ID3aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa".to_utf8_buffer()), null)


# As músicas do jogo têm andamento conhecido: servem para conferir o ouvido.
func conferir_gravacoes() -> void:
	await process_frame
	var pasta: Node = root.get_node("Som/Minhas")
	var fichas: Array = JSON.parse_string(FileAccess.get_file_as_string("res://textos/cantorias.json")).musicas
	fichas = fichas.filter(func(f: Dictionary) -> bool: return f.arquivo in ["canto_viola", "canto_pandeiro"]) + JSON.parse_string(FileAccess.get_file_as_string("res://textos/forro.json")).slice(0, 2)
	for musica: Dictionary in fichas:
		var erro: Array[String] = []
		var nome: String = pasta.guardar("teste do ouvido", FileAccess.get_file_as_bytes("res://som/arquivos/%s.ogg" % musica.arquivo), erro)
		conferir("%s entra na pasta" % musica.arquivo, nome != "" and erro.is_empty())
		var antes := Time.get_ticks_msec()
		await pasta.ouvir(nome)
		var ficha: Dictionary = pasta.ficha(nome)
		# Achar o dobro ou a metade não é erro: o pé bate em cima do mesmo jeito.
		var vezes: float = ficha.bpm / musica.bpm
		conferir("%s: %.1f por minuto, feita a %d, em %d ms, ganho %.1f" % [musica.arquivo, ficha.bpm, musica.bpm, Time.get_ticks_msec() - antes, ficha.ganho],
			[0.5, 1.0, 2.0].any(func(v: float) -> bool: return absf(vezes - v) < 0.02 * v))
		pasta.apagar(nome)
		conferir("e sai dela inteira", nome in pasta.lista() or FileAccess.file_exists(pasta.caminho_da_ouvida(nome)), false)
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)
