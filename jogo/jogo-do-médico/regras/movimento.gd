extends RefCounted
# A matemática de andar em 3D. Aqui não há teclado nem boneco: só vetores.


# Transforma as teclas (entrada) numa direção no chão, vista pela câmera.
# entrada.x: -1 esquerda, +1 direita. entrada.y: -1 frente, +1 trás.
# giro: para onde a câmera aponta, em radianos, girando em torno do eixo Y.
static func direcao_no_chao(entrada: Vector2, giro: float) -> Vector3:
	return Vector3(entrada.x, 0, entrada.y).rotated(Vector3.UP, giro)


# O ângulo que o boneco precisa ter para olhar na direção dada.
static func giro_para(direcao: Vector3) -> float:
	return atan2(direcao.x, direcao.z)


# Que fração do caminho andar neste quadro para o movimento ficar macio.
# Dá o mesmo resultado a 30 ou a 60 quadros por segundo.
static func suavizar(rapidez: float, delta: float) -> float:
	return 1.0 - exp(-rapidez * delta)
