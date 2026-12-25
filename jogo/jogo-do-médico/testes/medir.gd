extends SceneTree
# Mede quanto a vila custa por quadro. Precisa de janela, porque sem ela a placa não desenha.
#   godot --path . --script res://testes/medir.gd
# Para medir como celular, crie override.cfg ao lado de project.godot com esta linha, e apague depois:
#   _custom_features="mobile"
# Com a variável CHUVA, mede tudo debaixo de chuva.
# Com a variável SEM_VIDA, mede sem os moradores que trabalham e conversam na rua, para comparar.
# Com a variável FOTOS apontando para uma pasta, guarda também uma imagem de cada lugar.

const LUGARES := {"praça": Vector3(0, 0, 0), "estrada": Vector3(0, 0, 50), "Pedra Branca": Vector3(0, 0, 120),
	"açude": Vector3(-37, 0, 5), "arraial": Vector3(20, 0, 215), "Serra Dourada": Vector3(0, 0, 285),
	"Barra das Almas": Vector3(0, 0, 380), "Fortaleza": Vector3(0, 0, 540), "praia": Vector3(0, 0, 592)}


func _init() -> void:
	medir()


func medir() -> void:
	await process_frame  # espera Partida e Som nascerem
	root.get_node("Partida").vida_ligada = not OS.has_environment("SEM_VIDA")
	change_scene_to_file("res://vila/vila.tscn")
	await scene_changed
	var vila := current_scene
	for i in 10:
		await process_frame
	if OS.has_environment("CHUVA"):
		vila.ceu.marcar(12, "chuva", true)
	for nome: String in LUGARES:
		vila.jogador.global_position = LUGARES[nome] + Vector3.UP * 0.1
		for giro: float in [0.0, PI]:
			vila.jogador.braco.rotation.y = giro
			for i in 4:
				await process_frame
			var inicio := Time.get_ticks_usec()
			for i in 3:
				await process_frame
			print("%-13s %3d graus: %4d desenhos, %7d triângulos, %5.1f ms aqui" % [nome, rad_to_deg(giro),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				(Time.get_ticks_usec() - inicio) / 3000.0])
			if OS.has_environment("FOTOS"):
				root.get_texture().get_image().save_png("%s/%s-%d.png" % [OS.get_environment("FOTOS"), nome, rad_to_deg(giro)])
	print("memória de vídeo: %.0f MB (texturas %.0f), nós: %d" % [
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	print("CPU por quadro: %.2f ms nos scripts, %.2f ms na física" % [
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000])
	quit()
