extends Node
# Conta do jogador no servidor (Supabase Auth + PostgREST). Tudo assíncrono com await.

const URL := "https://dgwionegmpyruvkkcune.supabase.co"
const CHAVE := "sb_publishable_YbFCgBI0NLazqXvF9eqYPg_ZGOdSV0q"

var token := ""
var refresh := ""
var uid := ""
var email := ""
var nome := ""
var http: HTTPRequest
var ocupado := false

func _ready() -> void:
	http = HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)

func logado() -> bool:
	return token != "" and uid != ""

func sair() -> void:
	token = ""
	refresh = ""
	uid = ""
	nome = ""

# Resultado: {"ok": bool, "code": int, "d": Variant, "erro": String}
func _req(metodo: int, caminho: String, corpo = null, extra: Array = [], tentou_refresh := false) -> Dictionary:
	var h := PackedStringArray(["apikey: " + CHAVE, "Content-Type: application/json"])
	if token != "":
		h.append("Authorization: Bearer " + token)
	for e in extra:
		h.append(e)
	var txt := ""
	if corpo != null:
		txt = JSON.stringify(corpo)
	var er := http.request(URL + caminho, h, metodo, txt)
	if er != OK:
		return {"ok": false, "code": 0, "d": null, "erro": "Sem conexão com o servidor."}
	var r: Array = await http.request_completed
	var res: int = r[0]
	var code: int = r[1]
	if res != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "code": 0, "d": null, "erro": "Sem conexão com o servidor."}
	var body: String = (r[3] as PackedByteArray).get_string_from_utf8()
	var d = null
	if body != "":
		d = JSON.parse_string(body)
	if code == 401 and refresh != "" and not tentou_refresh and caminho.begins_with("/rest/"):
		if await _renovar():
			return await _req(metodo, caminho, corpo, extra, true)
	if code >= 200 and code < 300:
		return {"ok": true, "code": code, "d": d, "erro": ""}
	return {"ok": false, "code": code, "d": d, "erro": _msg_erro(d, code)}

func _msg_erro(d, code: int) -> String:
	var m := ""
	if d is Dictionary:
		for k in ["msg", "error_description", "message", "error"]:
			if d.has(k):
				m = str(d[k])
				break
	var ml := m.to_lower()
	if "nome_em_uso" in ml or "duplicate" in ml or "unique" in ml:
		return "Esse nome de personagem já está em uso."
	if "nome_invalido" in ml:
		return "Nome inválido: use 3 a 16 letras, números, espaço ou _."
	if "invalid login" in ml:
		return "E-mail ou senha incorretos."
	if "not confirmed" in ml:
		return "Confirme seu e-mail (veja a caixa de entrada) e tente de novo."
	if "already registered" in ml or "already been registered" in ml:
		return "Esse e-mail já tem conta. Use Entrar."
	if "password" in ml and ("weak" in ml or "least" in ml or "short" in ml):
		return "Senha fraca: use pelo menos 8 caracteres."
	if "rate limit" in ml or code == 429:
		return "Muitas tentativas. Aguarde um pouco e tente de novo."
	if "valid email" in ml or "invalid email" in ml:
		return "E-mail inválido."
	if m != "":
		return m
	return "Erro do servidor (%d)." % code

func _renovar() -> bool:
	var velho := token
	token = ""
	var r := await _req(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh}, [], true)
	if r["ok"] and r["d"] is Dictionary and r["d"].has("access_token"):
		token = str(r["d"]["access_token"])
		refresh = str(r["d"].get("refresh_token", refresh))
		return true
	token = velho
	return false

func _aplicar_sessao(d: Dictionary) -> void:
	token = str(d.get("access_token", ""))
	refresh = str(d.get("refresh_token", ""))
	var u = d.get("user", {})
	if u is Dictionary:
		uid = str(u.get("id", ""))
		email = str(u.get("email", email))

func nome_livre(n: String) -> Dictionary:
	var r := await _req(HTTPClient.METHOD_POST, "/rest/v1/rpc/reinos_nome_livre", {"p_nome": n})
	if r["ok"]:
		return {"ok": true, "livre": r["d"] == true, "erro": ""}
	return {"ok": false, "livre": false, "erro": r["erro"]}

# Retorna {"ok", "erro", "confirmar": bool}
func criar(em: String, senha: String, nm: String) -> Dictionary:
	var corpo := {"email": em, "password": senha, "data": {"jogo": "reinos", "nome": nm}}
	var r := await _req(HTTPClient.METHOD_POST, "/auth/v1/signup", corpo)
	if not r["ok"]:
		return {"ok": false, "erro": r["erro"], "confirmar": false}
	var d = r["d"]
	if d is Dictionary and d.has("access_token"):
		email = em
		_aplicar_sessao(d)
		nome = nm
		return {"ok": true, "erro": "", "confirmar": false}
	# Servidor exige confirmar e-mail antes de entrar
	return {"ok": true, "erro": "", "confirmar": true}

func entrar(em: String, senha: String) -> Dictionary:
	var r := await _req(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=password", {"email": em, "password": senha})
	if not r["ok"]:
		return {"ok": false, "erro": r["erro"]}
	if not (r["d"] is Dictionary) or not r["d"].has("access_token"):
		return {"ok": false, "erro": "Resposta inesperada do servidor."}
	email = em
	_aplicar_sessao(r["d"])
	return {"ok": true, "erro": ""}

# Baixa a linha do personagem. {"ok","existe","nome","classe","nivel","dados"}
func baixar() -> Dictionary:
	var r := await _req(HTTPClient.METHOD_GET, "/rest/v1/reinos_personagens?select=nome,classe,nivel,dados_txt&user_id=eq." + uid)
	if not r["ok"]:
		return {"ok": false, "erro": r["erro"]}
	if r["d"] is Array and (r["d"] as Array).size() > 0:
		var l: Dictionary = r["d"][0]
		nome = str(l.get("nome", ""))
		return {"ok": true, "existe": true, "nome": nome, "classe": str(l.get("classe", "")), "nivel": int(l.get("nivel", 1)), "dados": str(l.get("dados_txt", "")) if l.get("dados_txt") != null else ""}
	return {"ok": true, "existe": false, "nome": "", "classe": "", "nivel": 0, "dados": ""}

# Cria a linha do personagem (conta antiga sem personagem)
func criar_personagem(nm: String) -> Dictionary:
	var r := await _req(HTTPClient.METHOD_POST, "/rest/v1/reinos_personagens", {"user_id": uid, "nome": nm}, ["Prefer: return=minimal"])
	if r["ok"]:
		nome = nm
	return {"ok": r["ok"], "erro": r["erro"]}

# Envia o save (JSON). Ignora se já houver um envio em andamento.
func enviar(classe: String, nivel: int, dados: String) -> bool:
	if not logado() or ocupado:
		return false
	ocupado = true
	var corpo := {"classe": classe, "nivel": nivel, "dados_txt": dados, "atualizado": Time.get_datetime_string_from_system(true) + "Z"}
	var r := await _req(HTTPClient.METHOD_PATCH, "/rest/v1/reinos_personagens?user_id=eq." + uid, corpo, ["Prefer: return=minimal"])
	ocupado = false
	return r["ok"]
