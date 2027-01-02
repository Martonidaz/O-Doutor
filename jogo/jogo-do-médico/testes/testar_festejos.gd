extends SceneTree
# A folhinha das festas: a Páscoa de cada ano, as festas que andam com ela e as de dia certo.
#   godot --headless --path . --script res://testes/testar_festejos.gd

const Festejos = preload("res://regras/festejos.gd")
const Calendario = preload("res://regras/calendario.gd")
const Ritos = preload("res://regras/ritos.gd")
# Do Observatório Real da Bélgica: https://robinfo.oma.be/en/?p=329
const PASCOAS: Array[String] = ["1878-04-21", "1879-04-13", "1880-03-28", "1881-04-17", "1882-04-09", "1883-03-25",
	"1884-04-13", "1885-04-05", "1886-04-25", "1887-04-10", "1888-04-01", "1889-04-21"]

var falhas := 0


func _init() -> void:
	var erradas := PASCOAS.filter(func(dia: String) -> bool: return Festejos.pascoa(int(dia.left(4))) != Calendario.ler(dia))
	conferir("a Páscoa de 1878 a 1889 %s" % [erradas], erradas.is_empty())
	conferir("o entrudo de 1879 vai de domingo, 23 de fevereiro, a terça", dias("entrudo", 1879) == ["1879-02-23", "1879-02-24", "1879-02-25"])
	conferir("a Paixão de 1878 é em 19 de abril", dias("paixao", 1878) == ["1878-04-19"])
	conferir("o boi dança do Natal até Reis, e vira o ano", festa("1878-12-25") == ["boi"] and festa("1879-01-06") == ["boi"] and festa("1879-01-07") == [])
	conferir("num dia comum não há festa", festa("1878-08-20") == [])
	conferir("feriado: Independência, domingo e Natal", ["1878-09-07", "1878-09-08", "1878-12-25"].all(func(d: String) -> bool: return Festejos.feriado(Calendario.ler(d))))
	conferir("e uma terça comum, não", not Festejos.feriado(Calendario.ler("1878-08-20")))
	var proximas := Festejos.proximas(Calendario.INICIO, 4).map(func(f: Dictionary) -> String: return f.id)
	conferir("quem começa em março de 1878 tem pela frente %s" % [proximas], proximas == ["constituicao", "paixao", "judas", "independencia"])
	conferir("toda festa da folhinha tem o que fazer", Ritos.FESTAS.keys().all(func(id: String) -> bool: return Festejos.FIXAS.has(id) or Festejos.MOVEIS.has(id)) and Ritos.FESTAS.size() == Festejos.FIXAS.size() + Festejos.MOVEIS.size())
	var textos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/ritos.json"))
	var nomes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textos/epoca.json")).folhinha.nomes
	conferir("e tem os textos", Ritos.FESTAS.keys().all(func(id: String) -> bool:
		return nomes.has(id) and textos.ritos[id].has_all(["titulo", "hora", "quem", "texto", "bem", "vexame", "olhou"]) and textos.ritos[id].has("batida") == Ritos.FESTAS[id].has("batida_policial")))
	# Duas festas diante da capela na mesma hora se atropelariam.
	var juntas: Array[String] = []
	for data in range(Calendario.INICIO, Calendario.ler("1890-01-01")):
		for hora: float in [8.0, 15.0, 20.0]:
			var aqui := Ritos.ids().filter(func(id: String) -> bool: return Ritos.ficha(id).get("onde", Vector3.ZERO) == Ritos.PRACA and Ritos.e_agora(id, data, hora))
			if aqui.size() > 1:
				juntas.append("%s %s" % [Calendario.escrever(data), aqui])
	conferir("nunca há duas reuniões na praça ao mesmo tempo %s" % [juntas], juntas.is_empty())
	print("Falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)


func conferir(nome: String, passou: bool) -> void:
	print("ok     " if passou else "FALHOU ", nome)
	if not passou:
		falhas += 1


func festa(dia: String) -> Array:
	return Festejos.no_dia(Calendario.ler(dia))


func dias(id: String, ano: int) -> Array:
	return range(Calendario.ler("%d-01-01" % ano), Calendario.ler("%d-12-31" % ano)).filter(func(d: int) -> bool: return id in Festejos.no_dia(d)) \
		.map(func(d: int) -> String: var p := Calendario.partes(d); return "%d-%02d-%02d" % [p.year, p.month, p.day])
