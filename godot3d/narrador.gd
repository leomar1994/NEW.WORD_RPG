extends Node
# Narrador offline: as falas foram escritas previamente (por IA) e ficam em
# res://dados/narracao.json. O jogo publicado NÃO precisa de IA nem de internet.
# Para expandir: edite o JSON (ou peça ao Claude para gerar mais frases) e dê commit.

var jogo = null
var _dados := {}
var _ultima := {}

func _ready() -> void:
	var f := FileAccess.open("res://dados/narracao.json", FileAccess.READ)
	if f:
		var j = JSON.parse_string(f.get_as_text())
		if j is Dictionary:
			_dados = j

func tem_ia() -> bool:
	return false

func narrar(tipo: String, contexto: String) -> void:
	if jogo == null:
		return
	var lista: Array = _dados.get(tipo, [])
	if lista.is_empty():
		return
	var idx := randi() % lista.size()
	if lista.size() > 1 and idx == _ultima.get(tipo, -1):
		idx = (idx + 1) % lista.size()
	_ultima[tipo] = idx
	var f: String = str(lista[idx])
	if f.contains("%s"):
		f = f % contexto.get_slice("|", 0)
	jogo._log("🎙 " + f, "#d6c3ff")
