extends RefCounted
# Quem vê quem. Só vetores, para dar para testar sem abrir o jogo.


# Verdadeiro se o alvo está perto e dentro do cone de visão.
# "abertura" é o ângulo para cada lado: 60 graus dá um cone de 120.
static func no_cone(ate_o_alvo: Vector3, frente: Vector3, alcance: float, abertura: float) -> bool:
	if ate_o_alvo.length() > alcance:
		return false
	if ate_o_alvo.length() < 0.01:
		return true
	# O produto escalar de duas setas de tamanho 1 é o cosseno do ângulo entre elas.
	return frente.normalized().dot(ate_o_alvo.normalized()) >= cos(deg_to_rad(abertura))
