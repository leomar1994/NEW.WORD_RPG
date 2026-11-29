extends Node
# Multijogador simples (ENet): F10 = hospedar (porta 7777), F11 = entrar.
# O IP do anfitrião fica em user://ip.txt (se não existir, usa 127.0.0.1).
# Cada jogador envia sua posição ~10x/s; os outros aparecem como "fantasmas" no mundo.

var jogo = null
var jogadores := {}      # id -> {nome, cls, x, y, nivel, pv, t}
var modo := ""           # "", "host", "cliente"
var t_envio := 0.0
var servidor := false     # servidor dedicado (sem jogador local)
var t_auto := 0.0
var ja_falhou := false
var buscando := false
var t_viz := 0.0
const RAIO_VISAO := 45.0   # em casas: só enviamos o que está perto de cada jogador
const PORTA := 7777

func _ready() -> void:
	multiplayer.peer_connected.connect(_entrou)
	multiplayer.peer_disconnected.connect(_saiu)
	multiplayer.connected_to_server.connect(func():
		ja_falhou = false
		jogo._log("🌐 Conectado ao mundo compartilhado.", "#7bed9f"))
	multiplayer.connection_failed.connect(func():
		modo = ""
		multiplayer.multiplayer_peer = null
		if not ja_falhou:
			ja_falhou = true
			jogo._log("🌐 Servidor do mundo indisponível. Você joga no seu mundo e eu tento reconectar sozinho.", "#f39c12"))
	multiplayer.server_disconnected.connect(func():
		modo = ""
		multiplayer.multiplayer_peer = null
		jogadores.clear()
		jogo._log("🌐 Desconectado do servidor. Tentando reconectar...", "#e74c3c"))

# Servidor dedicado: WebSocket (funciona também para o jogo no navegador; o TLS/wss vem do túnel).
func servir(porta: int) -> void:
	var p := WebSocketMultiplayerPeer.new()
	p.inbound_buffer_size = 1 << 22
	p.outbound_buffer_size = 1 << 22
	var err := p.create_server(porta)
	if err != OK:
		print("[servidor] não consegui abrir a porta ", porta, " (erro ", err, ")")
		return
	multiplayer.multiplayer_peer = p
	modo = "host"
	servidor = true
	print("[servidor] mundo compartilhado no ar na porta ", porta)

# Cliente: conecta ao servidor do mundo (URL lida do Supabase)
func conectar(url: String) -> void:
	if modo != "":
		return
	var p := WebSocketMultiplayerPeer.new()
	p.inbound_buffer_size = 1 << 22
	p.outbound_buffer_size = 1 << 22
	if p.create_client(url) != OK:
		return
	multiplayer.multiplayer_peer = p
	modo = "cliente"

func _auto_conectar() -> void:
	if buscando or jogo.conta == null or not jogo.conta.logado():
		return
	buscando = true
	var r: Dictionary = await jogo.conta._req(HTTPClient.METHOD_GET, "/rest/v1/reinos_servidor?select=url&id=eq.1")
	buscando = false
	if r.get("ok", false) and r["d"] is Array and (r["d"] as Array).size() > 0:
		var u := str(r["d"][0].get("url", "")).strip_edges()
		if u.begins_with("ws://") or u.begins_with("wss://"):
			conectar(u)

func hospedar() -> void:
	if modo != "":
		return
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(PORTA, 7)
	if err != OK:
		jogo._log("🌐 Não consegui abrir a porta %d." % PORTA, "#e74c3c")
		return
	multiplayer.multiplayer_peer = p
	modo = "host"
	jogo._log("🌐 Hospedando na porta %d. Seus amigos entram com F11 (libere a porta no roteador/firewall)." % PORTA, "#7bed9f")

func entrar() -> void:
	if modo != "":
		return
	var ip := "127.0.0.1"
	if FileAccess.file_exists("user://ip.txt"):
		ip = FileAccess.get_file_as_string("user://ip.txt").strip_edges()
	var p := ENetMultiplayerPeer.new()
	var err := p.create_client(ip, PORTA)
	if err != OK:
		jogo._log("🌐 Não consegui iniciar a conexão com %s." % ip, "#e74c3c")
		return
	multiplayer.multiplayer_peer = p
	modo = "cliente"
	jogo._log("🌐 Conectando a %s:%d ..." % [ip, PORTA], "#74b9ff")

func _entrou(id: int) -> void:
	jogo._log("🌐 Jogador %d entrou." % id, "#7bed9f")
	if modo == "host":
		mundo_inicial.rpc_id(id, jogo.wseed, jogo.regs, jogo.mons, jogo.mis, jogo.feitas, jogo.nos)

func _saiu(id: int) -> void:
	jogadores.erase(id)
	jogo._log("🌐 Jogador %d saiu." % id, "#aaaaaa")

func _process(dt: float) -> void:
	if modo == "" and not servidor and jogo != null and jogo.online and jogo.tela == "jogo":
		t_auto += dt
		if t_auto > (2.0 if not ja_falhou else 30.0):
			t_auto = 0.0
			_auto_conectar()
	if modo == "" or jogo == null or jogo.tela != "jogo":
		return
	t_envio += dt
	if t_envio >= 0.1:
		t_envio = 0.0
		if modo == "host" and multiplayer.get_peers().size() > 0:
			_enviar_monstros()
		if modo == "cliente" and multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			var P: Dictionary = jogo.P
			sincronizar.rpc_id(1, str(jogo.conta.nome), str(P["cls"]), float(P["x"]), float(P["y"]), int(P["nivel"]), int(P["pv"]), bool(P.get("mov", false)), bool(P.get("def", false)), float(P.get("atq_t", 0.0)), jogo.seguro())
	if modo == "host":
		t_viz += dt
		if t_viz >= 0.2:
			t_viz = 0.0
			_enviar_visao()

@rpc("any_peer", "unreliable")
func sincronizar(nome: String, cls: String, x: float, y: float, nivel: int, pv: int, mov: bool, def_: bool, atq: float, seg: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	jogadores[id] = {"nome": nome.left(16), "cls": cls.left(12), "x": x, "y": y, "nivel": nivel, "pv": pv, "mov": mov, "def": def_, "atq": atq, "seg": seg}

# anfitrião/servidor -> cada jogador: só os jogadores que estão perto dele
func _enviar_visao() -> void:
	var T := float(Data.T)
	var todos := {}
	for id in jogadores:
		todos[id] = jogadores[id]
	if not servidor and jogo.tela == "jogo":
		var P: Dictionary = jogo.P
		todos[1] = {"nome": str(jogo.conta.nome), "cls": str(P["cls"]), "x": float(P["x"]), "y": float(P["y"]), "nivel": int(P["nivel"]), "pv": int(P["pv"]), "mov": bool(P.get("mov", false)), "def": bool(P.get("def", false)), "atq": float(P.get("atq_t", 0.0)), "seg": jogo.seguro()}
	for peer in multiplayer.get_peers():
		if not jogadores.has(peer):
			continue
		var eu: Dictionary = jogadores[peer]
		var lista: Array = []
		for id in todos:
			if id == peer:
				continue
			var o: Dictionary = todos[id]
			if Vector2(float(o["x"]) - float(eu["x"]), float(o["y"]) - float(eu["y"])).length() <= T * RAIO_VISAO:
				lista.append([id, o.get("nome", ""), o["cls"], o["x"], o["y"], o["nivel"], o["pv"], o["mov"], o["def"], o["atq"], o["seg"]])
				if lista.size() >= 40:
					break
		ver_jogadores.rpc_id(peer, lista)

@rpc("authority", "unreliable")
func ver_jogadores(lista: Array) -> void:
	var nj := {}
	for e in lista:
		nj[int(e[0])] = {"nome": str(e[1]), "cls": str(e[2]), "x": float(e[3]), "y": float(e[4]), "nivel": int(e[5]), "pv": int(e[6]), "mov": bool(e[7]), "def": bool(e[8]), "atq": float(e[9]), "seg": bool(e[10])}
	jogadores = nj

# ---------- mundo compartilhado (o anfitrião manda) ----------
func sincronizar_mundo() -> void:
	if modo == "host":
		for id in multiplayer.get_peers():
			mundo_inicial.rpc_id(id, jogo.wseed, jogo.regs, jogo.mons, jogo.mis, jogo.feitas, jogo.nos)

@rpc("authority", "reliable")
func mundo_inicial(seed_: int, regs: Array, mons: Array, mis, feitas: int, nos: Array) -> void:
	if jogo.tela != "jogo":
		return
	jogo.wseed = seed_
	jogo.regs = regs
	jogo.mons = mons
	jogo.nos = nos
	jogo.colh = null
	jogo.mis = mis
	jogo.feitas = feitas
	jogo._gerar_mapa()
	if not jogo._livre(float(jogo.P["x"]), float(jogo.P["y"])):
		jogo.P["x"] = Data.VX * Data.T + 16.0
		jogo.P["y"] = (Data.VY + 1) * Data.T * 1.0
	jogo._log("🌐 Você entrou no mundo compartilhado.", "#7bed9f")

func _enviar_monstros() -> void:
	var agora := Time.get_ticks_msec()
	var n := -1
	if jogo.mis != null:
		n = int(jogo.mis["n"])
	var lim2 := pow(float(Data.T) * RAIO_VISAO, 2.0)
	for peer in multiplayer.get_peers():
		if not jogadores.has(peer):
			continue
		var eu: Dictionary = jogadores[peer]
		var ex := float(eu["x"])
		var ey := float(eu["y"])
		var a := PackedFloat32Array()
		var i := 0
		for m in jogo.mons:
			var dx := float(m["x"]) - ex
			var dy := float(m["y"]) - ey
			if dx * dx + dy * dy <= lim2:
				var rest := 0.0
				if int(m["morto"]) != 0:
					rest = maxf(1.0, float(int(m["morto"]) - agora))
				a.append_array(PackedFloat32Array([float(i), float(m["x"]), float(m["y"]), float(m["hp"]), rest, 1.0 if m["aggro"] else 0.0, float(m.get("anim", 0.0)), float(m.get("atq_t", 0.0))]))
			i += 1
		snap.rpc_id(peer, a, n)

@rpc("authority", "unreliable")
func snap(a: PackedFloat32Array, mis_n: int) -> void:
	var ms: Array = jogo.mons
	var agora := Time.get_ticks_msec()
	var cnt: int = a.size() / 8
	for k in cnt:
		var o := k * 8
		var idx := int(a[o])
		if idx < 0 or idx >= ms.size():
			continue
		var m: Dictionary = ms[idx]
		m["x"] = a[o + 1]
		m["y"] = a[o + 2]
		m["hp"] = int(a[o + 3])
		m["morto"] = 0 if a[o + 4] <= 0.0 else agora + int(a[o + 4])
		m["aggro"] = a[o + 5] > 0.5
		m["anim"] = a[o + 6]
		if a[o + 7] > 0.0:
			m["atq_t"] = a[o + 7]
	if jogo.mis != null and mis_n >= 0:
		jogo.mis["n"] = mis_n

# cliente -> anfitrião: acertei o monstro i com dano dm
@rpc("any_peer", "reliable")
func golpe(i: int, dm: int) -> void:
	if modo != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if i < 0 or i >= jogo.mons.size() or dm < 1 or dm > 120 or not jogadores.has(id):
		return
	var m: Dictionary = jogo.mons[i]
	if int(m["morto"]) != 0:
		return
	var j: Dictionary = jogadores[id]
	if Vector2(float(j["x"]) - float(m["x"]), float(j["y"]) - float(m["y"])).length() > Data.T * 14.0:
		return
	jogo._golpe_remoto(m, dm)

# anfitrião -> todos: o monstro i morreu (cada um ganha XP/ouro/loot)
@rpc("authority", "reliable")
func morreu(i: int) -> void:
	if i < 0 or i >= jogo.mons.size():
		return
	var m: Dictionary = jogo.mons[i]
	m["morto"] = Time.get_ticks_msec() + 30000
	m["hp"] = 0
	if jogo.tela == "jogo" and Vector2(float(jogo.P["x"]) - float(m["x"]), float(jogo.P["y"]) - float(m["y"])).length() <= Data.T * 18.0:
		jogo._recompensa_morte(m)

# anfitrião -> cliente: o monstro i te atacou (a rolagem usa a sua CA)
@rpc("authority", "reliable")
func monstro_ataca(i: int) -> void:
	if i >= 0 and i < jogo.mons.size() and jogo.tela == "jogo":
		jogo._monstro_ataca(jogo.mons[i])

@rpc("authority", "reliable")
func missao_concluida(xp: int, ouro: int, titulo: String) -> void:
	jogo.P["xp"] += xp
	jogo.P["ouro"] += ouro
	jogo._log("📜 Missão do grupo cumprida: %s (+%d XP, +%d ouro)" % [titulo, xp, ouro], "#f1c40f")
	jogo._subir_nivel()
