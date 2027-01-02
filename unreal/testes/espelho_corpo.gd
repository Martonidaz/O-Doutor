extends SceneTree
# Esculpe algumas pessoas, sãs e doentes, e grava os números de cada ponto.
# unreal/testes/espelho_corpo.cpp faz as mesmas pessoas em C++ e mede a diferença. Quem roda os dois é conferir.sh.
#   SAIDA=pasta godot --headless --path jogo/... --script .../espelho_corpo.gd

const Aparencia = preload("res://vila/aparencia.gd")
const Corpo = preload("res://vila/corpo.gd")
const Jeitos = preload("res://vila/jeitos.gd")
const Pessoa = preload("res://vila/pessoa.tscn")
const Quadro = preload("res://regras/quadro.gd")
# Uma doença de cada tipo de desenho, em corpos diferentes uns dos outros.
const CASOS := [["Seu Tonho", ""], ["Seu Tonho", "resfriado"], ["Dona Zefa", "disenteria"], ["Benedita", "maleita"], ["Nicolau", "gota"], ["Zé Pequeno", "enchente"],
	["Seu Tonho", "cobra"], ["Dona Zefa", "corte"], ["Nicolau", "osso"], ["Benedita", "queimadura"], ["Seu Tonho", "bala"], ["Dona Zefa", "luto"],
	["Nicolau", "lazaro"], ["Seu Tonho", "pancada"], ["Benedita", "barriga_dagua"], ["Dona Zefa", "beriberi"], ["Seu Tonho", "escorbuto"]]


func _init() -> void:
	Corpo.Rosto.detalhe = 2
	Corpo.Malha.detalhe = 2
	Corpo.proporcao = 0.8
	var saida := FileAccess.open(OS.get_environment("SAIDA") + "/corpos.bin", FileAccess.WRITE)
	await process_frame
	var nomes: Array = Aparencia.ler().pessoas.keys()
	for caso: Array in CASOS:
		var nome: String = caso[0] if caso[0] in nomes else nomes[hash(caso) % nomes.size()]
		var boneco: Node3D = Pessoa.instantiate()
		root.add_child(boneco)
		Aparencia.vestir(boneco, nome)
		await process_frame
		await process_frame
		var f := Corpo.ficha(boneco)
		var quadro := Quadro.de(caso[1], {}, 2, nome)
		if not quadro.is_empty():
			quadro.curativo = caso[0] == "Nicolau"
			f.quadro = quadro
		guardar(saida, {"nome": "%s, %s" % [nome, caso[1]], "ficha": f})
		Corpo.so_dele(f)
		var formas := Corpo.fazer(f)
		var medida := Jeitos.medidas(f)
		var numeros := [Corpo.juntas(f), medida, Jeitos.giros("barriga", medida)]
		for vez: float in [0.4, 1.1, 1.9]:
			numeros.append(Jeitos.doer(medida, quadro.get("tique", ""), vez))
		guardar(saida, numeros)
		for parte in Corpo.PARTES:
			var forma: ArrayMesh = formas[parte]
			if forma == null:
				saida.store_32(0)
				continue
			# Os números como entraram. Depois de prontos, o Godot arredonda normais e cores para caber em menos espaço.
			var p := forma.surface_get_arrays(0)
			saida.store_32(p[Mesh.ARRAY_VERTEX].size())
			saida.store_32(p[Mesh.ARRAY_INDEX].size())
			for lista in [p[Mesh.ARRAY_VERTEX], p[Mesh.ARRAY_NORMAL], p[Mesh.ARRAY_COLOR], p[Mesh.ARRAY_INDEX]]:
				saida.store_buffer(lista.to_byte_array())
		boneco.free()
	saida.close()
	quit()


func guardar(saida: FileAccess, valor: Variant) -> void:
	var bytes := var_to_bytes(valor)
	saida.store_32(bytes.size())
	saida.store_buffer(bytes)
