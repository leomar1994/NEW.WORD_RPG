extends Node
# Narrador por IA (opcional). Se houver uma chave da Anthropic em
#   - variável de ambiente ANTHROPIC_API_KEY, ou
#   - arquivo user://anthropic_key.txt  (Godot: Projeto > Abrir pasta de dados do projeto)
# o jogo pede ao Claude uma narração curta em português. Sem chave, usa frases prontas.

var jogo = null
var chave := ""
var ocupado := false

const MODELO := "claude-haiku-5-5"
const FRASES := {
	"missao": ["O vento muda de direção; a vila respira aliviada, e novas trilhas se abrem diante de %s.", "Os aldeões falam seu nome em voz baixa. Algo mais antigo desperta além do vale."],
	"morte": ["A escuridão te abraça por um instante... mas a luz da fogueira te chama de volta.", "Nem todo herói cai para sempre. A vila te acolhe e o fogo aquece teus ossos."],
	"nivel": ["Sua lâmina parece mais leve; o corpo lembra do que a mente aprendeu.", "Um novo vigor corre pelas veias. O mundo parece menor do que ontem."],
}

func _ready() -> void:
	chave = OS.get_environment("ANTHROPIC_API_KEY").strip_edges()
	if chave == "" and FileAccess.file_exists("user://anthropic_key.txt"):
		chave = FileAccess.get_file_as_string("user://anthropic_key.txt").strip_edges()

func tem_ia() -> bool:
	return chave != ""

func narrar(tipo: String, contexto: String) -> void:
	if jogo == null:
		return
	if chave == "" or ocupado:
		_fallback(tipo, contexto)
		return
	ocupado = true
	var req := HTTPRequest.new()
	req.timeout = 12.0
	add_child(req)
	req.request_completed.connect(_pronto.bind(req, tipo, contexto))
	var corpo := {
		"model": MODELO,
		"max_tokens": 160,
		"system": "Você é o narrador de um RPG de fantasia medieval em português do Brasil (D&D 5e). Escreva UMA narração curta (no máximo 2 frases), atmosférica, em segunda pessoa, sem emojis e sem listas.",
		"messages": [{"role": "user", "content": contexto.get_slice("|", 1) if contexto.contains("|") else contexto}],
	}
	var h := ["Content-Type: application/json", "x-api-key: " + chave, "anthropic-version: 2023-06-01"]
	var err := req.request("https://api.anthropic.com/v1/messages", h, HTTPClient.METHOD_POST, JSON.stringify(corpo))
	if err != OK:
		ocupado = false
		req.queue_free()
		_fallback(tipo, contexto)

func _pronto(_res: int, code: int, _h: PackedStringArray, body: PackedByteArray, req: HTTPRequest, tipo: String, contexto: String) -> void:
	ocupado = false
	req.queue_free()
	if code == 200:
		var j = JSON.parse_string(body.get_string_from_utf8())
		if j is Dictionary and j.has("content") and j["content"].size() > 0:
			var tx := str(j["content"][0].get("text", "")).strip_edges()
			if tx != "":
				jogo._log("🎙 " + tx, "#d6c3ff")
				return
	_fallback(tipo, contexto)

func _fallback(tipo: String, contexto: String) -> void:
	var lista: Array = FRASES.get(tipo, [])
	if lista.is_empty():
		return
	var f: String = str(lista.pick_random())
	if f.contains("%s"):
		f = f % contexto.get_slice("|", 0)
	jogo._log("🎙 " + f, "#d6c3ff")
