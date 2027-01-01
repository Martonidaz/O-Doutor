extends SceneTree
# As contas do jogo em rede, sem abrir conexão:
#   godot --headless --path . --script res://testes/testar_rede.gd

const Regras = preload("res://regras/rede.gd")

var falhas := 0


func _init() -> void:
	testar_foto()
	testar_ficha()
	testar_busca()
	testar_endereco()
	testar_porteiras()
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func foto(x: float, giro := 0.0) -> PackedFloat32Array:
	var nova := PackedFloat32Array()
	nova.resize(Regras.TAMANHO)
	nova[Regras.X] = x
	nova[Regras.GIRO] = giro
	return nova


func testar_foto() -> void:
	conferir("no meio do tempo, está no meio do caminho", is_equal_approx(Regras.entre(foto(2), foto(4), 0.5)[Regras.X], 3.0))
	conferir("no fim do tempo, está no fim", is_equal_approx(Regras.entre(foto(2), foto(4), 1.0)[Regras.X], 4.0))
	var volta := Regras.entre(foto(0, deg_to_rad(350)), foto(0, deg_to_rad(10)), 0.5)[Regras.GIRO]
	conferir("de 350 para 10 graus, passa pelo zero", absf(wrapf(volta, -PI, PI)) < 0.001)
	conferir("mudança de lugar não vira corrida", Regras.entre(foto(0), foto(50), 0.1)[Regras.X] == 50.0)
	conferir("foto boa serve", Regras.foto_serve(foto(3)))
	conferir("foto curta não serve", not Regras.foto_serve(PackedFloat32Array([1, 2])))
	conferir("foto sem número não serve", not Regras.foto_serve(foto(NAN)) and not Regras.foto_serve(foto(INF)))
	conferir("foto fora do mundo não serve", not Regras.foto_serve(foto(1e9)))


func testar_ficha() -> void:
	var boa := Regras.conferir_ficha({"nome": "Ana", "roupa": {"roupa": "linho", "chapeu": "touca", "cabelo_grande": true}, "montaria": "jumento", "pelo": "8a8078", "onde": "rua"})
	conferir("a ficha boa passa inteira", boa.nome == "Ana" and boa.roupa.roupa == "linho" and boa.roupa.chapeu == "touca" and boa.roupa.cabelo_grande and boa.montaria == "jumento" and boa.onde == "rua")
	var ma := Regras.conferir_ficha({"nome": 7, "roupa": {"roupa": "armadura", "barba": [1], "chapeu": "pijama"}, "montaria": "dragao", "pelo": "azul", "onde": 3})
	conferir("a ficha errada vira o comum", ma.nome == "Doutor" and ma.roupa.roupa == "anselmo" and ma.roupa.barba == "limpo" and ma.roupa.chapeu == "preto" and ma.montaria == "cavalo" and ma.pelo == "6b4226" and ma.onde == "")
	conferir("sem nada, também", Regras.conferir_ficha({}).roupa.roupa == "anselmo")
	conferir("o nome é aparado", Regras.limpar_nome("  Maria\n das {nome} Dores de Olho d'Água ") == "Maria das nome D")
	conferir("nome vazio vira Doutor", Regras.limpar_nome(" \t ") == "Doutor")


func testar_busca() -> void:
	var lido := Regras.ler_anuncio(Regras.anuncio("Ana", 1, 42).to_utf8_buffer())
	conferir("o anúncio vai e volta", lido == {"nome": "Ana", "numero": "42", "mesma_versao": true, "cheia": false})
	conferir("com quatro, está cheia", Regras.ler_anuncio(Regras.anuncio("Ana", 4, 1).to_utf8_buffer()).cheia)
	for estranho: String in ["", "oi", "[1]", "{\"jogo\":\"outro\"}", "{\"jogo\":\"o-doutor\",\"versao\":\"um\"}", "x".repeat(500)]:
		conferir("não é anúncio: " + estranho.left(30), Regras.ler_anuncio(estranho.to_utf8_buffer()).is_empty())
	conferir("só os endereços de casa, o Wi-Fi primeiro", ",".join(Regras.de_casa(["127.0.0.1", "10.0.0.5", "fe80::1", "8.8.8.8", "172.40.0.1", "172.20.0.1", "192.168.0.7"])) == "192.168.0.7,10.0.0.5,172.20.0.1")
	conferir("pergunta à rede toda", "192.168.0.255" in Regras.onde_perguntar(["192.168.0.7"]))
	var portas := Regras.porta_em_porta(["127.0.0.1", "10.0.0.5", "192.168.0.7"])
	conferir("de porta em porta, só na rede do Wi-Fi e sem o próprio aparelho", portas.size() == 253
		and portas[0] == "192.168.0.1" and portas[-1] == "192.168.0.254" and not "192.168.0.7" in portas)
	conferir("sem rede, não há porta em que bater", Regras.porta_em_porta(["127.0.0.1"]).is_empty())


func testar_endereco() -> void:
	conferir("endereço sem porta", Regras.ler_endereco(" 192.168.0.7 ") == {"onde": "192.168.0.7", "porta": Regras.PORTA})
	conferir("endereço com porta", Regras.ler_endereco("casa.exemplo:5000") == {"onde": "casa.exemplo", "porta": 5000})
	for errado: String in ["", "a b", ":80", "1.2.3.4:x", "1.2.3.4:0", "1.2.3.4:70000", "1:2:3"]:
		conferir("não é endereço: '%s'" % errado, Regras.ler_endereco(errado).is_empty())


func testar_porteiras() -> void:
	conferir("na primeira vila se vai sempre", Regras.pode_ir(0.0, 1))
	conferir("porteira fechada não se pula", not Regras.pode_ir(130.0, 1) and Regras.pode_ir(130.0, 2) and not Regras.pode_ir(265.0, 2))
	conferir("com tudo aberto se vai até o mar", Regras.pode_ir(600.0, 5) and not Regras.pode_ir(540.0, 4))
