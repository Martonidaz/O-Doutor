extends StaticBody3D
# O corpo de quem está parado na rua. Ele segura quem anda e, se levar um golpe, uma pedra ou um tiro,
# passa a conta para vila/rixa.gd, que põe a pessoa de pé e pronta para brigar.

var dono: Node3D


# Os mesmos argumentos de vila/gente.gd: quem bate não precisa saber em que tipo de corpo bateu.
func apanhar(empurrao: Vector3, dano := 1, fura := false, de: Node3D = null) -> bool:
	var rixa := get_tree().get_first_node_in_group("rixa")
	var alguem: CharacterBody3D = rixa.levantar(dono) if rixa else null
	return alguem != null and alguem.apanhar(empurrao, dano, fura, de)
