extends Node
# As escolhas do jogador que não são volume de música, efeitos e voz (essas moram em som/som.gd).
# O Godot cria um só, com o nome Preferencias, e guarda tudo em user://preferencias.cfg.

signal mudou(nome: String)

const ARQUIVO := "user://preferencias.cfg"
# As escolhas que têm uma lista pequena de valores, com o nome que aparece na tela.
const LISTAS := {
	"qualidade": {0.5: "Leve", 0.67: "Média", 1.0: "Alta"},
	"quadros": {30: "30 por segundo", 60: "60 por segundo", 0: "Sem limite"},
	"cenas": {"sozinhas": "Correm sozinhas", "toque": "Esperam um toque"},
	"varal": {1.0: "Grande", 0.8: "Médio", 0.7: "Pequeno"},
	"textos": {"na_hora": "Só na hora certa", "sempre": "O tempo todo"},
	"conversas": {"viva": "Cansam de esperar", "calma": "Esperam o tempo todo"},
	"letras": {1.0: "Normal", 1.25: "Grande"},
}

# Os textos de leitura, que crescem com a opção "Letra das falas". São nomes de Label nas cenas.
const TEXTOS_DE_LEITURA: Array[StringName] = [&"Legenda", &"Dica", &"Texto", &"Fala", &"Explicacao"]

var valores := {
	"volume": 1.0,  # multiplica todos os outros volumes
	"qualidade": 1.0, "quadros": 0, "sombras": true, "medidor": false, "assombros": true,
	"varal": 1.0, "textos": "na_hora", "conversas": "viva", "letras": 1.0,
	"camera": 1.0, "inverter": false,
	"cenas": "sozinhas",
}
var de_fabrica := {}


func _ready() -> void:
	if OS.has_feature("mobile"):
		valores.qualidade = 0.67  # o mesmo de scaling_3d/scale.mobile, no project.godot
	# O project.godot já limita o celular a 60 quadros (run/max_fps.mobile). O motor diz o limite dele.
	if LISTAS.quadros.has(Engine.max_fps):
		valores.quadros = Engine.max_fps
	de_fabrica = valores.duplicate()
	get_tree().node_added.connect(ajustar)
	var arquivo := ConfigFile.new()
	arquivo.load(ARQUIVO)  # se não existir, ficam os valores de cima
	for nome: String in valores:
		var lido: Variant = arquivo.get_value("preferencias", nome, valores[nome])
		# Um arquivo antigo ou mexido à mão não pode deixar o jogo com um valor que não existe.
		if typeof(lido) == typeof(valores[nome]) and (nome not in LISTAS or LISTAS[nome].has(lido)):
			valores[nome] = lido
		aplicar(nome)


func mudar(nome: String, valor: Variant) -> void:
	valores[nome] = valor
	aplicar(nome)
	mudou.emit(nome)


# Vai para o próximo da lista; depois do último, volta ao primeiro.
func proximo(nome: String) -> void:
	var lista: Array = LISTAS[nome].keys()
	mudar(nome, lista[(lista.find(valores[nome]) + 1) % lista.size()])


func escrito(nome: String) -> String:
	return LISTAS[nome][valores[nome]]


# As outras são lidas por quem usa: o varal, a câmera, os avisos e o medidor.
func aplicar(nome: String) -> void:
	match nome:
		"volume":
			AudioServer.set_bus_volume_db(0, linear_to_db(maxf(valores.volume, 0.0001)))
		"qualidade":
			# Desenha o mundo em menos pontos e amplia. Com 0.5 em cada lado, é um quarto do trabalho.
			get_tree().root.scaling_3d_scale = valores.qualidade
		"quadros":
			Engine.max_fps = valores.quadros
		"sombras":
			for luz in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
				ajustar(luz)
		"letras":
			for texto in get_tree().root.find_children("*", "Label", true, false):
				ajustar(texto)


# Roda para cada nó que entra no jogo, então as cenas novas já nascem com as escolhas feitas.
func ajustar(no: Node) -> void:
	if no is DirectionalLight3D:
		# A sombra do sol desenha a vila de novo, vista do céu: é uma das partes mais caras.
		no.shadow_enabled = valores.sombras
	elif no is Label and no.name in TEXTOS_DE_LEITURA:
		if not no.has_meta("corpo"):
			if valores.letras == 1.0:
				return
			no.set_meta("corpo", no.get_theme_font_size("font_size"))  # o tamanho que a cena pediu
		no.add_theme_font_size_override("font_size", roundi(no.get_meta("corpo") * valores.letras))


func restaurar() -> void:
	for nome: String in de_fabrica:
		mudar(nome, de_fabrica[nome])


func guardar() -> void:
	var arquivo := ConfigFile.new()
	for nome: String in valores:
		arquivo.set_value("preferencias", nome, valores[nome])
	arquivo.save(ARQUIVO)
