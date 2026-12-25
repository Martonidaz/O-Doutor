extends RefCounted
# Os veículos que o seleiro vende. Quem desenha é vila/veiculo.gd.

# "rapidez" multiplica o passo do médico na estrada, e "no_mato" fora dela.
# A carroça vende melhor o que você faz (regras/oficio.gd). A charrete dá um ponto de fama por manhã.
const LISTA := {
	"carroca": {"preco": 40, "rapidez": 1.5, "no_mato": 1.2, "leva": ["carga", "pessoa"]},
	"velocipede": {"preco": 55, "rapidez": 2.0, "no_mato": 1.0, "leva": []},
	"charrete": {"preco": 90, "rapidez": 2.3, "no_mato": 1.4, "leva": ["pessoa"]},
}
const BEIRA := 3.0  # metros do meio da rua até acabar a estrada batida


static func fator(tipo: String, x: float) -> float:
	return LISTA[tipo].rapidez if absf(x) <= BEIRA else LISTA[tipo].no_mato


static func comprar(tipo: String, preco: int, partida: Object) -> bool:
	if tipo in partida.veiculos or partida.dinheiro < preco:
		return false
	partida.dinheiro -= preco
	partida.veiculos.append(tipo)
	return true
