extends Node
# Jogadores online (Supabase Realtime, canal "reinos-mundo"): mostra os outros jogadores logados e o chat.
# Protocolo Phoenix (JSON) sobre WebSocket. Funciona no navegador e no jogo instalado.

const REF := "dgwionegmpyruvkkcune"
const TOPICO := "realtime:reinos-mundo"

var jogo = null
var conta = null
var ws := WebSocketPeer.new()
var estado := "off"      # off | conectando | juntando | ok
var outros := {}         # id do personagem -> {nome, cls, x, y, nivel, pv, mov, def, atq, seg, t}
var t_hb := 0.0
var t_env := 0.0
var t_retry := 0.0
var ref_n := 2

func iniciar() -> void:
	if estado != "off" or conta == null or not conta.logado():
		return
	var url := "wss://%s.supabase.co/realtime/v1/websocket?apikey=%s&vsn=1.0.0" % [REF, conta.CHAVE]
	ws = WebSocketPeer.new()
	if ws.connect_to_url(url) != OK:
		return
	estado = "conectando"

func parar() -> void:
	if estado != "off":
		ws.close()
	estado = "off"
	outros.clear()

func _env(evento: String, corpo: Dictionary) -> void:
	if ws.get_ready_state() != WebSocketPeer.STATE_OPEN or estado != "ok":
		return
	ref_n += 1
	ws.send_text(JSON.stringify({"topic": TOPICO, "event": "broadcast", "payload": {"type": "broadcast", "event": evento, "payload": corpo}, "ref": str(ref_n)}))

func enviar_chat(texto: String) -> void:
	var t := texto.strip_edges().left(120)
	if t == "":
		return
	_env("chat", {"i": conta.pid, "n": conta.nome, "t": t})
	jogo._log("💬 %s: %s" % [conta.nome, t], "#cfe8ff")

func _limpa(s: String, n: int) -> String:
	var r := ""
	for ch in s.left(n):
		if ch.unicode_at(0) >= 32:
			r += ch
	return r

func _process(dt: float) -> void:
	if estado == "off":
		if conta != null and conta.logado() and jogo != null and jogo.tela == "jogo" and conta.pid != "":
			t_retry += dt
			if t_retry > 5.0:
				t_retry = 0.0
				iniciar()
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED:
		estado = "off"
		outros.clear()
		return
	if st != WebSocketPeer.STATE_OPEN:
		return
	if estado == "conectando":
		estado = "juntando"
		ws.send_text(JSON.stringify({"topic": TOPICO, "event": "phx_join", "payload": {"config": {"broadcast": {"self": false, "ack": false}, "presence": {"key": ""}, "private": false}, "access_token": conta.token}, "ref": "1", "join_ref": "1"}))
	while ws.get_available_packet_count() > 0:
		var txt := ws.get_packet().get_string_from_utf8()
		var m = JSON.parse_string(txt)
		if m is Dictionary:
			_msg(m)
	t_hb += dt
	if t_hb > 25.0:
		t_hb = 0.0
		ref_n += 1
		ws.send_text(JSON.stringify({"topic": "phoenix", "event": "heartbeat", "payload": {}, "ref": str(ref_n)}))
	if estado != "ok" or jogo == null or jogo.tela != "jogo":
		return
	# posição: 4x/s andando, 1x a cada 2 s parado
	t_env += dt
	var P: Dictionary = jogo.P
	var mov: bool = bool(P.get("mov", false)) or float(P.get("atq_t", 0.0)) > 0.0
	if jogo.rede.modo == "cliente":
		return
	if t_env >= (0.25 if mov else 2.0):
		t_env = 0.0
		_env("pos", {"i": conta.pid, "n": conta.nome, "c": str(P["cls"]), "v": int(P["nivel"]), "x": snappedf(float(P["x"]), 0.1), "y": snappedf(float(P["y"]), 0.1), "pv": int(P["pv"]), "m": bool(P.get("mov", false)), "d": bool(P.get("def", false)), "a": float(P.get("atq_t", 0.0)), "s": jogo.seguro()})
	# expira jogadores sem sinal
	var agora := Time.get_ticks_msec()
	for id in outros.keys():
		if agora - int(outros[id]["t"]) > 8000:
			jogo._log("🌐 %s saiu." % outros[id]["nome"], "#aaaaaa")
			outros.erase(id)

func _msg(m: Dictionary) -> void:
	var ev := str(m.get("event", ""))
	if ev == "phx_reply" and str(m.get("topic", "")) == TOPICO and estado == "juntando":
		var p = m.get("payload", {})
		if p is Dictionary and str(p.get("status", "")) == "ok":
			estado = "ok"
			jogo._log("🌐 Conectado ao mundo online. Enter abre o chat.", "#7bed9f")
			t_env = 99.0
		else:
			estado = "off"
			ws.close()
		return
	if ev == "phx_close" or ev == "phx_error":
		estado = "off"
		ws.close()
		return
	if ev != "broadcast":
		return
	var pl = m.get("payload", {})
	if not (pl is Dictionary):
		return
	var corpo = pl.get("payload", {})
	if not (corpo is Dictionary):
		return
	var id := str(corpo.get("i", ""))
	if id == "" or id == conta.pid:
		return
	var nome := _limpa(str(corpo.get("n", "?")), 16)
	if str(pl.get("event", "")) == "pos":
		var novo := not outros.has(id)
		outros[id] = {"nome": nome, "cls": _limpa(str(corpo.get("c", "Guerreiro")), 12), "nivel": int(corpo.get("v", 1)), "x": float(corpo.get("x", 0.0)), "y": float(corpo.get("y", 0.0)), "pv": int(corpo.get("pv", 1)), "mov": bool(corpo.get("m", false)), "def": bool(corpo.get("d", false)), "atq": float(corpo.get("a", 0.0)), "seg": bool(corpo.get("s", false)), "t": Time.get_ticks_msec()}
		if novo:
			jogo._log("🌐 %s (%s nv %d) está online." % [nome, outros[id]["cls"], outros[id]["nivel"]], "#7bed9f")
	elif str(pl.get("event", "")) == "chat":
		jogo._log("💬 %s: %s" % [nome, _limpa(str(corpo.get("t", "")), 120)], "#cfe8ff")
