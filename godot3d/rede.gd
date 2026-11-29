extends Node
# Multijogador simples (ENet): F10 = hospedar (porta 7777), F11 = entrar.
# O IP do anfitrião fica em user://ip.txt (se não existir, usa 127.0.0.1).
# Cada jogador envia sua posição ~10x/s; os outros aparecem como "fantasmas" no mundo.

var jogo = null
var jogadores := {}      # id -> {nome, cls, x, y, nivel, pv, t}
var modo := ""           # "", "host", "cliente"
var t_envio := 0.0
const PORTA := 7777

func _ready() -> void:
	multiplayer.peer_connected.connect(_entrou)
	multiplayer.peer_disconnected.connect(_saiu)
	multiplayer.connected_to_server.connect(func(): jogo._log("🌐 Conectado ao anfitrião.", "#7bed9f"))
	multiplayer.connection_failed.connect(func():
		modo = ""
		jogo._log("🌐 Falha ao conectar. Confira o IP em user://ip.txt e se o anfitrião usou F10.", "#e74c3c"))
	multiplayer.server_disconnected.connect(func():
		modo = ""
		jogadores.clear()
		jogo._log("🌐 O anfitrião saiu.", "#e74c3c"))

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

func _saiu(id: int) -> void:
	jogadores.erase(id)
	jogo._log("🌐 Jogador %d saiu." % id, "#aaaaaa")

func _process(dt: float) -> void:
	if modo == "" or jogo == null or jogo.tela != "jogo":
		return
	t_envio += dt
	if t_envio >= 0.1:
		t_envio = 0.0
		var P: Dictionary = jogo.P
		sincronizar.rpc(str(P["cls"]), float(P["x"]), float(P["y"]), int(P["nivel"]), int(P["pv"]), bool(P.get("mov", false)), bool(P.get("def", false)), float(P.get("atq_t", 0.0)))

@rpc("any_peer", "unreliable")
func sincronizar(cls: String, x: float, y: float, nivel: int, pv: int, mov: bool, def_: bool, atq: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	jogadores[id] = {"cls": cls, "x": x, "y": y, "nivel": nivel, "pv": pv, "mov": mov, "def": def_, "atq": atq}
