extends Node
# Conta do jogador no servidor (Supabase Auth + PostgREST). Tudo assíncrono com await.

const URL := "https://dgwionegmpyruvkkcune.supabase.co"
const CHAVE := "sb_publishable_YbFCgBI0NLazqXvF9eqYPg_ZGOdSV0q"

var token := ""
var refresh := ""
var uid := ""
var email := ""
var nome := ""
var ocupado := false
var pid := ""
var lista: Array = []

func _ready() -> void:
	pass

func logado() -> bool:
	return token != "" and uid != ""

func sair() -> void:
	token = ""
	refresh = ""
	uid = ""
	nome = ""
	pid = ""
	lista = []

var _em_uso := false

# Resultado: {"ok": bool, "code": int, "d": Variant, "erro": String}
# Só uma requisição por vez (HTTPRequest único): as outras esperam a vez.
func _req(metodo: int, caminho: String, corpo = null, extra: Array = []) -> Dictionary:
	while _em_uso:
		await get_tree().process_frame
	_em_uso = true
	var r: Dictionary = await _req_raw(metodo, caminho, corpo, extra, false)
	_em_uso = false
	return r

func _req_raw(metodo: int, caminho: String, corpo = null, extra: Array = [], tentou_refresh := false) -> Dictionary:
	var h := PackedStringArray(["apikey: " + CHAVE, "Content-Type: application/json"])
	if token != "":
		h.append("Authorization: Bearer " + token)
	for e in extra:
		h.append(e)
	var txt := ""
	if corpo != null:
		txt = JSON.stringify(corpo)
	# um HTTPRequest novo por chamada (evita "ocupado" entre requisições seguidas)
	var http := HTTPRequest.new()
	http.timeout = 20.0
	http.accept_gzip = false   # resposta compactada dava "falha de rede 8" (descompressão) em contas com resposta maior
	add_child(http)
	var er := http.request(URL + caminho, h, metodo, txt)
	if er != OK:
		http.queue_free()
		return {"ok": false, "code": 0, "d": null, "erro": "Sem conexão com o servidor (não iniciou: erro %d)." % er}
	var r: Array = await http.request_completed
	http.queue_free()
	var res: int = r[0]
	var code: int = r[1]
	if res != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "code": 0, "d": null, "erro": "Sem conexão com o servidor (falha de rede %d)." % res}
	var body: String = (r[3] as PackedByteArray).get_string_from_utf8()
	var d = null
	if body != "":
		d = JSON.parse_string(body)
	if code == 401 and refresh != "" and not tentou_refresh and caminho.begins_with("/rest/"):
		if await _renovar():
			return await _req_raw(metodo, caminho, corpo, extra, true)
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
	if "limite_personagens" in ml:
		return "Limite de 9 personagens por conta."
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
	var r := await _req_raw(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh}, [], true)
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

# Lista os personagens da conta: {"ok","lista":[{id,nome,classe,nivel}]}
func baixar_lista() -> Dictionary:
	var r := await _req(HTTPClient.METHOD_GET, "/rest/v1/reinos_personagens?select=id,nome,classe,nivel&user_id=eq." + uid + "&order=criado.asc")
	if not r["ok"]:
		return {"ok": false, "erro": r["erro"], "lista": []}
	var l: Array = []
	if r["d"] is Array:
		for x in r["d"]:
			l.append({"id": str(x.get("id", "")), "nome": str(x.get("nome", "")), "classe": str(x.get("classe", "")) if x.get("classe") != null else "", "nivel": int(x.get("nivel", 1))})
	lista = l
	return {"ok": true, "erro": "", "lista": l}

# Baixa o save (texto JSON) de um personagem
func baixar_dados(id: String) -> Dictionary:
	var r := await _req(HTTPClient.METHOD_GET, "/rest/v1/reinos_personagens?select=dados_txt&id=eq." + id)
	if not r["ok"]:
		return {"ok": false, "erro": r["erro"], "dados": ""}
	if r["d"] is Array and (r["d"] as Array).size() > 0 and r["d"][0].get("dados_txt") != null:
		return {"ok": true, "erro": "", "dados": str(r["d"][0]["dados_txt"])}
	return {"ok": true, "erro": "", "dados": ""}

# Cria um personagem novo (a conta pode ter vários). Define pid/nome do atual.
func criar_personagem(nm: String) -> Dictionary:
	var r := await _req(HTTPClient.METHOD_POST, "/rest/v1/reinos_personagens", {"user_id": uid, "nome": nm}, ["Prefer: return=representation"])
	if r["ok"] and r["d"] is Array and (r["d"] as Array).size() > 0:
		pid = str(r["d"][0].get("id", ""))
		nome = nm
		return {"ok": true, "erro": ""}
	return {"ok": false, "erro": r["erro"] if r["erro"] != "" else "Não foi possível criar o personagem."}

# Recuperar senha: o servidor envia um código ao e-mail cadastrado
func recuperar(em: String) -> Dictionary:
	var r := await _req(HTTPClient.METHOD_POST, "/auth/v1/recover", {"email": em})
	return {"ok": r["ok"], "erro": r["erro"]}

# Confere o código recebido e define a nova senha (já deixa a sessão aberta)
func nova_senha(em: String, codigo: String, senha: String) -> Dictionary:
	token = ""
	var r := await _req(HTTPClient.METHOD_POST, "/auth/v1/verify", {"type": "recovery", "email": em, "token": codigo})
	if not r["ok"] or not (r["d"] is Dictionary) or not r["d"].has("access_token"):
		return {"ok": false, "erro": "Código inválido ou expirado." if r["erro"] == "" or r["code"] in [400, 401, 403, 422] else r["erro"]}
	email = em
	_aplicar_sessao(r["d"])
	var r2 := await _req(HTTPClient.METHOD_PUT, "/auth/v1/user", {"password": senha})
	if not r2["ok"]:
		var er: String = r2["erro"]
		sair()
		return {"ok": false, "erro": er}
	return {"ok": true, "erro": ""}

# Envia o save (JSON). Ignora se já houver um envio em andamento.
func enviar(classe: String, nivel: int, dados: String) -> bool:
	if not logado() or ocupado or pid == "":
		return false
	ocupado = true
	var corpo := {"classe": classe, "nivel": nivel, "dados_txt": dados, "atualizado": Time.get_datetime_string_from_system(true) + "Z"}
	var r := await _req(HTTPClient.METHOD_PATCH, "/rest/v1/reinos_personagens?id=eq." + pid, corpo, ["Prefer: return=minimal"])
	ocupado = false
	return r["ok"]
